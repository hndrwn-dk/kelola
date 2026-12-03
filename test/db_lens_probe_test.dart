import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_sql.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/units/shell_quote.dart';

const facts = HostFacts.undiscovered;

const _mariadbBins = {
  'mariadbd': '/usr/sbin/mariadbd',
  'mariadb': '/usr/bin/mariadb',
};

String cmd(
  ServiceId id, {
  Map<String, String> binaries = const {},
  bool allowSudo = true,
}) => DbLensProbe(id: id, binaries: binaries, allowSudo: allowSudo)
    .command(facts);

/// Every `sudo` invocation outside the refusal check (which names sudo in
/// `command -v sudo` and its grep pattern).
Iterable<String> sudoCalls(String c) => RegExp(r'(?<![\w@=-])sudo\b[^\n]*')
    .allMatches(
      c
          .replaceAll(webSudoRefusedCondition('r', 'e'), '')
          .replaceAll(dbSudoMissingCondition, ''),
    )
    .map((m) => m.group(0)!);

void main() {
  group('SQL constants', () {
    final all = [
      ...mysqlLensStatements,
      ...postgresLensStatements,
    ];

    test('sections', () {
      expect(mysqlLensStatements.map((s) => s.section), [
        'version',
        'status',
        'vars',
        'processlist',
        'processlist',
        'replica',
        'replica',
        'slave',
        'slave',
        'sizes',
        'sizes',
      ]);
      // Where empty is an answer, SHOW ERRORS follows in the same section.
      for (final s in ['processlist', 'replica', 'slave', 'sizes']) {
        final run = mysqlLensStatements.where((e) => e.section == s).toList();
        expect(run.last.sql, mysqlShowErrors, reason: s);
      }
      expect(mysqlShowErrors, 'SHOW ERRORS');
      expect(postgresLensStatements.map((s) => s.section), [
        'version',
        'start',
        'conns',
        'activity',
        'replication',
        'recovery',
        'sizes',
        'dbstat',
      ]);
    });

    test('no shell, glob or sudoers wildcard characters, one statement each', () {
      for (final s in all) {
        for (final ch in ['*', '?', '[', ']', r'\', '!', '#', '"', ';']) {
          expect(s.sql.contains(ch), isFalse, reason: '${s.section}: $ch');
        }
        expect(s.sql.contains('--'), isFalse, reason: s.section);
        for (final tok in s.sql.split(RegExp(r'\s+'))) {
          expect(tok.startsWith('-'), isFalse, reason: '${s.section}: $tok');
        }
      }
    });

    test('no whitespace runs, tabs or line breaks (sudoers collapses them)',
        () {
      final bad = RegExp(r'  |[\t\n\r]');
      for (final s in all) {
        expect(bad.hasMatch(s.sql), isFalse, reason: s.section);
      }
      for (final e in DbEngine.values) {
        for (final client in ['mysql', '/usr/bin/psql']) {
          for (final sudo in [false, true]) {
            for (final a in dbClientArgv(e, client, sudo: sudo)) {
              expect(bad.hasMatch(a), isFalse, reason: '$e: $a');
            }
          }
        }
      }
      final act = postgresLensStatements.firstWhere((s) => s.section == 'activity');
      expect(act.sql, contains("repeat(' ',3)"));
      expect(act.sql, contains("repeat(' ',4)"));
    });

    test('metadata only: every FROM is a catalog or stats view', () {
      final from = RegExp(r'\bFROM\s+([A-Za-z_.]+)', caseSensitive: false);
      for (final s in all) {
        for (final m in from.allMatches(s.sql)) {
          final t = m.group(1)!.toLowerCase();
          expect(
            t.startsWith('information_schema.') ||
                t.startsWith('performance_schema.') ||
                t.startsWith('pg_catalog.') ||
                t.startsWith('pg_stat_'),
            isTrue,
            reason: '${s.section}: $t',
          );
        }
      }
    });

    test('query text cut to 120 inside the SQL', () {
      final pl = mysqlLensStatements.firstWhere((s) => s.section == 'processlist');
      expect(pl.sql, contains('LEFT(INFO,120)'));
      expect(pl.sql, contains('ID<>CONNECTION_ID()'));
      final act = postgresLensStatements.firstWhere((s) => s.section == 'activity');
      expect(act.sql, contains('translate(left(query,120),'));
      expect(act.sql, contains('pid<>pg_backend_pid()'));
      final sizes = postgresLensStatements.firstWhere((s) => s.section == 'sizes');
      expect(sizes.sql, contains('pg_database_size(datname) FROM pg_stat_database'));
      final dbstat = postgresLensStatements.firstWhere((s) => s.section == 'dbstat');
      expect(dbstat.sql, contains('sum(blks_hit),sum(blks_read),sum(deadlocks)'));
    });
  });

  group('dbClientArgv', () {
    test('MySQL: one -e, a marker row per section, joined by "; "', () {
      final argv = dbClientArgv(
        DbEngine.mysqlFamily,
        '/usr/bin/mariadb',
        sudo: false,
      );
      expect(argv.take(8), [
        '/usr/bin/mariadb',
        '--force',
        '-B',
        '--skip-raw',
        '--column-names',
        '--skip-vertical',
        '--connect-timeout=5',
        '-e',
      ]);
      expect(argv, hasLength(9));
      String sql(String section) => mysqlLensStatements
          .firstWhere((s) => s.section == section)
          .sql;
      expect(
        argv.last,
        [
          mysqlMarkerSql('version'),
          sql('version'),
          mysqlMarkerSql('status'),
          sql('status'),
          mysqlMarkerSql('vars'),
          sql('vars'),
          mysqlMarkerSql('processlist'),
          sql('processlist'),
          'SHOW ERRORS',
          mysqlMarkerSql('replica'),
          'SHOW REPLICA STATUS',
          'SHOW ERRORS',
          mysqlMarkerSql('slave'),
          'SHOW SLAVE STATUS',
          'SHOW ERRORS',
          mysqlMarkerSql('sizes'),
          sql('sizes'),
          'SHOW ERRORS',
        ].join('; '),
      );
      for (final s in {for (final e in mysqlLensStatements) e.section}) {
        expect("SELECT 'kelola:$s'".allMatches(argv.last), hasLength(1));
      }
    });

    test('MySQL sudo leg: --no-defaults first, so root reads no option '
        'files; the plain leg keeps the login config', () {
      for (final client in ['/usr/bin/mariadb', '/usr/bin/mysql', 'mysql']) {
        final plain =
            dbClientArgv(DbEngine.mysqlFamily, client, sudo: false);
        final root = dbClientArgv(DbEngine.mysqlFamily, client, sudo: true);
        expect(root.take(2), [client, '--no-defaults'], reason: client);
        expect(root.where((a) => a == '--no-defaults'), hasLength(1));
        expect(plain, isNot(contains('--no-defaults')), reason: client);
        expect(root, [plain.first, '--no-defaults', ...plain.skip(1)]);
      }
    });

    test('PostgreSQL: the same argv on both legs', () {
      expect(
        dbClientArgv(DbEngine.postgres, 'psql', sudo: true),
        dbClientArgv(DbEngine.postgres, 'psql', sudo: false),
      );
      expect(
        dbClientArgv(DbEngine.postgres, 'psql', sudo: true),
        isNot(contains('--no-defaults')),
      );
    });

    test('MySQL markers read a table, so they clear stale diagnostics', () {
      expect(
        mysqlMarkerSql('slave'),
        "SELECT 'kelola:slave' FROM information_schema.ENGINES LIMIT 1",
      );
      final from = RegExp(r'\bFROM\s+([A-Za-z_.]+)', caseSensitive: false);
      for (final e in mysqlLensStatements) {
        final m = mysqlMarkerSql(e.section);
        for (final ch in ['*', '?', '[', ']', r'\', '!', '#', '"', ';']) {
          expect(m.contains(ch), isFalse, reason: '$m: $ch');
        }
        expect(m.contains('--'), isFalse);
        expect(m.contains('  '), isFalse);
        expect(
          m.split(' ').any((t) => t.startsWith('-')),
          isFalse,
        );
        expect(
          from.firstMatch(m)!.group(1)!.toLowerCase(),
          startsWith('information_schema.'),
        );
      }
    });

    test('PostgreSQL: a marker -c before every statement', () {
      final argv = dbClientArgv(DbEngine.postgres, 'psql', sudo: false);
      expect(argv.take(7), [
        'psql',
        '-X',
        '-A',
        '-t',
        '-q',
        '-d',
        'dbname=postgres connect_timeout=5',
      ]);
      expect(argv.skip(7).toList(), [
        for (final s in postgresLensStatements) ...[
          '-c',
          "SELECT 'kelola:${s.section}'",
          '-c',
          s.sql,
        ],
      ]);
      expect(argv.contains('ON_ERROR_STOP=1'), isFalse);
    });
  });

  group('DbLensProbe', () {
    test('read, no sudo flag, 20 s, audit titles', () {
      const p = DbLensProbe(id: ServiceId.mariadb, binaries: {}, allowSudo: true);
      expect(p.risk, RiskLevel.read);
      expect(p.needsSudo, isFalse);
      expect(p.timeout, const Duration(seconds: 20));
      expect(p.auditTitle, 'Read MariaDB');
      expect(
        const DbLensProbe(id: ServiceId.mysql, binaries: {}, allowSudo: false)
            .auditTitle,
        'Read MySQL',
      );
      expect(
        const DbLensProbe(id: ServiceId.postgres, binaries: {}, allowSudo: false)
            .auditTitle,
        'Read PostgreSQL',
      );
    });

    test('RF2: allowSudo false has no sudo anywhere', () {
      for (final id in [ServiceId.mariadb, ServiceId.mysql, ServiceId.postgres]) {
        final c = cmd(id, binaries: _mariadbBins, allowSudo: false);
        expect(c.contains('sudo'), isFalse, reason: '$id');
        expect(c, contains('@leg=plain'));
        expect(c, contains('@leg=denied'));
        expect(c.contains('@leg=sudo'), isFalse);
      }
    });

    test('allowSudo true: every sudo call is exactly sudo -n', () {
      final c = cmd(ServiceId.mariadb, binaries: _mariadbBins);
      final calls = sudoCalls(c).toList();
      expect(calls, isNotEmpty);
      for (final s in calls) {
        expect(s, startsWith('sudo -n "\$C" '), reason: s);
      }
      expect(c, contains('@leg=sudo'));
      expect(c, contains('@leg=nosudo'));
      expect(c, contains(webSudoRefusedCondition('r', 'e')));
      // E4: a host without sudo is told apart, before the refusal check.
      expect(c, contains('if $dbSudoMissingCondition; then echo @leg=nosudobin'));
      expect(
        c.indexOf('@leg=nosudobin'),
        lessThan(c.indexOf(webSudoRefusedCondition('r', 'e'))),
      );
    });

    test('Postgres sudo runs as postgres', () {
      final c = cmd(ServiceId.postgres, binaries: const {'psql': '/usr/bin/psql'});
      final calls = sudoCalls(c).toList();
      expect(calls, isNotEmpty);
      for (final s in calls) {
        expect(s, startsWith('sudo -n -u postgres "\$C" '), reason: s);
      }
      expect(c, contains("C='/usr/bin/psql'"));
    });

    test('the exact argv, single-quoted, on both legs', () {
      final c = cmd(ServiceId.mariadb, binaries: _mariadbBins);
      String args({required bool sudo}) =>
          dbClientArgv(DbEngine.mysqlFamily, '/usr/bin/mariadb', sudo: sudo)
              .skip(1)
              .map(shellSingleQuote)
              .join(' ');
      expect(c, contains('o=\$("\$C" ${args(sudo: false)} 2>'));
      expect(c, contains('sudo -n "\$C" ${args(sudo: true)}'));
      expect(args(sudo: true), startsWith("'--no-defaults' "));
      expect(c, isNot(contains('sudo -n "\$C" ${args(sudo: false)}')));
      expect(c, contains("C='/usr/bin/mariadb'"));
    });

    test('host output gets the | prefix', () {
      final c = cmd(ServiceId.mysql);
      expect(c, contains(webOutShellFn));
      expect(c, contains(r'out "$o"'));
    });

    test('an unsafe detected client falls back to the bare name', () {
      for (final bad in [
        '/usr/bin/mysql; reboot',
        'mysql',
        '/tmp/../usr/bin/mysql',
        '/usr/bin/mysqldump',
        "/usr/bin/my'sql",
      ]) {
        final c = cmd(ServiceId.mysql, binaries: {'mysql': bad});
        expect(c, contains("C='mysql'"), reason: bad);
        expect(c.contains(bad) && bad != 'mysql', isFalse, reason: bad);
      }
      expect(
        cmd(ServiceId.postgres, binaries: const {'psql': '/x/../psql'}),
        contains("C='psql'"),
      );
      expect(cmd(ServiceId.mariadb), contains("C='mariadb'"));
    });

    test('RF1: mysql only on a MariaDB host is the client', () {
      final c = cmd(
        ServiceId.mariadb,
        binaries: const {
          'mariadbd': '/usr/sbin/mariadbd',
          'mysql': '/usr/bin/mysql',
        },
      );
      expect(c, contains("C='/usr/bin/mysql'"));
      expect(
        dbLensClient(ServiceId.mariadb, const {'mysql': '/usr/bin/mysql'}),
        '/usr/bin/mysql',
      );
      expect(dbLensClient(ServiceId.mariadb, _mariadbBins), '/usr/bin/mariadb');
    });

    // Runs the legs for real with a fake client and a fake sudo. Windows has
    // no POSIX sh on PATH in CI.
    group('legs in a shell', skip: Platform.isWindows, () {
      late Directory dir;
      setUp(() {
        dir = Directory.systemTemp.createTempSync('kelola_db_lens');
        void exe(String name, String body) {
          final f = File('${dir.path}/$name')..writeAsStringSync(body);
          Process.runSync('chmod', ['755', f.path]);
        }

        exe('sudo', r'''#!/bin/sh
[ "$1" = -n ] || { echo "bare sudo" >&2; exit 1; }
shift
[ "$SUDO_MODE" = refuse ] && { echo "sudo: a password is required" >&2; exit 1; }
[ "$1" = -u ] && shift 2
FAKE_ROOT=1 exec "$@"
''');
        // Each fake prints its client's real framing: mysql -B repeats the
        // marker (header and row) and heads the version with `VERSION()`;
        // psql -A -t prints bare rows.
        for (final (client, rows) in [
          ('mysql', r'kelola:version\nkelola:version\nVERSION()\n10.11.6-MariaDB\n'),
          ('psql', r'kelola:version\n16.4\n'),
        ]) {
          exe(client, '''#!/bin/sh
printf '%s\\n' "\$@" > "\$D/argv\${FAKE_ROOT:+.root}"
if [ "\$CLIENT_MODE" = ok ] || { [ "\$CLIENT_MODE" = rootonly ] && [ -n "\$FAKE_ROOT" ]; }; then
  printf '$rows'; exit 0
fi
echo "ERROR 1045 (28000): Access denied" >&2; exit 1
''');
        }
      });
      tearDown(() => dir.deleteSync(recursive: true));

      Future<DbLens> run(
        ServiceId id, {
        required String client,
        String sudo = 'run',
        bool allowSudo = true,
        String? path,
      }) async {
        final script = DbLensProbe(
          id: id,
          binaries: const {},
          allowSudo: allowSudo,
          unitState: 'active',
        ).command(facts);
        final r = await Process.run(
          'sh',
          ['-c', 'PATH="${path ?? '${dir.path}:\$PATH'}"; export PATH\n$script'],
          environment: {
            'D': dir.path,
            'CLIENT_MODE': client,
            'SUDO_MODE': sudo,
          },
        );
        expect(r.exitCode, 0, reason: '${r.stderr}');
        return DbLensProbe(
          id: id,
          binaries: const {},
          allowSudo: allowSudo,
          unitState: 'active',
        ).parse(r.stdout as String, '', 0);
      }

      test('plain works: plain, with the exact argv', () async {
        final l = await run(ServiceId.mysql, client: 'ok');
        expect(l.leg, DbAccess.plain);
        expect(l.version, '10.11.6-MariaDB');
        expect(
          File('${dir.path}/argv').readAsLinesSync(),
          dbClientArgv(DbEngine.mysqlFamily, 'mysql', sudo: false)
              .skip(1)
              .toList(),
        );
      });

      test('root only: sudo, --no-defaults on the sudo leg only', () async {
        final l = await run(ServiceId.mysql, client: 'rootonly');
        expect(l.leg, DbAccess.sudo);
        expect(l.version, '10.11.6-MariaDB');
        final plain = File('${dir.path}/argv').readAsLinesSync();
        final root = File('${dir.path}/argv.root').readAsLinesSync();
        expect(
          plain,
          dbClientArgv(DbEngine.mysqlFamily, 'mysql', sudo: false)
              .skip(1)
              .toList(),
        );
        expect(plain, isNot(contains('--no-defaults')));
        expect(
          root,
          dbClientArgv(DbEngine.mysqlFamily, 'mysql', sudo: true)
              .skip(1)
              .toList(),
        );
        expect(root.first, '--no-defaults');
      });

      test('postgres root only: sudo -u postgres, exact argv', () async {
        final l = await run(ServiceId.postgres, client: 'rootonly');
        expect(l.leg, DbAccess.sudo);
        expect(
          File('${dir.path}/argv.root').readAsLinesSync(),
          dbClientArgv(DbEngine.postgres, 'psql', sudo: true).skip(1).toList(),
        );
      });

      test('sudo refused: denied (nosudo)', () async {
        final l = await run(ServiceId.mysql, client: 'rootonly', sudo: 'refuse');
        expect(l.leg, DbAccess.denied);
      });

      test('E4: no sudo on the host: denied (nosudobin)', () async {
        // Real sudo lives in /usr/bin; the script adds only the sbin dirs.
        final sbinSudo = [
          '/usr/local/sbin/sudo',
          '/usr/sbin/sudo',
          '/sbin/sudo',
        ].any((p) => File(p).existsSync());
        if (sbinSudo) {
          markTestSkipped('sudo in an sbin directory on this machine');
          return;
        }
        final bin = Directory('${dir.path}/nosudo')..createSync();
        File('${dir.path}/mysql').copySync('${bin.path}/mysql');
        Process.runSync('chmod', ['755', '${bin.path}/mysql']);
        // Only the tools the script and the fake client use; no sudo.
        for (final tool in ['sed', 'grep', 'cat']) {
          final r = Process.runSync('sh', ['-c', 'command -v $tool']);
          final p = (r.stdout as String).trim();
          if (p.isNotEmpty) Link('${bin.path}/$tool').createSync(p);
        }
        final l = await run(
          ServiceId.mysql,
          client: 'rootonly',
          path: bin.path,
        );
        expect(l.leg, DbAccess.denied);
        expect(l.sudoMissing, isTrue);
        expect(l.sudoRefused, isFalse);
      });

      test('server says no to both: denied', () async {
        final l = await run(ServiceId.mysql, client: 'never');
        expect(l.leg, DbAccess.denied);
        expect(l.overall.name, 'warning');
      });

      test('allowSudo false never reaches sudo', () async {
        final l = await run(
          ServiceId.mysql,
          client: 'rootonly',
          allowSudo: false,
        );
        expect(l.leg, DbAccess.denied);
      });
    });

    test('in a container: only a leg line', () {
      const p = DbLensProbe(
        id: ServiceId.postgres,
        binaries: {},
        allowSudo: true,
        inContainer: true,
      );
      expect(p.command(facts), 'echo @leg=container');
      expect(p.parse('@leg=container\n', '', 0).leg, isNull);
    });
  });
}
