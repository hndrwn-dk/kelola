import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/handoff/handoff_bundle.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';

import 'fakes.dart';

/// Shared fixtures for the M60.2 new-phone receive tests (Task 10).

Uint8List p256Blob(int seed) => OpensshEcdsaP256.publicBlobFromPoint(
  Uint8List.fromList([
    0x04,
    ...List.generate(64, (i) => (i * seed + 1) & 0xff),
  ]),
);

/// This (new) phone's device key.
final Uint8List newPhoneBlob = p256Blob(7);
final String newPhoneFp = OpensshEcdsaP256.fingerprintSha256(newPhoneBlob);
final String newPhoneKeyPart =
    'ecdsa-sha2-nistp256 ${base64Encode(newPhoneBlob)}';

/// The old phone's device key.
final Uint8List oldPhoneBlob = p256Blob(3);
final String oldPhoneFp = OpensshEcdsaP256.fingerprintSha256(oldPhoneBlob);
final String oldPhoneKeyPart =
    'ecdsa-sha2-nistp256 ${base64Encode(oldPhoneBlob)}';

/// Some other phone's key, for a file sealed to the wrong key.
final String otherPhoneFp = OpensshEcdsaP256.fingerprintSha256(p256Blob(11));

VaultRecord hostRecord(
  String id, {
  String address = '10.0.0.1',
  String alias = '',
  bool readOnly = false,
  DateTime? updatedAt,
}) => VaultRecord(
  id: id,
  kind: VaultRecordKind.host,
  updatedAt: updatedAt ?? DateTime.utc(2026, 12, 22, 8),
  deviceId: 'old-phone',
  payload: {
    'alias': alias.isEmpty ? id : alias,
    'address': address,
    'port': 22,
    'username': 'ops',
    'readOnly': readOnly,
    'note': null,
    'sortOrder': 0,
    'sudoNeedsPassword': false,
    'agentForward': false,
  },
);

VaultRecord pinRecord(String hostId, String fingerprint) => VaultRecord(
  id: hostId,
  kind: VaultRecordKind.hostKey,
  updatedAt: DateTime.utc(2026, 12, 22, 8),
  deviceId: 'old-phone',
  payload: {'algorithm': 'ssh-ed25519', 'fingerprint': fingerprint},
);

/// Seals [records] the way the old phone does, for [session].
Future<Uint8List> sealForSession(
  HandoffSession session, {
  required List<VaultRecord> records,
  Map<String, RolloutResult> rollout = const {},
  String? toKeyFp,
  DateTime? createdAt,
  Map<String, Object?> Function(Map<String, Object?> info)? editInfo,
}) async {
  var bundle = buildHandoffBundle(
    records: records,
    deviceId: 'old-phone',
    info: HandoffBundleInfo(
      oldKey: oldPhoneKeyPart,
      oldLabel: 'Pixel 7a',
      oldKeyFp: oldPhoneFp,
      rollout: rollout,
    ),
  );
  if (editInfo != null) {
    // A file the real builder would refuse to make (a hostile old phone).
    bundle = VaultPlaintext(
      deviceId: bundle.deviceId,
      includeSecrets: bundle.includeSecrets,
      records: bundle.records,
      extras: {
        kHandoffExtrasKey: editInfo(
          Map<String, Object?>.from(bundle.extras[kHandoffExtrasKey]! as Map),
        ),
      },
    );
  }
  final sealed = await sealHandoff(
    bundle: bundle,
    newEphPub: SimplePublicKey(session.ephPublic, type: KeyPairType.x25519),
    n: session.n,
    info: HandoffHeaderInfo(
      createdAt: createdAt ?? DateTime.utc(2026, 12, 22, 9),
      appVersion: '0.9.0',
      fromLabel: 'Pixel 7a',
      toKeyFp: toKeyFp ?? newPhoneFp,
    ),
  );
  return Uint8List.fromList(utf8.encode(sealed.file));
}

/// The new phone's local stores over one memory database.
class NewPhoneStores {
  NewPhoneStores() : db = KelolaDatabase.memory() {
    hosts = HostRepository(db);
    vault = VaultStore(
      db: db,
      hosts: hosts,
      tunnels: TunnelRepository(db),
      selectionOf: () async => FleetProbeSelectionStore.memory(),
    );
    log = HandoffEventLog(db);
  }

  final KelolaDatabase db;
  late final HostRepository hosts;

  /// A host row with a fixed [id] (HostRepository.insert makes its own).
  Future<void> insertHost(String id, {String address = '10.0.0.1'}) {
    return db
        .into(db.hosts)
        .insert(
          HostsCompanion.insert(
            id: id,
            alias: id,
            address: address,
            username: 'ops',
            keyAlias: HostRepository.defaultKeyAlias,
            createdAt: DateTime.utc(2026, 12, 1),
          ),
        );
  }

