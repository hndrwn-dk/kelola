import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/php_fpm_lens_parser.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/web_lens.dart' show HealthStatus;

final _now = DateTime.utc(2026, 12, 2, 10);

String _fixture(String name) =>
    File('test/fixtures/services/$name').readAsStringSync();

PhpFpmLens _parse(String s, {List<String> otherVersions = const []}) =>
    parsePhpFpmLens(s, now: _now, otherVersions: otherVersions);

const _facts = HostFacts(
  osId: 'ubuntu',
  osVersionId: '24.04',
  init: InitSystem.systemd,
  systemdVersion: 255,
  pkg: PackageManager.apt,
  fw: FirewallBackend.none,
  hasJournald: true,
  journalReadable: true,
  arch: 'x86_64',
);

/// A clean read: active, config ok, one pool, workers, a quiet log.
String _clean({
  String active = 'active',
  String conftest = '@rc=0',
  String pools = '@file=/etc/php/8.3/fpm/pool.d/www.conf\n|[www]\n'
      '|pm = dynamic\n|pm.max_children = 5',
  String procs = '@read=ok\n|  10  1  100  2000 php-fpm: master process (x)\n'
      '|  11  10  100  1000 php-fpm: pool www',
  String log = '@path=/var/log/php8.3-fpm.log\n@read=ok\n'
      '|[02-Dec-2026 08:00:00] NOTICE: ready to handle connections',
}) =>
    [
      '---ACTIVE---',
      '|$active',
      '---CONFTEST---',
      conftest,
      '---POOLS---',
      pools,
      '---PROCS---',
      procs,
      '---ERRLOG---',
      log,
    ].join('\n');

