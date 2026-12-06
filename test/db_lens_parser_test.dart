import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_parser.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';

final now = DateTime.utc(2026, 12, 1, 12);

String fixture(String name) =>
    File('test/fixtures/services/$name').readAsStringSync();

DbLens parse(String out, {ServiceId id = ServiceId.mariadb}) =>
    parseDbLens(out, id: id, now: now, unitState: 'active');

void main() {
  group('MariaDB fixture', () {
    final lens = parse(fixture('mariadb_lens.txt'));

    test('leg, version, uptime, connections', () {
      expect(lens.leg, DbAccess.plain);
      expect(lens.version, '10.11.6-MariaDB-0+deb12u1');
      expect(lens.uptime, const Duration(seconds: 864000));
      expect(lens.connections, 42);
      expect(lens.maxConnections, 151);
      expect(lens.readOnly, isFalse);
      expect(lens.inRecovery, isNull);
      expect(lens.sectionErrors, isEmpty);
      expect(lens.readAt, now);
    });

    test('sessions mapped by header name, NULL read as null', () {
      expect(lens.sessions, hasLength(3));
      final daemon = lens.sessions.first;
      expect(daemon.id, 5);
      expect(daemon.user, 'event_scheduler');
      expect(daemon.db, isNull);
      expect(daemon.command, 'Daemon');
      expect(daemon.query, isNull);
      final q = lens.sessions[1];
      expect(q.id, 8812);
      expect(q.db, 'shop_prod');
      expect(q.time, const Duration(seconds: 412));
      expect(q.state, 'Sending data');
      expect(q.query, startsWith('SELECT o.id, o.total FROM orders'));
      // -B escapes a newline as \n; shown as a space.
      expect(lens.sessions[2].query, contains('991 AND owner'));
    });

    test('no replica rows: not a replica', () {
      expect(lens.replica, isNull);
    });

    test('sizes sorted, at most 10, NULL skipped', () {
      expect(lens.sizes.first, (name: 'shop_prod', bytes: 5368709120));
      expect(lens.sizes.length, lessThanOrEqualTo(10));
      expect(lens.sizes.any((s) => s.name == 'blank'), isFalse);
    });

    test('InnoDB hit and miss reads', () {
      expect(lens.missReads, 10422);
      expect(lens.hitReads, 98234112 - 10422);
      expect(lens.hitRatio, closeTo(0.9999, 0.0001));
      expect(lens.deadlocks, isNull);
    });
  });

  group('MySQL 8 replica fixture', () {
    final lens = parse(fixture('mysql8_lens.txt'), id: ServiceId.mysql);

    test('replica columns mapped by name', () {
      expect(lens.leg, DbAccess.sudo);
      expect(lens.version, '8.0.40-0ubuntu0.24.04.1');
      expect(lens.readOnly, isTrue);
      final r = lens.replica!;
      expect(r.ioRunning, isTrue);
      expect(r.sqlRunning, isTrue);
      expect(r.lagSeconds, 45);
      expect(r.isStandby, isFalse);
      expect(lens.connections, 140);
      expect(lens.isReplica, isTrue);
    });

    test('the idle replica applier (system user, Query, no text) is no '
        'long query', () {
      final applier = lens.sessions.singleWhere((s) => s.id == 15);
      expect(applier.command, 'Query');
      expect(applier.time, const Duration(seconds: 86400));
      expect(applier.runningQuery, isFalse);
      expect(
        lens.findings.map((f) => f.kind),
        isNot(contains(DbFindingKind.longQuery)),
      );
    });

    test('a missing replica section with slave present uses slave', () {
      const t = '\t';
      final out = [
        '@leg=plain',
        '|kelola:version',
        '|kelola:version',
        '|VERSION()',
        '|10.3.39-MariaDB',
        '|kelola:replica',
        '|kelola:replica',
        '|kelola:slave',
        '|kelola:slave',
        '|Slave_IO_State${t}Slave_IO_Running${t}Slave_SQL_Running${t}Seconds_Behind_Master',
        '|Connecting to master${t}Connecting${t}Yes${t}NULL',
        '|kelola:sizes',
      ].join('\n');
      final r = parse(out).replica!;
      expect(r.ioRunning, isFalse);
      expect(r.sqlRunning, isTrue);
      expect(r.lagSeconds, isNull);
    });
  });

  group('multi-source replication: every channel is read', () {
    const t = '\t';
    String out(List<String> rows, {String section = 'replica'}) => [
      '@leg=plain',
      '|kelola:version',
      '|kelola:version',
      '|VERSION()',
      '|10.11.6-MariaDB',
      '|kelola:$section',
      '|kelola:$section',
      '|Connection_name${t}Slave_IO_Running${t}Slave_SQL_Running$t'
          'Seconds_Behind_Master',
      ...rows,
      if (section == 'replica') ...['|kelola:slave', '|kelola:slave'],
      '|kelola:sizes',
      '|kelola:sizes',
    ].join('\n');

    test('a stopped second channel makes the replica stopped', () {
      for (final section in ['replica', 'slave']) {
        final r = parse(
          out([
            '|a${t}Yes${t}Yes${t}2',
            '|b${t}No${t}Yes${t}NULL',
          ], section: section),
        ).replica!;
        expect(r.ioRunning, isFalse, reason: section);
        expect(r.sqlRunning, isTrue, reason: section);
        expect(r.lagSeconds, 2, reason: section);
      }
    });

    test('the highest lag of the channels', () {
      final r = parse(
        out(['|a${t}Yes${t}Yes${t}4', '|b${t}Yes${t}Yes${t}900']),
      ).replica!;
      expect(r.ioRunning, isTrue);
      expect(r.sqlRunning, isTrue);
      expect(r.lagSeconds, 900);
    });
  });

  group('MySQL failed statements are section errors, never empty', () {
    const t = '\t';
    const err = '|Level${t}Code${t}Message';
    String out(List<String> replica, List<String> slave) => [
      '@leg=plain',
      '|kelola:version',
      '|kelola:version',
      '|VERSION()',
      '|10.6.18-MariaDB',
      '|kelola:replica',
      '|kelola:replica',
      ...replica,
      '|kelola:slave',
      '|kelola:slave',
      ...slave,
      '|kelola:slave:done',
      '|kelola:slave:done',
      '|kelola:sizes',
      '|kelola:sizes',
    ].join('\n');

    test('both fail: section error, replica null, not "primary"', () {
      final lens = parse(fixture('mariadb_repl_denied_lens.txt'));
      expect(lens.replica, isNull);
      expect(lens.sectionErrors[DbLensSection.replication], dbReplicationDenied);
      expect(
        dbReplicationDenied,
        'Could not read replication status '
        '(needs REPLICATION CLIENT or SLAVE MONITOR)',
      );
      expect(lens.isReplica, isNull);
      expect(lens.version, isNotNull);
      expect(lens.sizes, hasLength(1));
      // The SHOW ERRORS rows are not read as replica rows.
      expect(lens.findings.map((f) => f.kind), isNot(contains(DbFindingKind.replicaStopped)));
    });

    test('REPLICA fails, SLAVE answers (older server): parsed, no error', () {
      final lens = parse(
        out(
          [err, '|Error${t}1064${t}You have an error in your SQL syntax'],
          [
            '|Slave_IO_Running${t}Slave_SQL_Running${t}Seconds_Behind_Master',
            '|Yes${t}Yes${t}3',
          ],
        ),
      );
      expect(lens.replica!.ioRunning, isTrue);
      expect(lens.replica!.lagSeconds, 3);
      expect(lens.sectionErrors.containsKey(DbLensSection.replication), isFalse);
      expect(lens.isReplica, isTrue);
    });

    test('REPLICA empty, SLAVE gone (MySQL 8.4): not a replica', () {
      final lens = parse(
        out([], [err, '|Error${t}1064${t}You have an error in your SQL syntax']),
      );
      expect(lens.replica, isNull);
      expect(lens.sectionErrors.containsKey(DbLensSection.replication), isFalse);
      expect(lens.isReplica, isFalse);
    });

    test('REPLICA 1064, SLAVE empty with the same repeated Error row '
        '(stale diagnostics): no section error, not a replica', () {
      const e1064 =
          "|Error${t}1064${t}You have an error in your SQL syntax; check the "
          'manual that corresponds to your MariaDB server version for the '
          "right syntax to use near 'REPLICA STATUS' at line 1";
      final lens = parse(out([err, e1064], [err, e1064]));
      expect(lens.sectionErrors.containsKey(DbLensSection.replication), isFalse);
      expect(lens.replica, isNull);
      expect(lens.isReplica, isFalse);
    });

    test('a repeated privilege error is real: both denied', () {
      const e1227 =
          '|Error${t}1227${t}Access denied; you need (at least one of) the '
          'SUPER, SLAVE MONITOR privilege(s) for this operation';
      final lens = parse(out([err, e1227], [err, e1227]));
      expect(lens.sectionErrors[DbLensSection.replication], dbReplicationDenied);
      expect(lens.isReplica, isNull);
    });

    test('a processlist error does not mark replica / slave failed', () {
      final lens = parse(
        [
          '@leg=plain',
          '|kelola:version',
          '|kelola:version',
          '|VERSION()',
          '|10.4.33-MariaDB',
          '|kelola:processlist',
          '|kelola:processlist',
          err,
          '|Error${t}1227${t}Access denied',
          '|kelola:replica',
          '|kelola:replica',
          '|kelola:slave',
          '|kelola:slave',
          '|kelola:slave:done',
          '|kelola:slave:done',
          '|kelola:sizes',
          '|kelola:sizes',
        ].join('\n'),
      );
      expect(lens.sectionErrors[DbLensSection.sessions], dbNotAvailable);
      expect(lens.sectionErrors.containsKey(DbLensSection.replication), isFalse);
      expect(lens.sectionErrors.containsKey(DbLensSection.sizes), isFalse);
      expect(lens.isReplica, isFalse);
    });

    test('a failed processlist or sizes is an error', () {
      final lens = parse(
        [
          '@leg=plain',
          '|kelola:processlist',
          '|kelola:processlist',
          err,
          '|Error${t}1227${t}Access denied',
          '|kelola:sizes',
          '|kelola:sizes',
          err,
          '|Error${t}1227${t}Access denied',
        ].join('\n'),
      );
      expect(lens.sectionErrors[DbLensSection.sessions], dbNotAvailable);
      expect(lens.sectionErrors[DbLensSection.sizes], dbNotAvailable);
    });

    test('a stream cut after the SLAVE marker, before its done row: '
        'replication not read, never "not a replica"', () {
      final full = out([], []);
      final cut = full.substring(0, full.indexOf('|kelola:slave:done'));
      for (final s in [cut, '$cut|kelola:sizes\n|kelola:sizes']) {
        final lens = parse(s);
        expect(lens.sectionErrors[DbLensSection.replication], dbNotRead);
        expect(lens.isReplica, isNull);
      }
    });

    test('a warning-only SHOW ERRORS table is not a failure', () {
      final lens = parse(
        out([err, '|Warning${t}1287${t}deprecated'], []),
      );
      expect(lens.isReplica, isFalse);
    });
  });

  group('PostgreSQL fixtures', () {
    test('primary', () {
      final lens = parse(fixture('pg_lens.txt'), id: ServiceId.postgres);
      expect(lens.leg, DbAccess.sudo);
      expect(lens.version, '16.4 (Debian 16.4-1.pgdg120+1)');
      expect(lens.uptime, const Duration(days: 14));
      expect(lens.connections, 42);
      expect(lens.maxConnections, 151);
      expect(lens.inRecovery, isFalse);
      expect(lens.readOnly, isNull);
      expect(lens.replica, isNull);
      expect(lens.downstreamReplicas, 2);
      expect(lens.sessions, hasLength(3));
      final s = lens.sessions.first;
      expect(s.id, 48211);
      expect(s.user, 'shop');
      expect(s.db, 'shop_prod');
      expect(s.state, 'active');
      expect(s.time, const Duration(seconds: 615));
      // `|` inside the query: split with a limit, query last.
      expect(s.query, contains("LIKE '%a|b%'"));
      expect(lens.sizes.map((e) => e.name).first, 'shop_prod');
      expect(lens.hitReads, 99234123);
      expect(lens.missReads, 812345);
      expect(lens.deadlocks, 3);
      expect(lens.sectionErrors, isEmpty);
    });

    test('standby', () {
      final lens = parse(fixture('pg_standby_lens.txt'), id: ServiceId.postgres);
      expect(lens.leg, DbAccess.plain);
      expect(lens.inRecovery, isTrue);
      final r = lens.replica!;
      expect(r.isStandby, isTrue);
      expect(r.walReceiver, isFalse);
      expect(r.lagSeconds, 320);
      expect(lens.sessions, isEmpty);
      expect(lens.downstreamReplicas, 0);
    });
  });

  group('PostgreSQL: a failed statement is a section error, never empty',
      () {
    // psql goes on past a failing -c; the statement and its done row share
    // a transaction, so a missing done row means the statement failed.
    String drop(String out, String section) =>
        out.replaceFirst('|kelola:$section:done\n', '');

    test('no done row: the section is an error, its rows are not read', () {
      final full = fixture('pg_lens.txt').replaceAll('\r\n', '\n');
      for (final (section, key) in [
        ('activity', DbLensSection.sessions),
        ('sizes', DbLensSection.sizes),
        ('dbstat', DbLensSection.cache),
        ('recovery', DbLensSection.replication),
        ('conns', DbLensSection.connections),
        ('version', DbLensSection.version),
      ]) {
        final lens = parse(drop(full, section), id: ServiceId.postgres);
        expect(lens.sectionErrors[key], dbNotAvailable, reason: section);
        // The other sections of the same call still parse.
        expect(lens.sectionErrors, hasLength(1), reason: section);
      }
      final noActivity = parse(
        drop(full, 'activity'),
        id: ServiceId.postgres,
      );
      expect(noActivity.sessions, isEmpty);
      expect(noActivity.sizes, isNotEmpty);
    });

    test('a failed sessions read in the middle of a call: rows after it '
        'still parse', () {
      final out = [
        '@leg=plain',
        '|kelola:version',
        '|16.4',
        '|kelola:version:done',
        '|kelola:activity',
        '|kelola:replication',
        '|1|0',
        '|kelola:replication:done',
      ].join('\n');
      final lens = parse(out, id: ServiceId.postgres);
      expect(lens.sectionErrors[DbLensSection.sessions], dbNotAvailable);
      expect(lens.downstreamReplicas, 1);
    });

    test('a done row with no rows is a true empty result', () {
      final lens = parse(
        fixture('pg_standby_lens.txt'),
        id: ServiceId.postgres,
      );
      expect(lens.sessions, isEmpty);
      expect(lens.sectionErrors, isEmpty);
    });

    test('a done row of another section does not end this one', () {
      final out = [
        '@leg=plain',
        '|kelola:version',
        '|16.4',
        '|kelola:sizes:done',
      ].join('\n');
      final lens = parse(out, id: ServiceId.postgres);
      expect(lens.sectionErrors[DbLensSection.version], dbNotAvailable);
    });
  });

  group('access', () {
    test('both legs failing: denied, every section needs access', () {
      for (final leg in ['denied', 'nosudo']) {
        final lens = parse('@leg=$leg\n');
        expect(lens.leg, DbAccess.denied);
        expect(lens.sectionErrors.keys.toSet(), DbLensSection.values.toSet());
        expect(
          lens.sectionErrors.values.toSet(),
          {dbNeedsAccess},
        );
        expect(dbNeedsAccess, 'Needs database access');
        expect(lens.sudoRefused, leg == 'nosudo');
      }
    });

    test('E4: no sudo binary: denied, said apart from a refusal', () {
      final lens = parse('@leg=nosudobin\n');
      expect(lens.leg, DbAccess.denied);
      expect(lens.sudoMissing, isTrue);
      expect(lens.sudoRefused, isFalse);
      expect(lens.sectionErrors.values.toSet(), {dbNeedsAccess});
      for (final leg in ['denied', 'nosudo']) {
        expect(parse('@leg=$leg\n').sudoMissing, isFalse);
      }
    });

    test('no temporary file for the sudo leg: no leg, a neutral read error '
        'on every section, never "needs access"', () {
      final lens = parse('@leg=error\n');
      expect(lens.leg, isNull);
      expect(lens.sudoRefused, isFalse);
      expect(lens.sudoMissing, isFalse);
      expect(lens.sectionErrors.keys.toSet(), DbLensSection.values.toSet());
      expect(lens.sectionErrors.values.toSet(), {dbTempFileError});
      expect(dbTempFileError, 'Could not read the database (temporary file)');
    });

    test('container: no leg, lens not available yet', () {
      final lens = parse('@leg=container\n');
      expect(lens.leg, isNull);
      expect(lens.sectionErrors.values.toSet(), {dbInContainer});
    });

    test('a cut stream marks unread sections, keeps what was read', () {
      final full = fixture('pg_lens.txt');
      final cut = full.substring(0, full.indexOf('|kelola:activity'));
      final lens = parse(cut, id: ServiceId.postgres);
      expect(lens.version, isNotNull);
      expect(lens.connections, 42);
      expect(lens.sectionErrors[DbLensSection.sessions], dbNotRead);
      expect(lens.sectionErrors[DbLensSection.sizes], dbNotRead);
      expect(lens.sectionErrors.containsKey(DbLensSection.version), isFalse);
    });
  });

  group('never throws', () {
    final inputs = <String>[
      '',
      '\n\n\r\n',
      'garbage\x00\xff|||\t\t',
      '@leg=plain',
      '@leg=plain\n|kelola:version',
      '@leg=plain\n|kelola:version\n|kelola:version\n|VERSION()',
      '@leg=sudo\n|kelola:conns\n|x|y\n|kelola:start\n|-5\n|kelola:recovery\n|maybe|q|z',
      '@leg=plain\n|kelola:status\n|Variable_name\tValue\n|Uptime\t99999999999999999999999',
      '@leg=plain\n|kelola:processlist\n|ID\tUSER\n|1\n|a\tb\tc',
      '@leg=bogus\n@leg=plain\n|' * 5000,
      fixture('mariadb_lens.txt').substring(0, 400),
      fixture('pg_lens.txt').substring(0, 222),
    ];
    for (final id in [ServiceId.mariadb, ServiceId.mysql, ServiceId.postgres]) {
      test('$id', () {
        for (final s in inputs) {
          expect(() => parse(s, id: id), returnsNormally, reason: s);
          final lens = parse(s, id: id);
          expect(() => lens.findings, returnsNormally);
          expect(() => lens.overall, returnsNormally);
        }
      });
    }
  });

  test('Postgres replication rows without their done row are a section '
      'error even when recovery completes', () {
    final out = [
      '@leg=plain',
      '|kelola:version',
      '|16.4',
      '|kelola:version:done',
      '|kelola:replication',
      '|2|',
      '|kelola:recovery',
      '|f||0',
      '|kelola:recovery:done',
    ].join('\n');
    final lens = parse(out, id: ServiceId.postgres);
    expect(lens.inRecovery, isFalse);
    expect(lens.downstreamReplicas, isNull);
    expect(lens.sectionErrors[DbLensSection.replication], dbNotAvailable);
  });

  group('RF3: host text cannot forge a section', () {
    test('Postgres query text holding a marker', () {
      final out = [
        '@leg=plain',
        '|kelola:version',
        '|16.4',
        '|kelola:version:done',
        '|kelola:activity',
        '|1|u|d|active|5|SELECT 1 |kelola:sizes',
        // A newline already turned into a space by translate().
        '|2|u|d|active|5|SELECT 2  kelola:sizes',
        '|3|u|d|active|5|x|kelola:sizes|evil|99999',
        '|4|u|d|active|5|${'A' * 10240}',
        '|kelola:activity:done',
        '|kelola:replication',
        '|0|',
        '|kelola:replication:done',
        '|kelola:recovery',
        '|f||0',
        '|kelola:recovery:done',
        '|kelola:sizes',
        '|real|10',
        '|kelola:sizes:done',
        '|kelola:dbstat',
        '|1|1|0',
        '|kelola:dbstat:done',
      ].join('\n');
      final lens = parse(out, id: ServiceId.postgres);
      expect(lens.sessions, hasLength(4));
      expect(lens.sessions[2].query, 'x|kelola:sizes|evil|99999');
      expect(lens.sessions[3].query!.length, lessThanOrEqualTo(120));
      expect(lens.sizes, [(name: 'real', bytes: 10)]);
    });

    test('MySQL info holding a marker', () {
      const t = '\t';
      final out = [
        '@leg=plain',
        '|kelola:version',
        '|kelola:version',
        '|VERSION()',
        '|10.11.6-MariaDB',
        '|kelola:processlist',
        '|kelola:processlist',
        '|ID${t}USER${t}DB${t}COMMAND${t}TIME${t}STATE${t}LEFT(INFO,120)',
        '|9${t}u${t}d${t}Query${t}1${t}s${t}SELECT 1 |kelola:sizes',
        '|10${t}u${t}d${t}Query${t}1${t}s${t}SELECT 2\\nkelola:sizes',
        '|11${t}u${t}d${t}Query${t}1${t}s$t${'B' * 10240}',
        '|kelola:sizes',
        '|kelola:sizes',
        '|name${t}bytes',
        '|real${t}10',
      ].join('\n');
      final lens = parse(out);
      expect(lens.sessions, hasLength(3));
      expect(lens.sessions[2].query!.length, lessThanOrEqualTo(120));
      expect(lens.sizes, [(name: 'real', bytes: 10)]);
    });

    test('unprefixed lines and forged meta are ignored', () {
      final lens = parse(
        '|@leg=plain\nkelola:version\n|kelola:version\n',
        id: ServiceId.postgres,
      );
      expect(lens.leg, isNull);
      expect(lens.version, isNull);
    });
  });
}
