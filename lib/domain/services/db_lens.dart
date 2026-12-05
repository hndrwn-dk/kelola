import 'lens_memo.dart';
import 'service_catalog.dart';
import 'web_lens.dart' show HealthStatus;

/// M53 §8: database lens data model (MariaDB / MySQL, PostgreSQL), with the
/// §8d severity table in [DbLens.findings].

enum DbEngine { mysqlFamily, postgres }

/// The client family for a database service. Only [ServiceId.mariadb],
/// [ServiceId.mysql] and [ServiceId.postgres] have one; anything else is a
/// programming error.
DbEngine dbEngineFor(ServiceId id) => switch (id) {
  ServiceId.mariadb || ServiceId.mysql => DbEngine.mysqlFamily,
  ServiceId.postgres => DbEngine.postgres,
  _ => throw ArgumentError.value(id, 'id', 'not a database service'),
};

enum DbLensSection { version, connections, sessions, replication, sizes, cache }

/// One non-idle session (MySQL processlist row, `pg_stat_activity` row).
class DbSession {
  const DbSession({
    required this.id,
    this.user,
    this.db,
    this.command,
    this.time = Duration.zero,
    this.state,
    this.query,
  });

  final int id;
  final String? user;
  final String? db;

  /// MySQL `COMMAND` (`Query`, `Daemon`, ...); null on PostgreSQL.
  final String? command;

  /// MySQL `TIME`; PostgreSQL time since `query_start`.
  final Duration time;
  final String? state;

  /// At most 120 characters (cut in the SQL), one line.
  final String? query;

  /// Whether this session is running a statement now (MySQL `Query` with
  /// query text, PostgreSQL `active`). Replication and daemon threads never
  /// are: MySQL 8's replica applier is `system user` / `Query` with no text
  /// and a TIME counting since the last event.
  bool get runningQuery => command != null
      ? command == 'Query' && query != null && user != 'system user'
      : state == 'active';
}

/// This server as a replica. MySQL fills [ioRunning] / [sqlRunning];
/// PostgreSQL a standby ([isStandby]) fills [walReceiver].
class DbReplica {
  const DbReplica({
    this.ioRunning,
    this.sqlRunning,
    this.lagSeconds,
    this.isStandby = false,
    this.walReceiver,
  });

  final bool? ioRunning;
  final bool? sqlRunning;

  /// null = unknown (MySQL `NULL` while a thread is stopped).
  final int? lagSeconds;

  /// PostgreSQL: in recovery.
  final bool isStandby;

  /// PostgreSQL: a `pg_stat_wal_receiver` row exists.
  final bool? walReceiver;
}

enum DbFindingLevel { failed, warning, fact }

/// Which §8d row produced a finding; screens branch on this, never on copy.
enum DbFindingKind {
  needsAccess,
  unitNotActive,
  connectionsHigh,
  replicaStopped,
  replicaLag,
  longQuery,
  lowHitRatio,
  readOnly,
  inRecovery,
}

class DbFinding {
  const DbFinding({
    required this.kind,
    required this.level,
    required this.message,
    this.subject,
  });

  final DbFindingKind kind;
  final DbFindingLevel level;
  final String message;
  final String? subject;
}

/// [DbLens.sectionErrors] when no leg reached the database.
const dbNeedsAccess = 'Needs database access';

/// The sudo leg had no temporary directory for its output (`@leg=error`):
/// nothing was read, and nothing says access is missing.
const dbTempFileError = 'Could not read the database (temporary file)';

/// The service runs in a container (Decision 6).
const dbInContainer = 'in a container · lens not available yet';

/// The section's marker never arrived (cut stream, no output).
const dbNotRead = 'Not read';

/// The statement ran but returned nothing usable.
const dbNotAvailable = 'Not available';

/// MySQL: both `SHOW REPLICA STATUS` and `SHOW SLAVE STATUS` failed, so
/// whether this server is a replica is unknown.
const dbReplicationDenied =
    'Could not read replication status '
    '(needs REPLICATION CLIENT or SLAVE MONITOR)';

class DbLens {
  DbLens({
    required this.id,
    required this.readAt,
    this.leg,
    this.sudoRefused = false,
    this.sudoMissing = false,
    this.unitState,
    this.version,
    this.uptime,
    this.connections,
    this.maxConnections,
    this.readOnly,
    this.inRecovery,
    this.sessions = const [],
    this.replica,
    this.downstreamReplicas,
    this.sizes = const [],
    this.hitReads,
    this.missReads,
    this.deadlocks,
    this.sectionErrors = const {},
  });

  final ServiceId id;

  /// The access leg that answered; `denied` when none did; null when the
  /// lens did not run (a container) or printed nothing.
  final DbAccess? leg;

  /// With [leg] `denied`: true when `sudo -n` itself refused (Enable Kelola
  /// sudo would help); false when sudo ran and the database refused root, or
  /// the sudo leg was not allowed.
  final bool sudoRefused;

  /// With [leg] `denied`: the host has no `sudo` at all, so neither Enable
  /// Kelola sudo nor the sudo leg can help (E4).
  final bool sudoMissing;

  /// The unit's state from detection (`active`, `failed`, ...); null =
  /// unknown.
  final String? unitState;
  final String? version;
  final Duration? uptime;
  final int? connections;
  final int? maxConnections;

  /// MySQL `read_only`; null on PostgreSQL.
  final bool? readOnly;

  /// PostgreSQL `pg_is_in_recovery()`; null on MySQL.
  final bool? inRecovery;
  final List<DbSession> sessions;

  /// This server as a replica; null when it is not one (or unknown).
  final DbReplica? replica;

  /// PostgreSQL: standbys streaming from this server (`pg_stat_replication`).
  final int? downstreamReplicas;

