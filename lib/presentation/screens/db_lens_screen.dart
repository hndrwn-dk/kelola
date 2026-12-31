import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_format.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/host_facts_probe.dart';
import 'package:kelola/domain/probes/sudo_flavor_probe.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/presentation/host_session.dart';
import 'package:kelola/presentation/screens/web_lens_screen.dart'
    show webLensTitle;
import 'package:kelola/presentation/widgets/enable_kelola_sudo_flow.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// Sessions at or over this age count as long (the `LONG` pill).
const dbLongSession = Duration(seconds: 60);

const dbTryAgainLabel = 'Try again with sudo';
const dbEnableSudoLabel = 'Enable Kelola sudo';

/// The retry for a service without a sudo leg (MariaDB, Oracle MySQL).
const dbTryAgainPlainLabel = 'Try again';

/// Oracle MySQL has no sudo leg ([dbHasSudoLeg]).
const dbMysqlLoginOnlyCopy =
    "Kelola reads MySQL only through your login's own access.";

/// MariaDB has no sudo leg ([dbHasSudoLeg]).
const dbMariadbLoginOnlyCopy =
    "Kelola reads MariaDB only through your login's own access.";

/// C4: no database sudo line on sudo-rs or an unknown sudo (Decision 2).
const dbSudoRsCopy = 'Database rules need classic sudo; use the setup SQL.';

/// Shown instead of Enable on a read-only host.
const dbReadOnlyNoGrantCopy =
    'This host is read-only in Kelola, so no sudo rule is offered.';

/// E4: whether Enable Kelola sudo could help a `denied` read: sudo refused
/// (no line yet), or sudo was not tried (a cached `denied`). Not when sudo
/// ran and the database refused root, nor on a host without sudo.
bool dbSudoLineMayHelp(DbLens l, {required bool sudoTried}) =>
    l.leg == DbAccess.denied &&
    !l.sudoMissing &&
    (l.sudoRefused || !sudoTried);

/// Whether the `sudo -n` leg may run: a cached `denied` never tries sudo on
/// its own; pull-to-refresh and "Try again with sudo" ([userAsked]) do.
bool dbAllowSudo({required DbAccess? cached, required bool userAsked}) =>
    cached != DbAccess.denied || userAsked;

/// The same login rule as the sudoers grant lines; anything else gets the
/// placeholder so no host-chosen text lands in SQL the user copies.
final _sqlLogin = RegExp(r'^[a-zA-Z_][a-zA-Z0-9_.-]*$');

const dbLoginPlaceholder = '<your-login>';

/// Decision 3: the SQL a database admin runs so [login] can read the lens
/// with the plain leg. Kelola never runs it. MariaDB's `SLAVE MONITOR` is a
/// separate line (C1): servers before 10.5.9 reject the privilege name. A
/// MySQL service whose [versionHint] says MariaDB gets the MariaDB text.
String dbSetupSql(ServiceId id, String login, {String? versionHint}) {
  final who = _sqlLogin.hasMatch(login) ? login : dbLoginPlaceholder;
  final mariadb =
      id == ServiceId.mariadb ||
      (versionHint?.toLowerCase().contains('mariadb') ?? false);
  if (id == ServiceId.postgres) {
    return 'CREATE ROLE "$who" LOGIN;\nGRANT pg_monitor TO "$who";';
  }
  final user = "'$who'@'localhost'";
  if (mariadb) {
    return [
      'CREATE USER $user IDENTIFIED VIA unix_socket;',
      'GRANT PROCESS, REPLICATION CLIENT ON *.* TO $user;',
      '-- MariaDB 10.5.9 and later',
      'GRANT SLAVE MONITOR ON *.* TO $user;',
    ].join('\n');
  }
  return [
    'CREATE USER $user IDENTIFIED WITH auth_socket;',
    'GRANT PROCESS, REPLICATION CLIENT ON *.* TO $user;',
  ].join('\n');
}

