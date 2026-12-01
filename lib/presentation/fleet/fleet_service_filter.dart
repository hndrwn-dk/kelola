import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/stack_label.dart';

/// M52 §4: fleet service pills. Pure helpers over the per-host detection
/// cache; nothing here touches SSH.

/// How many of [hostIds] have [ServiceId] in their cached detection (any
/// state). Cache entries for other host ids are ignored. Ids with a zero
/// count are absent; iteration follows catalog order.
Map<ServiceId, int> serviceCounts(
  Map<String, ServiceDetection> cache,
  Iterable<String> hostIds,
) {
  final counts = <ServiceId, int>{};
  for (final hostId in hostIds.toSet()) {
    final detection = cache[hostId];
    if (detection == null) {
      continue;
    }
    for (final id in detection.services.map((s) => s.id).toSet()) {
      counts[id] = (counts[id] ?? 0) + 1;
    }
  }
  return {
    for (final d in kServiceCatalog)
      if (counts.containsKey(d.id)) d.id: counts[d.id]!,
  };
}

/// No filter matches everything; a filter never matches a host with no
/// cached detection.
bool matchesService(ServiceDetection? d, ServiceId? filter) {
  if (filter == null) {
    return true;
  }
  if (d == null) {
    return false;
  }
  return d.services.any((s) => s.id == filter);
}

/// Short lowercase pill label (FilterPill uppercases it).
String serviceShortLabel(ServiceId id) => switch (id) {
  ServiceId.nginx => 'nginx',
  ServiceId.apache => 'apache',
  ServiceId.mariadb => 'mariadb',
  ServiceId.mysql => 'mysql',
  ServiceId.postgres => 'postgres',
  ServiceId.phpFpm => 'php-fpm',
};

String servicePillLabel(ServiceId id, int count) =>
    '${serviceShortLabel(id)} $count';

/// M53: how many of [hostIds] carry each stack label, from the cached
/// detection and memo only. Zero counts are dropped; iteration follows enum
/// order. A host with no cached detection never counts.
Map<StackLabel, int> stackCounts(
  Map<String, ServiceDetection> cache,
  Map<String, LensMemo> memos,
  Iterable<String> hostIds,
) {
  final counts = <StackLabel, int>{};
  for (final hostId in hostIds.toSet()) {
    final d = cache[hostId];
    if (d == null) {
      continue;
    }
    final label = stackLabelFor(d, apacheModPhp: memos[hostId]?.apacheModPhp);
    if (label != null) {
      counts[label] = (counts[label] ?? 0) + 1;
    }
  }
  return {
    for (final l in StackLabel.values)
      if (counts.containsKey(l)) l: counts[l]!,
  };
}

/// The single-select fleet pick: one service or one stack label.
sealed class FleetServiceFilter {
  const FleetServiceFilter();
}

class ServiceFilterPick extends FleetServiceFilter {
  const ServiceFilterPick(this.id);
  final ServiceId id;

  @override
  bool operator ==(Object other) => other is ServiceFilterPick && other.id == id;

  @override
  int get hashCode => Object.hash('service', id);
}

class StackFilterPick extends FleetServiceFilter {
  const StackFilterPick(this.label);
  final StackLabel label;

  @override
  bool operator ==(Object other) =>
      other is StackFilterPick && other.label == label;

  @override
  int get hashCode => Object.hash('stack', label);
}

/// No filter matches everything; a filter never matches a host with no
/// cached detection.
bool matchesServiceFilter(
  ServiceDetection? d,
  LensMemo? memo,
  FleetServiceFilter? filter,
) {
  if (filter == null) {
    return true;
  }
  if (d == null) {
    return false;
  }
  return switch (filter) {
    ServiceFilterPick(:final id) => d.services.any((s) => s.id == id),
    StackFilterPick(:final label) =>
      stackLabelFor(d, apacheModPhp: memo?.apacheModPhp) == label,
  };
}

String stackPillLabel(StackLabel label, int count) => '${label.text} $count';
