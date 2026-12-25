import 'dart:convert';

import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/services/container_services.dart';
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';

/// Parses the batched `ServiceDetectProbe` output (`---UNITS---`, `---BIN---`,
/// `---VERSION---`, `---PORTS---`, `---CONTAINERS---`). Junk or missing
/// sections yield empty results; this never throws.
ServiceDetection parseServiceDetection(String stdout, {required DateTime now}) {
  final units = _parseUnits(_section(stdout, 'UNITS') ?? '');
  final bins = _parseBinaries(_section(stdout, 'BIN') ?? '');
  final versions = _parseVersionLines(_section(stdout, 'VERSION') ?? '');
  final ports = _parsePorts(_section(stdout, 'PORTS') ?? '');

  // One unit maps to one id. mysql and mariadb share unit names on Debian,
  // so a "MariaDB" version line decides, and never both.
  final isMaria = _isMariaDb(versions);

  final unitsById = <ServiceId, List<_Unit>>{};
  for (final u in units) {
    final id = _idForUnit(u.name, isMaria: isMaria);
    if (id != null) {
      unitsById.putIfAbsent(id, () => []).add(u);
    }
  }

  final binsById = <ServiceId, Map<String, String>>{};
  for (final d in kServiceCatalog) {
    if (d.id == ServiceId.phpFpm) {
      continue; // taken below, with a path check
    }
    for (final name in d.binaries) {
      final path = bins[name];
      if (path == null) {
        continue;
      }
      var id = d.id;
      // The mysql client/daemon names are symlinks on MariaDB hosts.
      if (id == ServiceId.mysql && isMaria) {
        id = ServiceId.mariadb;
      }
      binsById.putIfAbsent(id, () => {})[name] = path;
    }
  }
  // PHP-FPM binaries are versioned (`php-fpm8.3`), so they are taken by name
  // pattern, each only with a safe path that really ends in its own name.
  final fpmBins = <String, String>{};
  for (final e in bins.entries) {
    if (fpmBins.length >= 4) {
      break;
    }
    if (isPhpFpmBinaryName(e.key) && isSafeWebBinaryPath(e.value, e.key)) {
      fpmBins[e.key] = e.value;
    }
  }
  if (fpmBins.isNotEmpty) {
    binsById[ServiceId.phpFpm] = fpmBins;
  }

  final services = <DetectedService>[];
  for (final d in kServiceCatalog) {
    final u = _pick(unitsById[d.id]);
    final b = binsById[d.id] ?? const <String, String>{};
    if (u == null && b.isEmpty) {
      continue;
    }
    final svc = DetectedService(
      id: d.id,
      state: u?.state ?? ServiceState.installed,
      unit: u?.name,
      binaries: b,
    );
    services.add(
      d.id == ServiceId.phpFpm
          ? DetectedService(
              id: svc.id,
              state: svc.state,
              unit: svc.unit,
              binaries: b,
              version: _phpFpmVersion(svc, versions),
            )
          : DetectedService(
              id: d.id,
              state: svc.state,
              unit: svc.unit,
              binaries: b,
              version: _versionFor(d.id, versions, isMaria: isMaria),
            ),
    );
  }

  final containers = _section(stdout, 'CONTAINERS') ?? '';
  final found = _parseContainers(containers);
  services.addAll(found.services);

  return ServiceDetection(
    services: services,
    listeningPorts: ports,
    readAt: now,
    containersSkipped: RegExp(
      r'^@docker=skipped$',
      multiLine: true,
    ).hasMatch(containers),
    otherStopped: found.otherStopped,
  );
}

