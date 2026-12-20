import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';

/// M60.3: the vault file export used as a backup. Same blob as vault sync
/// (schema 1); this file adds what a backup needs on top: export metadata,
/// a preview, and the merge / replace rules of spec §5.4.

/// Plaintext extras a backup carries. Inside the ciphertext, so they are only
/// read after the passphrase opens the file. 0.9.0 keeps unknown top-level
/// keys as extras, so it still opens a file that has them.
const kBackupExportedAtKey = 'exportedAt';
const kBackupAppVersionKey = 'appVersion';

/// Fingerprint of the exporting phone's public key (never the key itself),
/// so a later build can tell hosts that trust another phone's key.
const kBackupKeyFingerprintKey = 'exporterKeyFingerprint';

/// Snippet bodies stay in a file backup (decision A); env values do not.
const Set<String> kBackupKeepKeys = {'template'};

/// `SHA256:<base64, unpadded>` of the device public key's SPKI bytes.
String? vaultKeyFingerprint(String? spkiB64) {
  if (spkiB64 == null || spkiB64.isEmpty) {
    return null;
  }
  try {
    final digest = sha256.convert(base64Decode(spkiB64));
    return 'SHA256:${base64Encode(digest.bytes).replaceAll('=', '')}';
  } on FormatException {
    return null;
  }
}

VaultPlaintext withBackupMetadata(
  VaultPlaintext plain, {
  required DateTime exportedAt,
  required String appVersion,
  String? exporterKeyFingerprint,
}) {
  return VaultPlaintext(
    deviceId: plain.deviceId,
    includeSecrets: plain.includeSecrets,
    records: plain.records,
    extras: {
      ...plain.extras,
      kBackupExportedAtKey: exportedAt.toUtc().toIso8601String(),
      kBackupAppVersionKey: appVersion,
      kBackupKeyFingerprintKey: ?exporterKeyFingerprint,
    },
  );
}

class VaultBackupInfo {
  const VaultBackupInfo({
    required this.exportedAt,
    required this.appVersion,
    required this.exporterKeyFingerprint,
    required this.counts,
  });

  /// Null for files written before M60.3 (0.9.0 and earlier).
  final DateTime? exportedAt;
  final String? appVersion;
  final String? exporterKeyFingerprint;

  /// Live (not deleted) records per kind.
  final Map<VaultRecordKind, int> counts;
}

VaultBackupInfo vaultBackupInfo(VaultPlaintext plain) {
  final at = plain.extras[kBackupExportedAtKey];
  final version = plain.extras[kBackupAppVersionKey];
  final fp = plain.extras[kBackupKeyFingerprintKey];
  final counts = <VaultRecordKind, int>{};
  for (final r in plain.records) {
    if (!r.tombstone) {
      counts[r.kind] = (counts[r.kind] ?? 0) + 1;
    }
  }
  return VaultBackupInfo(
    exportedAt: at is String ? DateTime.tryParse(at)?.toUtc() : null,
    appVersion: version is String && version.isNotEmpty ? version : null,
    exporterKeyFingerprint: fp is String && fp.isNotEmpty ? fp : null,
    counts: counts,
  );
}

/// One line for each way opening a backup can fail.
String vaultOpenErrorCopy(Object error) {
  return switch (error) {
    VaultFileIsHandoff() =>
      'This is a phone setup file. Open it from Set up from my old phone.',
    VaultVersionUnsupported() => 'Update Kelola to open this backup.',
    VaultPassphraseException() => 'Wrong passphrase, or the file was changed.',
    VaultFileDamaged() => 'This file is not a Kelola backup, or it is damaged.',
    _ => 'Could not open this backup.',
  };
}

enum VaultImportMode {
  /// Newer side wins per record; nothing on this phone is deleted.
  merge,

  /// This phone ends up with what the backup holds: backup records win, and
  /// hosts, snippets, tags, tunnels and env vars the backup lacks are removed.
  replace,
}

class VaultPinConflict {
  const VaultPinConflict({required this.hostId, required this.alias});

  final String hostId;
  final String alias;
}

class VaultImportPlan {
  const VaultImportPlan({
    required this.mode,
    required this.added,
    required this.updated,
    required this.deletes,
    required this.pinConflicts,
    required this.matchedHosts,
    required this.skippedSnippets,
  });

  final VaultImportMode mode;

  /// Records to write that this phone does not have yet.
  final List<VaultRecord> added;

  /// Records to write over a local one.
  final List<VaultRecord> updated;

  /// Local records to remove (replace only).
  final List<VaultRecord> deletes;

  /// Hosts whose backup key differs from this phone's pin. The local pin is
  /// always kept; the preview names them.
  final List<VaultPinConflict> pinConflicts;

