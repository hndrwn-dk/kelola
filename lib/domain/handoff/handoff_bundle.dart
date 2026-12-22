import 'dart:typed_data';

import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/ssh_public_key.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';

/// M60.2 §3.8 bundle: vault records (plan deviation 3) plus a `handoff`
/// extras object. Sealed by handoff_envelope.dart.
const String kHandoffExtrasKey = 'handoff';

/// Dropped from host payloads (plan D8): the new phone binds its own key
/// alias, and a certificate is signed for the old key.
const Set<String> kHandoffHostDropKeys = {'keyAlias', 'sshCertificate'};

/// Dropped from every payload, on top of [kVaultSecretKeys]: per-phone trust,
/// LLM approvals and the app-lock timeout (app lock is per device) never
/// travel, whatever record a later build puts them in.
const Set<String> kHandoffDropKeys = {
  'trustedKeyFp',
  'approval',
  'approvals',
  'appLockTimeoutSec',
};

final RegExp _keyFpPattern = RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$');

class HandoffBundleInfo {
  const HandoffBundleInfo({
    required this.oldKey,
    required this.oldLabel,
    required this.oldKeyFp,
    required this.rollout,
  });

  /// The old phone's key part, `type base64`.
  final String oldKey;
  final String oldLabel;

  /// `SHA256:…` of the old phone's device key.
  final String oldKeyFp;

  /// Host id → rollout result on the old phone.
  final Map<String, RolloutResult> rollout;
}

VaultPlaintext buildHandoffBundle({
  required List<VaultRecord> records,
  required String deviceId,
  required HandoffBundleInfo info,
}) {
  final Uint8List oldBlob;
  try {
    oldBlob = parseSshPublicKey(info.oldKey);
  } on FormatException catch (e) {
    throw ArgumentError('oldKey is not an allowed key part: ${e.message}');
  }
  if (!_keyFpPattern.hasMatch(info.oldKeyFp)) {
    throw ArgumentError('oldKeyFp must be SHA256:<base64>');
  }
  if (info.oldKeyFp != sshKeyFingerprint(oldBlob)) {
    throw ArgumentError('oldKeyFp is not the fingerprint of oldKey');
  }
  final kept = [
    for (final record in records)
      if (!record.tombstone && record.kind != VaultRecordKind.tombstone)
        record.copyWith(
          payload: {
            for (final entry in record.payload.entries)
              if (!kHandoffDropKeys.contains(entry.key) &&
                  !(record.kind == VaultRecordKind.host &&
                      kHandoffHostDropKeys.contains(entry.key)))
                entry.key: entry.value,
          },
        ),
  ];
  return packVaultRecords(
    records: kept,
    deviceId: deviceId,
    includeSecrets: false,
    keep: kBackupKeepKeys,
    extras: {
      kHandoffExtrasKey: {
        'oldKey': info.oldKey,
        'oldLabel': sanitizeDeviceLabel(info.oldLabel),
        'oldKeyFp': info.oldKeyFp,
        'rollout': {
          for (final entry in info.rollout.entries) entry.key: entry.value.name,
        },
      },
    },
  );
}

/// Reads the `handoff` extras back. Throws [HandoffFileDamaged] for any
/// missing or malformed field, an old key that is not one allowed key part,
/// or a rollout value that is not a [RolloutResult] name.
HandoffBundleInfo parseHandoffInfo(VaultPlaintext plain) {
  final raw = plain.extras[kHandoffExtrasKey];
  if (raw is! Map) {
    throw const HandoffFileDamaged('handoff info missing');
  }
  final oldKey = raw['oldKey'];
  final oldLabel = raw['oldLabel'];
  final oldKeyFp = raw['oldKeyFp'];
  final rollout = raw['rollout'];
  if (oldKey is! String ||
      oldLabel is! String ||
      (oldKeyFp != null && oldKeyFp is! String) ||
      rollout is! Map) {
    throw const HandoffFileDamaged('handoff info has wrong types');
  }
  final Uint8List oldBlob;
  try {
    oldBlob = parseSshPublicKey(oldKey);
  } on FormatException {
    throw const HandoffFileDamaged('oldKey is not a public key');
  }
  // The fingerprint shown and logged is always derived from the key itself;
  // a stated one that differs means the file is not what it claims.
  final derivedFp = sshKeyFingerprint(oldBlob);
  if (oldKeyFp is String &&
      (!_keyFpPattern.hasMatch(oldKeyFp) || oldKeyFp != derivedFp)) {
    throw const HandoffFileDamaged('oldKeyFp does not match oldKey');
  }
  final byName = {for (final r in RolloutResult.values) r.name: r};
  final results = <String, RolloutResult>{};
  for (final entry in rollout.entries) {
    final hostId = entry.key;
    final result = byName[entry.value];
    if (hostId is! String || hostId.isEmpty || result == null) {
      throw const HandoffFileDamaged('rollout map is malformed');
    }
    results[hostId] = result;
  }
  return HandoffBundleInfo(
    oldKey: oldKey,
    oldLabel: sanitizeDeviceLabel(oldLabel),
    oldKeyFp: derivedFp,
    rollout: results,
  );
}