/// C1: what the setup SQL does and does not show.
String dbSetupNotes(ServiceId id) {
  final monitor = id == ServiceId.postgres ? 'pg_monitor' : 'PROCESS';
  return 'Schema sizes show only schemas this user can see. Without '
      "$monitor, only this login's own sessions are listed.";
}

/// The database read line for [service] (Decision 2), or null when none can
/// be offered: no host [facts] yet, a container, sudo-rs or an unknown
/// [flavor], an unsafe login, or a client outside the system directories.
/// The Enable flow folds these lines in (Task 11).
List<String>? dbReadGrantFor({
  required Host host,
  required DetectedService service,
  required HostFacts? facts,
  required SudoFlavor? flavor,
}) => dbReadGrant(
  host: host,
  service: service,
  facts: facts,
  flavor: flavor,
)?.lines;

/// [dbReadGrantFor] as the grant the Enable flow writes.
WebSudoersGrant? dbReadGrant({
  required Host host,
  required DetectedService service,
  required HostFacts? facts,
  required SudoFlavor? flavor,
}) {
  if (facts == null || service.inContainer) return null;
  return WebSudoersGrant.tryCreate(
    user: host.username,
    id: service.id,
    binaries: service.binaries,
    flavor: flavor,
  );
}

/// Connections stat: `42/151`; `unknown` when not read.
String dbConnectionsValue(DbLens l) {
  final c = l.connections;
  if (c == null) return 'unknown';
  final max = l.maxConnections;
  return max == null ? '$c' : '$c/$max';
}

/// Replication stat (C2): `lag 2s` or `standby` for a replica, `primary`
/// only when standbys are seen streaming from it, `n/a` when it is neither,
/// and `unknown` when the replication section could not be read. Never
/// `primary` from missing data.
String dbReplicationValue(DbLens l) {
  final replica = l.isReplica;
  if (replica == null) return 'unknown';
  if (replica) {
    final lag = l.replica?.lagSeconds;
    return lag != null ? 'lag ${lag}s' : 'standby';
  }
  final down = l.downstreamReplicas;
  return down != null && down > 0 ? 'primary' : 'n/a';
}

/// Hit ratio stat: `99.2%`; `unknown` when there were no reads.
String dbHitRatioValue(DbLens l) {
  final r = l.hitRatio;
  return r == null ? 'unknown' : '${(r * 100).toStringAsFixed(1)}%';
}

enum DbSessionFilter { all, active, long }

/// ACTIVE: MySQL command not `Sleep`, PostgreSQL state not `idle`. LONG: at
/// least [dbLongSession].
List<DbSession> filterDbSessions(List<DbSession> s, DbSessionFilter f) =>
    switch (f) {
      DbSessionFilter.all => List.of(s),
      DbSessionFilter.active => [
        for (final x in s)
          if (_sessionActive(x)) x,
      ],
      DbSessionFilter.long => [
        for (final x in s)
          if (x.time >= dbLongSession) x,
      ],
    };

bool _sessionActive(DbSession s) {
  final command = s.command;
  if (command != null) return command != 'Sleep';
  return s.state != 'idle';
}

String dbSessionFilterLabel(DbSessionFilter f) => f.name;

String dbSessionEmptyCopy(DbSessionFilter f) => switch (f) {
  DbSessionFilter.all => 'No sessions.',
  DbSessionFilter.active => 'No active sessions.',
  DbSessionFilter.long => 'No sessions running 60 s or more.',
};

/// `45s`, `3m 12s`, `2h 5m`, `4d 1h`.
String dbDurationLabel(Duration d) {
  if (d.inMinutes < 1) return '${d.inSeconds}s';
  if (d.inHours < 1) return '${d.inMinutes}m ${d.inSeconds % 60}s';
  if (d.inDays < 1) return '${d.inHours}h ${d.inMinutes % 60}m';
  return '${d.inDays}d ${d.inHours % 24}h';
}