  late final VaultStore vault;
  late final HandoffEventLog log;
}

typedef VerifyBehaviour = Future<VerifyResult> Function(Host host);

class VerifyCall {
  VerifyCall(this.host, this.probe, this.onUnknownHostKey);

  final Host host;
  final Probe<dynamic> probe;
  final UnknownHostKeyHandler? onUnknownHostKey;
}

/// Records every [verifyFreshKeyAuth] call and the most hosts in flight at
/// once. Any other way to a host fails the test.
class FakeVerifyPool extends SshSessionPool {
  FakeVerifyPool(HostRepository repo, this.behaviour)
    : super(
        repository: repo,
        signer: NoSshSigner(),
        hostKeys: HostKeyPolicy(repo),
        publicBlob: () => newPhoneBlob,
      );

  VerifyBehaviour behaviour;
  final calls = <VerifyCall>[];
  int inFlight = 0;
  int maxInFlight = 0;

  @override
  Future<T> verifyFreshKeyAuth<T>(
    Host host,
    Probe<T> probe, {
    HostFacts? facts,
    UnknownHostKeyHandler? onUnknownHostKey,
  }) async {
    calls.add(VerifyCall(host, probe, onUnknownHostKey));
    if (probe is! HandoffVerifyProbe) {
      throw StateError('only HandoffVerifyProbe is expected');
    }
    inFlight++;
    if (inFlight > maxInFlight) {
      maxInFlight = inFlight;
    }
    try {
      return await behaviour(host) as T;
    } finally {
      inFlight--;
    }
  }
}

typedef RevokeBehaviour = Future<RevokeResult> Function(Host host);

class RevokeExecCall {
  RevokeExecCall(this.host, this.probe, this.stdinBytes, this.scope);

  final Host host;
  final Probe<dynamic> probe;
  final List<int>? stdinBytes;
  final ProbeScope scope;
}

/// [FakeVerifyPool] that also takes the revoke probe through [execute]. It
/// records every call (before any check, so a host that should never be
/// sent still shows up), the stdin and the most calls in flight. [events]
/// (shared with [FakePresenceSigner]) records the order of presence and
/// execute.
class FakeHandoffPool extends FakeVerifyPool {
  FakeHandoffPool(
    super.repo,
    super.behaviour, {
    RevokeBehaviour? revoke,
    List<String>? events,
  }) : revoke = revoke ?? ((_) async => RevokeResult.revoked),
       events = events ?? <String>[];

  RevokeBehaviour revoke;
  final List<String> events;
  final execCalls = <RevokeExecCall>[];
  int execInFlight = 0;
  int execMaxInFlight = 0;

  @override
  Future<T> execute<T>(
    Host host,
    Probe<T> probe, {
    HostFacts? facts,
    UnknownHostKeyHandler? onUnknownHostKey,
    void Function(int done, int? total)? onProgress,
    TransferCancel? cancel,
    ProbeScope scope = ProbeScope.host,
    List<int>? stdinBytes,
  }) async {
    execCalls.add(RevokeExecCall(host, probe, stdinBytes, scope));
    events.add('execute:${host.id}');
    if (probe is! HandoffRevokeProbe) {
      throw StateError('only HandoffRevokeProbe is expected');
    }
    if (host.readOnly) {
      // As the real pool does for any non-read probe.
      throw ReadOnlyViolation(probe);
    }
    execInFlight++;
    if (execInFlight > execMaxInFlight) {
      execMaxInFlight = execInFlight;
    }
    try {
      return await revoke(host) as T;
    } finally {
      execInFlight--;
    }
  }
}

/// Presence prompt that counts calls and can be refused, like a cancelled
/// biometric prompt. Anything else on the signer fails the test.
class FakePresenceSigner extends NoSshSigner {
  FakePresenceSigner({List<String>? events}) : events = events ?? <String>[];

  final List<String> events;
  bool refuse = false;
  int calls = 0;
  final reasons = <String>[];

  /// When set, the prompt stays open until it completes.
  Completer<void>? hold;

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {
    calls++;
    reasons.add(reason);
    events.add('presence');
    final h = hold;
    if (h != null) {
      await h.future;
    }
    if (refuse) {
      throw Exception('presence cancelled');
    }
  }
}

/// A vault whose write fails, as a full disk would.
class FailingApplyVault extends VaultStore {
  FailingApplyVault(NewPhoneStores phone)
    : super(
        db: phone.db,
        hosts: phone.hosts,
        tunnels: TunnelRepository(phone.db),
        selectionOf: () async => FleetProbeSelectionStore.memory(),
      );

  @override
  Future<void> applyPlan(VaultImportPlan plan) async {
    throw StateError('disk full');
  }
}
