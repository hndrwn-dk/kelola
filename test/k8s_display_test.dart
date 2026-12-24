import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/k8s/custom_columns.dart';
import 'package:kelola/domain/k8s/workload.dart';
import 'package:kelola/domain/k8s/workload_home_summary.dart';
import 'package:kelola/domain/k8s/workload_parser.dart';
import 'package:kelola/domain/k8s/workload_view.dart';
import 'package:kelola/domain/probes/workload_action_probe.dart';
import 'package:kelola/domain/probes/workload_probes.dart';

final _now = DateTime.utc(2026, 12, 24, 13);

Map<String, dynamic> _pod({
  String name = 'web-1',
  String namespace = 'shop',
  int restarts = 7,
  bool ready = true,
  String phase = 'Running',
  String? startedAt,
  String? deletedAt,
}) => {
  'kind': 'Pod',
  'metadata': {
    'name': name,
    'namespace': namespace,
    'deletionTimestamp': ?deletedAt,
  },
  'status': {
    'phase': phase,
    'containerStatuses': [
      {
        'ready': ready,
        'restartCount': restarts,
        if (startedAt != null)
          'state': {
            'running': {'startedAt': startedAt},
          },
        'lastState': {
          'terminated': {'reason': 'Unknown'},
        },
      },
    ],
  },
};

K8sWorkload _parse(Map<String, dynamic> pod) =>
    parseWorkloadList(jsonEncode(pod), now: _now).rows.single;

/// The same read through the reader account's table.
K8sWorkload _parseTable(Map<String, String> values) {
  final header = kWorkloadReaderColumns.map((c) => c.$1).join(' ');
  final row = kWorkloadReaderColumns
      .map((c) => values[c.$2] ?? '<none>')
      .join(' ');
  return parseWorkloadList('$header\n$row\n', now: _now).rows.single;
}

