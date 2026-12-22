import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';

/// M60.2 new phone (§3.9, §3.10): what the import planner and the verify
/// step need beyond the M60.3 import rules. Pure.

/// Most hosts the new phone checks at once (same cap as the rollout).
const int kHandoffVerifyParallel = 4;

/// One host from the file, as it is on this phone after the import.
class HandoffImportedHost {
  const HandoffImportedHost({required this.host, required this.rollout});

  final Host host;

  /// The old phone's rollout result for this host; null when the old phone
  /// did not add the key to it.
  final RolloutResult? rollout;

  /// Only hosts the old phone added the key to get a real login (§3.10).
  bool get shouldVerify =>
      rollout == RolloutResult.added || rollout == RolloutResult.alreadyPresent;
}

String _identity(String address, int port, String username) =>
    '${address.trim().toLowerCase()}|$port|${username.trim()}';

/// Matches each host record in [incoming] to the host it became on this
/// phone ([local], read after the import), one to one, with the import
/// planner's rules: the same id first; otherwise the same address, port and
/// user, but never a local host that is itself one of the file's host ids or
/// that another record already claimed. [rollout] is keyed by the old
/// phone's host ids. Hosts not found on this phone are left out.
List<HandoffImportedHost> handoffImportedHosts({
  required List<VaultRecord> incoming,
  required Map<String, RolloutResult> rollout,
  required List<Host> local,
}) {
  final records = [
    for (final r in incoming)
      if (r.kind == VaultRecordKind.host && !r.tombstone) r,
  ];
  final byId = {for (final h in local) h.id: h};
  final incomingIds = {for (final r in records) r.id};
  final byIdentity = <String, List<Host>>{};
  for (final h in local) {
    byIdentity
        .putIfAbsent(_identity(h.address, h.port, h.username), () => [])
        .add(h);
  }
  final claimed = <String>{};
  final matched = <String, Host>{};
  // Pass 1: ids this phone has.
  for (final r in records) {
    final host = byId[r.id];
    if (host != null && claimed.add(host.id)) {
      matched[r.id] = host;
    }
  }
  // Pass 2: address, port and user, each local host at most once.
  for (final r in records) {
    if (matched.containsKey(r.id) || byId.containsKey(r.id)) {
      continue;
    }
    final candidates =
        byIdentity[_identity(
          r.payload['address'] as String? ?? '',
          r.payload['port'] as int? ?? 22,
          r.payload['username'] as String? ?? '',
        )] ??
        const <Host>[];
    for (final h in candidates) {
      if (!incomingIds.contains(h.id) && claimed.add(h.id)) {
        matched[r.id] = h;
        break;
      }
    }
  }
  return [
    for (final r in records)
      if (matched[r.id] != null)
        HandoffImportedHost(host: matched[r.id]!, rollout: rollout[r.id]),
  ];
}

/// [plan] with every added host bound to [keyAlias] (this phone's device
/// key). Handoff host records carry no key alias (plan D8); hosts this phone
/// already has keep their own (owner note 3), so updated records are left
/// as the planner made them.
VaultImportPlan withHandoffKeyAlias(VaultImportPlan plan, String keyAlias) {
  return VaultImportPlan(
    mode: plan.mode,
    added: [
      for (final r in plan.added)
        if (r.kind == VaultRecordKind.host && !r.tombstone)
          r.copyWith(payload: {...r.payload, 'keyAlias': keyAlias})
        else
          r,
    ],
    updated: plan.updated,
    deletes: plan.deletes,
    pinConflicts: plan.pinConflicts,
    matchedHosts: plan.matchedHosts,
    skippedSnippets: plan.skippedSnippets,
  );
}
