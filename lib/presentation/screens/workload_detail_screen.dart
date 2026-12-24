import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/k8s/cluster_policy.dart';
import 'package:kelola/domain/k8s/cluster_resources.dart';
import 'package:kelola/domain/k8s/workload.dart';
import 'package:kelola/domain/k8s/workload_actions.dart';
import 'package:kelola/domain/probes/cluster_resource_probes.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/workload_action_probe.dart';
import 'package:kelola/domain/probes/workload_logs_probe.dart';
import 'package:kelola/domain/probes/workload_probes.dart';
import 'package:kelola/domain/probes/workload_yaml_probe.dart';
import 'package:kelola/presentation/screens/workload_yaml_screen.dart';
import 'package:kelola/presentation/destructive_auth.dart';
import 'package:kelola/presentation/host_session.dart';
import 'package:kelola/presentation/screens/workload_exec_sheet.dart';
import 'package:kelola/presentation/widgets/confirm_workload_action.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart' show KelolaEmpty;
import 'package:kelola/providers.dart';

/// Popped result that tells the list its rows are out of date.
const workloadDeleted = true;

class WorkloadDetailScreen extends ConsumerStatefulWidget {
  const WorkloadDetailScreen({
    super.key,
    required this.host,
    required this.facts,
    required this.workload,
    this.onChanged,
    this.now,
  });

  final Host host;
  final HostFacts facts;
  final K8sWorkload workload;

  /// Called after an action changed the workload, so the list behind this
  /// screen knows its rows are old.
  final VoidCallback? onChanged;

  /// Test seam for revision ages. Production uses the wall clock.
  final DateTime Function()? now;

  @override
  ConsumerState<WorkloadDetailScreen> createState() =>
      _WorkloadDetailScreenState();
}

class _WorkloadDetailScreenState extends ConsumerState<WorkloadDetailScreen> {
  late K8sWorkload _row;
  String _describe = '';
  List<K8sEvent> _events = const [];
  List<K8sTopRow> _top = const [];
  String _logs = '';
  List<K8sRevision> _history = const [];
  String? _historyError;
  bool _historyErrorFromServer = false;
  String? _error;
  bool _busy = true;

  @override
  void initState() {
    super.initState();
    _row = widget.workload;
    _load();
  }

