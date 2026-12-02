import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';

import 'service_detection.dart';

/// M53: pure helpers for PHP-FPM detection. The host is untrusted: names and
/// paths here come from its output and are only ever checked, never run.

final _binaryName = RegExp(r'^php-fpm(\d+(\.\d+)?)?$');
final _unitTag = RegExp(r'^php(\d+(?:\.\d+)?)-fpm(?:\.service)?$');
final _binaryTag = RegExp(r'^php-fpm(\d+(?:\.\d+)?)(?:\.service)?$');

/// Whether [name] is `php-fpm`, `php-fpm83` or `php-fpm8.3`.
bool isPhpFpmBinaryName(String name) => _binaryName.hasMatch(name);

/// The version tag in a unit or binary name: `php8.3-fpm.service` -> `8.3`,
/// `php-fpm83` -> `83`, `php-fpm` -> null.
String? phpFpmVersionTag(String unitOrBinary) =>
    (_unitTag.firstMatch(unitOrBinary) ??
            _binaryTag.firstMatch(unitOrBinary))
        ?.group(1);

String _digits(String tag) => tag.replaceAll('.', '');

/// The name in [s]'s binaries that pairs with its unit, else the only binary
/// (or plain `php-fpm`), else null. A unit that names a version with no
/// binary of that version is null: never guess a different version.
String? _pairedName(DetectedService s) {
  final names = s.binaries.keys.where(isPhpFpmBinaryName).toList()..sort();
  if (names.isEmpty) return null;
  final unit = s.unit;
  final tag = unit == null ? null : phpFpmVersionTag(unit);
  if (tag != null) {
    for (final n in names) {
      final t = phpFpmVersionTag(n);
      if (t != null && _digits(t) == _digits(tag)) return n;
    }
    return null;
  }
  if (unit != null && names.contains('php-fpm')) return 'php-fpm';
  return names.length == 1 ? names.single : null;
}

/// Path of the binary paired with [s]'s unit, else the only binary, else null.
String? phpFpmBinaryFor(DetectedService s) {
  final n = _pairedName(s);
  return n == null ? null : s.binaries[n];
}

/// Paths of the installed binaries that are not [phpFpmBinaryFor], sorted by
/// binary name.
List<String> phpFpmOtherBinaries(DetectedService s) {
  final paired = _pairedName(s);
  final names = s.binaries.keys.where(isPhpFpmBinaryName).toList()..sort();
  return [
    for (final n in names)
      if (n != paired) s.binaries[n]!,
  ];
}

final _pathTag = RegExp(r'^\d+(\.\d+)?$');

/// M53 Task 6: where PHP-FPM keeps its main config, pool files and default
/// error log, by distro family. Constant tables; [versionTag] (from
/// [phpFpmVersionTag]) is used only if it is digits with at most one dot,
/// else the RHEL row is used. Debian: apt, Alpine: apk, everything else
/// RHEL.
({String mainConf, List<String> poolGlobs, String defaultErrorLog})
phpFpmPaths(String? versionTag, HostFacts facts) {
  final v = versionTag;
  final tagOk = v != null && _pathTag.hasMatch(v);
  if (tagOk && facts.pkg == PackageManager.apt) {
    return (
      mainConf: '/etc/php/$v/fpm/php-fpm.conf',
      poolGlobs: ['/etc/php/$v/fpm/pool.d/*.conf'],
      defaultErrorLog: '/var/log/php$v-fpm.log',
    );
  }
  if (tagOk && facts.pkg == PackageManager.apk) {
    return (
      mainConf: '/etc/php$v/php-fpm.conf',
      poolGlobs: ['/etc/php$v/php-fpm.d/*.conf'],
      defaultErrorLog: '/var/log/php$v/error.log',
    );
  }
  return (
    mainConf: '/etc/php-fpm.conf',
    poolGlobs: const ['/etc/php-fpm.d/*.conf'],
    defaultErrorLog: '/var/log/php-fpm/error.log',
  );
}
