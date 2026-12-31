import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/k8s/workload.dart';
import 'package:kelola/domain/containers/container_row.dart';

enum ContainerListFilter { running, paused, stopped, unhealthy, all }

enum ContainerHealth { healthy, warning, failed, unknown }

class ContainerListCounts {
  const ContainerListCounts({
    required this.running,
    required this.paused,
    required this.stopped,
    required this.unhealthy,
    required this.all,
  });

  final int running;
  final int paused;
  final int stopped;
  final int unhealthy;
  final int all;

  factory ContainerListCounts.from(List<ContainerRow> rows) {
    var running = 0;
    var paused = 0;
    var stopped = 0;
    var unhealthy = 0;
    for (final r in rows) {
      if (isUnhealthyContainer(r)) {
        unhealthy++;
      }
      if (r.running) {
        running++;
      } else if (isPausedContainer(r)) {
        paused++;
      } else if (_isStopped(r)) {
        stopped++;
      }
    }
    return ContainerListCounts(
      running: running,
      paused: paused,
      stopped: stopped,
      unhealthy: unhealthy,
      all: rows.length,
    );
  }
}

class ContainerStackGroup {
  const ContainerStackGroup({required this.label, required this.rows});

  final String label;
  final List<ContainerRow> rows;
}

class ContainerListView {
  const ContainerListView({
    required this.rows,
    required this.groups,
  });

  final List<ContainerRow> rows;
  final List<ContainerStackGroup> groups;

  bool get isEmpty => rows.isEmpty;

  static ContainerListView build(
    List<ContainerRow> rows,
    ContainerListFilter filter, {
    String query = '',
  }) {
    var list = switch (filter) {
      ContainerListFilter.running => rows.where((r) => r.running).toList(),
      ContainerListFilter.paused => rows.where(isPausedContainer).toList(),
      ContainerListFilter.stopped => rows.where(_isStopped).toList(),
      ContainerListFilter.unhealthy =>
        rows.where(isUnhealthyContainer).toList(),
      ContainerListFilter.all => rows,
    };
    final q = query.trim().toLowerCase();
    if (q.isNotEmpty) {
      list = list
          .where(
            (r) =>
                r.names.toLowerCase().contains(q) ||
                r.image.toLowerCase().contains(q) ||
                r.title.toLowerCase().contains(q),
          )
          .toList();
    }
    return ContainerListView(
      rows: list,
      groups: groupContainersByCompose(list),
    );
  }
}

bool isRestartingContainer(ContainerRow row) =>
    row.state.toLowerCase() == 'restarting';

/// Frozen, not stopped: its processes are still in memory.
bool isPausedContainer(ContainerRow row) => row.state.toLowerCase() == 'paused';

bool _isStopped(ContainerRow row) =>
    !row.running && !isRestartingContainer(row) && !isPausedContainer(row);

bool isUnhealthyContainer(ContainerRow row) {
  if (isRestartingContainer(row)) {
    return true;
  }
  return row.status.toLowerCase().contains('unhealthy');
}

ContainerListFilter defaultContainerListFilter(List<ContainerRow> rows) {
  return rows.any(isUnhealthyContainer)
      ? ContainerListFilter.unhealthy
      : ContainerListFilter.all;
}

/// The chips to draw: Paused only when a container is paused, or while it is
/// the [selected] filter, so unpausing the last one does not hide it.
List<ContainerListFilter> visibleContainerFilters(
  ContainerListCounts counts,
  ContainerListFilter selected,
) => [
  for (final f in ContainerListFilter.values)
    if (f != ContainerListFilter.paused || counts.paused > 0 || f == selected)
      f,
];

String containerListChipLabel(
  ContainerListFilter filter,
  ContainerListCounts counts,
) {
  return switch (filter) {
    ContainerListFilter.running => 'Running ${counts.running}',
    ContainerListFilter.paused => 'Paused ${counts.paused}',
    ContainerListFilter.stopped => 'Stopped ${counts.stopped}',
    ContainerListFilter.unhealthy => 'Unhealthy ${counts.unhealthy}',
    ContainerListFilter.all => 'All ${counts.all}',
  };
}

String containerListEmptyCopy(ContainerListFilter filter, {String query = ''}) {
  if (query.trim().isNotEmpty) {
    return 'No containers match.';
  }
  return switch (filter) {
    ContainerListFilter.running => 'No running containers.',
    ContainerListFilter.paused => 'No paused containers.',
    ContainerListFilter.stopped => 'No stopped containers.',
    ContainerListFilter.unhealthy => 'No unhealthy containers.',
    ContainerListFilter.all => 'No containers.',
  };
}

/// Leaves paused containers out: the line has no room for a third count, and
/// the Paused chip shows it.
String containerListKicker(
  List<ContainerRow> rows, {
  List<String> engines = const [],
}) {
  final engine = _kickerEngine(rows, engines);
  var running = 0;
  var stopped = 0;
  for (final r in rows) {
    if (r.running) {
      running++;
    } else if (!isPausedContainer(r)) {
      stopped++;
    }
  }
  return '$engine · $running RUNNING · $stopped STOPPED';
}