void main() {
  group('Ubuntu fixture', () {
    final l = _parse(_fixture('php_fpm_ubuntu.txt'));

    test('state, config test, master', () {
      expect(l.activeState, 'active');
      expect(l.configOk, isTrue);
      expect(l.configErrors, isEmpty);
      expect(l.masterPid, 812);
      expect(l.sectionErrors, isEmpty);
      expect(l.readAt, _now);
    });

    test('pool www', () {
      expect(l.pools, hasLength(1));
      final p = l.pools.single;
      expect(p.name, 'www');
      expect(p.listen, '/run/php/php8.3-fpm.sock');
      expect(p.user, 'www-data');
      expect(p.pm, 'dynamic');
      expect(p.maxChildren, 5);
      expect(p.workers, 3);
      expect(p.rssKb, 14120 + 13980 + 12800);
      expect(p.sourceFile, '/etc/php/8.3/fpm/pool.d/www.conf');
      expect(p.maxChildrenHits, 1);
      expect(p.busyHits, 0);
    });

    test('log tail and path', () {
      expect(l.errorLogPath, '/var/log/php8.3-fpm.log');
      expect(l.errorLogTail, hasLength(4));
      expect(l.errorLogTail.last, contains('reached pm.max_children'));
    });

    test('one max_children warning, overall warning', () {
      final w = l.findings
          .where((f) => f.level == PhpFpmFindingLevel.warning)
          .toList();
      expect(w, hasLength(1));
      expect(w.single.kind, PhpFpmFindingKind.maxChildrenReached);
      expect(w.single.subject, 'www');
      expect(l.overall, HealthStatus.warning);
    });
  });

  group('Rocky fixture', () {
    final l = _parse(
      _fixture('php_fpm_rocky.txt'),
      otherVersions: const ['7.4'],
    );

    test('two pools from two files', () {
      expect(l.pools.map((p) => p.name), ['api', 'www']);
      final api = l.pools.first;
      expect(api.listen, '127.0.0.1:9001');
      expect(api.user, 'nginx');
      expect(api.pm, 'ondemand');
      expect(api.maxChildren, 10);
      expect(api.workers, 0);
      expect(api.sourceFile, '/etc/php-fpm.d/api.conf');
      final www = l.pools.last;
      expect(www.user, 'apache');
      expect(www.listen, '/run/php-fpm/www.sock');
      expect(www.maxChildren, 50);
      expect(www.workers, 5);
      expect(www.busyHits, 2);
      expect(www.maxChildrenHits, 0);
    });

    test('config ok without sudo; master pid', () {
      expect(l.configOk, isTrue);
      expect(l.masterPid, 700);
      expect(l.errorLogPath, '/var/log/php-fpm/error.log');
    });

    test('busy and SIGSEGV warnings; facts', () {
      final kinds = l.findings.map((f) => f.kind).toList();
      expect(kinds, contains(PhpFpmFindingKind.seemsBusy));
      expect(kinds, contains(PhpFpmFindingKind.workerSegfault));
      expect(
        l.findings.firstWhere((f) => f.kind == PhpFpmFindingKind.seemsBusy).subject,
        'www',
      );
      final also = l.findings.firstWhere(
        (f) => f.kind == PhpFpmFindingKind.alsoInstalled,
      );
      expect(also.level, PhpFpmFindingLevel.fact);
      expect(also.subject, '7.4');
      expect(l.otherVersions, ['7.4']);
      expect(l.overall, HealthStatus.warning);
    });
  });

  test('unreadable log is a section error, not an empty list', () {
    final l = _parse(
      _clean(log: '@path=/var/log/php8.3-fpm.log\n@read=fail'),
    );
    expect(l.sectionErrors.keys, contains(PhpFpmSection.errorLog));
    expect(l.errorLogTail, isEmpty);
    expect(l.errorLogPath, '/var/log/php8.3-fpm.log');
  });

  test('D3: a missing log file is told apart from no access', () {
    final missing = _parse(
      _clean(log: '@path=/var/log/php8.3-fpm.log\n@missing=1\n@read=fail'),
    );
    expect(missing.sectionErrors[PhpFpmSection.errorLog], phpFpmLogNotFound);
    expect(missing.errorLogPath, '/var/log/php8.3-fpm.log');
    final denied = _parse(
      _clean(log: '@path=/var/log/php8.3-fpm.log\n@read=fail'),
    );
    expect(denied.sectionErrors[PhpFpmSection.errorLog], phpFpmLogNoAccess);
    // A stat line means the file is there: never "not found".
    final stat = _parse(
      _clean(
        log: '@path=/var/log/php8.3-fpm.log\n@stat=root adm 640\n'
            '@missing=1\n@read=fail',
      ),
    );
    expect(stat.sectionErrors[PhpFpmSection.errorLog], phpFpmLogNoAccess);
    // Host text cannot forge the marker.
    final forged = _parse(
      _clean(log: '@path=/var/log/php8.3-fpm.log\n|@missing=1\n@read=fail'),
    );
    expect(forged.sectionErrors[PhpFpmSection.errorLog], phpFpmLogNoAccess);
  });

  test('no pool file read is a section error', () {
    final l = _parse(_clean(pools: ''));
    expect(l.sectionErrors[PhpFpmSection.pools], 'Could not read the pool config');
    // Seen running in ps only: listed, with no config values.
    expect(l.pools.single.name, 'www');
    expect(l.pools.single.sourceFile, isNull);
    expect(l.pools.single.maxChildren, isNull);
    expect(l.pools.single.workers, 1);
    final none = _parse(_clean(pools: '', procs: '@read=ok'));
    expect(none.pools, isEmpty);
  });

  test('pool data under a refused file path is dropped', () {
    final l = _parse(
      _clean(pools: '@file=relative/www.conf\n|[www]\n|pm = static'),
    );
    expect(l.sectionErrors[PhpFpmSection.pools], 'Could not read the pool config');
  });

  test('procs: procps and BusyBox shapes read the same workers', () {
    final procps = _parse(_clean(
      procs: '@read=ok\n|  10  1  100  2000 php-fpm: master process (x)\n'
          '|  11  10  100  1000 php-fpm: pool www\n'
          '|  12  10  90  1500 php-fpm: pool www',
    ));
    // BusyBox: no uptime column; rss past 9999 kB is scaled (`32m`).
    final busybox = _parse(_clean(
      procs: '@read=ok\n|   10  1  2000 php-fpm: master process (x)\n'
          '|   11  10  1000 php-fpm: pool www\n'
          '|   12  10  1500 php-fpm: pool www',
    ));
    for (final l in [procps, busybox]) {
      expect(l.sectionErrors.keys, isNot(contains(PhpFpmSection.procs)));
      expect(l.masterPid, 10);
      expect(l.pools.single.workers, 2);
      expect(l.pools.single.rssKb, 2500);
    }
    final scaled = _parse(_clean(
      procs: '@read=ok\n|   10  1  32m php-fpm: master process (x)\n'
          '|   11  10  32m php-fpm: pool www\n'
          '|   12  10  1.5g php-fpm: pool www\n'
          '|   13  10 9999 php-fpm: pool www',
    ));
    expect(scaled.masterPid, 10);
    expect(scaled.pools.single.workers, 3);
    expect(scaled.pools.single.rssKb, 32 * 1024 + 1572864 + 9999);
  });

  test('procs: two PHP-FPM versions with the same pool name: only the '
      "selected version's master and its own workers", () {
    const conf = '/etc/php/8.3/fpm/php-fpm.conf';
    const other = '/etc/php/7.4/fpm/php-fpm.conf';
    for (final (masters, workers) in [
      // procps: pid ppid etimes rss args.
      (
        '|  20  1  100  2000 php-fpm: master process ($other)\n'
            '|  10  1  100  2000 php-fpm: master process ($conf)\n',
        '|  21  20  100  7000 php-fpm: pool www\n'
            '|  22  20  100  7000 php-fpm: pool www\n'
            '|  23  20  100  7000 php-fpm: pool www\n'
            '|  11  10  100  1000 php-fpm: pool www\n'
            '|  12  10  90  1500 php-fpm: pool www',
      ),
      // BusyBox: pid ppid rss args.
      (
        '|  20  1  2000 php-fpm: master process ($other)\n'
            '|  10  1  2000 php-fpm: master process ($conf)\n',
        '|  21  20  7000 php-fpm: pool www\n'
            '|  22  20  7000 php-fpm: pool www\n'
            '|  23  20  7000 php-fpm: pool www\n'
            '|  11  10  1000 php-fpm: pool www\n'
            '|  12  10  1500 php-fpm: pool www',
      ),
    ]) {
      final l = _parse(_clean(procs: '@read=ok\n@conf=$conf\n$masters$workers'));
      expect(l.sectionErrors.keys, isNot(contains(PhpFpmSection.procs)));
      expect(l.masterPid, 10);
      expect(l.pools.single.workers, 2);
      expect(l.pools.single.rssKb, 2500);
    }
  });

  test('procs: two masters, neither the selected config: workers unknown, '
      'never summed', () {
    final l = _parse(_clean(
      procs: '@read=ok\n@conf=/etc/php/8.3/fpm/php-fpm.conf\n'
          '|  20  1  100  2000 php-fpm: master process (/a.conf)\n'
          '|  30  1  100  2000 php-fpm: master process (/b.conf)\n'
          '|  21  20  100  7000 php-fpm: pool www\n'
          '|  31  30  100  7000 php-fpm: pool www',
    ));
    expect(l.masterPid, isNull);
    expect(l.pools.single.workers, isNull);
    expect(l.sectionErrors.keys, contains(PhpFpmSection.procs));
  });

  test('procs: junk rows in either shape are skipped', () {
    final l = _parse(_clean(
      procs: '@read=ok\n|PID  PPID  RSS  COMMAND\n|  11  1  12x php-fpm: pool www\n'
          '|  11  1  100 99 99 php-fpm: pool www\n|1234567890 1 1 php-fpm: pool www\n'
          '|   12  1  100 php-fpm: pool www',
    ));
    expect(l.pools.single.workers, 1);
    expect(l.pools.single.rssKb, 100);
  });

  test('procs not read: section error, workers unknown', () {
    final l = _parse(_clean(procs: '@read=fail'));
    expect(l.sectionErrors.keys, contains(PhpFpmSection.procs));
    expect(l.pools.single.workers, isNull);
  });

  test('config test via sudo refused: section error, no finding', () {
    final l = _parse(_clean(conftest: '@rc=nosudo'));
    expect(l.configOk, isNull);
    expect(l.sectionErrors.keys, contains(PhpFpmSection.configTest));
  });

  test('refused (unsafe binary): every section is an error', () {
    final l = _parse('@refused=unsafe\n');
    expect(l.sectionErrors.keys.toSet(), PhpFpmSection.values.toSet());
    expect(l.overall, HealthStatus.unknown);
    expect(l.findings.where((f) => f.level != PhpFpmFindingLevel.fact), isEmpty);
  });

  test('junk or cut input never throws', () {
    final fixtures = [
      _fixture('php_fpm_ubuntu.txt'),
      _fixture('php_fpm_rocky.txt'),
    ];
    for (final f in fixtures) {
      for (var i = 0; i <= f.length; i += 7) {
        final l = _parse(f.substring(0, i));
        l.findings;
        l.overall;
      }
    }
    for (final junk in [
      '',
      '\n\n\n',
      '---POOLS---\n|[\n|]\n|= =\n|[]\n',
      '---PROCS---\n@read=ok\n|x y z php-fpm: pool\n|99999999999999999999 1 1 php-fpm: master\n',
      '---ERRLOG---\n@read=ok\n|[pool ] seems busy\n|[pool',
      '---CONFTEST---\n@rc=99999\n@rc=\n',
      '@=\n@\n|\n---ACTIVE---\r\n|active\r\n',
      String.fromCharCodes(List.generate(500, (i) => i % 256)),
    ]) {
      expect(() => _parse(junk).findings, returnsNormally, reason: junk);
    }
  });

  test('a pool name with odd characters is kept as text, never run', () {
    const odd = r"a$(rm -rf /);'b`";
    final l = _parse(
      _clean(
        pools: '@file=/etc/php/8.3/fpm/pool.d/www.conf\n|[$odd]\n'
            '|pm = static',
        procs: '@read=ok\n|  11  100  1000 php-fpm: pool $odd',
        log: '@path=/var/log/php8.3-fpm.log\n@read=ok\n'
            '|[02-Dec-2026] WARNING: [pool $odd] server reached pm.max_children setting (5)',
      ),
    );
    expect(l.pools.single.name, odd);
    expect(l.pools.single.workers, 1);
    expect(l.pools.single.maxChildrenHits, 1);
    // The probe takes only the detected service: no pool name can reach
    // the command.
    final cmd = PhpFpmLensProbe(
      service: const DetectedService(
        id: ServiceId.phpFpm,
        state: ServiceState.running,
        unit: 'php8.3-fpm.service',
        binaries: {'php-fpm8.3': '/usr/sbin/php-fpm8.3'},
      ),
    ).command(_facts);
    expect(cmd, isNot(contains('rm -rf')));
    expect(cmd, isNot(contains(odd)));
  });

  group('severity (Decision 4)', () {
    test('clean read: healthy, only neutral facts', () {
      final l = _parse(_clean());
      expect(l.overall, HealthStatus.healthy);
      expect(
        l.findings.every((f) => f.level == PhpFpmFindingLevel.fact),
        isTrue,
      );
      final kinds = l.findings.map((f) => f.kind).toSet();
      expect(kinds, contains(PhpFpmFindingKind.poolCount));
      expect(kinds, contains(PhpFpmFindingKind.workerCount));
    });

    test('unit not active: failed', () {
      for (final s in ['inactive', 'failed', 'stopped', 'crashed']) {
        final l = _parse(_clean(active: s));
        final f = l.findings.first;
        expect(f.kind, PhpFpmFindingKind.serviceNotActive, reason: s);
        expect(f.level, PhpFpmFindingLevel.failed);
        expect(f.subject, s);
        expect(l.overall, HealthStatus.failed);
      }
    });

    test('activating / reloading: no finding, unknown', () {
      for (final s in ['activating', 'reloading']) {
        final l = _parse(_clean(active: s));
        expect(
          l.findings.where((f) => f.level != PhpFpmFindingLevel.fact),
          isEmpty,
        );
        expect(l.overall, HealthStatus.unknown);
      }
    });

    test('config test failed: failed, with the first error', () {
      final l = _parse(
        _clean(
          conftest: '|[02-Dec-2026] ERROR: [/etc/php/8.3/fpm/pool.d/www.conf:30] '
              'unknown entry\n|ERROR: FPM initialization failed\n@rc=78',
        ),
      );
      expect(l.configOk, isFalse);
      expect(l.configErrors, hasLength(2));
      final f = l.findings.first;
      expect(f.kind, PhpFpmFindingKind.configTestFailed);
      expect(f.level, PhpFpmFindingLevel.failed);
      expect(f.subject, contains('unknown entry'));
      expect(l.overall, HealthStatus.failed);
    });

    test('max_children: a warning per pool', () {
      final l = _parse(
        _clean(
          log: '@path=/var/log/x.log\n@read=ok\n'
              '|W: [pool www] server reached pm.max_children setting (5), consider raising it\n'
              '|W: [pool www] server reached pm.max_children setting (5), consider raising it\n'
              '|W: [pool api] server reached max_children setting (5), consider raising it',
        ),
      );
      final w = l.findings
          .where((f) => f.kind == PhpFpmFindingKind.maxChildrenReached)
          .toList();
      expect(w.map((f) => f.subject), ['www', 'api']);
      expect(w.every((f) => f.level == PhpFpmFindingLevel.warning), isTrue);
      expect(l.pools.single.maxChildrenHits, 2);
      expect(l.overall, HealthStatus.warning);
    });

    test('seems busy: warning', () {
      final l = _parse(
        _clean(
          log: '@path=/var/log/x.log\n@read=ok\n'
              '|W: [pool www] seems busy (you may need to increase pm.start_servers)',
        ),
      );
      final f = l.findings.singleWhere(
        (f) => f.kind == PhpFpmFindingKind.seemsBusy,
      );
      expect(f.level, PhpFpmFindingLevel.warning);
      expect(l.pools.single.busyHits, 1);
    });

    test('worker exited on SIGSEGV: warning', () {
      final l = _parse(
        _clean(
          log: '@path=/var/log/x.log\n@read=ok\n'
              '|W: [pool www] child 81 exited on signal 11 (SIGSEGV) after 2.1 seconds from start\n'
              '|W: [pool www] child 82 exited on signal 11 (SIGSEGV - core dumped) after 9 seconds from start',
        ),
      );
      final f = l.findings.singleWhere(
        (f) => f.kind == PhpFpmFindingKind.workerSegfault,
      );
      expect(f.level, PhpFpmFindingLevel.warning);
      expect(f.message, contains('2'));
      expect(l.overall, HealthStatus.warning);
    });

    test('pool count and worker count are facts, never warnings', () {
      final l = _parse(_fixture('php_fpm_rocky.txt'));
      final pc = l.findings.singleWhere(
        (f) => f.kind == PhpFpmFindingKind.poolCount,
      );
      final wc = l.findings.singleWhere(
        (f) => f.kind == PhpFpmFindingKind.workerCount,
      );
      expect(pc.level, PhpFpmFindingLevel.fact);
      expect(wc.level, PhpFpmFindingLevel.fact);
      expect(pc.message, '2 pools');
      expect(wc.message, '5 workers');
    });

    test('findings ordered failed, warning, fact', () {
      final l = _parse(
        _clean(
          active: 'failed',
          log: '@path=/var/log/x.log\n@read=ok\n|[pool www] seems busy',
        ),
      );
      final levels = l.findings.map((f) => f.level.index).toList();
      final sorted = [...levels]..sort();
      expect(levels, sorted);
    });
  });

  group('R3: tools', () {
    test('a safe tail path is kept; anything else is dropped', () {
      expect(
        _parse('---TOOLS---\n|tail /usr/bin/tail\n${_clean()}').toolPaths,
        {'tail': '/usr/bin/tail'},
      );
      for (final bad in [
        '|tail tail',
        '|tail /usr/bin/../tmp/tail',
        '|tail /usr/bin/ta il',
        '|openssl /usr/bin/openssl',
        '|tail /usr/bin/tail extra',
        '@tail=/usr/bin/tail',
      ]) {
        expect(
          _parse('---TOOLS---\n$bad\n${_clean()}').toolPaths,
          isEmpty,
          reason: bad,
        );
      }
      // An old read without the section.
      expect(_parse(_clean()).toolPaths, isEmpty);
    });
  });
}
