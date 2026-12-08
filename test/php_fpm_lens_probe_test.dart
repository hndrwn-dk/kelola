import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/units/shell_quote.dart';

HostFacts _facts(PackageManager pkg, {InitSystem init = InitSystem.systemd}) =>
    HostFacts(
      osId: 'x',
      osVersionId: '1',
      init: init,
      systemdVersion: init == InitSystem.systemd ? 255 : null,
      pkg: pkg,
      fw: FirewallBackend.none,
      hasJournald: init == InitSystem.systemd,
      journalReadable: init == InitSystem.systemd,
      arch: 'x86_64',
    );

final _apt = _facts(PackageManager.apt);
final _dnf = _facts(PackageManager.dnf);
final _apk = _facts(PackageManager.apk, init: InitSystem.openrc);

DetectedService _svc(String? unit, Map<String, String> bins) =>
    DetectedService(
      id: ServiceId.phpFpm,
      state: ServiceState.running,
      unit: unit,
      binaries: bins,
    );

const _both = {
  'php-fpm7.4': '/usr/sbin/php-fpm7.4',
  'php-fpm8.3': '/usr/sbin/php-fpm8.3',
};

/// Every `sudo` invocation outside the refusal check (which names sudo in
/// `command -v sudo` and its grep pattern).
Iterable<String> _sudoCalls(String c) => RegExp(r'(?<![\w@=-])sudo\b[^\n]*')
    .allMatches(c.replaceAll(webSudoRefusedCondition('r', 'o'), ''))
    .map((m) => m.group(0)!);

/// [script] with its pool globs, main config and default error log
/// ([phpFpmPaths]) moved under [root], so a run reads only the files a test
/// puts there, whatever the machine holds.
String poolGlobsUnder(
  String script,
  String root,
  String? tag,
  HostFacts facts,
) {
  final paths = phpFpmPaths(tag, facts);
  var s = script;
  for (final g in paths.poolGlobs) {
    final dir = g.substring(0, g.lastIndexOf('/') + 1);
    expect(s, contains(shellSingleQuote(dir)));
    s = s.replaceAll(shellSingleQuote(dir), shellSingleQuote('$root$dir'));
  }
  for (final f in [paths.mainConf, paths.defaultErrorLog]) {
    expect(s, contains(shellSingleQuote(f)));
    s = s.replaceAll(shellSingleQuote(f), shellSingleQuote('$root$f'));
  }
  return s;
}

