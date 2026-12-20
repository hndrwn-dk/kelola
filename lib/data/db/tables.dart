import 'package:drift/drift.dart';

@DataClassName('HostRow')
class Hosts extends Table {
  TextColumn get id => text()();
  TextColumn get alias => text()();
  TextColumn get address => text()();
  IntColumn get port => integer().withDefault(const Constant(22))();
  TextColumn get username => text()();
  TextColumn get keyAlias => text()();
  TextColumn get jumpHostId => text().nullable()();
  BoolColumn get readOnly => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();
  TextColumn get note => text().nullable()();
  IntColumn get lastRttMs => integer().nullable()();
  TextColumn get attention => text().withDefault(const Constant('unknown'))();
  IntColumn get failedUnitCount => integer().nullable()();
  IntColumn get diskRootPercent => integer().nullable()();
  DateTimeColumn get attentionAt => dateTime().nullable()();
  DateTimeColumn get lastSeenAt => dateTime().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime().nullable()();
  BoolColumn get sudoNeedsPassword =>
      boolean().withDefault(const Constant(false))();
  BoolColumn get agentForward => boolean().withDefault(const Constant(false))();
  TextColumn get sshCertificate => text().nullable()();

  /// 'SHA256:…' of the device key this host last accepted. Null means unknown.
  /// Per phone: never put in a vault record, a backup or a handoff bundle.
  TextColumn get trustedKeyFp => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// M60.2: local log of key handoffs. Never exported, never in a snapshot.
@DataClassName('HandoffEventRow')
class HandoffEvents extends Table {
  TextColumn get id => text()(); // uuid v7
  DateTimeColumn get timestampUtc => dateTime()();
  TextColumn get role => text()(); // 'old' | 'new'
  TextColumn get peerLabel => text()(); // sanitized label, ≤ 32 chars
  TextColumn get peerKeyFp => text()(); // 'SHA256:…'
  TextColumn get hostId => text().nullable()(); // null for session-level rows
  TextColumn get action => text()(); // 'rollout' | 'verify' | 'revoke' | 'bundle'
  TextColumn get result => text()();
  TextColumn get errorExcerpt => text().nullable()(); // ≤ 200 chars

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('HostKeyRow')
class HostKeys extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get algorithm => text()();
  TextColumn get fingerprint => text()();
  DateTimeColumn get pinnedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {hostId};
}

@DataClassName('CachedFactsRow')
class CachedFacts extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get osId => text()();
  TextColumn get osVersionId => text()();
  TextColumn get prettyName => text().nullable()();
  TextColumn get initSystem => text()();
  IntColumn get systemdVersion => integer().nullable()();
  TextColumn get pkg => text()();
  TextColumn get fw => text()();
  BoolColumn get hasJournald => boolean()();
  BoolColumn get journalReadable => boolean()();
  TextColumn get journalAccess =>
      text().withDefault(const Constant('unknown'))();
  TextColumn get arch => text()();
  DateTimeColumn get discoveredAt => dateTime()();

  /// Comma-separated `HostFacts.runtimes` (docker, kubectl, k3s, …). Fleet
  /// reads cached facts only, so without this it never sees kubectl (M32).
  TextColumn get runtimes => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {hostId};
}

@DataClassName('RecentRow')
class Recents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get kind => text()();
  TextColumn get hostId => text()();
  TextColumn get label => text()();
  DateTimeColumn get viewedAt => dateTime()();
}

@DataClassName('PinRow')
class Pins extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get hostId => text()();
  TextColumn get kind => text()();
  TextColumn get label => text()();
  TextColumn get route => text()();
  IntColumn get sortOrder => integer()();
}

@DataClassName('AuditRow')
class AuditRecords extends Table {
  TextColumn get id => text()();
  DateTimeColumn get timestampUtc => dateTime()();
  TextColumn get hostId => text()();
  TextColumn get hostAlias => text()();
  TextColumn get remoteUser => text()();
  TextColumn get title => text().withDefault(const Constant(''))();
  TextColumn get command => text()();
  TextColumn get risk => text()();
  BoolColumn get usedSudo => boolean()();
  IntColumn get exitCode => integer().nullable()();
  IntColumn get durationMs => integer().withDefault(const Constant(0))();
  TextColumn get errorSummary => text().nullable()();
  TextColumn get appVersion => text()();
  TextColumn get closeReason => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('AppSettingsRow')
class AppSettings extends Table {
  IntColumn get id => integer()();
  TextColumn get lastHostId => text().nullable()();
  TextColumn get publicKeySpkiB64 => text().nullable()();
  TextColumn get keyBackend => text().nullable()();
  BoolColumn get widgetEnabled =>
      boolean().withDefault(const Constant(false))();
  TextColumn get llmProvider => text().withDefault(const Constant('none'))();

  /// Legacy shared fields — no longer written; kept for migration from < 11.
  TextColumn get llmBaseUrl => text().nullable()();
  TextColumn get llmApiKey => text().nullable()();
  TextColumn get llmModel => text().nullable()();
  TextColumn get llmOllamaBaseUrl => text().nullable()();
  TextColumn get llmOllamaModel => text().nullable()();
  TextColumn get llmOpenaiBaseUrl => text().nullable()();
  TextColumn get llmOpenaiApiKey => text().nullable()();
  TextColumn get llmOpenaiModel => text().nullable()();
  IntColumn get tunnelIdleMinutes =>
      integer().withDefault(const Constant(10))();

