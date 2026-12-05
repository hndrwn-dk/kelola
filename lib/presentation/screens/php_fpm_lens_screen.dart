import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_format.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/config_tested_reload_probe.dart';
import 'package:kelola/domain/probes/host_facts_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart' show ReadOnlyViolation;
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/web_lens_parser.dart'
    show webConfigTestNoSudo;
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/domain/sudo_hint.dart';
import 'package:kelola/domain/units/service_unit.dart';
import 'package:kelola/presentation/host_session.dart';
import 'package:kelola/presentation/screens/web_lens_screen.dart'
    show
        lensReloadDisabledReason,
        webLensTitle,
        webReadOnlySudoBody,
        webReloadFailedCopy,
        webReloadProbeFor;
import 'package:kelola/presentation/widgets/confirm_unit_action.dart';
import 'package:kelola/presentation/widgets/enable_kelola_sudo_flow.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// Error log lines shown inline; the sheet has the full tail.
const _inlineLogLines = 8;

/// The PHP-FPM lens read lines (Decision 4: `<bin> -t` and
/// `<tail> -n 200 <log>`, both config-gated) for [service], or null when
/// none can be offered: no host [facts] yet, not PHP-FPM, a container, an
/// unsafe login, or a binary outside the system directories. Before the lens
/// has loaded ([lens] null) only the config test line is known; the log
/// line needs the tail path a read prints. The Enable flow folds these lines
/// in (Task 11).
List<String>? phpFpmReadGrantFor({
  required Host host,
  required DetectedService service,
  required HostFacts? facts,
  PhpFpmLens? lens,
}) => phpFpmReadGrant(
  host: host,
  service: service,
  facts: facts,
  lens: lens,
)?.lines;

/// [phpFpmReadGrantFor] as the grant the Enable flow writes.
WebSudoersGrant? phpFpmReadGrant({
  required Host host,
  required DetectedService service,
  required HostFacts? facts,
  PhpFpmLens? lens,
}) {
  if (facts == null ||
      service.id != ServiceId.phpFpm ||
      service.inContainer) {
    return null;
  }
  final bin = phpFpmLensBinary(service);
  final unit = service.unit;
  final tag =
      (bin == null ? null : phpFpmVersionTag(bin.split('/').last)) ??
      (unit == null ? null : phpFpmVersionTag(unit));
  return WebSudoersGrant.tryCreate(
    user: host.username,
    id: ServiceId.phpFpm,
    binaries: service.binaries,
    toolPaths: lens?.toolPaths ?? const {},
    errorLog: lens?.errorLogPath ?? phpFpmPaths(tag, facts).defaultErrorLog,
    unit: unit,
  );
}

/// E5: whether a loaded [lens] offers Enable Kelola sudo, per failing
/// section, as `webLensReadGrantOffer` does for the web lenses: the config
/// test refused by `sudo -n` needs the `-t` line, a log without access the
/// `tail -n 200` line (which needs the tail path the read printed and a
/// log path a rule can hold). A line for some other section is no reason.
bool phpFpmLensReadGrantOffer({
  required Host host,
  required DetectedService service,
  required HostFacts? facts,
  required PhpFpmLens lens,
}) {
  final errors = lens.sectionErrors;
  final config = errors[PhpFpmSection.configTest] == webConfigTestNoSudo;
  final log = errors[PhpFpmSection.errorLog] == phpFpmLogNoAccess;
  if (!config && !log) return false;
  final lines =
      phpFpmReadGrantFor(
        host: host,
        service: service,
        facts: facts,
        lens: lens,
      ) ??
      const <String>[];
  return (config && lines.any((l) => l.endsWith(' -t'))) ||
      (log && lines.any((l) => l.contains(' -n 200 ')));
}

/// Pools stat: `unknown` when no pool was found and the pool files could
/// not be read.
String phpFpmPoolsValue(PhpFpmLens l) {
  if (l.pools.isEmpty && l.sectionErrors.containsKey(PhpFpmSection.pools)) {
    return 'unknown';
  }
  return '${l.pools.length}';
}

/// Workers stat: `unknown` when `ps` was not read.
String phpFpmWorkersValue(PhpFpmLens l) {
  if (l.sectionErrors.containsKey(PhpFpmSection.procs)) return 'unknown';
  return '${l.pools.fold<int>(0, (a, p) => a + (p.workers ?? 0))}';
}

const _logFindingKinds = {
  PhpFpmFindingKind.maxChildrenReached,
  PhpFpmFindingKind.seemsBusy,
  PhpFpmFindingKind.workerSegfault,
};