/// C3: why the database could not be read, by what the sudo leg said.
String dbNeedsAccessBody({
  required ServiceId id,
  required bool sudoTried,
  required bool sudoRefused,
  bool sudoMissing = false,
}) {
  final label = descriptorFor(id).label;
  final lead =
      'Kelola could not sign in to $label as your login (client config, '
      'peer or socket auth).';
  final why = !dbHasSudoLeg(id)
      ? ' ${id == ServiceId.mariadb ? dbMariadbLoginOnlyCopy : dbMysqlLoginOnlyCopy}'
      : sudoMissing
      ? ' sudo is not installed on this host.'
      : sudoRefused
      ? ' sudo asked for a password, and Kelola never prompts for one.'
      : sudoTried
      ? ' Through sudo, the database refused the root socket login.'
      : ' Sudo was not tried, because the last read was denied.';
  return '$lead$why Kelola never stores a database password. A database '
      'admin can give your login read access with this SQL:';
}

/// The systemd-style state the §8d severity reads, from detection.
String? _unitState(ServiceState s) => switch (s) {
  ServiceState.running => 'active',
  ServiceState.failed => 'failed',
  ServiceState.stopped => 'inactive',
  ServiceState.installed || ServiceState.paused => null,
};

/// M53 §8: the database lens (MariaDB / MySQL, PostgreSQL). One
/// [DbLensProbe] read; pull to refresh re-reads and may try the sudo leg.
class DbLensScreen extends ConsumerStatefulWidget {
  const DbLensScreen({super.key, required this.hostId, required this.service});

  final String hostId;
  final DetectedService service;

  @override
  ConsumerState<DbLensScreen> createState() => _DbLensScreenState();
}

class _DbLensScreenState extends ConsumerState<DbLensScreen> {
  Host? _host;
  HostFacts? _facts;
  DbLens? _lens;
  String? _error;
  bool _busy = true;
  DbSessionFilter _filter = DbSessionFilter.all;

  /// Whether the last read allowed the sudo leg.
  bool _sudoTried = false;

