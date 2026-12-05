import 'dart:convert';
import 'dart:math';

import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/domain/units/service_unit.dart';

const sudoRequiredTitle = 'sudo needs a password';

const sudoMutateWillFail =
    '$sudoRequiredTitle — mutate actions will fail';

const sudoRequiredBody =
    'This host\'s sudo asks for a password, so mutate actions will fail. '
    'Kelola never prompts for a sudo password. When a specific mutate fails, '
    'Kelola shows the sudoers or polkit rule for that command only. '
    'Reading unit status, reading the journal (usermod -aG systemd-journal), '
    'and systemctl --user need no sudo. Kelola stays useful with zero sudo '
    'config. Probes that need a shell cannot be made passwordless.';

const visudoKelolaPath = '/etc/sudoers.d/kelola';
const visudoKelolaCommand = 'sudo visudo -f /etc/sudoers.d/kelola';
const polkitKelolaPath = '/etc/polkit-1/rules.d/49-kelola.rules';

enum SudoHintKind {
  generic,
  systemd,
  hostReboot,
  hostPoweroff,
  dropCaches,
  container,
  containerPrune,
  containerRead,
  processSignal,
  packages,
  firewall,

  /// M52 lens reads (config test, config dump, certificate and log reads).
  /// Granted in `/etc/sudoers.d/kelola-web` by the same Enable Kelola sudo tap.
  webServices,
}

class SudoHintContext {
  const SudoHintContext({
    this.kind = SudoHintKind.generic,
    this.unit,
    this.verb,
    this.binary,
    this.target,
  });

  const SudoHintContext.dropCaches() : this(kind: SudoHintKind.dropCaches);

  factory SudoHintContext.systemd({
    required String unit,
    required String verb,
  }) {
    return SudoHintContext(
      kind: SudoHintKind.systemd,
      unit: unit,
      verb: verb,
      binary: 'systemctl',
    );
  }

  factory SudoHintContext.container({
    required String engine,
    required String verb,
    String? target,
  }) {
    final bin = engine == 'podman' ? '/usr/bin/podman' : '/usr/bin/docker';
    return SudoHintContext(
      kind: SudoHintKind.container,
      binary: bin,
      verb: verb,
      target: target,
    );
  }

  /// M52: a web lens read needs sudo. [service] is `nginx` or `apache`
  /// ([ServiceId] name), carried in [target]. [binary] is `rc-service` when
  /// an OpenRC reload (not a read) was refused: no lens grant covers that.
  factory SudoHintContext.webServices({
    required String service,
    String? binary,
  }) {
    return SudoHintContext(
      kind: SudoHintKind.webServices,
      target: service,
      binary: binary,
    );
  }

  /// Starts the hint fields in a [SudoRequiredException] message. Error text
  /// from a host goes through the same [tryParse], so the marker is random per
  /// run: only this app can write it.
  static final wireMarker = '---KELOLA_SUDO-${_randomHex()}---';

  static String _randomHex() {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  final SudoHintKind kind;
  final String? unit;
  final String? verb;
  final String? binary;
  final String? target;

  String toWire() {
    // JSON keeps a newline in a value from starting a field of its own.
    String field(String key, String value) => '$key=${jsonEncode(value)}';
    return [
      field('kind', kind.name),
      if (unit != null && unit!.isNotEmpty) field('unit', unit!),
      if (verb != null && verb!.isNotEmpty) field('verb', verb!),
      if (binary != null && binary!.isNotEmpty) field('binary', binary!),
      if (target != null && target!.isNotEmpty) field('target', target!),
    ].join('\n');
  }

  static SudoHintContext tryParse(String message) {
    final i = message.indexOf(wireMarker);
    if (i < 0) {
      return const SudoHintContext();
    }
    final map = <String, String>{};
    for (final line in message.substring(i + wireMarker.length).split('\n')) {
      final eq = line.indexOf('=');
      if (eq <= 0) {
        continue;
      }
      final key = line.substring(0, eq).trim();
      final value = _decodeField(line.substring(eq + 1).trim());
      if (value == null || map.containsKey(key)) {
        return const SudoHintContext();
      }
      map[key] = value;
    }
    final kindName = map['kind'];
    final kind = SudoHintKind.values.where((k) => k.name == kindName);
    return SudoHintContext(
      kind: kind.isEmpty ? SudoHintKind.generic : kind.first,
      unit: _emptyToNull(map['unit']),
      verb: _emptyToNull(map['verb']),
      binary: _emptyToNull(map['binary']),
      target: _emptyToNull(map['target']),
    );
  }

  static String? _decodeField(String raw) {
    try {
      final value = jsonDecode(raw);
      return value is String ? value : null;
    } on FormatException {
      return null;
    }
  }

  static String? _emptyToNull(String? v) {
    if (v == null || v.isEmpty) {
      return null;
    }
    return v;
  }
}

class SudoHint {
  const SudoHint({required this.body, required this.snippet});

