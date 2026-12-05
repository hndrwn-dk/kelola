import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';

final now = DateTime.utc(2026, 12, 1, 12);

DbLens lens({
  ServiceId id = ServiceId.mariadb,
  DbAccess? leg = DbAccess.plain,
  String? unitState = 'active',
  String? version = '10.11.6-MariaDB',
  Duration? uptime = const Duration(days: 1),
  int? connections = 10,
  int? maxConnections = 100,
  bool? readOnly = false,
  bool? inRecovery,
  List<DbSession> sessions = const [],
  DbReplica? replica,
  int? hitReads = 990,
  int? missReads = 10,
  Map<DbLensSection, String> sectionErrors = const {},
}) => DbLens(
  id: id,
  leg: leg,
  unitState: unitState,
  version: version,
  uptime: uptime,
  connections: connections,
  maxConnections: maxConnections,
  readOnly: readOnly,
  inRecovery: inRecovery,
  sessions: sessions,
  replica: replica,
  hitReads: hitReads,
  missReads: missReads,
  sectionErrors: sectionErrors,
  readAt: now,
);

Set<DbFindingKind> kinds(DbLens l) => {for (final f in l.findings) f.kind};

DbFinding only(DbLens l, DbFindingKind k) =>
    l.findings.singleWhere((f) => f.kind == k);

