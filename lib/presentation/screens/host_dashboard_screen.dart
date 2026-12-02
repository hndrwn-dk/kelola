import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/domain/entitlement/entitlement.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/dashboard_snapshot.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/facts/serial_mask.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/hosts/jump_chain.dart';
import 'package:kelola/domain/hosts/dashboard_status.dart';
import 'package:kelola/domain/fleet/fleet_k8s.dart';
import 'package:kelola/domain/k8s/cluster_kind.dart';
import 'package:kelola/domain/k8s/coreos_node.dart';
import 'package:kelola/domain/k8s/k8s_reader.dart';
import 'package:kelola/domain/k8s/kubectl.dart';
import 'package:kelola/domain/probes/coreos_node_probe.dart';
import 'package:kelola/domain/probes/k8s_reader_probes.dart';
import 'package:kelola/domain/probes/dashboard_probe.dart';
import 'package:kelola/domain/probes/host_facts_probe.dart';
import 'package:kelola/domain/probes/service_detect_probe.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/stack_label.dart';
import 'package:kelola/domain/widget/publish_home_widget.dart';
import 'package:kelola/presentation/destructive_auth.dart';
import 'package:kelola/presentation/host_session.dart';
import 'package:kelola/presentation/nav.dart';
import 'package:kelola/presentation/screens/audit_screen.dart';
import 'package:kelola/presentation/screens/containers_screen.dart';
import 'package:kelola/presentation/screens/disk_screen.dart';
import 'package:kelola/presentation/screens/firewall_screen.dart';
import 'package:kelola/presentation/screens/files_screen.dart';
import 'package:kelola/presentation/screens/packages_screen.dart';
import 'package:kelola/presentation/screens/host_key_mismatch_screen.dart';
import 'package:kelola/domain/sudo/kelola_sudo_files.dart';
import 'package:kelola/presentation/screens/host_details_screen.dart';
import 'package:kelola/presentation/widgets/kelola_sudo_rules_flow.dart';
import 'package:kelola/presentation/screens/edit_host_screen.dart';
import 'package:kelola/presentation/screens/journal_screen.dart';
import 'package:kelola/presentation/screens/metrics_screen.dart';
import 'package:kelola/presentation/screens/network_screen.dart';
import 'package:kelola/presentation/screens/processes_screen.dart';
import 'package:kelola/presentation/screens/pty_terminal_screen.dart';
import 'package:kelola/presentation/screens/terminal_sheet.dart';
import 'package:kelola/presentation/screens/snippets_screen.dart';
import 'package:kelola/presentation/screens/tunnels_screen.dart';
import 'package:kelola/presentation/screens/units_screen.dart';
import 'package:kelola/presentation/screens/db_lens_screen.dart';
import 'package:kelola/presentation/screens/php_fpm_lens_screen.dart';
import 'package:kelola/presentation/screens/web_lens_screen.dart';
import 'package:kelola/presentation/services/stack_section.dart';
import 'package:kelola/presentation/screens/kubernetes_home_screen.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/probes/host_action_probe.dart';
import 'package:kelola/domain/probes/sudo_flavor_probe.dart';
import 'package:kelola/domain/snippets/snippet.dart';
import 'package:kelola/domain/snippets/snippet_scope.dart';
import 'package:kelola/domain/tunnels/active_tunnel.dart';
import 'package:kelola/domain/units/unit_list_view.dart';
import 'package:kelola/presentation/widgets/confirm_host_action.dart';
import 'package:kelola/presentation/widgets/confirm_remove_host.dart';
import 'package:kelola/presentation/widgets/coreos_notice_sheet.dart';
import 'package:kelola/presentation/widgets/enable_kelola_sudo_flow.dart';
import 'package:kelola/presentation/widgets/diagnostic_pack_sheet.dart';
import 'package:kelola/presentation/widgets/incident_sheet.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

List<double> normalizeSparkPercents(List<double> percents) {
  return [for (final v in percents) (v / 100).clamp(0.0, 1.0)];
}

double? loadMeterFraction(double load1, int? nprocCores) {
  if (nprocCores == null || nprocCores <= 0) {
    return null;
  }
  return (load1 / nprocCores).clamp(0.0, 1.0);
}

HealthStatus loadHealth(double load1, int? nprocCores) {
  if (nprocCores == null || nprocCores <= 0) {
    return HealthStatus.unknown;
  }
  if (load1 >= nprocCores) {
    return HealthStatus.failed;
  }
  if (load1 >= nprocCores * 0.75) {
    return HealthStatus.warning;
  }
  return HealthStatus.healthy;
}

/// OS pretty name for the host app-bar subtitle. Null when unknown.
String? dashboardOsTitle(String? os) {
  final label = (os ?? '').trim();
  if (label.isEmpty || label == 'unknown') {
    return null;
  }
  return label;
}

/// App-bar subtitle: OS identity and uptime. When both are present, drop a
/// trailing parenthetical codename first so uptime stays visible.
String? dashboardAppBarSubtitle({String? os, String? uptime}) {
  final full = dashboardOsTitle(os);
  final up = (uptime == null || uptime.isEmpty) ? null : 'Uptime $uptime';
  if (full == null) {
    return up;
  }
  if (up == null) {
    return full;
  }
  final short = full.replaceFirst(RegExp(r'\s*\([^)]*\)\s*$'), '').trim();
  final osPart = short.isEmpty ? full : short;
  return '$osPart · $up';
}