  /// [rereadRow] also reads the ready count again. The first load skips it:
  /// the row came from a list read moments ago.
  Future<void> _load({bool rereadRow = false}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(enrollmentProvider.notifier).ensureKey();
      if (!mounted) {
        return;
      }
      var row = _row;
      String describe = '';
      var events = const <K8sEvent>[];
      var top = const <K8sTopRow>[];
      var history = const <K8sRevision>[];
      String? historyError;
      var historyErrorFromServer = false;
      String? error;

      try {
        describe = await runHostProbe(
          ref: ref,
          context: context,
          host: widget.host,
          probe: WorkloadDescribeProbe(
            kind: row.kind,
            namespace: row.namespace,
            name: row.name,
          ),
          facts: widget.facts,
        );
      } catch (e) {
        error = describeSshError(e);
      }
      if (!mounted) {
        return;
      }

      try {
        events = await runHostProbe(
          ref: ref,
          context: context,
          host: widget.host,
          probe: WorkloadEventsProbe(
            namespace: row.namespace,
            name: row.name,
          ),
          facts: widget.facts,
        );
      } catch (e) {
        error ??= describeSshError(e);
      }
      if (!mounted) {
        return;
      }

      try {
        top = await runHostProbe(
          ref: ref,
          context: context,
          host: widget.host,
          probe: WorkloadTopProbe(
            namespace: row.namespace,
            pod: row.kind == K8sKind.pod ? row.name : null,
          ),
          facts: widget.facts,
        );
      } catch (_) {
        // metrics-server is optional; describe and events still stand.
      }

      if (workloadHasHistory(row.kind) && mounted) {
        try {
          final revs = await runHostProbe(
            ref: ref,
            context: context,
            host: widget.host,
            probe: RolloutHistoryProbe(namespace: row.namespace),
            facts: widget.facts,
          );
          history = revisionsOf(revs, row);
        } on K8sReadException catch (e) {
          historyError = e.toString();
          historyErrorFromServer = true;
        } catch (e) {
          historyError = describeSshError(e);
        }
      }

      // Last, so a change has had the longest to show in the count.
      if (rereadRow && mounted) {
        try {
          final fresh = await runHostProbe(
            ref: ref,
            context: context,
            host: widget.host,
            probe: WorkloadGetProbe(
              kind: row.kind,
              namespace: row.namespace,
              name: row.name,
            ),
            facts: widget.facts,
          );
          // A read through the reader account carries no container config.
          row = fresh?.copyWith(config: fresh.config ?? row.config) ?? row;
        } catch (e) {
          error ??= describeSshError(e);
        }
      }

      if (!mounted) {
        return;
      }
      setState(() {
        _row = row;
        _describe = describe;
        _events = events;
        _top = top;
        _history = history;
        _historyError = historyError;
        _historyErrorFromServer = historyErrorFromServer;
        _error = error;
      });
    } catch (e) {
      setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _logsTap() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final logs = await runHostProbe(
        ref: ref,
        context: context,
        host: widget.host,
        probe: WorkloadLogsProbe(_row),
        facts: widget.facts,
      );
      if (!mounted) {
        return;
      }
      setState(() => _logs = logs);
    } catch (e) {
      setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _openYaml() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final yaml = await runHostProbe(
        ref: ref,
        context: context,
        host: widget.host,
        probe: WorkloadYamlGetProbe(workload: _row),
        facts: widget.facts,
      );
      if (!mounted) {
        return;
      }
      final applied = await Navigator.of(context).push<bool>(
        MaterialPageRoute<bool>(
          builder: (_) => WorkloadYamlScreen(
            host: widget.host,
            facts: widget.facts,
            workload: _row,
            initialYaml: yaml,
          ),
        ),
      );
      if (applied == true && mounted) {
        widget.onChanged?.call();
        await _load(rereadRow: true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = describeSshError(e));
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _act(WorkloadVerb verb, {int? replicas}) async {
    final allowed = await confirmWorkloadAction(
      context,
      hostAlias: widget.host.alias,
      workload: _row,
      verb: verb,
      replicas: replicas,
    );
    if (!allowed || !mounted) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await requireDestructivePresence(
        ref.read(hardwareSignerProvider),
        risk: workloadActionRisk(verb),
        reason: '${verb.name} ${_row.title}',
      );
      if (!mounted) {
        return;
      }
      await runHostProbe(
        ref: ref,
        context: context,
        host: widget.host,
        probe: WorkloadActionProbe(
          workload: _row,
          verb: verb,
          replicas: replicas,
        ),
        facts: widget.facts,
      );
      if (verb == WorkloadVerb.delete) {
        if (mounted) {
          Navigator.of(context).pop(workloadDeleted);
        }
        return;
      }
      widget.onChanged?.call();
      await _load(rereadRow: true);
    } on ReadOnlyViolation {
      setState(() => _error = 'This host is read-only.');
    } catch (e) {
      setState(() => _error = describeSshError(e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final row = _row;
    return KelolaWashScaffold(
      appBar: KelolaHostAppBar(
        hostAlias: widget.host.alias,
        title: row.title,
        contextLine: '${row.kind.short} · ${row.readyLabel}'
            '${row.phase.isEmpty ? '' : ' · ${row.phase}'}',
      ),
      body: Column(
        children: [
          if (_busy)
            LinearProgressIndicator(
              minHeight: 1.5,
              backgroundColor: c.surface,
              color: c.amber,
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _load(rereadRow: true),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: kelolaScrollPadding(context),
                children: [
                  if (_error != null) ...[
                    KelolaError(
                      message: _error!,
                      sudoUser: widget.host.username,
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (_row.config != null &&
                      _row.config!.containers.isNotEmpty) ...[
                    const SectionSlab('Containers'),
                    const SizedBox(height: 6),
                    for (final ct in _row.config!.containers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ServiceRow(
                          risk: RiskLevel.read,
                          status: containerHygieneOk(_row, ct)
                              ? HealthStatus.healthy
                              : HealthStatus.warning,
                          name: ct.init ? '${ct.name} (init)' : ct.name,
                          meta: ct.resourcesLabel,
                          // Flags first: the line ellipsizes, and the flags
                          // are why the row may be amber. The image ref is
                          // long and goes last.
                          detail: [
                            if (ct.privileged) 'privileged',
                            if (!ct.init)
                              'readiness ${ct.readinessProbe ? 'yes' : 'no'}',
                            if (!ct.init)
                              'liveness ${ct.livenessProbe ? 'yes' : 'no'}',
                            if (ct.image.isNotEmpty) ct.image,
                          ].join(' · '),
                        ),
                      ),
                    const SizedBox(height: 6),
                  ],
                  if (_describe.isNotEmpty) ...[
                    const SectionSlab('Describe'),
                    const SizedBox(height: 6),
                    RiskBand(
                      risk: RiskLevel.read,
                      child: SelectableText(
                        _describe,
                        style: KelolaType.mono(color: c.muted, size: 10.5),
                      ),
                    ),
                  ] else if (!_busy && _error == null)
                    const KelolaEmpty(
                      body: 'No describe output. Pull to refresh.',
                    ),
                  if (_events.isNotEmpty) ...[
                    const SectionSlab('Events'),
                    const SizedBox(height: 6),
                    for (final ev in _events)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ServiceRow(
                          risk: RiskLevel.read,
                          status: ev.type.toLowerCase() == 'warning'
                              ? HealthStatus.warning
                              : HealthStatus.healthy,
                          name: ev.reason.isEmpty ? ev.type : ev.reason,
                          meta: ev.message,
                          kicker: ev.when.isEmpty ? ev.type : ev.when,
                        ),
                      ),
                  ],
                  if (workloadHasHistory(row.kind) &&
                      (_historyError != null || !_busy)) ...[
                    const SectionSlab('History'),
                    const SizedBox(height: 6),
                    if (_historyError != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _historyError!,
                          style: _historyErrorFromServer
                              ? KelolaType.mono(color: c.muted, size: 12)
                              : KelolaType.body(color: c.muted, size: 13),
                        ),
                      )
                    else if (_history.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'No rollout history kept',
                          style: KelolaType.body(color: c.muted, size: 13),
                        ),
                      )
                    else ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          _history.length == 1
                              ? 'Last revision kept by the cluster'
                              : 'Last ${_history.length} revisions kept by the cluster',
                          style: KelolaType.body(color: c.muted, size: 12),
                        ),
                      ),
                      for (final r in _history)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: ServiceRow(
                            risk: RiskLevel.read,
                            status: r.current ? row.health : null,
                            kicker: [
                              if (r.current) 'current',
                              r.ageLabel(
                                widget.now?.call() ?? DateTime.now().toUtc(),
                              ),
                            ].where((s) => s.isNotEmpty).join(' · '),
                            name: 'revision ${r.revision}',
                            meta: r.changeLabel,
                            detail:
                                r.changeCause.isEmpty ? null : r.changeCause,
                          ),
                        ),
                    ],
                  ],
                  if (_top.isNotEmpty) ...[
                    const SectionSlab('Top'),
                    const SizedBox(height: 6),
                    for (final t in _top)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ServiceRow(
                          risk: RiskLevel.read,
                          name: t.name,
                          meta: '${t.cpu} · ${t.memory}',
                        ),
                      ),
                  ],
                  if (_logs.isNotEmpty) ...[
                    const SectionSlab('Logs'),
                    const SizedBox(height: 6),
                    RiskBand(
                      risk: RiskLevel.read,
                      child: SelectableText(
                        _logs,
                        style: KelolaType.mono(color: c.muted, size: 10.5),
                      ),
                    ),
                  ],
                  const SectionSlab('Actions'),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ServiceRow(
                      risk: RiskLevel.read,
                      name: 'YAML',
                      meta: 'read · then guarded apply',
                      onTap: _busy ? null : _openYaml,
                    ),
                  ),
                  if (workloadCanLogs(row.kind))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ServiceRow(
                        risk: RiskLevel.read,
                        name: 'Logs',
                        meta: 'read · last 80 lines',
                        onTap: _busy ? null : _logsTap,
                      ),
                    ),
                  if (workloadCanExec(row.kind))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ServiceRow(
                        risk: RiskLevel.mutate,
                        name: 'Exec',
                        meta: 'mutate · one-shot, no PTY',
                        onTap: _busy
                            ? null
                            : () => openWorkloadExecSheet(
                                  context,
                                  host: widget.host,
                                  facts: widget.facts,
                                  workload: row,
                                ),
                      ),
                    ),
                  if (workloadCanRestart(row.kind))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ServiceRow(
                        risk: RiskLevel.mutate,
                        name: 'Restart',
                        meta: 'mutate · rollout restart',
                        onTap: _busy
                            ? null
                            : () => _act(WorkloadVerb.restart),
                      ),
                    ),
                  if (workloadCanScale(row.kind)) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ServiceRow(
                        risk: RiskLevel.mutate,
                        name: 'Scale up',
                        meta: 'mutate · ${row.desired} to ${nextScaleUp(row.desired)}',
                        onTap: _busy
                            ? null
                            : () => _act(
                                  WorkloadVerb.scale,
                                  replicas: nextScaleUp(row.desired),
                                ),
                      ),
                    ),
                    if (row.desired > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ServiceRow(
                          risk: RiskLevel.mutate,
                          name: 'Scale down',
                          meta:
                              'mutate · ${row.desired} to ${nextScaleDown(row.desired)}',
                          onTap: _busy
                              ? null
                              : () => _act(
                                    WorkloadVerb.scale,
                                    replicas: nextScaleDown(row.desired),
                                  ),
                        ),
                      ),
                  ],
                  if (workloadCanDelete(row.kind))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: ServiceRow(
                        risk: RiskLevel.destructive,
                        name: 'Delete',
                        meta: 'destructive · type ${row.title}',
                        onTap: _busy
                            ? null
                            : () => _act(WorkloadVerb.delete),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