void main() {
  test('a healthy read', () {
    final l = lens();
    expect(l.findings, isEmpty);
    expect(l.overall, HealthStatus.healthy);
  });

  test('not reachable after both legs, unit running: warning', () {
    final l = lens(
      leg: DbAccess.denied,
      version: null,
      connections: null,
      maxConnections: null,
      hitReads: null,
      missReads: null,
      readOnly: null,
    );
    final f = only(l, DbFindingKind.needsAccess);
    expect(f.level, DbFindingLevel.warning);
    expect(f.message, 'Needs database access');
    expect(l.overall, HealthStatus.warning);
  });

  test('denied with the unit state unknown: no finding', () {
    final l = lens(leg: DbAccess.denied, unitState: null, version: null);
    expect(kinds(l), isNot(contains(DbFindingKind.needsAccess)));
    expect(l.overall, HealthStatus.unknown);
  });

  test('unit not active: failed; transitional: none', () {
    final l = lens(unitState: 'failed', leg: DbAccess.denied, version: null);
    expect(only(l, DbFindingKind.unitNotActive).level, DbFindingLevel.failed);
    expect(kinds(l), isNot(contains(DbFindingKind.needsAccess)));
    expect(l.overall, HealthStatus.failed);
    expect(kinds(lens(unitState: 'activating')), isEmpty);
  });

  group('connections', () {
    test('>= 90% failed', () {
      final f = only(lens(connections: 90), DbFindingKind.connectionsHigh);
      expect(f.level, DbFindingLevel.failed);
      expect(f.subject, '90/100');
    });
    test('>= 75% warning', () {
      expect(
        only(lens(connections: 75), DbFindingKind.connectionsHigh).level,
        DbFindingLevel.warning,
      );
      expect(
        only(lens(connections: 89), DbFindingKind.connectionsHigh).level,
        DbFindingLevel.warning,
      );
    });
    test('below 75% or missing max: none', () {
      expect(kinds(lens(connections: 74)), isEmpty);
      expect(kinds(lens(connections: 99, maxConnections: null)), isEmpty);
      expect(kinds(lens(connections: 1, maxConnections: 0)), isEmpty);
    });
  });

  group('replication', () {
    test('IO thread stopped: failed', () {
      final l = lens(
        replica: const DbReplica(ioRunning: false, sqlRunning: true, lagSeconds: 0),
      );
      expect(only(l, DbFindingKind.replicaStopped).level, DbFindingLevel.failed);
    });
    test('SQL thread stopped: failed', () {
      final l = lens(
        replica: const DbReplica(ioRunning: true, sqlRunning: false),
      );
      expect(only(l, DbFindingKind.replicaStopped).level, DbFindingLevel.failed);
    });
    test('wal_receiver missing on a standby: failed', () {
      final l = lens(
        id: ServiceId.postgres,
        inRecovery: true,
        readOnly: null,
        replica: const DbReplica(isStandby: true, walReceiver: false, lagSeconds: 0),
      );
      expect(only(l, DbFindingKind.replicaStopped).level, DbFindingLevel.failed);
    });
    test('lag 300 failed, 30 warning, 29 none, unknown none', () {
      DbLens at(int? s) => lens(
        replica: DbReplica(ioRunning: true, sqlRunning: true, lagSeconds: s),
      );
      expect(only(at(300), DbFindingKind.replicaLag).level, DbFindingLevel.failed);
      expect(only(at(30), DbFindingKind.replicaLag).level, DbFindingLevel.warning);
      expect(kinds(at(29)), isEmpty);
      expect(kinds(at(null)), isEmpty);
    });
  });

  group('long queries', () {
    DbSession s(int secs, {String? command = 'Query', String? state}) => DbSession(
      id: 1,
      user: 'u',
      db: 'd',
      command: command,
      time: Duration(seconds: secs),
      state: state,
      query: 'SELECT 1',
    );
    test('a 300 s query: warning', () {
      final f = only(lens(sessions: [s(300)]), DbFindingKind.longQuery);
      expect(f.level, DbFindingLevel.warning);
    });
    test('299 s, or a long-lived daemon / replication thread: none', () {
      expect(kinds(lens(sessions: [s(299)])), isEmpty);
      expect(kinds(lens(sessions: [s(86400, command: 'Daemon')])), isEmpty);
      expect(kinds(lens(sessions: [s(86400, command: 'Connect')])), isEmpty);
    });
    test('MySQL 8 replica applier: system user, Query, no text: none', () {
      const applier = DbSession(
        id: 15,
        user: 'system user',
        command: 'Query',
        time: Duration(seconds: 86400),
        state: 'Replica has read all relay log; waiting for more updates',
      );
      expect(applier.runningQuery, isFalse);
      expect(kinds(lens(sessions: const [applier])), isEmpty);
      // No query text at all: not a running statement either.
      const noText = DbSession(
        id: 16,
        user: 'app',
        command: 'Query',
        time: Duration(seconds: 900),
      );
      expect(kinds(lens(sessions: const [noText])), isEmpty);
    });

    test('Postgres: active state counts, idle in transaction does not', () {
      DbLens pg(String state) => lens(
        id: ServiceId.postgres,
        sessions: [s(600, command: null, state: state)],
      );
      expect(kinds(pg('active')), {DbFindingKind.longQuery});
      expect(kinds(pg('idle in transaction')), isEmpty);
    });
  });

  group('hit ratio', () {
    test('89% after 1 h: warning', () {
      final f = only(
        lens(hitReads: 89, missReads: 11, uptime: const Duration(hours: 1)),
        DbFindingKind.lowHitRatio,
      );
      expect(f.level, DbFindingLevel.warning);
    });
    test('89% before 1 h, or uptime unknown: none', () {
      expect(
        kinds(
          lens(
            hitReads: 89,
            missReads: 11,
            uptime: const Duration(minutes: 59),
          ),
        ),
        isEmpty,
      );
      expect(kinds(lens(hitReads: 89, missReads: 11, uptime: null)), isEmpty);
    });
    test('no reads at all: no ratio, no finding', () {
      final l = lens(hitReads: 0, missReads: 0);
      expect(l.hitRatio, isNull);
      expect(kinds(l), isEmpty);
    });
  });

  group('facts', () {
    test('read_only is a fact, never healthy-green on its own', () {
      final l = lens(readOnly: true);
      expect(only(l, DbFindingKind.readOnly).level, DbFindingLevel.fact);
      // Facts do not change the overall: the read itself is healthy.
      expect(l.overall, HealthStatus.healthy);
    });
    test('in recovery is a fact', () {
      final l = lens(id: ServiceId.postgres, inRecovery: true, readOnly: null);
      expect(only(l, DbFindingKind.inRecovery).level, DbFindingLevel.fact);
    });
  });

  test('findings ordered failed, warning, fact', () {
    final l = lens(
      readOnly: true,
      connections: 80,
      replica: const DbReplica(ioRunning: false, sqlRunning: true),
    );
    expect(
      l.findings.map((f) => f.level).toList(),
      [DbFindingLevel.failed, DbFindingLevel.warning, DbFindingLevel.fact],
    );
    expect(l.overall, HealthStatus.failed);
  });

  test('no read and no finding: unknown', () {
    final l = lens(leg: null, version: null, unitState: null);
    expect(l.overall, HealthStatus.unknown);
  });

  test('engine per service', () {
    expect(dbEngineFor(ServiceId.mariadb), DbEngine.mysqlFamily);
    expect(dbEngineFor(ServiceId.mysql), DbEngine.mysqlFamily);
    expect(dbEngineFor(ServiceId.postgres), DbEngine.postgres);
  });
}