  /// Largest first, at most 10.
  final List<({String name, int bytes})> sizes;

  /// Buffer pool / shared buffer reads served from memory and from disk.
  final int? hitReads;
  final int? missReads;

  /// PostgreSQL `pg_stat_database` deadlocks since stats reset.
  final int? deadlocks;
  final Map<DbLensSection, String> sectionErrors;
  final DateTime readAt;

  /// 0..1; null when there were no reads.
  double? get hitRatio {
    final h = hitReads;
    final m = missReads;
    if (h == null || m == null || h < 0 || m < 0 || h + m == 0) return null;
    return h / (h + m);
  }

  bool get _reached => leg == DbAccess.plain || leg == DbAccess.sudo;

  /// Whether this server is a replica / standby: null when unknown (no leg,
  /// or the replication section is an error). Never read "primary" from a
  /// null [replica] alone.
  bool? get isReplica {
    if (replica != null) return true;
    if (!_reached || sectionErrors.containsKey(DbLensSection.replication)) {
      return null;
    }
    return false;
  }

  /// Worst finding (facts never count). Healthy only when a leg answered
  /// with a version; otherwise [HealthStatus.unknown].
  HealthStatus get overall {
    final all = findings;
    if (all.any((f) => f.level == DbFindingLevel.failed)) {
      return HealthStatus.failed;
    }
    if (all.any((f) => f.level == DbFindingLevel.warning)) {
      return HealthStatus.warning;
    }
    if (_transitionalStates.contains(unitState)) return HealthStatus.unknown;
    return _reached && version != null
        ? HealthStatus.healthy
        : HealthStatus.unknown;
  }

  /// Spec §8d, ordered failed, warning, fact. A row whose input is missing
  /// gives no finding.
  List<DbFinding> get findings {
    final failed = <DbFinding>[];
    final warning = <DbFinding>[];
    final facts = <DbFinding>[];

    final state = unitState;
    final unitRunning = state != null && _runningStates.contains(state);
    if (state != null &&
        !unitRunning &&
        !_transitionalStates.contains(state)) {
      failed.add(
        DbFinding(
          kind: DbFindingKind.unitNotActive,
          level: DbFindingLevel.failed,
          message: 'Service not active',
          subject: state,
        ),
      );
    }

    if (leg == DbAccess.denied && unitRunning) {
      warning.add(
        const DbFinding(
          kind: DbFindingKind.needsAccess,
          level: DbFindingLevel.warning,
          message: dbNeedsAccess,
        ),
      );
    }

    final c = connections;
    final max = maxConnections;
    if (c != null && max != null && max > 0 && c >= 0) {
      final level = c * 100 >= max * 90
          ? DbFindingLevel.failed
          : c * 100 >= max * 75
          ? DbFindingLevel.warning
          : null;
      if (level != null) {
        (level == DbFindingLevel.failed ? failed : warning).add(
          DbFinding(
            kind: DbFindingKind.connectionsHigh,
            level: level,
            message: 'Connections near the limit',
            subject: '$c/$max',
          ),
        );
      }
    }

    final r = replica;
    if (r != null) {
      final stopped = <String>[
        if (r.ioRunning == false) 'IO thread',
        if (r.sqlRunning == false) 'SQL thread',
        if (r.isStandby && r.walReceiver == false) 'WAL receiver',
      ];
      if (stopped.isNotEmpty) {
        failed.add(
          DbFinding(
            kind: DbFindingKind.replicaStopped,
            level: DbFindingLevel.failed,
            message: 'Replication not running',
            subject: stopped.join(', '),
          ),
        );
      }
      final lag = r.lagSeconds;
      if (lag != null && lag >= 30) {
        final level = lag >= 300 ? DbFindingLevel.failed : DbFindingLevel.warning;
        (level == DbFindingLevel.failed ? failed : warning).add(
          DbFinding(
            kind: DbFindingKind.replicaLag,
            level: level,
            message: 'Replica ${lag}s behind',
            subject: '${lag}s',
          ),
        );
      }
    }

    final long = [
      for (final s in sessions)
        if (s.runningQuery && s.time >= const Duration(seconds: 300)) s,
    ];
    if (long.isNotEmpty) {
      final worst = long.reduce((a, b) => b.time > a.time ? b : a);
      warning.add(
        DbFinding(
          kind: DbFindingKind.longQuery,
          level: DbFindingLevel.warning,
          message: long.length == 1
              ? 'A query has run over 5 minutes'
              : '${long.length} queries have run over 5 minutes',
          subject: '${worst.id}',
        ),
      );
    }

    final ratio = hitRatio;
    final up = uptime;
    if (ratio != null &&
        up != null &&
        up >= const Duration(hours: 1) &&
        ratio < 0.9) {
      warning.add(
        DbFinding(
          kind: DbFindingKind.lowHitRatio,
          level: DbFindingLevel.warning,
          message: 'Cache hit ratio below 90%',
          subject: '${(ratio * 100).toStringAsFixed(1)}%',
        ),
      );
    }

    if (readOnly == true) {
      facts.add(
        const DbFinding(
          kind: DbFindingKind.readOnly,
          level: DbFindingLevel.fact,
          message: 'read_only=ON',
        ),
      );
    }
    if (inRecovery == true) {
      facts.add(
        const DbFinding(
          kind: DbFindingKind.inRecovery,
          level: DbFindingLevel.fact,
          message: 'In recovery (standby)',
        ),
      );
    }

    return [...failed, ...warning, ...facts];
  }
}

const _runningStates = {'active', 'refreshing', 'started', 'running'};

/// systemd on the way up or mid-reload: no finding either way.
const _transitionalStates = {'activating', 'reloading'};
