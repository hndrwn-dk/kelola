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
/// phone ([local], read after the import): the same id, or else the same
/// address, port and user (how the import planner matches a host it already
/// has). [rollout] is keyed by the old phone's host ids. Hosts not found on
/// this phone are left out.
List<HandoffImportedHost> handoffImportedHosts({
  required List<VaultRecord> incoming,
  required Map<String, RolloutResult> rollout,
  required List<Host> local,
}) {
  final byId = {for (final h in local) h.id: h};
  final byIdentity = <String, Host>{};
  for (final h in local) {
    byIdentity.putIfAbsent(_identity(h.address, h.port, h.username), () => h);
  }
  final out = <HandoffImportedHost>[];
  final seen = <String>{};
  for (final r in incoming) {
    if (r.kind != VaultRecordKind.host || r.tombstone) {
      continue;
    }
    final host =
        byId[r.id] ??
        byIdentity[_identity(
          r.payload['address'] as String? ?? '',
          r.payload['port'] as int? ?? 22,
          r.payload['username'] as String? ?? '',
        )];
    if (host == null || !seen.add(host.id)) {
      continue;
    }
    out.add(HandoffImportedHost(host: host, rollout: rollout[r.id]));
  }
  return out;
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