/// M52c §1: `|`-prefixed `docker ps --format '{{json .}}'` lines. A line that
/// is not a JSON object or has no name is skipped. One that runs no catalog
/// service or has an unsafe name is only counted, when stopped. Catalog order,
/// then container name.
({List<DetectedService> services, int otherStopped}) _parseContainers(String text) {
  final out = <DetectedService>[];
  final seen = <String>{};
  var otherStopped = 0;
  for (final raw in text.split('\n')) {
    if (!raw.startsWith('|')) {
      continue;
    }
    Object? j;
    try {
      j = jsonDecode(raw.substring(1).trim());
    } on FormatException {
      continue;
    }
    if (j is! Map) {
      continue;
    }
    final name = _str(j['Names']).split(',').first.trim();
    final image = _str(j['Image']).trim();
    if (name.isEmpty || !seen.add(name)) {
      continue;
    }
    final state = containerServiceState(_str(j['State']));
    final id = isSafeContainerName(name) && image.isNotEmpty
        ? serviceIdForContainer(image: image, command: _str(j['Command']))
        : null;
    if (id == null) {
      if (state == ServiceState.stopped) {
        otherStopped++;
      }
      continue;
    }
    out.add(
      DetectedService(
        id: id,
        state: state,
        version: containerServiceVersion(id, image),
        container: name,
        image: image.length > 256 ? image.substring(0, 256) : image,
      ),
    );
  }
  out.sort((a, b) {
    final byId = a.id.index.compareTo(b.id.index);
    return byId != 0 ? byId : a.container!.compareTo(b.container!);
  });
  return (services: out, otherStopped: otherStopped);
}

String _str(Object? v) => v is String ? v : '';

class _Unit {
  const _Unit(this.name, this.state);
  final String name;
  final ServiceState state;
}

/// Prefers running, then failed, then stopped; first listed wins a tie.
_Unit? _pick(List<_Unit>? units) {
  if (units == null || units.isEmpty) {
    return null;
  }
  for (final s in [
    ServiceState.running,
    ServiceState.failed,
    ServiceState.stopped,
  ]) {
    for (final u in units) {
      if (u.state == s) {
        return u;
      }
    }
  }
  return units.first;
}

ServiceId? _idForUnit(String unit, {required bool isMaria}) {
  final candidates = [
    for (final d in kServiceCatalog)
      if (_matchesUnit(d, unit)) d.id,
  ];
  if (candidates.isEmpty) {
    return null;
  }
  // mysql / mysqld units (systemd) and the `mysql` OpenRC service belong to
  // MariaDB when the version says so; never both, never a binary-less mysql.
  if (isMaria && candidates.contains(ServiceId.mysql)) {
    return ServiceId.mariadb;
  }
  if (candidates.contains(ServiceId.mariadb) &&
      candidates.contains(ServiceId.mysql)) {
    return ServiceId.mysql;
  }
  return candidates.first;
}

/// systemd names end in `.service`; OpenRC service names never do, so a
/// glob in `openrcServices` cannot claim a systemd unit (an exporter unit).
bool _matchesUnit(ServiceDescriptor d, String unit) {
  if (unit.endsWith('.service')) {
    return d.matchesSystemdUnit(unit);
  }
  if (d.id == ServiceId.phpFpm && !isPhpFpmBinaryName(unit)) {
    return false;
  }
  return d.matchesOpenrcService(unit);
}

final _openrcLine = RegExp(
  r'^\s*([A-Za-z0-9_.@+-]+)\s+\[\s*([A-Za-z]+)\b[^\]]*\]',
);

List<_Unit> _parseUnits(String text) {
  final out = <_Unit>[];
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) {
      continue;
    }
    final rc = _openrcLine.firstMatch(raw);
    if (rc != null) {
      out.add(_Unit(rc.group(1)!, _openrcState(rc.group(2)!)));
      continue;
    }
    final cols = line.split(RegExp(r'\s+'));
    if (cols.length < 2 || !cols.first.endsWith('.service')) {
      continue;
    }
    // Column 2 is systemd's ActiveState.
    out.add(_Unit(cols[0], _systemdState(cols[1])));
  }
  return out;
}

ServiceState _systemdState(String active) {
  switch (active) {
    case 'failed':
      return ServiceState.failed;
    case 'active':
      return ServiceState.running;
    default:
      return ServiceState.stopped;
  }
}