void main() {
  group('restarts', () {
    test('old restarts of a ready pod are not "restarting"', () {
      final pod = _parse(_pod(startedAt: '2026-12-24T06:00:00Z'));
      expect(pod.restarting, isFalse);
      expect(pod.health, HealthStatus.healthy);
      expect(pod.phase, 'Running');
      // The lifetime count stays visible.
      expect(workloadMeta(pod), 'pod · 1/1 · Running · 7 restarts');
      final home = WorkloadHomeSummary.from([pod]);
      expect(home.restartingCount, 0);
      expect(home.worst, isEmpty);
    });

    test('a pod that restarted in the last hour is still flagged', () {
      final pod = _parse(_pod(startedAt: '2026-12-24T12:40:00Z'));
      expect(pod.restarting, isTrue);
      expect(pod.health, HealthStatus.warning);
      expect(WorkloadHomeSummary.from([pod]).restartingCount, 1);
    });

    test('unknown or future start time, or not ready, stays flagged', () {
      for (final pod in [
        _pod(),
        _pod(startedAt: 'junk'),
        _pod(startedAt: '2026-12-24T15:00:00Z'),
        _pod(startedAt: '2026-12-24T06:00:00Z', ready: false),
      ]) {
        expect(_parse(pod).restarting, isTrue, reason: '$pod');
        expect(_parse(pod).health, HealthStatus.warning, reason: '$pod');
      }
    });

    test('the newest container start decides', () {
      final raw = _pod(startedAt: '2026-12-24T06:00:00Z');
      final containers =
          (raw['status'] as Map<String, dynamic>)['containerStatuses'] as List;
      final pod = _parse({
        ...raw,
        'status': {
          'phase': 'Running',
          'containerStatuses': [
            ...containers,
            {
              'ready': true,
              'restartCount': 1,
              'state': {
                'running': {'startedAt': '2026-12-24T12:55:00Z'},
              },
            },
          ],
        },
      });
      expect(pod.restarting, isTrue);
    });

    test('the reader table agrees', () {
      Map<String, String> row(String started) => {
        '.kind': 'Pod',
        '.metadata.namespace': 'shop',
        '.metadata.name': 'web-1',
        '.status.phase': 'Running',
        '.status.containerStatuses[*].ready': 'true,true',
        '.status.containerStatuses[*].restartCount': '7,0',
        '.status.containerStatuses[*].state.running.startedAt': started,
      };
      const old = '2026-12-24T06:00:00Z';
      expect(_parseTable(row('$old,$old')).restarting, isFalse);
      expect(
        _parseTable(row('$old,2026-12-24T12:55:00Z')).restarting,
        isTrue,
      );
      // One of two start times is missing.
      expect(_parseTable(row(old)).restarting, isTrue);
    });
  });

  group('a pod being deleted', () {
    const at = '2026-12-24T12:59:50Z';

    test('shows Terminating, not Running, and is not a problem', () {
      for (final ready in [true, false]) {
        final pod = _parse(_pod(ready: ready, deletedAt: at));
        expect(pod.phase, 'Terminating');
        expect(pod.terminating, isTrue);
        expect(pod.notReady, isFalse);
        expect(pod.restarting, isFalse);
        expect(pod.health, HealthStatus.unknown);
        final home = WorkloadHomeSummary.from([pod]);
        expect(home.notReadyCount, 0);
        expect(home.worst, isEmpty);
      }
    });

    test('a pending one is not counted as pending', () {
      final pod = _parse(_pod(phase: 'Pending', ready: false, deletedAt: at));
      expect(pod.pending, isFalse);
      expect(pod.crashLooping, isFalse);
    });

    test('the reader table agrees', () {
      final pod = _parseTable({
        '.kind': 'Pod',
        '.metadata.namespace': 'shop',
        '.metadata.name': 'web-1',
        '.metadata.deletionTimestamp': at,
        '.status.phase': 'Running',
        '.status.containerStatuses[*].ready': 'true',
        '.status.containerStatuses[*].restartCount': '0',
      });
      expect(pod.phase, 'Terminating');
    });

    test('CoreDNS readiness looks at the pods that stay', () {
      K8sWorkload dns(String name, {bool ready = true, String? deletedAt}) =>
          _parse(
            _pod(
              name: name,
              namespace: 'kube-system',
              restarts: 0,
              ready: ready,
              deletedAt: deletedAt,
            ),
          );
      final leaving = dns('coredns-old', deletedAt: at);
      expect(coreDnsReadyFromWorkloads([leaving, dns('coredns-a')]), isTrue);
      expect(
        coreDnsReadyFromWorkloads([leaving, dns('coredns-a', ready: false)]),
        isFalse,
      );
      expect(coreDnsReadyFromWorkloads([leaving]), isFalse);
    });
  });

  group('one workload read', () {
    const probe = WorkloadGetProbe(
      kind: K8sKind.deployment,
      namespace: 'shop',
      name: 'web',
    );
    final facts = HostFacts.undiscovered.copyWith(runtimes: const ['kubectl']);

    test('is a read of that object only', () {
      expect(probe.risk, RiskLevel.read);
      final cmd = probe.command(facts);
      expect(
        cmd,
        contains(
          "kubectl get 'deployment/web' --namespace='shop' --output=json",
        ),
      );
      // The reader account never prints the pod template.
      final reader = cmd.split(' 2>/dev/null || ').first;
      expect(reader, contains('--output=custom-columns='));
      expect(reader, isNot(contains('--output=json')));
    });

    test('parses one object; junk is null, never a throw', () {
      final row = probe.parse(
        '{"kind":"Deployment","metadata":{"name":"web","namespace":"shop"},'
        '"spec":{"replicas":0},"status":{}}',
        '',
        0,
      )!;
      expect(row.readyLabel, '0/0');
      expect(row.phase, 'scaled to 0');
      expect(probe.parse('', 'NotFound', 1), isNull);
      expect(probe.parse('---NO_KUBECTL---', '', 1), isNull);
    });
  });

  test('the shown command is the kubectl line, without the wrapper', () {
    const probe = WorkloadActionProbe(
      workload: K8sWorkload(
        kind: K8sKind.deployment,
        namespace: 'shop',
        name: 'web',
        ready: 1,
        desired: 1,
      ),
      verb: WorkloadVerb.restart,
    );
    String shown(List<String> runtimes) =>
        probe.shownCommand(HostFacts.undiscovered.copyWith(runtimes: runtimes));
    expect(shown(['kubectl']), 'kubectl -n shop rollout restart deployment/web');
    expect(shown(['k3s']), 'k3s kubectl -n shop rollout restart deployment/web');
    expect(shown(['oc']), 'oc -n shop rollout restart deployment/web');
  });
}