void main() {
  group('phpFpmPaths', () {
    test('Debian', () {
      final p = phpFpmPaths('8.3', _apt);
      expect(p.mainConf, '/etc/php/8.3/fpm/php-fpm.conf');
      expect(p.poolGlobs, ['/etc/php/8.3/fpm/pool.d/*.conf']);
      expect(p.defaultErrorLog, '/var/log/php8.3-fpm.log');
    });

    test('RHEL', () {
      final p = phpFpmPaths(null, _dnf);
      expect(p.mainConf, '/etc/php-fpm.conf');
      expect(p.poolGlobs, ['/etc/php-fpm.d/*.conf']);
      expect(p.defaultErrorLog, '/var/log/php-fpm/error.log');
    });

    test('Alpine', () {
      final p = phpFpmPaths('83', _apk);
      expect(p.mainConf, '/etc/php83/php-fpm.conf');
      expect(p.poolGlobs, ['/etc/php83/php-fpm.d/*.conf']);
      expect(p.defaultErrorLog, '/var/log/php83/error.log');
    });

    test('a bad or missing tag uses the RHEL row', () {
      for (final tag in [null, '', '8.3; rm -rf /', '8.3.1', 'x', '../8']) {
        for (final f in [_apt, _apk]) {
          final p = phpFpmPaths(tag, f);
          expect(p.mainConf, '/etc/php-fpm.conf', reason: '$tag');
          expect(p.defaultErrorLog, '/var/log/php-fpm/error.log');
        }
      }
    });
  });

  group('PhpFpmLensProbe', () {
    final probe = PhpFpmLensProbe(service: _svc('php8.3-fpm.service', _both));

    test('read, no sudo needed, 20 s, audit title', () {
      expect(probe.risk, RiskLevel.read);
      expect(probe.needsSudo, isFalse);
      expect(probe.timeout, const Duration(seconds: 20));
      expect(probe.auditTitle, 'Read PHP-FPM');
    });

    test('RF4: names the paired binary, never the other version', () {
      final c = probe.command(_apt);
      expect(c, contains("B='/usr/sbin/php-fpm8.3'"));
      expect(c, isNot(contains('php-fpm7.4')));
      expect(c, isNot(contains('7.4')));
      expect(c, contains("'/etc/php/8.3/fpm/pool.d/'*.conf"));
      expect(c, contains("'/etc/php/8.3/fpm/php-fpm.conf'"));
      expect(c, contains("'/var/log/php8.3-fpm.log'"));
      expect(c, contains("systemctl is-active 'php8.3-fpm.service'"));
    });

    test('sections in order', () {
      final c = probe.command(_apt);
      final idx = [
        '---ACTIVE---',
        '---CONFTEST---',
        '---POOLS---',
        '---PROCS---',
        '---ERRLOG---',
      ].map(c.indexOf).toList();
      expect(idx.every((i) => i >= 0), isTrue);
      expect(idx, [...idx]..sort());
    });

    test('R3: tools section prints the tail path the grant uses', () {
      final c = probe.command(_apt);
      final tools = c.indexOf('echo ---TOOLS---');
      expect(tools, greaterThan(0));
      expect(tools, lessThan(c.indexOf('---ACTIVE---')));
      expect(c, contains(r'''case "$T" in /*) printf '|tail %s\n' "$T" ;; esac'''));
    });

    test('config test: plain then sudo -n, exact argv', () {
      final c = probe.command(_apt);
      expect(c, contains(r'"$B" -t'));
      expect(c, contains(r'sudo -n "$B" -t'));
      expect(c, contains('@elevated=1'));
      expect(c, contains('@rc='));
    });

    test('allowSudo false (the Enable flow read): never runs sudo, a failed '
        'config test reads as no sudo, the log path is still printed', () {
      final plain = PhpFpmLensProbe(
        service: _svc('php8.3-fpm.service', _both),
        allowSudo: false,
      );
      expect(probe.allowSudo, isTrue);
      final c = plain.command(_apt);
      expect(RegExp(r'\bsudo\b').hasMatch(c), isFalse, reason: c);
      expect(c, contains(r'"$B" -t'));
      expect(c, isNot(contains('@elevated=1')));
      expect(c, contains('r=nosudo'));
      expect(c, contains(r'try "$T" -n 200 "$e"'));
      expect(c, contains(r'echo "@path=$e"'));
      expect(c, contains(r'''case "$T" in /*) printf '|tail %s\n' "$T" ;; esac'''));
    });

    test('log read: try tail -n 200, path whitelisted', () {
      final c = probe.command(_apt);
      expect(c, contains(r'try "$T" -n 200 "$e"'));
      expect(c, contains(r'echo "@path=$e"'));
      expect(c, contains('@stat='));
      // D3: a missing file (its directory searchable) is reported apart.
      expect(c, contains('@missing=1'));
      expect(
        c.indexOf('@missing=1'),
        lessThan(c.indexOf(r'try "$T" -n 200 "$e"')),
      );
    });

    test('ps columns (with the parent pid) and filter', () {
      final c = probe.command(_apt);
      expect(c, contains('ps -eo pid=,ppid=,etimes=,rss=,args= 2>/dev/null) && [ -n "\$p" ]'));
      expect(c, contains(r'''awk '$5 == "php-fpm:" && ($6 == "master" || $6 == "pool")' '''));
    });

    test('PROCS names the selected main config, constant and quoted', () {
      final c = probe.command(_apt);
      final procs = c.indexOf('echo ---PROCS---');
      final conf = c.indexOf("echo @conf='/etc/php/8.3/fpm/php-fpm.conf'");
      expect(conf, greaterThan(procs));
      expect(conf, lessThan(c.indexOf('---ERRLOG---')));
    });

    test('ps falls back to the BusyBox columns, header dropped', () {
      final c = probe.command(_apt);
      final full = c.indexOf('ps -eo pid=,ppid=,etimes=,rss=,args=');
      final bb = c.indexOf('elif p=\$(ps -e -o pid,ppid,rss,args 2>/dev/null) && [ -n "\$p" ]');
      expect(bb, greaterThan(full));
      expect(bb, lessThan(c.indexOf('---ERRLOG---')));
      expect(c, contains(r'''awk 'NR > 1 && $4 == "php-fpm:" && ($5 == "master" || $5 == "pool")' '''));
    });

    test('error_log: the last global one wins, read at END', () {
      final awk = phpFpmErrorLogAwk.join('\n');
      expect(awk, contains('END { if (seen) print last }'));
      expect(awk, isNot(contains('exit')));
    });

    test('only sudo -n appears', () {
      for (final f in [_apt, _dnf, _apk]) {
        final c = probe.command(f);
        final calls = _sudoCalls(c).toList();
        expect(calls, isNotEmpty);
        for (final s in calls) {
          expect(s, startsWith('sudo -n '), reason: s);
        }
        expect(c, isNot(contains('sudo -S')));
        expect(c, isNot(contains('sudo -u')));
      }
    });

    test('RHEL and Alpine rows', () {
      final rocky = PhpFpmLensProbe(
        service: _svc('php-fpm.service', {'php-fpm': '/usr/sbin/php-fpm'}),
      ).command(_dnf);
      expect(rocky, contains("'/etc/php-fpm.d/'*.conf"));
      expect(rocky, contains("'/var/log/php-fpm/error.log'"));
      final alpine = PhpFpmLensProbe(
        service: _svc('php-fpm83', {'php-fpm83': '/usr/sbin/php-fpm83'}),
      ).command(_apk);
      expect(alpine, contains("'/etc/php83/php-fpm.d/'*.conf"));
      expect(alpine, contains("rc-service 'php-fpm83' status"));
    });

    test('unsafe or missing binary: exit, nothing run', () {
      for (final bins in <Map<String, String>>[
        {'php-fpm8.3': r'/usr/sbin/php-fpm8.3;$(reboot)'},
        {'php-fpm8.3': 'usr/sbin/php-fpm8.3'},
        {'php-fpm8.3': '/usr/sbin/../sbin/php-fpm8.3'},
        {'php-fpm8.3': '/usr/sbin/other'},
        {},
      ]) {
        final p = PhpFpmLensProbe(service: _svc('php8.3-fpm.service', bins));
        final c = p.command(_apt);
        expect(c, contains('@refused=unsafe'), reason: '$bins');
        expect(c, contains('exit'));
        expect(c, isNot(contains('sudo')));
        expect(c, isNot(contains('reboot')));
        expect(c, isNot(contains('---CONFTEST---')));
        final l = p.parse('@refused=unsafe\n', '', 2);
        expect(l.sectionErrors.keys.toSet(), PhpFpmSection.values.toSet());
      }
    });

    test('unsafe unit: no state line, the rest still runs', () {
      final c = PhpFpmLensProbe(
        service: _svc(r'php8.3-fpm.service;id', _both),
      ).command(_apt);
      expect(c, isNot(contains('systemctl')));
      expect(c, isNot(contains(';id')));
    });

    test('container: no lens', () {
      final c = const PhpFpmLensProbe(
        service: DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.running,
          container: 'php',
          binaries: {'php-fpm': '/usr/local/sbin/php-fpm'},
        ),
      ).command(_apt);
      expect(c, contains('@refused=container'));
      expect(c, isNot(contains('docker')));
    });

    test('parse passes the other versions through', () {
      final l = probe.parse('', '', 0);
      expect(l.otherVersions, ['7.4']);
    });
  });

  // Runs the script for real with a fake php-fpm and sudo. Windows has no
  // POSIX sh on PATH in CI.
  group('in a shell', skip: Platform.isWindows, () {
    late Directory dir;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('kelola_php_lens');
      void exe(String name, String body) {
        final f = File('${dir.path}/$name')..writeAsStringSync(body);
        Process.runSync('chmod', ['755', f.path]);
      }

      exe('sudo', r'''#!/bin/sh
[ "$1" = -n ] || { echo "bare sudo" >&2; exit 1; }
echo "sudo: a password is required" >&2; exit 1
''');
      exe('php-fpm8.3', r'''#!/bin/sh
[ "$1" = -t ] || exit 9
echo "NOTICE: configuration file x test is successful" >&2
''');
      // The machine's own processes never reach the run: `ps` prints only
      // the rows a test puts in ps.out (none by default).
      exe('ps', '#!/bin/sh\n'
          '[ -f "${dir.path}/ps.out" ] && cat "${dir.path}/ps.out"\n'
          'exit 0\n');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('error_log: the last valid one in [global] is used', () async {
      final conf = File('${dir.path}/php-fpm.conf')..writeAsStringSync(
        '; error_log = /var/log/commented.log\n'
        'error_log = /var/log/first.log\n'
        '[global]\n'
        'pid = /run/php-fpm.pid\n'
        'error_log = "/var/log/second.log"\n'
        '[www]\n'
        'error_log = /var/log/pool.log\n'
        '[global]\n'
        "error_log = '/var/log/last.log'\r\n"
        '[other]\n'
        'error_log = /var/log/other.log\n',
      );
      final r = await Process.run('sh', [
        '-c',
        '${phpFpmErrorLogAwk.join('\n')}"\$1"',
        'sh',
        conf.path,
      ]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      expect(r.stdout, '/var/log/last.log\n');
      conf.writeAsStringSync('[www]\nerror_log = /var/log/pool.log\n');
      final none = await Process.run('sh', [
        '-c',
        '${phpFpmErrorLogAwk.join('\n')}"\$1"',
        'sh',
        conf.path,
      ]);
      expect(none.stdout, '');
    });

    // The pool globs point into the temp dir: the machine's own pool
    // files never reach the run.
    Future<PhpFpmLens> runLens() async {
      final p = PhpFpmLensProbe(
        service: _svc('php8.3-fpm.service', {
          'php-fpm8.3': '${dir.path}/php-fpm8.3',
        }),
      );
      final facts = _facts(PackageManager.apt, init: InitSystem.unknown);
      final script = poolGlobsUnder(
        p.command(facts),
        '${dir.path}/root',
        '8.3',
        facts,
      );
      final r = await Process.run('sh', [
        '-c',
        'PATH="${dir.path}:\$PATH"; export PATH\n$script',
      ]);
      expect(r.exitCode, 0, reason: '${r.stderr}');
      return p.parse(r.stdout as String, '', 0);
    }

    test('framing parses; missing pool files are a section error', () async {
      final l = await runLens();
      expect(l.configOk, isTrue);
      expect(l.sectionErrors.keys, contains(PhpFpmSection.pools));
      expect(l.pools, isEmpty);
      expect(l.toolPaths['tail'], startsWith('/'));
      expect(
        l.errorLogPath,
        '${dir.path}/root/var/log/php8.3-fpm.log',
      );
    });

    test('a pool file the fixture puts in place is the one read', () async {
      File('${dir.path}/root/etc/php/8.3/fpm/pool.d/www.conf')
        ..createSync(recursive: true)
        ..writeAsStringSync('[www]\nlisten = /run/php/x.sock\npm = static\n');
      final l = await runLens();
      expect(l.sectionErrors.keys, isNot(contains(PhpFpmSection.pools)));
      expect(l.pools.map((p) => p.name), ['www']);
    });

    test('workers come from the fixture ps rows only', () async {
      File('${dir.path}/ps.out').writeAsStringSync(
        '100 1 3600 20000 php-fpm: master process '
        '(${dir.path}/root/etc/php/8.3/fpm/php-fpm.conf)\n'
        '101 100 3600 15000 php-fpm: pool www\n'
        '102 100 3600 15000 php-fpm: pool www\n',
      );
      final l = await runLens();
      expect(l.masterPid, 100);
      expect(l.pools.map((p) => p.name), ['www']);
      expect(l.pools.single.workers, 2);
    });
  });
}