  /// Backup hosts that matched a local host by address, port and user.
  final int matchedHosts;

  /// Backup snippets skipped as copies of a local one.
  final int skippedSnippets;

  List<VaultRecord> get upserts => [...added, ...updated];

  bool get isEmpty =>
      added.isEmpty && updated.isEmpty && deletes.isEmpty;

  int addedOf(VaultRecordKind kind) => added.where((r) => r.kind == kind).length;
  int updatedOf(VaultRecordKind kind) =>
      updated.where((r) => r.kind == kind).length;
  int removedOf(VaultRecordKind kind) =>
      deletes.where((r) => r.kind == kind).length;
}

const _replaceRemovable = {
  VaultRecordKind.host,
  VaultRecordKind.snippet,
  VaultRecordKind.hostTag,
  VaultRecordKind.tunnel,
  VaultRecordKind.env,
};

String _hostIdentity(Map<String, Object?> payload) {
  final address = (payload['address'] as String? ?? '').trim().toLowerCase();
  final port = payload['port'] as int? ?? 22;
  final user = (payload['username'] as String? ?? '').trim();
  return '$address|$port|$user';
}

/// Plans how [incoming] (a backup's records) lands on [local] (this phone's
/// records). Pure: [now] stamps removals in replace mode.
VaultImportPlan planVaultImport({
  required List<VaultRecord> local,
  required List<VaultRecord> incoming,
  required VaultImportMode mode,
  required DateTime now,
}) {
  final liveLocal = [for (final r in local) if (!r.tombstone) r];
  final localByKey = {for (final r in liveLocal) vaultRecordKey(r): r};

  // Host identity: a backup host with an id this phone does not know, but the
  // same address, port and user as a local host, is that local host.
  final localHosts = liveLocal.where((r) => r.kind == VaultRecordKind.host);
  final localHostIds = {for (final h in localHosts) h.id};
  final incomingHostIds = {
    for (final r in incoming)
      if (r.kind == VaultRecordKind.host && !r.tombstone) r.id,
  };
  final byIdentity = <String, String>{};
  for (final h in localHosts) {
    byIdentity.putIfAbsent(_hostIdentity(h.payload), () => h.id);
  }
  final hostMap = <String, String>{};
  final claimed = <String>{};
  for (final r in incoming) {
    if (r.kind != VaultRecordKind.host ||
        r.tombstone ||
        localHostIds.contains(r.id)) {
      continue;
    }
    final match = byIdentity[_hostIdentity(r.payload)];
    if (match != null &&
        !incomingHostIds.contains(match) &&
        claimed.add(match)) {
      hostMap[r.id] = match;
    }
  }

  final remapped = [for (final r in incoming) _remap(r, hostMap)];
  final matchedLocalIds = hostMap.values.toSet();

  // Snippet copies under another id.
  final localSnippets =
      liveLocal.where((r) => r.kind == VaultRecordKind.snippet).toList();
  final skippedSnippetIds = <String>{};
  final keptLocalSnippetIds = <String>{};
  for (final r in remapped) {
    if (r.kind != VaultRecordKind.snippet ||
        r.tombstone ||
        localByKey.containsKey(vaultRecordKey(r))) {
      continue;
    }
    for (final s in localSnippets) {
      if (_sameSnippet(s.payload, r.payload)) {
        skippedSnippetIds.add(r.id);
        keptLocalSnippetIds.add(s.id);
        break;
      }
    }
  }

  // Pins: never overwrite; a differing key is a named conflict.
  final aliasOf = <String, String>{
    for (final r in remapped)
      if (r.kind == VaultRecordKind.host && !r.tombstone)
        r.id: r.payload['alias'] as String? ?? r.id,
    for (final h in localHosts) h.id: h.payload['alias'] as String? ?? h.id,
  };
  final conflicts = <VaultPinConflict>[];
  final candidates = <VaultRecord>[];
  for (final r in remapped) {
    if (r.tombstone) {
      candidates.add(r);
      continue;
    }
    if (r.kind == VaultRecordKind.snippet && skippedSnippetIds.contains(r.id)) {
      continue;
    }
    if (r.kind == VaultRecordKind.host) {
      final current = localByKey[vaultRecordKey(r)];
      if (current != null) {
        candidates.add(_keepLocalHostTrust(r, current));
        continue;
      }
    }
    if (r.kind == VaultRecordKind.hostKey) {
      final current = localByKey[vaultRecordKey(r)];
      if (current != null) {
        if (current.payload['fingerprint'] != r.payload['fingerprint']) {
          conflicts.add(
            VaultPinConflict(hostId: r.id, alias: aliasOf[r.id] ?? r.id),
          );
        }
        continue;
      }
      // A host matched only by address never takes a pin from the file:
      // its first connect goes through TOFU on this phone.
      if (matchedLocalIds.contains(r.id)) {
        continue;
      }
    }
    candidates.add(r);
  }

  switch (mode) {
    case VaultImportMode.merge:
      final diff = diffVault(local: local, incoming: candidates);
      return VaultImportPlan(
        mode: mode,
        added: diff.added,
        updated: diff.updated,
        deletes: const [],
        pinConflicts: conflicts,
        matchedHosts: hostMap.length,
        skippedSnippets: skippedSnippetIds.length,
      );
    case VaultImportMode.replace:
      final added = <VaultRecord>[];
      final updated = <VaultRecord>[];
      final incomingKeys = <String>{};
      for (final r in candidates) {
        if (r.tombstone) {
          continue;
        }
        incomingKeys.add(vaultRecordKey(r));
        (localByKey.containsKey(vaultRecordKey(r)) ? updated : added).add(r);
      }
      final deletes = <VaultRecord>[];
      for (final r in liveLocal) {
        if (!_replaceRemovable.contains(r.kind) ||
            incomingKeys.contains(vaultRecordKey(r))) {
          continue;
        }
        if (r.kind == VaultRecordKind.snippet &&
            (r.payload['starter'] == true ||
                keptLocalSnippetIds.contains(r.id))) {
          continue;
        }
        deletes.add(r.copyWith(updatedAt: now.toUtc()));
      }
      return VaultImportPlan(
        mode: mode,
        added: added,
        updated: updated,
        deletes: deletes,
        pinConflicts: conflicts,
        matchedHosts: hostMap.length,
        skippedSnippets: skippedSnippetIds.length,
      );
  }
}