  /// True after the snippet library has been seeded once. Stops an empty
  /// table from resurrecting starters the user deleted.
  BoolColumn get snippetLibraryReady =>
      boolean().withDefault(const Constant(false))();

  /// Seconds of background before the inventory re-locks.
  /// `0` off, `-1` immediately, `60` / `300` / `900` otherwise.
  IntColumn get appLockTimeoutSec => integer().withDefault(const Constant(0))();

  /// Lets screenshots through while App lock is on. Stays on this phone;
  /// never in a vault blob.
  BoolColumn get allowScreenshots =>
      boolean().withDefault(const Constant(false))();

  /// Days to keep non-bookmarked session logs. 7 / 14 / 30 / 90.
  IntColumn get sessionLogRetentionDays =>
      integer().withDefault(const Constant(14))();

  BoolColumn get fleetWatchEnabled =>
      boolean().withDefault(const Constant(false))();
  IntColumn get fleetWatchDiskPercent =>
      integer().withDefault(const Constant(90))();
  IntColumn get fleetWatchMemPercent =>
      integer().withDefault(const Constant(90))();
  IntColumn get fleetWatchFailedUnits =>
      integer().withDefault(const Constant(1))();
  IntColumn get fleetWatchContainers =>
      integer().withDefault(const Constant(1))();
  BoolColumn get fleetWatchReboot =>
      boolean().withDefault(const Constant(true))();
  DateTimeColumn get fleetWatchLastTickAt => dateTime().nullable()();
  TextColumn get deviceId => text().nullable()();
  BoolColumn get vaultIncludeSecrets =>
      boolean().withDefault(const Constant(false))();

  /// Last versionName whose What's new card was closed (or skipped on first
  /// run). Empty for builds that predate the card, so upgraders still see it.
  TextColumn get seenVersion => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SearchIndexRow')
class SearchIndexCache extends Table {
  @override
  String get tableName => 'search_index';

  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get kind => text()();
  TextColumn get name => text()();
  DateTimeColumn get indexedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, kind, name};
}

@DataClassName('SnippetRow')
class Snippets extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get template => text()();
  BoolColumn get starter => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();
  TextColumn get hostId => text().nullable()();
  TextColumn get tag => text().nullable()();
  BoolColumn get startup => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('HostTagRow')
class HostTags extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get tag => text()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, tag};
}

@DataClassName('FleetCacheRow')
class FleetCache extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  BoolColumn get reachable => boolean()();
  RealColumn get load1 => real()();
  IntColumn get diskRootPercent => integer()();
  IntColumn get failedUnitCount => integer()();
  IntColumn get pendingUpdates => integer()();
  DateTimeColumn get fetchedAt => dateTime()();
  IntColumn get nprocCores => integer().nullable()();
  IntColumn get memPercent => integer().withDefault(const Constant(0))();
  TextColumn get highDiskJson => text().withDefault(const Constant('[]'))();
  IntColumn get securityUpdates => integer().withDefault(const Constant(0))();
  IntColumn get containersDown => integer().withDefault(const Constant(0))();
  IntColumn get containersUnhealthy =>
      integer().withDefault(const Constant(0))();
  IntColumn get uptimeSeconds => integer().withDefault(const Constant(0))();
  BoolColumn get rebootRequired =>
      boolean().withDefault(const Constant(false))();

  /// M32 `FleetK8sSummary` as JSON; empty = host has no kubectl.
  TextColumn get k8sJson => text().withDefault(const Constant(''))();

  @override
  Set<Column<Object>> get primaryKey => {hostId};
}

@DataClassName('TunnelTargetRow')
class TunnelTargets extends Table {
  TextColumn get id => text()();
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get label => text()();
  TextColumn get remoteHost => text()();
  IntColumn get remotePort => integer()();
  TextColumn get scheme => text()(); // 'http' | 'https' — never int enum
  TextColumn get path => text().withDefault(const Constant(''))();
  TextColumn get kind => text().withDefault(const Constant('local'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('CommandHistoryRow')
class CommandHistory extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get command => text()();
  DateTimeColumn get usedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, command};
}

@DataClassName('SessionLogRow')
class SessionLogs extends Table {
  TextColumn get id => text()();
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get kind => text().withDefault(const Constant('command'))();
  TextColumn get title => text()();
  TextColumn get body => text()();
  DateTimeColumn get createdAt => dateTime()();
  BoolColumn get bookmarked => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('FleetWatchStateRow')
class FleetWatchState extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get fingerprint => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {hostId};
}

@DataClassName('JournalBookmarkRow')
class JournalBookmarks extends Table {
  TextColumn get id => text()();
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get label => text()();
  TextColumn get unit => text().nullable()();
  TextColumn get query => text().withDefault(const Constant(''))();
  TextColumn get scope => text().withDefault(const Constant('all'))();
  IntColumn get priority => integer().nullable()();
  BoolColumn get lastHour => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('EnvVarRow')
class EnvVars extends Table {
  TextColumn get id => text()();
  TextColumn get scope => text()();
  TextColumn get scopeId => text()();
  TextColumn get name => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('VaultTombstoneRow')
class VaultTombstones extends Table {
  TextColumn get id => text()();
  TextColumn get kind => text()();
  DateTimeColumn get deletedAt => dateTime()();
  TextColumn get deviceId => text()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('PackageListCacheRow')
class PackageListCache extends Table {
  TextColumn get hostId => text().references(Hosts, #id)();
  TextColumn get snapshotJson => text()();
  DateTimeColumn get fetchedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {hostId};
}