  /// Read only on a writable host when a sudo line could help
  /// ([dbSudoLineMayHelp]).
  SudoFlavor? _flavor;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool userAsked = false}) async {
    if (widget.service.inContainer) {
      // Decision 6: no lens inside a container yet; nothing runs.
      setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = ref.read(hostRepositoryProvider);
      final host = await repo.get(widget.hostId);
      if (host == null) {
        if (mounted) setState(() => _error = 'Host missing');
        return;
      }
      await ref.read(enrollmentProvider.notifier).ensureKey();
      if (!mounted) return;
      var facts = _facts ?? await repo.facts(host.id);
      if (!mounted) return;
      facts ??= await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: const HostFactsProbe(),
      );
      if (!mounted) return;
      _host = host;
      _facts = facts;
      final cached = await _cachedLeg(host);
      if (!mounted) return;
      final allowSudo = dbAllowSudo(cached: cached, userAsked: userAsked);
      final lens = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: DbLensProbe(
          id: widget.service.id,
          binaries: widget.service.binaries,
          allowSudo: allowSudo,
          unitState: _unitState(widget.service.state),
        ),
        facts: facts,
      );
      if (!mounted) return;
      setState(() {
        _lens = lens;
        _sudoTried = allowSudo;
        _flavor = null;
      });
      final leg = lens.leg;
      if (leg != null) await _rememberLeg(host, leg);
      if (!host.readOnly &&
          dbHasSudoLeg(widget.service.id) &&
          dbSudoLineMayHelp(lens, sudoTried: allowSudo)) {
        final flavor = await _readFlavor(host, facts);
        if (mounted) setState(() => _flavor = flavor);
      }
    } catch (e) {
      if (mounted) setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The leg that worked last time; null when unknown or the memo cannot
  /// be read (sudo may then run, as on a first open).
  Future<DbAccess?> _cachedLeg(Host host) async {
    try {
      final store = await ref.read(serviceLensStoreProvider.future);
      return (await store.readMemo(host.id))?.dbAccess[widget.service.id];
    } catch (_) {
      return null;
    }
  }

  /// Cache only: a store failure changes nothing.
  Future<void> _rememberLeg(Host host, DbAccess leg) async {
    try {
      final store = await ref.read(serviceLensStoreProvider.future);
      await store.updateMemo(
        host.id,
        (m) => m.copyWith(dbAccess: {...m.dbAccess, widget.service.id: leg}),
      );
    } catch (_) {
      // Cache only.
    }
  }

  Future<SudoFlavor> _readFlavor(Host host, HostFacts? facts) async {
    try {
      return await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        facts: facts,
        probe: const SudoFlavorProbe(),
      );
    } catch (_) {
      return const UnknownSudo();
    }
  }

  Future<void> _tryAgainWithSudo() async {
    if (_busy) return;
    await _load(userAsked: true);
  }

  /// One-tap Enable Kelola sudo; then the lens is read again with sudo.
  Future<void> _enableSudo() async {
    final host = _host;
    if (host == null || _busy) return;
    final ok = await runEnableKelolaSudoFlow(
      context: context,
      ref: ref,
      host: host,
      facts: _facts,
      webService: widget.service,
    );
    if (ok && mounted) await _load(userAsked: true);
  }

  String get _title => webLensTitle(widget.service);

  @override
  Widget build(BuildContext context) {
    final lens = _lens;
    final now = DateTime.now().toUtc();
    final c = context.kc;
    return KelolaPage(
      title: _title,
      busy: _busy,
      bar: KelolaHostAppBar(
        hostAlias: watchedHostAlias(ref, widget.hostId),
        title: _title,
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(userAsked: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: kelolaScrollPadding(context),
          children: [
            if (widget.service.inContainer)
              Text(
                dbInContainer,
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            if (_error != null) ...[
              KelolaError(message: _error!, sudoUser: _host?.username),
              const SizedBox(height: 12),
            ],
            if (lens != null)
              ..._lensBody(context, lens, now)
            else if (_busy)
              const SizedBox(height: 48),
          ],
        ),
      ),
    );
  }

  List<Widget> _lensBody(BuildContext context, DbLens l, DateTime now) {
    final c = context.kc;
    final findings = l.findings;
    final facts = [
      for (final f in findings)
        if (f.level == DbFindingLevel.fact) f,
    ];
    final stale = now.difference(l.readAt.toUtc()) > Host.attentionFreshFor;
    final denied = l.leg == DbAccess.denied;
    final shown = <String>{};
    return [
      Row(
        children: [
          Text('OVERVIEW', style: _slabStyle(c)),
          const Spacer(),
          Text(
            'read ${Host.ageLabel(l.readAt, now: now)}',
            style: KelolaType.mono(
              color: stale ? c.forHealth(HealthStatus.warning) : c.dim,
              size: 8.5,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
      const SizedBox(height: 8),
      _band(c, l, findings),
      if (denied) ...[
        const SizedBox(height: 12),
        ..._needsAccess(context, l),
      ] else ...[
        for (final s in const [
          DbLensSection.version,
          DbLensSection.connections,
          DbLensSection.cache,
        ])
          if (l.sectionErrors[s] case final e? when shown.add(e))
            _sectionError(c, e),
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 8),
          for (final f in facts) _factRow(c, f),
        ],
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: StatCard(
                label: 'Connections',
                value: dbConnectionsValue(l),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: StatCard(
                label: 'Replication',
                value: dbReplicationValue(l),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: StatCard(label: 'Hit ratio', value: dbHitRatioValue(l)),
            ),
          ],
        ),
        if (l.sectionErrors[DbLensSection.replication] case final e?)
          _sectionError(c, e),
        const SizedBox(height: 14),
        ..._sessionSection(context, l),
        const SizedBox(height: 14),
        ..._sizesSection(c, l),
      ],
    ];
  }

  /// The `Needs database access` view (C3, C4): the setup SQL to copy, the
  /// sudo retry, and Enable Kelola sudo when a line can be offered.
  List<Widget> _needsAccess(BuildContext context, DbLens l) {
    final c = context.kc;
    final host = _host;
    final id = widget.service.id;
    final login = host?.username ?? '';
    final refused = l.sudoRefused;
    // No sudo leg (MariaDB, Oracle MySQL): no sudo line, no sudo retry.
    final sudoLeg = dbHasSudoLeg(id);
    final mayHelp = sudoLeg && dbSudoLineMayHelp(l, sudoTried: _sudoTried);
    final flavor = _flavor;
    final lines = host == null || !mayHelp || host.readOnly
        ? null
        : dbReadGrantFor(
            host: host,
            service: widget.service,
            facts: _facts,
            flavor: flavor,
          );
    final canEnable = lines != null && lines.isNotEmpty;
    final classicMissing =
        mayHelp &&
        host != null &&
        !host.readOnly &&
        flavor != null &&
        flavor is! ClassicSudo;
    return [
      ActionableError(
        title: dbNeedsAccess,
        body: dbNeedsAccessBody(
          id: id,
          sudoTried: _sudoTried,
          sudoRefused: refused,
          sudoMissing: l.sudoMissing,
        ),
        snippet: dbSetupSql(
          id,
          login,
          versionHint: l.version ?? widget.service.version,
        ),
      ),
      const SizedBox(height: 6),
      Text(dbSetupNotes(id), style: KelolaType.body(color: c.muted, size: 12)),
      if (classicMissing) ...[
        const SizedBox(height: 6),
        Text(dbSudoRsCopy, style: KelolaType.body(color: c.muted, size: 12)),
      ],
      if (mayHelp && host != null && host.readOnly) ...[
        const SizedBox(height: 6),
        Text(
          dbReadOnlyNoGrantCopy,
          style: KelolaType.body(color: c.muted, size: 12),
        ),
      ],
      const SizedBox(height: 14),
      Text('ACTIONS', style: _slabStyle(c)),
      const SizedBox(height: 8),
      if (canEnable) ...[
        ServiceRow(
          risk: RiskLevel.mutate,
          name: dbEnableSudoLabel,
          // The flow writes kelola (its groups) and adds these lines to
          // kelola-web.
          meta: kelolaSudoersPath,
          detail:
              'Adds ${lines.length} exact read-only lines, one per client '
              'call, in kelola-web.',
          onTap: _busy ? null : _enableSudo,
        ),
        const SizedBox(height: 6),
      ],
      if (sudoLeg)
        ServiceRow(
          risk: RiskLevel.read,
          name: dbTryAgainLabel,
          meta: 'sudo -n -u postgres',
          detail: 'Reads the database through sudo socket auth.',
          onTap: _busy ? null : _tryAgainWithSudo,
        )
      else
        ServiceRow(
          risk: RiskLevel.read,
          name: dbTryAgainPlainLabel,
          meta: 'login access',
          detail:
              "Reads ${descriptorFor(id).label} through your login's own "
              'access.',
          onTap: _busy ? null : _tryAgainWithSudo,
        ),
    ];
  }

  Widget _band(KelolaColors c, DbLens l, List<DbFinding> findings) {
    final alarms = [
      for (final f in findings)
        if (f.level == DbFindingLevel.failed) f,
      for (final f in findings)
        if (f.level == DbFindingLevel.warning) f,
    ];
    final worst = alarms.isEmpty ? null : alarms.first;
    final up = l.uptime;
    final ok = l.version == null
        ? 'Not read'
        : up == null
        ? 'Running'
        : 'Running · up ${dbDurationLabel(up)}';
    return RiskBand.forHealth(
      status: l.overall,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            worst?.message ?? ok,
            style: KelolaType.display(color: c.text, size: 14),
          ),
          if (worst?.subject != null) ...[
            const SizedBox(height: 2),
            Text(
              worst!.subject!,
              style: KelolaType.mono(color: c.muted, size: 10.5),
            ),
          ],
          if (l.version != null) ...[
            const SizedBox(height: 2),
            Text(
              l.version!,
              style: KelolaType.mono(color: c.dim, size: 10),
            ),
          ],
          for (final f in alarms.skip(1)) ...[
            const SizedBox(height: 6),
            Text(f.message, style: KelolaType.body(color: c.muted, size: 12)),
            if (f.subject != null)
              Text(
                f.subject!,
                style: KelolaType.mono(color: c.dim, size: 10),
              ),
          ],
        ],
      ),
    );
  }

  /// Facts (`read_only=ON`, in recovery) are plain muted rows, never green.
  Widget _factRow(KelolaColors c, DbFinding f) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(f.message, style: KelolaType.mono(color: c.muted, size: 11)),
    );
  }

  Widget _sectionError(KelolaColors c, String reason) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(reason, style: KelolaType.mono(color: c.muted, size: 10.5)),
    );
  }

  List<Widget> _sessionSection(BuildContext context, DbLens l) {
    final c = context.kc;
    final shown = filterDbSessions(l.sessions, _filter);
    return [
      Text('SESSIONS', style: _slabStyle(c)),
      if (l.sectionErrors[DbLensSection.sessions] case final e?)
        _sectionError(c, e),
      const SizedBox(height: 8),
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final f in DbSessionFilter.values)
            FilterPill(
              label:
                  '${dbSessionFilterLabel(f)} '
                  '${filterDbSessions(l.sessions, f).length}',
              selected: _filter == f,
              onTap: () => setState(() => _filter = f),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (shown.isEmpty)
        KelolaEmpty(body: dbSessionEmptyCopy(_filter))
      else
        for (final s in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: ServiceRow(
              risk: RiskLevel.read,
              name: 'Session ${s.id}',
              meta: [?s.user, ?s.db, ?(s.command ?? s.state)].join(' · '),
              detail: s.query ?? 'no query',
              endValue: dbDurationLabel(s.time),
              onTap: () => _showSession(context, s),
            ),
          ),
    ];
  }

  Future<void> _showSession(BuildContext context, DbSession s) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = ctx.kc;
        Widget label(String t) => Padding(
          padding: const EdgeInsets.only(top: 10, bottom: 2),
          child: Text(t.toUpperCase(), style: _slabStyle(c)),
        );
        Widget mono(String t) =>
            Text(t, style: KelolaType.mono(color: c.text, size: 11.5));
        return KelolaSheet(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KelolaSheetDragHandle(),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label('Session'),
                      mono('${s.id}'),
                      if (s.user != null) ...[label('User'), mono(s.user!)],
                      if (s.db != null) ...[label('Database'), mono(s.db!)],
                      if (s.command != null) ...[
                        label('Command'),
                        mono(s.command!),
                      ],
                      if (s.state != null) ...[label('State'), mono(s.state!)],
                      label('Time'),
                      mono(dbDurationLabel(s.time)),
                      label('Query'),
                      if (s.query == null)
                        Text(
                          'No query text.',
                          style: KelolaType.body(color: c.muted, size: 12),
                        )
                      else
                        mono(s.query!),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _sizesSection(KelolaColors c, DbLens l) {
    final err = l.sectionErrors[DbLensSection.sizes];
    return [
      Text('SIZES', style: _slabStyle(c)),
      if (err != null)
        _sectionError(c, err)
      else if (l.sizes.isEmpty) ...[
        const SizedBox(height: 6),
        Text(
          'No schemas visible to this login.',
          style: KelolaType.body(color: c.muted, size: 12),
        ),
      ] else ...[
        const SizedBox(height: 6),
        for (final s in l.sizes)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    s.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KelolaType.mono(color: c.text, size: 11.5),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  formatSftpSize(s.bytes),
                  style: KelolaType.mono(color: c.muted, size: 11),
                ),
              ],
            ),
          ),
      ],
    ];
  }

  TextStyle _slabStyle(KelolaColors c) =>
      KelolaType.mono(color: c.dim, size: 8.5, letterSpacing: 0.9);
}