/// Host fields that decide how, and how safely, Kelola reaches a host.
/// A backup may tighten read-only but never loosens or reroutes a host that
/// is already on this phone.
const _localHostTrustKeys = ['jumpHostId', 'keyAlias', 'sshCertificate'];

VaultRecord _keepLocalHostTrust(VaultRecord incoming, VaultRecord local) {
  final payload = {...incoming.payload};
  for (final key in _localHostTrustKeys) {
    payload[key] = local.payload[key];
  }
  payload['readOnly'] =
      local.payload['readOnly'] == true || incoming.payload['readOnly'] == true;
  return incoming.copyWith(payload: payload);
}

bool _sameSnippet(Map<String, Object?> local, Map<String, Object?> incoming) {
  if (local['name'] != incoming['name'] ||
      local['hostId'] != incoming['hostId'] ||
      local['tag'] != incoming['tag']) {
    return false;
  }
  // Backups from 0.9.0 carry no body: name and scope decide.
  return !incoming.containsKey('template') ||
      local['template'] == incoming['template'];
}

VaultRecord _remap(VaultRecord r, Map<String, String> hostMap) {
  if (hostMap.isEmpty) {
    return r;
  }
  String? map(Object? id) =>
      id is String ? (hostMap[id] ?? id) : null;
  final p = r.payload;
  switch (r.kind) {
    case VaultRecordKind.host:
      return r.copyWith(
        id: map(r.id),
        payload: p.containsKey('jumpHostId')
            ? {...p, 'jumpHostId': map(p['jumpHostId'])}
            : p,
      );
    case VaultRecordKind.hostKey:
      return r.copyWith(id: map(r.id));
    case VaultRecordKind.hostTag:
      final slash = r.id.indexOf('/');
      final hostId = p['hostId'] as String? ??
          (slash > 0 ? r.id.substring(0, slash) : r.id);
      final tag = p['tag'] as String? ??
          (slash > 0 ? r.id.substring(slash + 1) : '');
      final mapped = map(hostId)!;
      return r.copyWith(
        id: '$mapped/$tag',
        payload: r.tombstone ? p : {...p, 'hostId': mapped},
      );
    case VaultRecordKind.tunnel:
    case VaultRecordKind.snippet:
      return p.containsKey('hostId')
          ? r.copyWith(payload: {...p, 'hostId': map(p['hostId'])})
          : r;
    case VaultRecordKind.env:
      return p['scope'] == 'host'
          ? r.copyWith(payload: {...p, 'scopeId': map(p['scopeId'])})
          : r;
    case VaultRecordKind.pref:
      List<Object?>? list(Object? v) =>
          v is List ? [for (final id in v) id is String ? map(id) : id] : null;
      return r.copyWith(
        payload: {
          ...p,
          if (p['fleetSelection'] is List)
            'fleetSelection': list(p['fleetSelection']),
          if (p['coreOsAck'] is List) 'coreOsAck': list(p['coreOsAck']),
        },
      );
    case VaultRecordKind.tombstone:
      return r;
  }
}