String? formatDashboardCpuDenom(int? nprocCores) {
  if (nprocCores == null || nprocCores <= 0) {
    return null;
  }
  return nprocCores == 1 ? '1 core' : '$nprocCores cores';
}

/// Same shape as Disk screen mount lines: `x.x / y.y GiB`.
String formatDashboardGiBPair({required int kibUsed, required int kibTotal}) {
  String g(int kib) => (kib / 1024 / 1024).toStringAsFixed(1);
  return '${g(kibUsed)} / ${g(kibTotal)} GiB';
}

enum DeepLinkDestination { none, incident, unit, tunnels }

DeepLinkDestination dashboardDeepLinkDestination({
  required bool openTunnels,
  String? openUnitName,
  required bool openIncident,
}) {
  if (openTunnels) {
    return DeepLinkDestination.tunnels;
  }
  if (openUnitName != null && openUnitName.isNotEmpty) {
    return DeepLinkDestination.unit;
  }
  if (openIncident) {
    return DeepLinkDestination.incident;
  }
  return DeepLinkDestination.none;
}

class HostDashboardScreen extends ConsumerStatefulWidget {
  const HostDashboardScreen({
    super.key,
    required this.hostId,
    this.openIncident = false,
    this.openTunnels = false,
    this.openUnitName,
  });

  final String hostId;
  final bool openIncident;
  final bool openTunnels;
  final String? openUnitName;

  @override
  ConsumerState<HostDashboardScreen> createState() =>
      _HostDashboardScreenState();
}

class _HostDashboardScreenState extends ConsumerState<HostDashboardScreen> {
  Host? _host;
  Map<String, Host> _hostsById = const {};
  HostFacts? _facts;
  DashboardSnapshot? _dash;
  int? _pendingUpdates;
  String? _error;
  bool _loading = true;
  var _openedDeepLink = false;
  List<Snippet> _startup = const [];

  // M48: RHCOS node band. Read-only; null off CoreOS.
  CoreOsNodeStatus? _node;
  String? _nodeError;
  String? _bastionId;

  /// M48: cached cluster kind for the Kubernetes tile label. Null until the
  /// Kubernetes home has read this host's cluster once.
  ClusterKindRecord? _clusterKind;

  /// M52 §3: last service detection (cache first, then a fresh read).
  ServiceDetection? _stack;

  /// M53: the cached mod_php fact beside the detection; null until read.
  bool? _apacheModPhp;