/// Log stat: `2 warnings`, `ok`, or `unknown` when the log was not read.
String phpFpmLogValue(PhpFpmLens l) {
  if (l.sectionErrors.containsKey(PhpFpmSection.errorLog)) return 'unknown';
  final n = l.findings.where((f) => _logFindingKinds.contains(f.kind)).length;
  if (n == 0) return 'ok';
  return n == 1 ? '1 warning' : '$n warnings';
}

enum PhpFpmPoolFilter { all, warning }

bool _poolWarns(PhpFpmPool p) => p.maxChildrenHits > 0 || p.busyHits > 0;

List<PhpFpmPool> filterPhpFpmPools(
  List<PhpFpmPool> pools,
  PhpFpmPoolFilter f,
) => switch (f) {
  PhpFpmPoolFilter.all => List.of(pools),
  PhpFpmPoolFilter.warning => [
    for (final p in pools)
      if (_poolWarns(p)) p,
  ],
};

String phpFpmPoolEmptyCopy(PhpFpmPoolFilter f) => switch (f) {
  PhpFpmPoolFilter.all => 'No pools found.',
  PhpFpmPoolFilter.warning => 'No pools with warnings.',
};

/// Band copy when nothing failed or warns.
String phpFpmOkSummary(PhpFpmLens l) {
  final config = l.configOk == null ? 'Config not tested' : 'Config OK';
  final pools = phpFpmPoolsValue(l);
  final poolsText = pools == 'unknown'
      ? 'pools unknown'
      : pools == '1'
      ? '1 pool'
      : '$pools pools';
  return '$config · $poolsText';
}

final _fpmLogLine = RegExp(
  r'^\[([^\]]{1,64})\] (DEBUG|NOTICE|WARNING|ERROR|ALERT): ?(.*)$',
);

/// One PHP-FPM error-log line split for [JournalLogLine]:
/// `[02-Dec-2026 09:00:00] WARNING: [pool www] …`. Anything else is the
/// whole line as an info message.
({String timestamp, String message, JournalLineKind kind}) phpFpmErrorLogLine(
  String line,
) {
  final m = _fpmLogLine.firstMatch(line);
  if (m == null) {
    return (timestamp: '', message: line, kind: JournalLineKind.info);
  }
  final kind = switch (m.group(2)!) {
    'ERROR' || 'ALERT' => JournalLineKind.error,
    'WARNING' => JournalLineKind.warning,
    _ => JournalLineKind.info,
  };
  return (timestamp: m.group(1)!, message: m.group(3)!, kind: kind);
}

/// The sudo hint a lens read needs: the config test refused by `sudo -n`,
/// or a log that exists but could not be read. Null otherwise (a missing
/// log file is not a sudo problem).
String? phpFpmLensSudoMessage(PhpFpmLens l) {
  final config = l.sectionErrors[PhpFpmSection.configTest] ==
      webConfigTestNoSudo;
  final log = l.sectionErrors[PhpFpmSection.errorLog] == phpFpmLogNoAccess;
  if (!config && !log) return null;
  return describeSshError(
    SudoRequiredException(SudoHintContext.webServices(service: 'php-fpm')),
  );
}

/// M53 Task 10: the PHP-FPM lens (Decisions 4 and 5). One
/// [PhpFpmLensProbe] read; pull to refresh re-reads.
class PhpFpmLensScreen extends ConsumerStatefulWidget {
  const PhpFpmLensScreen({
    super.key,
    required this.hostId,
    required this.service,
  });

  final String hostId;
  final DetectedService service;

  @override
  ConsumerState<PhpFpmLensScreen> createState() => _PhpFpmLensScreenState();
}

class _PhpFpmLensScreenState extends ConsumerState<PhpFpmLensScreen> {
  Host? _host;
  HostFacts? _facts;
  PhpFpmLens? _lens;
  String? _error;
  bool _busy = true;
  PhpFpmPoolFilter _filter = PhpFpmPoolFilter.all;

  /// Output of the last config test that stopped a reload.
  String? _testFailedOutput;