ServiceState _openrcState(String s) {
  switch (s.toLowerCase()) {
    case 'started':
      return ServiceState.running;
    case 'crashed':
      return ServiceState.failed;
    case 'starting':
    case 'stopping':
    case 'stopped':
    default:
      return ServiceState.stopped;
  }
}

Map<String, String> _parseBinaries(String text) {
  final out = <String, String>{};
  for (final line in text.split('\n')) {
    final t = line.trim();
    final i = t.indexOf(RegExp(r'\s'));
    if (i <= 0) {
      continue;
    }
    final name = t.substring(0, i);
    final path = t.substring(i).trim();
    if (path.startsWith('/')) {
      out.putIfAbsent(name, () => path);
    }
  }
  return out;
}

/// `<service id> <first line of the version command>`.
Map<String, String> _parseVersionLines(String text) {
  final out = <String, String>{};
  for (final line in text.split('\n')) {
    final t = line.trim();
    final i = t.indexOf(RegExp(r'\s'));
    if (i <= 0) {
      continue;
    }
    out.putIfAbsent(t.substring(0, i), () => t.substring(i).trim());
  }
  return out;
}

bool _isMariaDb(Map<String, String> versions) {
  for (final k in const ['mariadb', 'mysql']) {
    if ((versions[k] ?? '').toLowerCase().contains('mariadb')) {
      return true;
    }
  }
  return false;
}

String? _versionFor(
  ServiceId id,
  Map<String, String> versions, {
  required bool isMaria,
}) {
  switch (id) {
    case ServiceId.nginx:
      return _extract(versions['nginx'], RegExp(r'nginx/(\d+(?:\.\d+)*)'));
    case ServiceId.apache:
      return _extract(versions['apache'], RegExp(r'Apache/(\d+(?:\.\d+)*)'));
    case ServiceId.mariadb:
      return _dbVersion(
        isMaria
            ? versions['mariadb'] ?? versions['mysql']
            : versions['mariadb'],
      );
    case ServiceId.mysql:
      return _dbVersion(versions['mysql']);
    case ServiceId.postgres:
      return _dbVersion(versions['postgres']);
    case ServiceId.phpFpm:
      // Needs the unit to pair a binary; see _phpFpmVersion.
      return null;
  }
}

/// `PHP 8.3.6 (fpm-fcgi)` from the version line of the binary paired with
/// the unit (`phpFpm:<binary path> <line>`): the same executable whose name
/// and path the service carries.
String? _phpFpmVersion(DetectedService s, Map<String, String> versions) {
  final path = phpFpmBinaryFor(s);
  if (path == null) {
    return null;
  }
  return _extract(versions['phpFpm:$path'], RegExp(r'PHP (\d+\.\d+\.\d+)'));
}

String? _dbVersion(String? line) =>
    _extract(line, RegExp(r'Distrib (\d+(?:\.\d+)*)')) ??
    _extract(line, RegExp(r'(?<![\d.])(\d+\.\d+(?:\.\d+)*)'));

String? _extract(String? line, RegExp re) {
  if (line == null) {
    return null;
  }
  final m = re.firstMatch(line);
  if (m == null) {
    return null;
  }
  return m.group(1);
}

List<int> _parsePorts(String text) {
  final out = <int>{};
  for (final line in text.split('\n')) {
    final t = line.trim();
    final i = t.lastIndexOf(':');
    if (i < 0) {
      continue;
    }
    final p = int.tryParse(t.substring(i + 1));
    if (p != null && p >= 1 && p <= 65535) {
      out.add(p);
    }
  }
  return out.toList()..sort();
}

String? _section(String stdout, String name) {
  final startTag = '---$name---';
  final start = stdout.indexOf(startTag);
  if (start < 0) {
    return null;
  }
  var from = start + startTag.length;
  if (from < stdout.length && stdout[from] == '\n') {
    from++;
  }
  final rest = stdout.substring(from);
  final next = RegExp(r'\n?---[A-Z0-9_]+---').firstMatch(rest);
  return next == null ? rest : rest.substring(0, next.start);
}