  final String body;
  final String snippet;
}

String serviceControlLabel({
  required bool readOnly,
  required bool sudoNeedsPassword,
}) {
  if (readOnly || sudoNeedsPassword) {
    return 'none — read only';
  }
  return 'sudo';
}

SudoHint kelolaSudoHint({
  String user = 'YOURUSER',
  SudoHintContext context = const SudoHintContext(),
}) {
  switch (context.kind) {
    case SudoHintKind.dropCaches:
      // M52d: one exact sysctl line, never a shell.
      return _binaryHint(
        user: user,
        spec: kelolaDropCachesCommand,
        bodyLead: 'Flush caches',
      );
    case SudoHintKind.systemd:
      final unit = context.unit ?? 'UNIT.service';
      final verb = context.verb ?? 'restart';
      if (!isSudoersSafeUnitName(unit) ||
          !UnitVerb.values.any((v) => v.name == verb)) {
        return _binaryHint(
          user: user,
          spec: '/usr/bin/systemctl',
          bodyLead: 'this unit action',
          safe: false,
        );
      }
      final sudoers = '$user ALL=(root) NOPASSWD: '
          '/usr/bin/systemctl $verb ${sudoersEscape(unit)}';
      return SudoHint(
        body:
            'This host\'s sudo asks for a password, so this mutate failed. '
            'Kelola never prompts for a sudo password on daily probes. '
            'Use Enable Kelola sudo, or add a NOPASSWD line for this unit only '
            'at $visudoKelolaPath (mode 0440), or a polkit rule limited to '
            '$unit. '
            '$sudoNeedsNoSudoCopy',
        snippet: '# path: $visudoKelolaPath  mode: 0440\n'
            '$visudoKelolaCommand\n'
            '# then paste:\n'
            '$sudoers\n'
            '\n'
            '${_polkitRule(user: user, unit: unit, verb: verb)}',
      );
    case SudoHintKind.hostReboot:
      return _binaryHint(
        user: user,
        spec: '/usr/sbin/reboot',
        bodyLead: 'reboot',
      );
    case SudoHintKind.hostPoweroff:
      return _binaryHint(
        user: user,
        spec: '/usr/sbin/poweroff',
        bodyLead: 'poweroff',
      );
    case SudoHintKind.container:
    case SudoHintKind.containerPrune:
    case SudoHintKind.containerRead:
      final bin = context.binary ?? '/usr/bin/docker';
      final verb = context.verb ?? 'inspect';
      final target = context.target;
      if (target == null || target.isEmpty) {
        final spec = '$bin $verb';
        return _binaryHint(user: user, spec: spec, bodyLead: spec);
      }
      final safe = _containerName.hasMatch(target);
      return _binaryHint(
        user: user,
        spec: '$bin $verb $target',
        bodyLead: safe ? '$bin $verb $target' : '$bin $verb',
        safe: safe,
      );
    case SudoHintKind.processSignal:
      final sig = context.verb ?? 'TERM';
      final pid = context.target ?? 'PID';
      return _binaryHint(
        user: user,
        spec: '/usr/bin/kill -s $sig $pid',
        bodyLead: 'this signal',
      );
    case SudoHintKind.packages:
      final spec = context.binary ?? '/usr/bin/apt-get -y upgrade';
      return _binaryHint(user: user, spec: spec, bodyLead: spec);
    case SudoHintKind.firewall:
      final spec = context.binary ?? '/usr/bin/firewall-cmd --list-all';
      return _binaryHint(user: user, spec: spec, bodyLead: spec);
    case SudoHintKind.webServices:
      if (context.binary == webOpenRcReloadBinary) {
        return _openRcReloadHint(service: context.target);
      }
      return _webServicesHint(user: user, service: context.target);
    case SudoHintKind.generic:
      return SudoHint(
        body: sudoRequiredBody,
        snippet:
            '# path: $visudoKelolaPath  mode: 0440\n'
            '$visudoKelolaCommand\n'
            '# Prefer Enable Kelola sudo on the host dashboard for a guided apply.\n'
            '# Kelola will show a command-specific rule when a mutate fails.\n'
            '# Never grant passwordless access to a shell or to docker/systemctl without arguments.\n'
            '# systemd alternative: a polkit rule at $polkitKelolaPath limited to one unit.\n',
      );
  }
}

const sudoNeedsNoSudoCopy =
    'Reading unit status, reading the journal (usermod -aG systemd-journal), '
    'and systemctl --user need no sudo.';

/// Characters that end or break a sudoers command unless escaped, as in
/// `Dpkg::Options`.
String sudoersEscape(String spec) => spec.replaceAllMapped(
      RegExp(r'[\\,:#]'),
      (m) => '\\${m[0]}',
    );

/// Sudoers wildcards, and control characters that would end the rule's line.
final _sudoersPattern = RegExp(r'[*?\[\]!^$\x00-\x1f\x7f\u0085  ]');

/// One container name, as docker and podman allow it.
final _containerName = RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9_.-]*$');