  /// Detection failure; set only by pull-to-refresh.
  String? _stackError;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  /// [pull]: the operator pulled to refresh, so service detection always
  /// runs and its error is shown. Other refreshes re-detect only when the
  /// cached read is missing or older than 15 minutes.
  Future<void> _refresh({bool pull = false}) async {
    setState(() {
      _loading = true;
      _error = dashboardErrorAfterRefreshStart(_error);
    });
    try {
      final repo = ref.read(hostRepositoryProvider);
      final host = await repo.get(widget.hostId);
      if (host == null) {
        setState(() => _error = 'Host missing');
        return;
      }
      _host = host;
      _hostsById = {for (final h in await repo.list()) h.id: h};
      unawaited(_reloadClusterKind());
      unawaited(_loadStackCache());
      final startup = startupSnippetsForHost(
        await repo.listSnippetsForHost(host),
        host,
      );
      if (mounted) {
        setState(() => _startup = startup);
      }
      var facts = await repo.facts(host.id);
      await ref.read(enrollmentProvider.notifier).ensureKey();
      if (!mounted) {
        return;
      }
      final sw = Stopwatch()..start();
      // Cached facts when present — never re-run HostFactsProbe (and never
      // re-attempt privileged DMI) on every dashboard open.
      if (facts == null || facts.osId.isEmpty) {
        final probed = await runHostProbe(
          ref: ref,
          context: context,
          host: host,
          probe: const HostFactsProbe(),
        );
        facts = probed;
        await repo.saveFacts(host.id, probed);
        if (!mounted) {
          return;
        }
      }
      final knownFacts = facts!;
      _facts = knownFacts;
      // M48 §4: the facts read was the first login; nothing else runs on
      // an OpenShift node until the operator acknowledges the notice.
      if (knownFacts.isCoreOsNode) {
        final acks = await ref.read(coreOsAckStoreProvider.future);
        if (!await acks.isAcknowledged(host.id)) {
          if (!mounted) {
            return;
          }
          final ok = await showCoreOsNoticeSheet(
            context,
            osId: knownFacts.osId,
          );
          if (!ok) {
            if (mounted) {
              await Navigator.of(context).maybePop();
            }
            return;
          }
          await acks.acknowledge(host.id);
        }
      }
      if (!mounted) {
        return;
      }
      final dash = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: const DashboardProbe(),
        facts: knownFacts,
      );
      final pending = await repo.knownPendingUpdates(host.id);
      CoreOsNodeStatus? node;
      String? nodeError;
      String? bastionId;
      if (knownFacts.isCoreOsNode && mounted) {
        try {
          node = await runHostProbe(
            ref: ref,
            context: context,
            host: host,
            probe: const CoreOsNodeProbe(),
            facts: knownFacts,
          );
        } catch (e) {
          nodeError = describeSshError(e);
        }
        // Cached node lists only; never SSH to the bastion from here.
        final hostname = node?.hostname ?? '';
        final fleetCache = await repo.loadFleetCacheByHost();
        bastionId = clusterBastionFor(
          hostname.isNotEmpty ? hostname : host.alias,
          {for (final e in fleetCache.entries) e.key: e.value.k8s},
          selfHostId: host.id,
        );
      }
      sw.stop();
      final now = DateTime.now().toUtc();
      final attention = switch (dash.attention) {
        HostAttentionFromSnapshot.failedUnits => HostAttention.failedUnits,
        HostAttentionFromSnapshot.diskHigh => HostAttention.diskHigh,
        HostAttentionFromSnapshot.healthy => HostAttention.healthy,
      };
      await repo.updateAttention(
        id: host.id,
        attention: attention,
        lastSeenAt: now,
        rttMs: sw.elapsedMilliseconds,
        failedUnitCount: dash.failedUnitCount,
        diskRootPercent: dash.diskRootPercent,
        attentionAt: now,
      );
      await publishHomeWidget(
        repo: repo,
        bridge: ref.read(homeWidgetBridgeProvider),
      );
      final updated = await repo.get(host.id);
      setState(() {
        _facts = facts;
        _dash = dash;
        _pendingUpdates = pending;
        _host = updated ?? host;
        _startup = startup;
        _error = dashboardErrorAfterSuccessfulPoll(_error);
        _node = node;
        _nodeError = nodeError;
        _bastionId = bastionId;
      });
      // After the dashboard read so it reuses that session and never
      // delays the first paint.
      unawaited(_detectServices(host, knownFacts, force: pull));
    } on HostKeyMismatchException catch (e) {
      if (!mounted) {
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HostKeyMismatchScreen(
            hostAlias: _host?.alias ?? widget.hostId,
            pinned: e.pinnedFingerprint,
            seen: e.seenFingerprint,
          ),
        ),
      );
    } catch (e) {
      await ref
          .read(hostRepositoryProvider)
          .updateAttention(
            id: widget.hostId,
            attention: HostAttention.unreachable,
          );
      await publishHomeWidget(
        repo: ref.read(hostRepositoryProvider),
        bridge: ref.read(homeWidgetBridgeProvider),
      );
      setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) {
        setState(() => _loading = false);
        _maybeOpenDeepLink();
      }
    }
  }

  void _maybeOpenDeepLink() {
    if (_openedDeepLink) {
      return;
    }
    final dest = dashboardDeepLinkDestination(
      openTunnels: widget.openTunnels,
      openUnitName: widget.openUnitName,
      openIncident: widget.openIncident,
    );
    if (dest == DeepLinkDestination.none) {
      return;
    }
    final host = _host;
    if (host == null) {
      return;
    }
    _openedDeepLink = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      switch (dest) {
        case DeepLinkDestination.tunnels:
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TunnelsScreen(hostId: widget.hostId),
            ),
          );
        case DeepLinkDestination.unit:
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => UnitsScreen(
                hostId: widget.hostId,
                failedOnly: false,
                focusUnitName: widget.openUnitName,
              ),
            ),
          );
        case DeepLinkDestination.incident:
          openHostIncident(context, ref, host);
        case DeepLinkDestination.none:
          break;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final host = _host;
    final dash = _dash;
    final facts = _facts;

    final subtitle = dashboardAppBarSubtitle(
      os: facts?.label,
      uptime: dash == null ? null : _formatUp(dash.uptime),
    );

    return KelolaPage(
      title: host?.alias ?? 'Host',
      bar: KelolaHostAppBar(
        hostAlias: host?.alias ?? '',
        title: subtitle ?? '',
        actions: [
          HostDashboardMenuButton(
            onNote: _editNote,
            onEdit: _openEdit,
            onDetails: _openDetails,
            onEnableSudo: host == null
                ? null
                : () => _enableKelolaSudo(host),
            onDiagnostic: host == null
                ? null
                : () => openDiagnosticPack(context, ref, host),
            onAudit: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => AuditScreen(hostId: widget.hostId),
                ),
              );
            },
            onRemove: host == null ? () {} : () => _deleteHost(host),
          ),
        ],
      ),
      busy: _loading,
      body: RefreshIndicator(
        onRefresh: () => _refresh(pull: true),
        child: ListView(
          padding: kelolaScrollPadding(context, top: 8),
          children: [
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: KelolaError(
                  message: _error!,
                  sudoUser: host?.username,
                  onDismiss: () => setState(() => _error = null),
                ),
              ),
            if (host != null && jumpViaLabel(host, _hostsById) != null) ...[
              ServiceRow(
                risk: RiskLevel.read,
                name: jumpViaLabel(host, _hostsById)!,
                meta: 'jump host',
              ),
              const SizedBox(height: 8),
            ],
            if (facts != null && facts.isCoreOsNode &&
                (_node != null || _nodeError != null)) ...[
              _clusterNodeBand(c),
              const SizedBox(height: 8),
            ],
            if (dash != null && dash.failedUnitCount > 0) ...[
              ServiceRow(
                risk: RiskLevel.read,
                status: HealthStatus.failed,
                name: failedUnitsLabel(dash.failedUnitCount),
                meta: dash.failedUnitNames.isEmpty
                    ? 'open incident'
                    : dash.failedUnitNames.join(' · '),
                pillText: '${dash.failedUnitCount} failed',
                onTap: host == null
                    ? null
                    : () => openHostIncident(
                        context,
                        ref,
                        host,
                        failedUnitNames: dash.failedUnitNames,
                      ),
              ),
              const SizedBox(height: 8),
            ] else if (dash != null && dash.diskRootPercent >= 90) ...[
              ServiceRow(
                risk: RiskLevel.read,
                status: HealthStatus.warning,
                name: '/ at ${dash.diskRootPercent}%',
                meta: 'open incident',
                pillText: 'disk ${dash.diskRootPercent}%',
                onTap: host == null
                    ? null
                    : () => openHostIncident(context, ref, host),
              ),
              const SizedBox(height: 8),
            ],
            if (host != null &&
                host.note != null &&
                host.note!.trim().isNotEmpty) ...[
              RiskBand(
                risk: RiskLevel.read,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'NOTE',
                      style: KelolaType.mono(
                        color: c.dim,
                        size: 8.5,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      host.note!,
                      style: KelolaType.body(color: c.text, size: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (dash != null) ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: () => _open(
                        (id) =>
                            MetricsScreen(hostId: id, focus: MetricsFocus.cpu),
                      ),
                      child: StatCard(
                        label: 'CPU',
                        value: dash.cpuPercent.round().toString(),
                        unit: '%',
                        detail: formatDashboardCpuDenom(
                          dash.nprocCores ?? facts?.nprocCores,
                        ),
                        meterFraction: (dash.cpuPercent / 100).clamp(0, 1),
                        status: _pctHealth(dash.cpuPercent.round()),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      onTap: () => _open(
                        (id) => MetricsScreen(
                          hostId: id,
                          focus: MetricsFocus.memory,
                        ),
                      ),
                      child: StatCard(
                        label: 'Memory',
                        value: '${dash.memUsedPercent}',
                        unit: '%',
                        detail: dash.mem.totalKb > 0
                            ? formatDashboardGiBPair(
                                kibUsed: dash.mem.usedKb,
                                kibTotal: dash.mem.totalKb,
                              )
                            : null,
                        meterFraction: dash.mem.meterFraction,
                        status: _pctHealth(dash.memUsedPercent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: InkWell(
                      onTap: () => _open((id) => DiskScreen(hostId: id)),
                      child: StatCard(
                        label: 'Disk /',
                        value: '${dash.diskRootPercent}',
                        unit: '%',
                        detail: dash.diskRootTotalKib > 0
                            ? formatDashboardGiBPair(
                                kibUsed: dash.diskRootUsedKib,
                                kibTotal: dash.diskRootTotalKib,
                              )
                            : null,
                        meterFraction: dash.diskRootPercent / 100,
                        status: _pctHealth(dash.diskRootPercent),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DashboardLoadCard(
                load1: dash.load1,
                load5: dash.load5,
                load15: dash.load15,
              ),
              if (_pendingUpdates != null) ...[
                const SizedBox(height: 8),
                InkWell(
                  onTap: () => _open((id) => PackagesScreen(hostId: id)),
                  child: StatCard(
                    label: 'Updates',
                    value: '$_pendingUpdates',
                    status: _pendingUpdates! > 0
                        ? HealthStatus.warning
                        : HealthStatus.healthy,
                  ),
                ),
              ],
            ],
            if (_stackError != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: KelolaError(
                  message: _stackError!,
                  sudoUser: host?.username,
                  onDismiss: () => setState(() => _stackError = null),
                ),
              ),
            StackSection(
              detection: _stack,
              label: _stack == null
                  ? null
                  : stackLabelFor(_stack!, apacheModPhp: _apacheModPhp),
              now: DateTime.now(),
              // Container databases and PHP-FPM have no lens yet
              // (Decision 6); their tiles open the no-lens sheet.
              onOpen: (service) {
                final family = descriptorFor(service.id).family;
                if (family == ServiceFamily.web) {
                  _open((id) => WebLensScreen(hostId: id, service: service));
                } else if (family == ServiceFamily.database &&
                    !service.inContainer) {
                  _open((id) => DbLensScreen(hostId: id, service: service));
                } else if (family == ServiceFamily.runtime &&
                    !service.inContainer) {
                  _open(
                    (id) => PhpFpmLensScreen(hostId: id, service: service),
                  );
                }
              },
              onOpenContainers: () =>
                  _open((id) => ContainersScreen(hostId: id)),
            ),
            const SizedBox(height: 14),
            Text(
              'TOOLS',
              style: KelolaType.mono(
                color: c.dim,
                size: 8.5,
                letterSpacing: 0.9,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ToolTile(
                    label: 'Services',
                    meta: 'systemd',
                    onTap: () => _openUnits(
                      failedOnly: dash != null && dash.failedUnitCount > 0,
                    ),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Logs',
                    meta: 'journalctl',
                    onTap: () => _open((id) => JournalScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Disk',
                    meta: 'df',
                    onTap: () => _open((id) => DiskScreen(hostId: id)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: ToolTile(
                    label: 'Processes',
                    meta: 'ps',
                    onTap: () => _open((id) => ProcessesScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Containers',
                    meta: 'containers',
                    onTap: () => _open((id) => ContainersScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Packages',
                    meta: 'updates',
                    onTap: () => _open((id) => PackagesScreen(hostId: id)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: ToolTile(
                    label: 'Firewall',
                    meta: 'rules',
                    onTap: () => _open((id) => FirewallScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Network',
                    meta: 'ip ss',
                    onTap: () => _open((id) => NetworkScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    label: 'Files',
                    meta: 'sftp',
                    onTap: () => _open((id) => FilesScreen(hostId: id)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            Row(
              children: [
                Expanded(
                  child: ToolTile(
                    label: 'Tunnels',
                    meta: _tunnelsMeta(ref),
                    onTap: () {
                      final unlocked = ref
                          .read(entitlementProvider)
                          .isUnlocked(ProFeature.tunnels);
                      if (!unlocked) {
                        showTunnelsLockedExplainer(
                          context,
                          priceLabel: ref.read(entitlementProvider).priceLabel,
                          onPurchase: () =>
                              ref.read(entitlementProvider).purchase(),
                        );
                        return;
                      }
                      _open((id) => TunnelsScreen(hostId: id));
                    },
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: ToolTile(
                    key: const ValueKey('dashboard-k8s-tile'),
                    label: _clusterKind?.label ?? clusterKindLabel(null),
                    meta: _clusterKind?.toolMeta(DateTime.now().toUtc()) ??
                        'cluster',
                    onTap: () =>
                        _open((id) => KubernetesHomeScreen(hostId: id)),
                  ),
                ),
                const SizedBox(width: 7),
                const Expanded(child: SizedBox.shrink()),
              ],
            ),
            if (host != null) ...[
              const SizedBox(height: 14),
              Text(
                'HOST',
                style: KelolaType.mono(
                  color: c.dim,
                  size: 8.5,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 8),
              ServiceRow(
                risk: RiskLevel.mutate,
                name: 'Terminal',
                meta: 'PTY · vim · top',
                onTap: () => openPtyTerminal(context, ref, host),
              ),
              const SizedBox(height: 6),
              ServiceRow(
                risk: RiskLevel.mutate,
                name: 'Command',
                meta: 'no PTY · audited',
                onTap: () => openCommandSheet(context, ref, host),
              ),
              const SizedBox(height: 6),
              ServiceRow(
                risk: RiskLevel.read,
                name: 'Snippets',
                meta: 'templates · this host or several',
                onTap: () => _open((_) => SnippetsScreen(host: host)),
              ),
              if (_startup.isNotEmpty) ...[
                const SizedBox(height: 6),
                for (final snippet in _startup) ...[
                  ServiceRow(
                    risk: RiskLevel.read,
                    name: snippet.name,
                    meta: snippetScopeMeta(snippet),
                    onTap: () => openSnippetRunSheet(
                      context,
                      host: host,
                      snippet: snippet,
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ] else
                const SizedBox(height: 6),
              ServiceRow(
                risk: RiskLevel.mutate,
                name: 'Flush caches',
                meta: 'mutate · sudo -n sysctl',
                onTap: () => _hostVerb(
                  host,
                  HostVerb.dropCaches,
                  title: 'Flush page cache?',
                  body:
                      'Runs sync, then sysctl vm.drop_caches=3 on ${host.alias}. Needs sudo -n.',
                  confirm: 'Flush',
                  risk: RiskLevel.mutate,
                ),
              ),
              const SizedBox(height: 6),
              ServiceRow(
                risk: RiskLevel.destructive,
                name: 'Reboot',
                meta: 'destructive · SSH will drop',
                onTap: () => _hostVerb(
                  host,
                  HostVerb.reboot,
                  title: 'Reboot ${host.alias}?',
                  body: 'The host will reboot. SSH will drop until it comes back.',
                  confirm: 'Reboot',
                  risk: RiskLevel.destructive,
                ),
              ),
              const SizedBox(height: 6),
              ServiceRow(
                risk: RiskLevel.destructive,
                name: 'Power off',
                meta: 'destructive · SSH will drop',
                onTap: () => _hostVerb(
                  host,
                  HostVerb.poweroff,
                  title: 'Power off ${host.alias}?',
                  body: 'The host will shut down. SSH will drop.',
                  confirm: 'Poweroff',
                  risk: RiskLevel.destructive,
                ),
              ),
            ],
            if (host != null) ...[
              const SizedBox(height: 16),
              GestureDetector(
                onTap: host.sudoNeedsPassword
                    ? null
                    : () => _toggleReadOnly(host),
                behavior: HitTestBehavior.opaque,
                child: DashboardStatusLine(
                  checkedAt: host.attentionAt,
                  readOnly: host.readOnly,
                  sudoNeedsPassword: host.sudoNeedsPassword,
                  sudoUser: host.username,
                  onEnableSudo: () => _enableKelolaSudo(host),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _tunnelsMeta(WidgetRef ref) {
    final tunnels = ref.watch(activeTunnelsProvider).valueOrNull ?? const [];
    final n = tunnels
        .where(
          (t) =>
              t.target.hostId == widget.hostId &&
              t.state != TunnelState.closed &&
              t.state != TunnelState.failed,
        )
        .length;
    if (n <= 0) return 'forward';
    return n == 1 ? '1 active' : '$n active';
  }

  HealthStatus _pctHealth(int percent) {
    if (percent >= 90) return HealthStatus.failed;
    if (percent >= 75) return HealthStatus.warning;
    return HealthStatus.healthy;
  }

  /// M48 §4: "Cluster node" band for an RHCOS host. Read-only.
  Widget _clusterNodeBand(KelolaColors c) {
    final node = _node;
    final bastion = _bastionId == null ? null : _hostsById[_bastionId];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionSlab('Cluster node'),
        RiskBand.forHealth(
          status: node?.health ?? HealthStatus.unknown,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (node == null)
                Text(
                  _nodeError ?? 'Not read yet',
                  style: KelolaType.body(color: c.muted, size: 13),
                )
              else ...[
                FactGroup(
                  heading: null,
                  framed: false,
                  entries: [
                    FactEntry(
                      label: 'Booted',
                      value: node.bootedVersion.isEmpty
                          ? 'unknown'
                          : node.bootedVersion,
                    ),
                    FactEntry(label: 'Update', value: node.updateLabel),
                    for (final u in kCoreOsUnits)
                      FactEntry(label: u, value: node.unitState(u)),
                    FactEntry(label: 'Containers', value: node.containersLabel),
                    FactEntry(
                      label: 'Kubelet log',
                      value: !node.kubeletRead
                          ? 'not readable'
                          : node.kubeletWarnings.isEmpty
                              ? 'no warnings in 15m'
                              : '${node.kubeletWarnings.length} warnings in 15m',
                    ),
                  ],
                ),
                for (final line in node.kubeletWarnings.take(5))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      line,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KelolaType.mono(color: c.muted, size: 10.5),
                    ),
                  ),
              ],
            ],
          ),
        ),
        if (bastion != null) ...[
          const SizedBox(height: 6),
          ServiceRow(
            key: const ValueKey('coreos-bastion-link'),
            risk: RiskLevel.read,
            name: 'Node of cluster on «${bastion.alias}»',
            meta: 'open Kubernetes',
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => KubernetesHomeScreen(hostId: bastion.id),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _open(Widget Function(String hostId) builder) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => builder(widget.hostId)));
    if (!mounted) {
      return;
    }
    await _reloadPendingUpdates();
    unawaited(_reloadClusterKind());
    // The Apache lens writes the mod_php memo after a host read.
    unawaited(_reloadApacheModPhp());
  }

  /// Cached read only, never SSH. Picks up what the Kubernetes home just
  /// read, so the tile matches the band title on the way back.
  Future<void> _reloadClusterKind() async {
    try {
      final store = await ref.read(clusterKindStoreProvider.future);
      final kind = await store.read(widget.hostId);
      if (mounted) {
        setState(() => _clusterKind = kind);
      }
    } catch (_) {
      // Cache only; the tile falls back to Kubernetes.
    }
  }

  /// Cached detection, never SSH. Any store failure reads as no cache.
  Future<ServiceDetection?> _readStackCache() async {
    try {
      final store = await ref.read(serviceLensStoreProvider.future);
      return await store.read(widget.hostId);
    } catch (_) {
      return null;
    }
  }

  /// Cached mod_php fact, never SSH. Any store failure reads as unknown.
  Future<bool?> _readApacheModPhp() async {
    try {
      final store = await ref.read(serviceLensStoreProvider.future);
      return (await store.readMemo(widget.hostId))?.apacheModPhp;
    } catch (_) {
      return null;
    }
  }

  Future<void> _loadStackCache() async {
    final cached = await _readStackCache();
    final modPhp = await _readApacheModPhp();
    if (!mounted) {
      return;
    }
    final shown = _stack;
    // Never let an older cached read replace a newer one on screen; the
    // memo still applies to whatever is shown.
    final take =
        cached != null && (shown == null || cached.readAt.isAfter(shown.readAt));
    setState(() {
      _apacheModPhp = modPhp;
      if (take) _stack = cached;
    });
  }

  /// M53: the mod_php memo again (a lens may have written it since), never
  /// SSH. Called after a fresh detection and on return from a lens.
  Future<void> _reloadApacheModPhp() async {
    final modPhp = await _readApacheModPhp();
    if (!mounted || modPhp == _apacheModPhp) {
      return;
    }
    setState(() => _apacheModPhp = modPhp);
  }

  /// M52 §2a: runs [ServiceDetectProbe] when [force] or when the cached
  /// read is missing or stale. Failure never touches the rest of the
  /// dashboard; it is shown only when [force] (pull-to-refresh).
  Future<void> _detectServices(
    Host host,
    HostFacts facts, {
    required bool force,
  }) async {
    try {
      final cached = await _readStackCache();
      if (!force &&
          cached != null &&
          !StackSection.isStale(cached, DateTime.now())) {
        return;
      }
      if (!mounted) {
        return;
      }
      // M52c: sudo for docker only on a user's pull-to-refresh; an
      // automatic read that could not list containers keeps the last list.
      final detection = (await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: ServiceDetectProbe(dockerSudo: force),
        facts: facts,
      )).keepingContainersOf(cached);
      if (!mounted) {
        return;
      }
      setState(() {
        _stack = detection;
        _stackError = null;
      });
      try {
        final store = await ref.read(serviceLensStoreProvider.future);
        await store.write(host.id, detection);
      } catch (_) {
        // Cache only.
      }
      await _reloadApacheModPhp();
    } catch (e) {
      if (force && mounted) {
        setState(
          () => _stackError = 'Could not detect services: ${describeSshError(e)}',
        );
      }
    }
  }

  Future<void> _reloadPendingUpdates() async {
    final pending = await ref
        .read(hostRepositoryProvider)
        .knownPendingUpdates(widget.hostId);
    if (!mounted) {
      return;
    }
    setState(() => _pendingUpdates = pending ?? _pendingUpdates);
  }

  Future<void> _editNote() async {
    final host = _host;
    if (host == null) {
      return;
    }
    final ctrl = TextEditingController(text: host.note ?? '');
    final saved = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.kc.ink,
      builder: (ctx) {
        return KelolaSheet(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Host note',
                style: KelolaType.display(color: ctx.kc.text, size: 16),
              ),
              const SizedBox(height: 8),
              Text(
                'Local only. Searchable. Not sent to the host.',
                style: KelolaType.body(color: ctx.kc.muted, size: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: ctrl,
                maxLines: 4,
                style: KelolaType.body(color: ctx.kc.text, size: 15),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(ctrl.text),
                style: FilledButton.styleFrom(backgroundColor: ctx.kc.amber),
                child: Text(
                  'Save',
                  style: KelolaType.display(color: ctx.kc.ink, size: 13),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
    ctrl.dispose();
    if (saved == null) {
      return;
    }
    await ref
        .read(hostRepositoryProvider)
        .updateNote(host.id, saved.trim().isEmpty ? null : saved.trim());
    await _refresh();
  }

  Future<void> _openEdit() async {
    final host = _host;
    if (host == null) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EditHostScreen(hostId: host.id)),
    );
    final updated = await ref.read(hostRepositoryProvider).get(host.id);
    if (!mounted) {
      return;
    }
    setState(() => _host = updated ?? host);
  }

  Future<void> _openDetails() async {
    final host = _host;
    if (host == null) {
      return;
    }
    final pinned = await ref.read(hostRepositoryProvider).pinnedKey(host.id);
    if (!mounted) {
      return;
    }
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HostDetailsScreen(
          host: host,
          jumpVia: jumpViaLabel(host, _hostsById),
          facts: _facts ?? HostFacts.undiscovered,
          pinnedKey: pinned,
          connected: ref.read(sessionPoolProvider).hasLiveSession(host.id),
          onEdit: _openEdit,
          checkSudoRules: _sudoRulesCheck(host),
          checkReaderRole: _readerRoleCheck(host),
          readSudoFiles: _sudoFilesRead(host),
          readSudoFilesWithPassword: _sudoFilesRead(host) == null
              ? null
              : (ctx) => readKelolaSudoFilesWithPassword(
                  context: ctx,
                  ref: ref,
                  host: host,
                  facts: _facts,
                ),
          removeSudoRule: _sudoFilesRead(host) == null
              ? null
              : (ctx, removal) => removeKelolaSudoRule(
                  context: ctx,
                  ref: ref,
                  host: host,
                  removal: removal,
                  facts: _facts,
                ),
          onRevealSerial: () {
            return ref
                .read(hostRepositoryProvider)
                .recordAudit(
                  hostId: host.id,
                  hostAlias: host.alias,
                  remoteUser: host.username,
                  title: revealedSerialAuditTitle,
                  command: revealedSerialAuditCommand,
                  risk: RiskLevel.read.name,
                  usedSudo: false,
                );
          },
        ),
      ),
    );
    final updated = await ref.read(hostRepositoryProvider).get(host.id);
    if (!mounted) {
      return;
    }
    setState(() => _host = updated ?? host);
  }

  Future<void> _openUnits({required bool failedOnly}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            UnitsScreen(hostId: widget.hostId, failedOnly: failedOnly),
      ),
    );
    if (mounted) {
      await _refresh();
    }
  }

  Future<void> _toggleReadOnly(Host host) async {
    final turningOn = !host.readOnly;
    final ok = await showMutateConfirm(
      context,
      title: turningOn
          ? 'Make ${host.alias} read-only?'
          : 'Allow writes on ${host.alias}?',
      body: turningOn
          ? 'Reboot, Flush caches, and other changes will be blocked until you turn this off.'
          : 'Reboot, Flush caches, and other mutate actions will run again.',
      confirmLabel: turningOn ? 'Read-only' : 'Allow writes',
    );
    if (!ok || !mounted) {
      return;
    }
    await ref.read(hostRepositoryProvider).setReadOnly(host.id, turningOn);
    final updated = await ref.read(hostRepositoryProvider).get(host.id);
    if (!mounted) {
      return;
    }
    setState(() => _host = updated ?? host);
  }

  Future<void> _deleteHost(Host host) async {
    if (!await confirmRemoveHost(context, host.alias)) {
      return;
    }
    await ref.read(sessionPoolProvider).disconnect(host.id);
    await ref.read(hostRepositoryProvider).delete(host.id);
    await forgetClusterKind(ref.read(clusterKindStoreProvider.future), host.id);
    await forgetServiceLens(
      ref.read(serviceLensStoreProvider.future),
      host.id,
    );
    if (!mounted) {
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      openHostsRoot(context);
    }
  }

  /// Null when there is no live session or no facts to compare against: the
  /// details screen must not open a connection to show a warning.
  /// Host details' "Kelola sudo rules": a read without a password, on a live
  /// session only (like [_sudoRulesCheck]).
  Future<KelolaSudoFiles> Function()? _sudoFilesRead(Host host) {
    final facts = _facts;
    if (facts == null || !ref.read(sessionPoolProvider).hasLiveSession(host.id)) {
      return null;
    }
    return () => ref.read(sessionPoolProvider).execute(
      host,
      const KelolaSudoFilesProbe(),
      facts: facts,
    );
  }

  Future<bool> Function()? _sudoRulesCheck(Host host) {
    final facts = _facts;
    if (facts == null || !ref.read(sessionPoolProvider).hasLiveSession(host.id)) {
      return null;
    }
    return () async {
      final snapshot = await ref.read(sessionPoolProvider).execute(
            host,
            const SudoRulesProbe(),
            facts: facts,
          );
      return sudoRulesOutdated(snapshot, user: host.username, facts: facts);
    };
  }

  /// Host details' "Kubernetes reader" row: whether the read-only role
  /// predates the newest rule. Only for hosts that can have a reader, on a
  /// live session (a read, no password).
  Future<bool> Function()? _readerRoleCheck(Host host) {
    final facts = _facts;
    if (facts == null ||
        !kelolaReaderSupported(kubectlFlavor(facts)) ||
        !ref.read(sessionPoolProvider).hasLiveSession(host.id)) {
      return null;
    }
    return () async {
      final status = await ref.read(sessionPoolProvider).execute(
            host,
            const K8sReaderStatusProbe(),
            facts: facts,
          );
      return status.roleOutdated;
    };
  }

  Future<void> _enableKelolaSudo(Host host) async {
    final ok = await runEnableKelolaSudoFlow(
      context: context,
      ref: ref,
      host: host,
      facts: _facts,
    );
    if (!ok || !mounted) {
      return;
    }
    final refreshed = await ref.read(hostRepositoryProvider).get(host.id);
    if (!mounted) {
      return;
    }
    setState(() {
      if (refreshed != null) {
        _host = refreshed;
      }
    });
  }

  Future<void> _hostVerb(
    Host host,
    HostVerb verb, {
    required String title,
    required String body,
    required String confirm,
    required RiskLevel risk,
  }) async {
    final ok = await confirmHostAction(
      context,
      hostAlias: host.alias,
      title: title,
      body: body,
      confirmLabel: confirm,
      risk: risk,
    );
    if (!ok || !mounted) {
      return;
    }
    try {
      await requireDestructivePresence(
        ref.read(hardwareSignerProvider),
        risk: risk,
        reason: title,
      );
      if (!mounted) {
        return;
      }
      final msg = await runHostProbe(
        ref: ref,
        context: context,
        host: host,
        probe: HostActionProbe(verb),
        facts: _facts,
      );
      if (verb == HostVerb.reboot || verb == HostVerb.poweroff) {
        await ref.read(sessionPoolProvider).disconnect(host.id);
      }
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (e) {
      if (verb == HostVerb.reboot || verb == HostVerb.poweroff) {
        await ref.read(sessionPoolProvider).disconnect(host.id);
      }
      if (!mounted) {
        return;
      }
      final updated = await ref.read(hostRepositoryProvider).get(host.id);
      setState(() {
        _error = describeSshError(e);
        if (updated != null) {
          _host = updated;
        }
      });
    }
  }

  static String _formatUp(Duration d) {
    final days = d.inDays;
    if (days > 0) {
      return '${days}d';
    }
    return '${d.inHours}h';
  }
}

class HostDashboardMenuButton extends StatelessWidget {
  const HostDashboardMenuButton({
    super.key,
    required this.onNote,
    required this.onEdit,
    required this.onDetails,
    required this.onAudit,
    required this.onRemove,
    this.onDiagnostic,
    this.onEnableSudo,
  });

  final VoidCallback onNote;
  final VoidCallback onEdit;
  final VoidCallback onDetails;
  final VoidCallback onAudit;
  final VoidCallback onRemove;
  final VoidCallback? onDiagnostic;
  final VoidCallback? onEnableSudo;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'More',
      padding: EdgeInsets.zero,
      child: Builder(
        builder: (context) =>
            KelolaChromeIconButton.plate(context, Icons.more_vert_rounded),
      ),
      onSelected: (v) {
        switch (v) {
          case 'note':
            onNote();
          case 'edit':
            onEdit();
          case 'details':
            onDetails();
          case 'enable_sudo':
            onEnableSudo?.call();
          case 'diagnostic':
            onDiagnostic?.call();
          case 'audit':
            onAudit();
          case 'delete':
            onRemove();
        }
      },
      itemBuilder: (context) {
        final c = context.kc;
        return [
          const PopupMenuItem(value: 'note', child: Text('Note')),
          const PopupMenuItem(value: 'edit', child: Text('Edit host')),
          const PopupMenuItem(value: 'details', child: Text('Host details')),
          if (onEnableSudo != null)
            const PopupMenuItem(
              value: 'enable_sudo',
              child: Text('Enable Kelola sudo…'),
            ),
          if (onDiagnostic != null)
            const PopupMenuItem(
              value: 'diagnostic',
              child: Text('Diagnostic pack'),
            ),
          const PopupMenuItem(value: 'audit', child: Text('Audit log')),
          PopupMenuItem(
            value: 'delete',
            child: Text('Remove host', style: TextStyle(color: c.red)),
          ),
        ];
      },
    );
  }
}
