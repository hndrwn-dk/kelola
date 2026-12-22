import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/hosts/host.dart';

/// M60.1: finds key aliases the DB references that cannot sign on this phone.
///
/// Computed on every call and never stored, so it needs no migration and a
/// key that comes back (or a new enrollment) clears it at once.
///
/// A missing key only counts as orphaned once this phone has used it: the DB
/// still records a device key, or a host on that alias has a pinned host key
/// (it connected before, here or on the phone a vault came from). That keeps a
/// host added before the first key is generated from looking orphaned.
class KeyPresenceCheck {
  KeyPresenceCheck({
    required HardwareSigner signer,
    required HostRepository repository,
  })  : _signer = signer,
        _repository = repository;

  final HardwareSigner _signer;
  final HostRepository _repository;

  /// Alias → why it cannot sign, for every orphaned alias among [hosts].
  ///
  /// A native error reads as present: an unknown answer must not block hosts.
  Future<Map<String, KeyMissingReason>> orphanedAliases(
    List<Host> hosts,
  ) async {
    final byAlias = <String, List<Host>>{};
    for (final host in hosts) {
      if (host.keyAlias.isEmpty) {
        continue;
      }
      byAlias.putIfAbsent(host.keyAlias, () => []).add(host);
    }
    final out = <String, KeyMissingReason>{};
    for (final entry in byAlias.entries) {
      final KeyPresence presence;
      try {
        presence = await keyPresenceOf(_signer, entry.key);
      } catch (_) {
        continue;
      }
      switch (presence) {
        case KeyPresence.present:
          break;
        case KeyPresence.invalidated:
          out[entry.key] = KeyMissingReason.invalidated;
        case KeyPresence.missing:
          if (await _wasUsed(entry.value)) {
            out[entry.key] = KeyMissingReason.missing;
          }
      }
    }
    return out;
  }

  /// M60.2: ids of [hosts] that last accepted a key other than [currentFp],
  /// this phone's key fingerprint. A host with no recorded key (null: never
  /// reached since the upgrade) is unknown and is not included.
  Future<Set<String>> hostsTrustingAnotherKey(
    List<Host> hosts,
    String currentFp,
  ) async {
    return {
      for (final host in hosts)
        if (host.trustedKeyFp != null && host.trustedKeyFp != currentFp)
          host.id,
    };
  }

  /// For key setup: the failure when [alias] is missing but already in use,
  /// so a new key must not silently take its place. Null otherwise.
  Future<KeyMissingFailure?> missingOrphan(String alias) async {
    if (await _signer.keyExists(alias)) {
      return null;
    }
    final hosts = (await _repository.list())
        .where((h) => h.keyAlias == alias)
        .toList();
    if (hosts.isEmpty || !await _wasUsed(hosts)) {
      return null;
    }
    return KeyMissingFailure(alias, KeyMissingReason.missing);
  }

  Future<bool> _wasUsed(List<Host> hosts) async {
    if (await _repository.loadDeviceKey() != null) {
      return true;
    }
    for (final host in hosts) {
      if (await _repository.pinnedKey(host.id) != null) {
        return true;
      }
    }
    return false;
  }
}