SudoHint _binaryHint({
  required String user,
  required String spec,
  required String bodyLead,
  bool safe = true,
}) {
  // sudoers reads a command with no arguments as "any arguments"; "" means none.
  final command = spec.contains(' ') ? spec : '$spec ""';
  // Values in a spec can come from the host. Never hand back a pattern.
  final rule = !safe || spec.contains(_sudoersPattern)
      ? '# This command cannot be written as a safe sudoers rule.'
      : '$user ALL=(root) NOPASSWD: ${sudoersEscape(command)}';
  return SudoHint(
    body:
        'This host\'s sudo asks for a password, so $bodyLead failed. '
        'Kelola never prompts for a sudo password on daily probes. '
        'Use Enable Kelola sudo, or add a NOPASSWD line for this command only '
        'at $visudoKelolaPath (mode 0440). $sudoNeedsNoSudoCopy',
    snippet: '# path: $visudoKelolaPath  mode: 0440\n'
        '$visudoKelolaCommand\n'
        '# then paste:\n'
        '$rule\n',
  );
}

/// [SudoHintContext.binary] of an OpenRC reload refused by sudo.
const webOpenRcReloadBinary = 'rc-service';

/// An OpenRC `rc-service <svc> reload` was refused. The per-unit grant is
/// systemctl only (§7a), so there is nothing to offer; say so.
SudoHint _openRcReloadHint({String? service}) {
  final label = switch (service) {
    'nginx' => 'nginx',
    'apache' => 'Apache',
    _ => 'the web server',
  };
  return SudoHint(
    body:
        'This host\'s sudo asks for a password, so rc-service could not '
        'reload $label. Kelola never prompts for a sudo password, and offers '
        'no rule for OpenRC reloads. Reload it on the host, or add a NOPASSWD '
        'line for that one rc-service reload yourself at $visudoKelolaPath '
        '(mode 0440).',
    snippet: '# path: $visudoKelolaPath  mode: 0440\n'
        '$visudoKelolaCommand\n'
        '# One exact command, never a wildcard, for example:\n'
        '# <user> ALL=(root) NOPASSWD: <rc-service path> <service> reload\n',
  );
}