  /// Host output of the last failed reload, shown in mono under [_error].
  String _reloadOutput = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (widget.service.inContainer) {
      // Decision 6: no lens inside a container yet; nothing runs.
      setState(() => _busy = false);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _reloadOutput = '';
      _testFailedOutput = null;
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
      // Kept even if the read fails: the sudo hint's grant needs both.
      _host = host;
      _facts = facts;
      final lens = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: PhpFpmLensProbe(service: widget.service),
        facts: facts,
      );
      if (!mounted) return;
      setState(() => _lens = lens);
    } catch (e) {
      if (mounted) setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reload(ConfigTestedReloadProbe probe) async {
    final host = _host;
    if (host == null || _busy) return;
    final allowed = await confirmUnitAction(
      context,
      hostAlias: host.alias,
      unit: probe.unit,
      verb: UnitVerb.reload,
    );
    // Something else (a read, a grant) may have started while it was open.
    if (!allowed || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _reloadOutput = '';
      _testFailedOutput = null;
    });
    var reread = false;
    try {
      final result = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: probe,
        facts: _facts,
      );
      if (!mounted) return;
      switch (result.outcome) {
        case ReloadOutcome.reloaded:
          reread = true;
        case ReloadOutcome.testFailed:
          setState(() => _testFailedOutput = result.testOutput);
        case ReloadOutcome.failed:
          setState(() {
            _error = webReloadFailedCopy(result);
            _reloadOutput = result.reloadOutput;
          });
      }
    } on ReadOnlyViolation {
      if (mounted) setState(() => _error = 'Host is read-only.');
    } catch (e) {
      // SudoRequiredException keeps its hint context (systemd unit grant on
      // the reload leg, web-services php-fpm on the test leg).
      if (mounted) setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    if (reread && mounted) await _load();
  }

  /// One-tap Enable Kelola sudo; then the lens is read again.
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
    if (ok && mounted) await _load();
  }

  /// The reload leg was refused on systemd: this unit's exact lifecycle
  /// lines, kept only when its config passes the host-side check.
  Future<void> _grantUnit(SudoHintContext hint) async {
    final host = _host;
    if (host == null || _busy) return;
    final ok = await runEnableKelolaSudoFlow(
      context: context,
      ref: ref,
      host: host,
      facts: _facts,
      hint: hint,
      gateService: widget.service,
    );
    if (ok && mounted) setState(() => _error = null);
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
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: kelolaScrollPadding(context),
          children: [
            if (widget.service.inContainer)
              Text(
                phpFpmInContainer,
                style: KelolaType.body(color: c.muted, size: 13),
              ),
            if (_error != null) ...[
              _sudoAwareError(_error!),
              if (_reloadOutput.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final line in _reloadOutput.split('\n'))
                  Text(line, style: KelolaType.mono(color: c.muted, size: 10.5)),
              ],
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

  /// Sudo failures render as the actionable hint with the grant that fits:
  /// - a lens read or the reload's config test: the PHP-FPM web-services
  ///   hint with Enable Kelola sudo when a read line can be granted;
  /// - the reload leg on systemd: the per-unit grant;
  /// - the reload leg on OpenRC: nothing.
  /// A read-only host gets no grant at all.
  Widget _sudoAwareError(String message, {PhpFpmLens? fromLens}) {
    final host = _host;
    final hint = SudoHintContext.tryParse(message);
    if (host != null &&
        host.readOnly &&
        looksLikeSudoRequired(message) &&
        hint.kind == SudoHintKind.webServices) {
      final stock = kelolaSudoHint(user: host.username, context: hint);
      return ActionableError(
        title: sudoRequiredTitle,
        body: webReadOnlySudoBody(descriptorFor(widget.service.id).label),
        snippet: [
          for (final l in stock.snippet.split('\n'))
            if (!l.contains('Enable Kelola sudo')) l,
        ].join('\n'),
      );
    }
    final sudo =
        host != null && !host.readOnly && looksLikeSudoRequired(message);
    final unitGrant = sudo && hint.kind == SudoHintKind.systemd;
    // A lens read: per failing section (E5). The reload's config test leg:
    // the `-t` line.
    final readGrant =
        sudo &&
        hint.kind == SudoHintKind.webServices &&
        hint.binary != webOpenRcReloadBinary &&
        (fromLens != null
            ? phpFpmLensReadGrantOffer(
                host: host,
                service: widget.service,
                facts: _facts,
                lens: fromLens,
              )
            : (phpFpmReadGrantFor(
                        host: host,
                        service: widget.service,
                        facts: _facts,
                        lens: _lens,
                      ) ??
                      const <String>[])
                  .any((l) => l.endsWith(' -t')));
    return KelolaError(
      message: message,
      sudoUser: host?.username,
      onEnableSudo: unitGrant
          ? () => _grantUnit(hint)
          : readGrant
          ? _enableSudo
          : null,
    );
  }

  List<Widget> _lensBody(BuildContext context, PhpFpmLens l, DateTime now) {
    final c = context.kc;
    final findings = l.findings;
    final alarms = [
      for (final f in findings)
        if (f.level == PhpFpmFindingLevel.failed) f,
      for (final f in findings)
        if (f.level == PhpFpmFindingLevel.warning) f,
    ];
    final facts = [
      for (final f in findings)
        if (f.level == PhpFpmFindingLevel.fact) f,
    ];
    final stale = now.difference(l.readAt.toUtc()) > Host.attentionFreshFor;
    final sudoMessage = phpFpmLensSudoMessage(l);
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
      _band(c, l, alarms),
      for (final s in const [PhpFpmSection.active, PhpFpmSection.configTest])
        if (l.sectionErrors[s] case final e? when shown.add(e))
          _sectionError(c, e),
      if (sudoMessage != null && _error == null) ...[
        const SizedBox(height: 10),
        _sudoAwareError(sudoMessage, fromLens: l),
      ],
      if (facts.isNotEmpty) ...[
        const SizedBox(height: 8),
        for (final f in facts) _factRow(c, f),
      ],
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: StatCard(label: 'Pools', value: phpFpmPoolsValue(l)),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: StatCard(label: 'Workers', value: phpFpmWorkersValue(l)),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: StatCard(label: 'Log', value: phpFpmLogValue(l)),
          ),
        ],
      ),
      const SizedBox(height: 14),
      ..._poolSection(context, l),
      const SizedBox(height: 14),
      ..._errorLogSection(context, l),
      ..._bottomRows(context, l),
    ];
  }

  Widget _band(KelolaColors c, PhpFpmLens l, List<PhpFpmFinding> alarms) {
    final worst = alarms.isEmpty ? null : alarms.first;
    return RiskBand.forHealth(
      status: l.overall,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            worst?.message ?? phpFpmOkSummary(l),
            style: KelolaType.display(color: c.text, size: 14),
          ),
          if (worst?.subject != null) ...[
            const SizedBox(height: 2),
            Text(
              worst!.subject!,
              style: KelolaType.mono(color: c.muted, size: 10.5),
            ),
          ],
          if (l.configOk == false && l.configErrors.length > 1)
            for (final e in l.configErrors.skip(1).take(4))
              Text(e, style: KelolaType.mono(color: c.muted, size: 10)),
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

  /// Facts (pool count, worker count, also installed) are plain muted rows,
  /// never green.
  Widget _factRow(KelolaColors c, PhpFpmFinding f) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(f.message, style: KelolaType.body(color: c.muted, size: 12)),
          if (f.subject != null) ...[
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                f.subject!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KelolaType.mono(color: c.dim, size: 10.5),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _sectionError(KelolaColors c, String reason) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(reason, style: KelolaType.mono(color: c.muted, size: 10.5)),
    );
  }

  List<Widget> _poolSection(BuildContext context, PhpFpmLens l) {
    final c = context.kc;
    final shown = filterPhpFpmPools(l.pools, _filter);
    return [
      Text('POOLS', style: _slabStyle(c)),
      for (final s in const [PhpFpmSection.pools, PhpFpmSection.procs])
        if (l.sectionErrors[s] case final e?) _sectionError(c, e),
      const SizedBox(height: 8),
      Wrap(
        spacing: 5,
        runSpacing: 5,
        children: [
          for (final f in PhpFpmPoolFilter.values)
            FilterPill(
              label: '${f.name} ${filterPhpFpmPools(l.pools, f).length}',
              selected: _filter == f,
              onTap: () => setState(() => _filter = f),
            ),
        ],
      ),
      const SizedBox(height: 8),
      if (shown.isEmpty)
        KelolaEmpty(body: phpFpmPoolEmptyCopy(_filter))
      else
        for (final p in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: _poolRow(context, p),
          ),
    ];
  }

  Widget _poolRow(BuildContext context, PhpFpmPool p) {
    final workers = p.workers;
    final detail = [
      if (p.maxChildrenHits > 0) 'reached pm.max_children',
      if (p.busyHits > 0) 'seems busy',
      if (p.maxChildrenHits == 0 && p.busyHits == 0)
        workers == null
            ? 'workers unknown'
            : workers == 1
            ? '1 worker'
            : '$workers workers',
    ].join(' · ');
    return ServiceRow(
      risk: RiskLevel.read,
      status: _poolWarns(p) ? HealthStatus.warning : null,
      name: p.name,
      meta: [?p.listen, ?p.pm].join(' · '),
      detail: detail,
      endValue: p.maxChildren == null || workers == null
          ? null
          : '$workers/${p.maxChildren}',
      onTap: () => _showPool(context, p),
    );
  }

  Future<void> _showPool(BuildContext context, PhpFpmPool p) {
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
        Widget body(String t) =>
            Text(t, style: KelolaType.body(color: c.muted, size: 12));
        Widget value(String name, String? v, {String none = 'Not set.'}) =>
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [label(name), if (v == null) body(none) else mono(v)],
            );
        final rss = p.rssKb;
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
                      value('Pool', p.name),
                      value('Listen', p.listen),
                      value('User', p.user),
                      value('pm', p.pm),
                      value('max_children', p.maxChildren?.toString()),
                      value(
                        'Workers',
                        p.workers?.toString(),
                        none: 'Unknown.',
                      ),
                      value(
                        'RSS',
                        rss == null ? null : formatSftpSize(rss * 1024),
                        none: 'Unknown.',
                      ),
                      value(
                        'Source file',
                        p.sourceFile,
                        none: 'Seen running only; no pool file read.',
                      ),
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

  List<Widget> _errorLogSection(BuildContext context, PhpFpmLens l) {
    final c = context.kc;
    final err = l.sectionErrors[PhpFpmSection.errorLog];
    final tail = l.errorLogTail;
    final path = l.errorLogPath;
    final inline = tail.length > _inlineLogLines
        ? tail.sublist(tail.length - _inlineLogLines)
        : tail;
    return [
      Row(
        children: [
          Text('ERROR LOG', style: _slabStyle(c)),
          const SizedBox(width: 8),
          if (path != null)
            Expanded(
              child: Text(
                path,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KelolaType.mono(color: c.dim, size: 8.5),
              ),
            ),
        ],
      ),
      if (err == phpFpmLogNotFound) ...[
        const SizedBox(height: 6),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              path == null ? '$phpFpmLogNotFound.' : '$phpFpmLogNotFound: ',
              style: KelolaType.body(color: c.muted, size: 12),
            ),
            if (path != null)
              Text(path, style: KelolaType.mono(color: c.muted, size: 10.5)),
          ],
        ),
      ] else if (err != null)
        _sectionError(c, err)
      else if (tail.isEmpty) ...[
        const SizedBox(height: 6),
        Text(
          'Error log is empty.',
          style: KelolaType.body(color: c.muted, size: 12),
        ),
      ] else ...[
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _showLog(context, l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final line in inline) _logLine(line)],
          ),
        ),
        if (tail.length > inline.length)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Tap for all ${tail.length} lines.',
              style: KelolaType.body(color: c.dim, size: 11),
            ),
          ),
      ],
    ];
  }

  Widget _logLine(String line) {
    final p = phpFpmErrorLogLine(line);
    return JournalLogLine(
      timestamp: p.timestamp,
      message: p.message,
      kind: p.kind,
    );
  }

  Future<void> _showLog(BuildContext context, PhpFpmLens l) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final c = ctx.kc;
        return KelolaSheet(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const KelolaSheetDragHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Text(
                  l.errorLogPath ?? 'Error log',
                  style: KelolaType.mono(color: c.muted, size: 11),
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final line in l.errorLogTail) _logLine(line),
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

  /// Rows at the end of the lens: the config-tested Reload.
  List<Widget> _bottomRows(BuildContext context, PhpFpmLens l) {
    final c = context.kc;
    final host = _host;
    if (host == null) return const [];
    final probe = webReloadProbeFor(widget.service);
    final reason = lensReloadDisabledReason(
      readOnly: host.readOnly,
      service: widget.service,
      configOk: l.configOk,
    );
    final failed = _testFailedOutput;
    return [
      const SizedBox(height: 14),
      Text('ACTIONS', style: _slabStyle(c)),
      const SizedBox(height: 8),
      ServiceRow(
        risk: RiskLevel.mutate,
        name: 'Reload PHP-FPM',
        meta: probe?.unit ?? widget.service.unit ?? 'unit unknown',
        detail: reason ?? 'Tests the config first.',
        onTap: reason == null && probe != null && !_busy
            ? () => _reload(probe)
            : null,
      ),
      if (failed != null) ...[
        const SizedBox(height: 8),
        RiskBand.forHealth(
          status: HealthStatus.failed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Config test failed. Nothing was reloaded.',
                style: KelolaType.display(color: c.text, size: 14),
              ),
              const SizedBox(height: 4),
              for (final line in failed.split('\n'))
                Text(line, style: KelolaType.mono(color: c.muted, size: 10.5)),
            ],
          ),
        ),
      ],
    ];
  }

  TextStyle _slabStyle(KelolaColors c) =>
      KelolaType.mono(color: c.dim, size: 8.5, letterSpacing: 0.9);
}
