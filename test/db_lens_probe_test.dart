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
        'slave',
        'sizes',
        'sizes',
      ]);
      // Where empty is an answer, SHOW ERRORS follows in the same section.
      for (final s in ['processlist', 'replica', 'slave', 'sizes']) {
        final run = mysqlLensStatements.where((e) => e.section == s).toList();
        expect(run[1].sql, mysqlShowErrors, reason: s);
      }
      // The SLAVE fallback then prints its done row.
      expect(
        mysqlLensStatements.where((e) => e.section == 'slave').last.sql,
        "SELECT 'kelola:slave:done' $mysqlMarkerFrom",
      );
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
            for (final a in dbClientCalls(e, client, sudo: sudo).expand((c) => c)) {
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

  group('dbClientCalls', () {
    List<String> mysqlHead(String client, {required bool sudo}) => [
      client,
      if (sudo) '--no-defaults',
      '--local-infile=0',
      '-B',
      '--skip-raw',
      '--column-names',
      '--skip-vertical',
      '--connect-timeout=5',
      '-e',
    ];

    /// The `-e` text of a MySQL call.
    String sql(List<String> argv) => argv[argv.indexOf('-e') + 1];

    String mysqlScript(List<String> sections) {
      final parts = <String>[];
      for (final section in sections) {
        parts.add(mysqlMarkerSql(section));
        parts.addAll([
          for (final s in mysqlLensStatements)
            if (s.section == section) s.sql,
        ]);
      }
      return parts.join('; ');
    }

    test('calls cover every section once, in statement order, version '
        'first', () {
      for (final (calls, statements) in [
        (mysqlLensCalls, mysqlLensStatements),
        (postgresLensCalls, postgresLensStatements),
      ]) {
        expect(calls.length, inInclusiveRange(2, 4));
        expect(calls.first.first, 'version');
        final order = {for (final s in statements) s.section}.toList();
        expect([for (final c in calls) ...c], order);
      }
      expect(mysqlLensCalls, [
        ['version', 'status', 'vars'],
        ['processlist', 'replica', 'slave'],
        ['sizes'],
      ]);
      expect(postgresLensCalls, [
        ['version', 'start', 'conns'],
        ['activity', 'replication'],
        ['recovery', 'sizes', 'dbstat'],
      ]);
    });

    test('MySQL: one -e per call, a marker row per section, its SHOW ERRORS '
        'in the same call', () {
      for (final sudo in [false, true]) {
        final calls = dbClientCalls(
          DbEngine.mysqlFamily,
          '/usr/bin/mariadb',
          sudo: sudo,
        );
        expect(calls, hasLength(mysqlLensCalls.length));
        for (var i = 0; i < calls.length; i++) {
          expect(calls[i], [
            ...mysqlHead('/usr/bin/mariadb', sudo: sudo),
            mysqlScript(mysqlLensCalls[i]),
            '--force',
          ]);
        }
      }
      final calls =
          dbClientCalls(DbEngine.mysqlFamily, 'mysql', sudo: false);
      expect(sql(calls[0]), [
        mysqlMarkerSql('version'),
        'SELECT VERSION()',
        mysqlMarkerSql('status'),
        mysqlLensStatements[1].sql,
        mysqlMarkerSql('vars'),
        mysqlLensStatements[2].sql,
      ].join('; '));
      expect(sql(calls[1]), endsWith(
        "${mysqlMarkerSql('slave')}; SHOW SLAVE STATUS; SHOW ERRORS; "
        "${mysqlMarkerSql('slave:done')}",
      ));
      expect(sql(calls[2]), startsWith(mysqlMarkerSql('sizes')));
      expect(sql(calls[2]), endsWith('; SHOW ERRORS'));
      for (final s in {for (final e in mysqlLensStatements) e.section}) {
        expect(
          [for (final c in calls) "SELECT 'kelola:$s'".allMatches(sql(c)).length]
              .fold<int>(0, (a, b) => a + b),
          1,
          reason: s,
        );
      }
    });

    test('MySQL sudo leg: --no-defaults first then --local-infile=0 in every '
        'call, so root reads no option files and loads no local files; '
        'the plain leg keeps the login config and loads no local files '
        'either', () {
      for (final client in ['/usr/bin/mariadb', '/usr/bin/mysql', 'mysql']) {
        final plain =
            dbClientCalls(DbEngine.mysqlFamily, client, sudo: false);
        final root = dbClientCalls(DbEngine.mysqlFamily, client, sudo: true);
        expect(root, hasLength(plain.length));
        for (var i = 0; i < root.length; i++) {
          expect(
            root[i].take(3),
            [client, '--no-defaults', '--local-infile=0'],
            reason: client,
          );
          expect(root[i].where((a) => a == '--no-defaults'), hasLength(1));
          expect(root[i].where((a) => a == '--local-infile=0'), hasLength(1));
          expect(plain[i], isNot(contains('--no-defaults')), reason: client);
          expect(plain[i].take(2), [client, '--local-infile=0']);
          expect(root[i], [
            plain[i].first,
            '--no-defaults',
            ...plain[i].skip(1),
          ]);
        }
      }
    });

    test('MySQL: every call keeps going past a failing statement', () {
      // The client's own option handling (client/mysql.cc, MariaDB and
      // MySQL): `--force` sets ignore-errors, the first `-e` clears it.
      bool keepsGoing(List<String> argv) {
        var ignore = false;
        var sawE = false;
        for (var i = 1; i < argv.length; i++) {
          final a = argv[i];
          if (a == '--force' || a == '-f') {
            ignore = true;
          } else if (a == '-e') {
            if (!sawE) ignore = false;
            sawE = true;
            i++;
          }
        }
        return ignore;
      }

      for (final sudo in [false, true]) {
        for (final client in ['/usr/bin/mariadb', 'mysql']) {
          for (final argv in dbClientCalls(
            DbEngine.mysqlFamily,
            client,
            sudo: sudo,
          )) {
            expect(keepsGoing(argv), isTrue, reason: argv.join(' '));
          }
        }
      }
    });

    test('PostgreSQL: the same calls on both legs', () {
      expect(
        dbClientCalls(DbEngine.postgres, 'psql', sudo: true),
        dbClientCalls(DbEngine.postgres, 'psql', sudo: false),
      );
      for (final c in dbClientCalls(DbEngine.postgres, 'psql', sudo: true)) {
        expect(c, isNot(contains('--no-defaults')));
        expect(c, isNot(contains('--local-infile=0')));
      }
    });

    test('PostgreSQL: every call turns the pager off', () {
      for (final sudo in [true, false]) {
        for (final c in dbClientCalls(DbEngine.postgres, 'psql', sudo: sudo)) {
          final p = c.indexOf('-P');
          expect(p, greaterThan(0));
          expect(c[p + 1], 'pager=off');
          expect(c.indexOf('-P'), lessThan(c.indexOf('-c')));
        }
      }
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

    test('PostgreSQL: a marker -c before every statement, then the '
        'statement and its done row in one transaction, per call', () {
      final calls = dbClientCalls(DbEngine.postgres, 'psql', sudo: false);
      expect(calls, hasLength(postgresLensCalls.length));
      for (var i = 0; i < calls.length; i++) {
        expect(calls[i].take(9), [
          'psql',
          '-X',
          '-A',
          '-t',
          '-q',
          '-P',
          'pager=off',
          '-d',
          'dbname=postgres connect_timeout=5',
        ]);
        expect(calls[i].skip(9).toList(), [
          for (final section in postgresLensCalls[i])
            for (final s in postgresLensStatements)
              if (s.section == section) ...[
                '-c',
                "SELECT 'kelola:${s.section}'",
                '-c',
                'BEGIN',
                '-c',
                s.sql,
                '-c',
                "SELECT 'kelola:${s.section}:done'",
                '-c',
                'END',
              ],
        ]);
        expect(calls[i].contains('ON_ERROR_STOP=1'), isFalse);
      }
    });
  });

  group('DbLensProbe', () {
    test('read, no sudo flag, 40 s (every client call), audit titles', () {
      const p = DbLensProbe(id: ServiceId.mariadb, binaries: {}, allowSudo: true);
      expect(p.risk, RiskLevel.read);
      expect(p.needsSudo, isFalse);
      expect(p.timeout, const Duration(seconds: 40));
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

    test('MySQL: the sudo leg runs the client through env with HOME fixed '
        'to /root; MariaDB and PostgreSQL do not', () {
      expect(dbMysqlEnv, '/usr/bin/env');
      expect(dbMysqlHome, 'HOME=/root');
      final mysql = dbSudoCalls(ServiceId.mysql, '/usr/bin/mysql');
      final plain =
          dbClientCalls(DbEngine.mysqlFamily, '/usr/bin/mysql', sudo: true);
      expect(mysql, [
        for (final a in plain) [dbMysqlEnv, dbMysqlHome, ...a],
      ]);
      expect(
        dbSudoCalls(ServiceId.mariadb, '/usr/bin/mariadb'),
        dbClientCalls(DbEngine.mysqlFamily, '/usr/bin/mariadb', sudo: true),
      );
      expect(
        dbSudoCalls(ServiceId.postgres, '/usr/bin/psql'),
        dbClientCalls(DbEngine.postgres, '/usr/bin/psql', sudo: true),
      );

      final c = cmd(ServiceId.mysql, binaries: const {'mysql': '/usr/bin/mysql'});
      final calls = sudoCalls(c).toList();
      expect(calls, isNotEmpty);
      for (final s in calls) {
        expect(s, startsWith("sudo -n '/usr/bin/env' 'HOME=/root' \"\$C\" "),
            reason: s);
      }
      // The plain leg never goes through env.
      expect(c, isNot(contains("o=\$('/usr/bin/env'")));
      final maria = cmd(ServiceId.mariadb, binaries: _mariadbBins);
      expect(maria, isNot(contains('HOME=/root')));
    });

    test('the sudo leg cleans its temporary directory on exit and on a '
        'signal; no directory is its own leg', () {
      for (final id in [ServiceId.mysql, ServiceId.postgres]) {
        final c = cmd(id);
        final mk = c.indexOf(r't=$(mktemp -d 2>/dev/null)');
        final trap = c.indexOf(r'''trap 'rm -rf "$t"' EXIT INT TERM HUP''');
        expect(mk, greaterThan(0), reason: '$id');
        expect(trap, greaterThan(mk), reason: '$id');
        // The trap is set before the sudo call writes into the directory.
        expect(trap, lessThan(c.indexOf(r'>"$t/o" 2>"$t/e"')), reason: '$id');
        expect(c, contains('else echo @leg=error; fi'), reason: '$id');
        // No temporary directory never reads as denied.
        expect(
          c.indexOf('@leg=error'),
          greaterThan(c.indexOf(r'>"$t/o" 2>"$t/e"')),
          reason: '$id',
        );
      }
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

    test('the exact argv of every call, single-quoted, on both legs', () {
      for (final (id, engine, bins, client, sudoCmd) in [
        (ServiceId.mariadb, DbEngine.mysqlFamily, _mariadbBins,
            '/usr/bin/mariadb', 'sudo -n'),
        (ServiceId.postgres, DbEngine.postgres,
            const {'psql': '/usr/bin/psql'}, '/usr/bin/psql',
            'sudo -n -u postgres'),
      ]) {
        final c = cmd(id, binaries: bins);
        String args(List<String> argv) =>
            argv.skip(1).map(shellSingleQuote).join(' ');
        final plain = dbClientCalls(engine, client, sudo: false);
        final root = dbClientCalls(engine, client, sudo: true);
        expect(plain.length, greaterThan(1));
        for (var i = 0; i < plain.length; i++) {
          expect(c, contains('o=\$("\$C" ${args(plain[i])} 2>/dev/null'),
              reason: '$id call $i');
          // Call 1 keeps its rows and its stderr apart, in a private
          // directory; the rest drop stderr.
          expect(
            c,
            contains(
              '$sudoCmd "\$C" ${args(root[i])} '
              '${i == 0 ? r'>"$t/o" 2>"$t/e"' : '2>/dev/null'}',
            ),
            reason: '$id call $i',
          );
        }
        if (engine == DbEngine.mysqlFamily) {
          expect(
            args(root.first),
            startsWith("'--no-defaults' '--local-infile=0' "),
          );
          expect(c, isNot(contains('sudo -n "\$C" ${args(plain.first)}')));
        }
        expect(c, contains("C='$client'"));
      }
    });

    test('the leg is decided once, from call 1; the rest run on that leg',
        () {
      for (final (id, engine, client) in [
        (ServiceId.mysql, DbEngine.mysqlFamily, 'mysql'),
        (ServiceId.postgres, DbEngine.postgres, 'psql'),
      ]) {
        final c = cmd(id);
        // The arguments after the client.
        String args(List<String> argv) =>
            argv.skip(argv.indexOf(client) + 1).map(shellSingleQuote).join(' ');
        final plain = dbClientCalls(engine, client, sudo: false);
        final root = dbSudoCalls(id, client);
        final plainLeg = c.indexOf('echo @leg=plain');
        final sudoLeg = c.indexOf('echo @leg=sudo');
        expect(c.indexOf(args(plain.first)), lessThan(plainLeg));
        for (final p in plain.skip(1)) {
          final at = c.indexOf('"\$C" ${args(p)} 2>');
          expect(at, greaterThan(plainLeg), reason: '$id');
          expect(at, lessThan(c.indexOf('sudo -n')), reason: '$id');
          if (engine == DbEngine.mysqlFamily) {
            expect(c.indexOf('"\$C" ${args(p)}', at + 1), -1, reason: '$id');
          }
        }
        // Call 1 under sudo runs once: its rows, its stderr (to tell a
        // refusal) and its status all come from that one run. The rest run
        // once each, only after the sudo leg is chosen.
        final sudoCmd = engine == DbEngine.postgres
            ? 'sudo -n -u postgres'
            : "sudo -n '/usr/bin/env' 'HOME=/root'";
        expect(
          '$sudoCmd "\$C" ${args(root.first)} '.allMatches(c),
          hasLength(1),
          reason: '$id',
        );
        for (final r in root.skip(1)) {
          final at = c.lastIndexOf('"\$C" ${args(r)} 2>');
          expect(at, greaterThan(sudoLeg), reason: '$id');
          expect(
            '"\$C" ${args(r)} 2>'.allMatches(c),
            hasLength(engine == DbEngine.postgres ? 2 : 1),
            reason: '$id',
          );
        }
        // Only call 1 decides: one version check per leg.
        expect('*kelola:version*'.allMatches(c), hasLength(2));
      }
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
# Refuses its first run only (a cached credential that just expired, a
# rule just added): a second run would tell another story.
if [ "$SUDO_MODE" = refuseonce ] && [ ! -e "$D/sudo_ran" ]; then
  : > "$D/sudo_ran"
  echo "sudo: a password is required" >&2; exit 1
fi
[ "$1" = -u ] && shift 2
FAKE_ROOT=1 exec "$@"
''');
        // Each fake prints its client's real framing: mysql -B repeats the
        // marker (header and row) and heads the version with `VERSION()`;
        // psql -A -t prints bare rows. A call is known by its markers: the
        // first holds `kelola:version`, the last `kelola:sizes`. Each call's
        // argv goes to its own file, `argv<n>` or `argv<n>.root`.
        for (final (client, first, last) in [
          (
            'mysql',
            r'kelola:version\nkelola:version\nVERSION()\n10.11.6-MariaDB\n',
            r'kelola:sizes\nkelola:sizes\nname\tbytes\nappdb\t12345\n',
          ),
          (
            'psql',
            r'kelola:version\n16.4\nkelola:version:done\n',
            r'kelola:sizes\nappdb|12345\nkelola:sizes:done\n',
          ),
        ]) {
          exe(client, '''#!/bin/sh
case "\$*" in *kelola:version*) n=1 ;; *kelola:sizes*) n=3 ;; *) n=2 ;; esac
printf '%s\n' "\$@" > "\$D/argv\$n\${FAKE_ROOT:+.root}"
printf '%s\n' "\$HOME" > "\$D/home\$n\${FAKE_ROOT:+.root}"
{ [ "\$CLIENT_MODE" = firstonly ] || [ "\$CLIENT_MODE" = rootfirst ]; } && [ \$n != 1 ] && { echo "ERROR 2013 (HY000): Lost connection" >&2; exit 1; }
[ "\$CLIENT_MODE" = rootwarn ] && [ -n "\$FAKE_ROOT" ] && echo "Warning: a client warning" >&2
if [ "\$CLIENT_MODE" = ok ] || [ "\$CLIENT_MODE" = firstonly ] || { { [ "\$CLIENT_MODE" = rootonly ] || [ "\$CLIENT_MODE" = rootfirst ] || [ "\$CLIENT_MODE" = rootwarn ]; } && [ -n "\$FAKE_ROOT" ]; }; then
  case \$n in 1) printf '$first' ;; 3) printf '$last' ;; esac
  exit 0
fi
echo "ERROR 1045 (28000): Access denied" >&2; exit 1
''');
        }
      });
      tearDown(() => dir.deleteSync(recursive: true));

      // The script's stdout of the last [run].
      var lastOut = '';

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
        lastOut = r.stdout as String;
        return DbLensProbe(
          id: id,
          binaries: const {},
          allowSudo: allowSudo,
          unitState: 'active',
        ).parse(r.stdout as String, '', 0);
      }

      List<String>? argv(int n, {bool root = false}) {
        final f = File('${dir.path}/argv$n${root ? '.root' : ''}');
        return f.existsSync() ? f.readAsLinesSync() : null;
      }

      List<List<String>> calls(DbEngine e, String c, {required bool sudo}) => [
        for (final a in dbClientCalls(e, c, sudo: sudo)) a.skip(1).toList(),
      ];

      test('plain works: plain, every call with its exact argv, output of '
          'all calls read', () async {
        for (final (id, e, c) in [
          (ServiceId.mysql, DbEngine.mysqlFamily, 'mysql'),
          (ServiceId.postgres, DbEngine.postgres, 'psql'),
        ]) {
          final l = await run(id, client: 'ok');
          expect(l.leg, DbAccess.plain, reason: '$id');
          expect(l.version, id == ServiceId.postgres ? '16.4' : '10.11.6-MariaDB');
          expect(l.sizes, [(name: 'appdb', bytes: 12345)], reason: '$id');
          final want = calls(e, c, sudo: false);
          expect(want, hasLength(3));
          for (var i = 0; i < want.length; i++) {
            expect(argv(i + 1), want[i], reason: '$id call ${i + 1}');
            expect(argv(i + 1, root: true), isNull, reason: '$id');
          }
          for (final f in dir.listSync().whereType<File>()) {
            if (f.path.contains('argv')) f.deleteSync();
          }
        }
      });

      test('call 1 decides: a later call failing keeps the plain leg and '
          'never reaches sudo', () async {
        final l = await run(ServiceId.mysql, client: 'firstonly');
        expect(l.leg, DbAccess.plain);
        expect(l.version, '10.11.6-MariaDB');
        expect(l.sizes, isEmpty);
        // The calls that failed are section errors, never empty results.
        for (final s in [
          DbLensSection.sessions,
          DbLensSection.replication,
          DbLensSection.sizes,
        ]) {
          expect(l.sectionErrors[s], dbNotRead, reason: '$s');
        }
        expect(argv(2), isNotNull);
        expect(argv(3), isNotNull);
        for (final n in [1, 2, 3]) {
          expect(argv(n, root: true), isNull);
        }
      });

      test('sudo leg: later calls failing are section errors, not empty '
          'results', () async {
        for (final id in [ServiceId.mysql, ServiceId.postgres]) {
          final l = await run(id, client: 'rootfirst');
          expect(l.leg, DbAccess.sudo, reason: '$id');
          expect(l.sizes, isEmpty, reason: '$id');
          expect(l.sessions, isEmpty, reason: '$id');
          for (final s in [
            DbLensSection.sessions,
            DbLensSection.replication,
            DbLensSection.sizes,
          ]) {
            expect(l.sectionErrors[s], dbNotRead, reason: '$id $s');
          }
          expect(argv(2, root: true), isNotNull, reason: '$id');
          expect(argv(3, root: true), isNotNull, reason: '$id');
          expect(argv(2), isNull, reason: '$id');
          for (final f in dir.listSync().whereType<File>()) {
            if (f.path.contains('argv')) f.deleteSync();
          }
        }
      });

      test('root only: sudo, --no-defaults on the sudo leg only, every call '
          'under sudo', () async {
        final l = await run(ServiceId.mysql, client: 'rootonly');
        expect(l.leg, DbAccess.sudo);
        expect(l.version, '10.11.6-MariaDB');
        expect(l.sizes, [(name: 'appdb', bytes: 12345)]);
        final plain = calls(DbEngine.mysqlFamily, 'mysql', sudo: false);
        final root = calls(DbEngine.mysqlFamily, 'mysql', sudo: true);
        // Only call 1 runs plain; the rest run only on the chosen leg.
        expect(argv(1), plain.first);
        expect(argv(1), isNot(contains('--no-defaults')));
        expect(argv(1)!.first, '--local-infile=0');
        expect(argv(2), isNull);
        expect(argv(3), isNull);
        for (var i = 0; i < root.length; i++) {
          expect(argv(i + 1, root: true), root[i]);
          expect(root[i].take(2), ['--no-defaults', '--local-infile=0']);
        }
      });

      test('MySQL sudo leg: every call runs with HOME=/root, whatever home '
          'sudo passes on; the plain leg keeps the login\'s', () async {
        final l = await run(ServiceId.mysql, client: 'rootonly');
        expect(l.leg, DbAccess.sudo);
        String? home(int n, {bool root = false}) {
          final f = File('${dir.path}/home$n${root ? '.root' : ''}');
          return f.existsSync() ? f.readAsStringSync().trim() : null;
        }

        for (final n in [1, 2, 3]) {
          expect(home(n, root: true), '/root', reason: 'call $n');
        }
        expect(home(1), isNot('/root'));
      });

      test('postgres root only: sudo -u postgres, exact argv per call',
          () async {
        final l = await run(ServiceId.postgres, client: 'rootonly');
        expect(l.leg, DbAccess.sudo);
        expect(l.sizes, [(name: 'appdb', bytes: 12345)]);
        final root = calls(DbEngine.postgres, 'psql', sudo: true);
        for (var i = 0; i < root.length; i++) {
          expect(argv(i + 1, root: true), root[i]);
        }
        expect(argv(2), isNull);
      });

      test('postgres sudo refused: denied (nosudo), from call 1 only',
          () async {
        final l =
            await run(ServiceId.postgres, client: 'rootonly', sudo: 'refuse');
        expect(l.leg, DbAccess.denied);
        expect(l.sudoRefused, isTrue);
        expect(argv(2), isNull);
        expect(argv(2, root: true), isNull);
      });

      test('sudo refused once: told from that same run, never a second',
          () async {
        final l = await run(
          ServiceId.mysql,
          client: 'rootonly',
          sudo: 'refuseonce',
        );
        expect(l.leg, DbAccess.denied);
        expect(l.sudoRefused, isTrue);
        expect(argv(1, root: true), isNull);
      });

      test('sudo leg: stderr of call 1 never reaches the rows', () async {
        final l = await run(ServiceId.mysql, client: 'rootwarn');
        expect(l.leg, DbAccess.sudo);
        expect(l.version, '10.11.6-MariaDB');
        expect(lastOut, isNot(contains('Warning')));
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
        expect(argv(1, root: true), isNotNull);
        expect(argv(2), isNull);
        expect(argv(2, root: true), isNull);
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