String _kickerEngine(List<ContainerRow> rows, List<String> engines) {
  if (rows.any((r) => r.engine == 'docker')) {
    return 'DOCKER';
  }
  if (rows.any((r) => r.engine == 'podman')) {
    return 'PODMAN';
  }
  if (engines.contains('docker')) {
    return 'DOCKER';
  }
  if (engines.contains('podman')) {
    return 'PODMAN';
  }
  if (rows.isNotEmpty && rows.first.engine.isNotEmpty) {
    return rows.first.engine.toUpperCase();
  }
  return 'DOCKER';
}

/// Group label for containers outside any compose stack.
const kStandaloneGroup = 'STANDALONE';

/// Group label for Kubernetes pods listed via `kubectl get pods`. They are
/// not Docker/Podman containers: no compose actions, and tapping one opens
/// the Kubernetes workload screen instead of `inspect`.
const kPodsGroup = 'PODS';

/// A row that came from `kubectl get pods`, not from docker/podman/crictl.
bool isKubernetesPodRow(ContainerRow r) =>
    (r.engine == 'k8s' || r.engine == 'k3s' || r.engine == 'oc') &&
    r.namespace.isNotEmpty;

List<ContainerStackGroup> groupContainersByCompose(List<ContainerRow> rows) {
  final stacks = <String, List<ContainerRow>>{};
  final standalone = <ContainerRow>[];
  final pods = <ContainerRow>[];
  for (final r in rows) {
    if (isKubernetesPodRow(r)) {
      pods.add(r);
      continue;
    }
    final project = r.composeProject.trim();
    if (project.isEmpty) {
      standalone.add(r);
    } else {
      stacks.putIfAbsent(project, () => []).add(r);
    }
  }
  final names = stacks.keys.toList()..sort();
  return [
    for (final name in names)
      ContainerStackGroup(label: name, rows: stacks[name]!),
    if (standalone.isNotEmpty)
      ContainerStackGroup(label: kStandaloneGroup, rows: standalone),
    if (pods.isNotEmpty) ContainerStackGroup(label: kPodsGroup, rows: pods),
  ];
}

String containerListMeta(ContainerRow row) {
  final state = row.state.toLowerCase();
  if (state == 'restarting') {
    return row.status.isEmpty ? 'restarting' : 'restarting · ${row.status}';
  }
  if (state == 'exited' || state == 'dead') {
    return row.status.isNotEmpty ? row.status : state;
  }
  final bits = <String>[];
  if (row.image.isNotEmpty) {
    bits.add(row.image);
  }
  return bits.join(' · ');
}

ContainerHealth containerHealth(ContainerRow row) {
  final state = row.state.toLowerCase();
  final status = row.status.toLowerCase();
  if (state == 'restarting' || status.contains('unhealthy')) {
    return ContainerHealth.warning;
  }
  if (row.running) {
    return ContainerHealth.healthy;
  }
  if (state == 'exited' || state == 'dead') {
    final code = row.exitCode;
    if (code != null && code != 0) {
      return ContainerHealth.failed;
    }
    return ContainerHealth.unknown;
  }
  return ContainerHealth.unknown;
}

String? containerUptimePill(ContainerRow row) {
  final blob = '${row.status} ';
  final days = RegExp(r'Up\s+(\d+)\s+days?', caseSensitive: false).firstMatch(blob);
  if (days != null) {
    return '${days.group(1)}d';
  }
  final hours =
      RegExp(r'Up\s+(\d+)\s+hours?', caseSensitive: false).firstMatch(blob);
  if (hours != null) {
    return '${hours.group(1)}h';
  }
  final mins =
      RegExp(r'Up\s+(\d+)\s+minutes?', caseSensitive: false).firstMatch(blob);
  if (mins != null) {
    return '${mins.group(1)}m';
  }
  return null;
}

String? containerListPill(ContainerRow row) {
  if (row.status.toLowerCase().contains('unhealthy')) {
    return 'unhealthy';
  }
  if (isPausedContainer(row)) {
    return 'paused';
  }
  return containerUptimePill(row);
}

/// The pod a Kubernetes row stands for, for the workload screen (describe,
/// events, logs, exec, history). Ready counts are not in the pod listing,
/// so a running pod reads 1/1 and anything else 0/1 until the screen loads.
K8sWorkload podWorkloadFromRow(ContainerRow r) {
  final running = r.state.toLowerCase() == 'running';
  return K8sWorkload(
    kind: K8sKind.pod,
    namespace: r.namespace,
    name: r.names,
    ready: running ? 1 : 0,
    desired: 1,
    phase: r.status,
    podPhase: r.status,
  );
}

/// Facts that let the workload probes find kubectl. The container listing
/// found kubectl/k3s itself; cached facts from an older version may not
/// carry runtimes yet.
HostFacts factsForPodRow(HostFacts facts, ContainerRow r) {
  final runtime = switch (r.engine) {
    'k3s' => 'k3s',
    'oc' => 'oc',
    _ => 'kubectl',
  };
  if (facts.hasK8s) {
    return facts;
  }
  return facts.copyWith(runtimes: [...facts.runtimes, runtime]);
}