SudoHint _webServicesHint({required String user, String? service}) {
  // [service] travels through the exception text; only known names are shown.
  switch (service) {
    case 'php-fpm':
      return SudoHint(
        body:
            'This host\'s sudo asks for a password, so Kelola could not read '
            'PHP-FPM. Kelola never prompts for a sudo password. Use Enable '
            'Kelola sudo: the same one tap adds exact read-only lines for this '
            'lens (config test, error log) to $kelolaWebSudoersPath, only when '
            'the PHP-FPM config is root-owned.',
        snippet:
            '# path: $kelolaWebSudoersPath  mode: 0440\n'
            '# Use "Enable Kelola sudo"; it adds the PHP-FPM lens lines.\n'
            '# It writes exact lines only, never a wildcard, for example:\n'
            '# $user ALL=(root) NOPASSWD: <php-fpm> -t\n'
            '# $user ALL=(root) NOPASSWD: <tail> -n 200 <error log>\n',
      );
    case 'mysql':
      // Oracle MySQL has no sudo leg: nothing to add to sudoers.
      return const SudoHint(
        body:
            "Kelola reads MySQL only through this login's own access (client "
            'config or socket auth), so no sudo line is offered. Kelola never '
            'stores a database password. A database admin can give this '
            'login read access with the setup SQL in the lens.',
        snippet:
            '# No sudoers line for MySQL.\n'
            '# Give this login its own read access with the setup SQL.\n',
      );
    case 'mariadb' || 'postgres':
      final (label, runAs, client) = switch (service) {
        'mariadb' => ('MariaDB', 'root', '<mariadb>'),
        _ => ('PostgreSQL', 'postgres', '<psql>'),
      };
      return SudoHint(
        body:
            'Kelola could not read $label as this login, and this host\'s '
            'sudo asks for a password. Kelola never prompts for a sudo '
            'password and never stores a database password. Use Enable Kelola '
            'sudo: on classic sudo it adds one exact line to '
            '$kelolaWebSudoersPath that runs the lens\'s fixed, metadata-only '
            'query as $runAs, and nothing else. On sudo-rs no line is offered; '
            'give this login its own database access instead.',
        snippet:
            '# path: $kelolaWebSudoersPath  mode: 0440\n'
            '# Use "Enable Kelola sudo"; it adds the $label lens line.\n'
            '# One exact line, the whole fixed query in the arguments:\n'
            '# $user ALL=($runAs) NOPASSWD: $client <fixed metadata-only '
            'query>\n',
      );
  }
  final (label, bin, dump) = switch (service) {
    'nginx' => ('nginx', '<nginx>', '-T'),
    'apache' => ('Apache', '<apachectl>', '-S'),
    _ => ('this web server', '<server>', '-T'),
  };
  return SudoHint(
    body:
        'This host\'s sudo asks for a password, so Kelola could not read the '
        '$label configuration. Kelola never prompts for a sudo password. '
        'Use Enable Kelola sudo: the same one tap that covers packages and '
        'firewall also adds exact read-only lines for this lens (config '
        'test, config dump, each certificate, the error and access logs) to '
        '$kelolaWebSudoersPath.',
    snippet:
        '# path: $kelolaWebSudoersPath  mode: 0440\n'
        '# Use "Enable Kelola sudo"; it adds the $label lens lines.\n'
        '# It writes exact lines only, never a wildcard, for example:\n'
        '# $user ALL=(root) NOPASSWD: $bin -t\n'
        '# $user ALL=(root) NOPASSWD: $bin $dump\n'
        '${service == 'apache' ? '# $user ALL=(root) NOPASSWD: $bin -M\n' : ''}'
        '# $user ALL=(root) NOPASSWD: <openssl> x509 -noout -enddate '
        '-subject -ext subjectAltName -in <one certificate path>\n'
        '# $user ALL=(root) NOPASSWD: <tail> -n 60 <error log>\n'
        '# $user ALL=(root) NOPASSWD: <tail> -n 2000 <access log>\n',
  );
}

String _polkitRule({
  required String user,
  required String unit,
  required String verb,
}) {
  final jsUnit = unit.replaceAll(r'\', r'\\');
  return '// $polkitKelolaPath\n'
      'polkit.addRule(function(action, subject) {\n'
      '    if (action.id == "org.freedesktop.systemd1.manage-units" &&\n'
      '        action.lookup("unit") == "$jsUnit" &&\n'
      '        action.lookup("verb") == "$verb" &&\n'
      '        subject.user == "$user") {\n'
      '        return polkit.Result.YES;\n'
      '    }\n'
      '});\n';
}

String kelolaSudoersLine({
  String user = 'YOURUSER',
  SudoHintContext context = const SudoHintContext(),
}) {
  return kelolaSudoHint(user: user, context: context).snippet;
}

bool looksLikeSudoRequired(Object error) {
  final s = error.toString().toLowerCase();
  if (!s.contains('sudo')) {
    return false;
  }
  return s.contains('password') ||
      s.contains('interactive authentication') ||
      s.contains('no tty') ||
      s.contains('askpass') ||
      s.contains('a terminal is required');
}
