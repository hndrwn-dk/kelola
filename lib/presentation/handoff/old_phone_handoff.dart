import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/rollout_runner.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_bundle.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/handoff/ssh_public_key.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/vault/vault.dart';

/// M60.2 old phone: the state of one "Move to a new phone" run, from the
/// scanned QR to the rollout. The code gate lives here, not only in the UI:
/// nothing that hands the new key to a host works before [confirmCodesMatch].

/// Copy for a refused QR (spec §3.4). Expiry uses the spec's exact words.
String handoffQrErrorCopy(HandoffQrError error) {
  return switch (error) {
    HandoffQrError.notHandoff => 'This is not a Kelola setup QR.',
    HandoffQrError.badVersion =>
      'This QR comes from a newer Kelola. Update Kelola on this phone.',
    HandoffQrError.badKey => 'This QR holds a key Kelola can\'t use.',
    HandoffQrError.selfHandoff =>
      'This is this phone\'s own key. Scan the QR on the new phone.',
    HandoffQrError.badEphemeral || HandoffQrError.badNonce =>
      'This QR is damaged. Start again on the new phone.',
    HandoffQrError.expired => 'QR expired, refresh on new phone',
    HandoffQrError.fromFuture =>
      'This QR is dated in the future. Check the clock on both phones.',
  };
}

/// How the setup QR reached the old phone.
enum HandoffQrInput {
  /// Read from the new phone's screen by the camera.
  camera,

  /// Pasted as text (sent over from the new phone's Copy as text).
  paste,
}

/// What the old phone learned from a valid QR.
class ScannedHandoff {
  ScannedHandoff._({
    required this.payload,
    required this.keyBlob,
    required this.fingerprint,
    required this.code,
    required this.extendedCode,
    required this.input,
  });

  factory ScannedHandoff.from(HandoffPayload payload, HandoffQrInput input) {
    final blob = parseSshPublicKey(payload.pk);
    return ScannedHandoff._(
      payload: payload,
      keyBlob: blob,
      fingerprint: OpensshEcdsaP256.fingerprintSha256(blob),
      code: handoffVerificationCode(blob, payload.x, payload.n),
      extendedCode: handoffExtendedVerificationCode(blob, payload.x, payload.n),
      input: input,
    );
  }

  final HandoffPayload payload;
  final Uint8List keyBlob;

  /// `SHA256:…` of the new phone's SSH key.
  final String fingerprint;

  /// `XXXX-XXXX`, computed here from the scanned key, `x` and `n`.
  final String code;

  /// `XXXX-XXXX-XXXX-XXXX`, the longer code from the same hash.
  final String extendedCode;

  /// Camera or paste.
  final HandoffQrInput input;

  bool get pasted => input == HandoffQrInput.paste;

  /// The code the user compares with the new phone: the longer code for
  /// pasted text, the short code for a camera scan.
  String get compareCode => pasted ? extendedCode : code;

  String get label => payload.label;
}

/// Session-level `handoff_events` results the old phone writes (hostId null).
/// Stored by name: never rename a value.
enum OldPhoneEventResult {
  /// The user said the codes on the two phones differ (action `rollout`).
  codeMismatch,

  /// The sealed file went to the share sheet and the user picked a target.
  shared,

  /// The share sheet closed without a target.
  dismissed,

  /// Building, sealing or sharing the file failed.
  failed,
}

/// The old phone's run. Single use: a new run makes a new controller.
class OldPhoneHandoff {
  OldPhoneHandoff({
    required String ownKeyPart,
    required DateTime Function() now,
    required HandoffEventLog log,
  }) : _ownKeyPart = ownKeyPart,
       _now = now,
       _log = log;

  final String _ownKeyPart;
  final DateTime Function() _now;
  final HandoffEventLog _log;

  ScannedHandoff? _scanned;
  bool _codesMatched = false;

  ScannedHandoff? get scanned => _scanned;
  bool get codesMatched => _codesMatched;

  /// Checks a scanned or pasted QR string (trimmed first). Returns null when
  /// it is valid (the payload is then held for the code compare), or the
  /// copy to show. A new QR drops any earlier one and its code confirmation.
  /// [via] says whether it came from the camera or was pasted; pasted text
  /// must be confirmed with the longer code.
  String? accept(String raw, {required HandoffQrInput via}) {
    _scanned = null;
    _codesMatched = false;
    try {
      final payload = parseHandoffQr(
        raw.trim(),
        now: _now(),
        ownPkKeyPart: _ownKeyPart,
      );
      _scanned = ScannedHandoff.from(payload, via);
      return null;
    } on HandoffQrRejected catch (e) {
      return handoffQrErrorCopy(e.error);
    } on FormatException {
      return handoffQrErrorCopy(HandoffQrError.badKey);
    }
  }

  /// The user tapped Codes match on the screen that showed [code]. A code
  /// from any other payload is refused, so a stale screen cannot confirm a
  /// QR scanned after it. Pasted text needs the longer code
  /// ([ScannedHandoff.extendedCode]); the short code is refused for it.
  void confirmCodesMatch(String code) {
    final s = _scanned;
    if (s == null) {
      throw StateError('No setup QR to confirm');
    }
    if (code != s.compareCode) {
      throw StateError('The confirmed code is not the scanned one');
    }
    _codesMatched = true;
  }

  /// The user tapped They don't match: logs it, then forgets the payload.
  Future<void> rejectCodes() async {
    final s = _scanned;
    _scanned = null;
    _codesMatched = false;
    if (s == null) {
      return;
    }
    try {
      await _log.record(
        role: 'old',
        peerLabel: s.label,
        peerKeyFp: s.fingerprint,
        action: 'rollout',
        result: OldPhoneEventResult.codeMismatch.name,
      );
    } catch (e) {
      // A missing log row must not keep the payload around. Only the type
      // is printed.
      debugPrint('handoff event log write failed: ${e.runtimeType}');
    }
  }

  /// The confirmed QR. Throws [StateError] before Codes match: every step
  /// that hands the new key to a host goes through here.
  ScannedHandoff requireConfirmed() {
    final s = _scanned;
    if (s == null || !_codesMatched) {
      throw StateError('Codes not confirmed');
    }
    return s;
  }

  /// Starts adding the new key to [hosts]. Throws [StateError] before Codes
  /// match, before anything reaches a host.
  Stream<RolloutProgress> startRollout(RolloutRunner runner, List<Host> hosts) {
    final s = requireConfirmed();
    return runner.run(
      hosts: hosts,
      keyLine: keyLine(),
      peerLabel: s.label,
      peerKeyFp: s.fingerprint,
    );
  }

  /// The line added to `authorized_keys`, dated today on this phone.
  String keyLine() {
    final s = requireConfirmed();
    final today = _now().toLocal();
    return handoffKeyLine(s.payload.pk, s.label, today);
  }
}

/// This phone's own key part (`type base64`) from its stored public blob.
String ownKeyPartOf(Uint8List blob) =>
    '${OpensshEcdsaP256.type} ${base64Encode(blob)}';

/// Why a host can't be picked for the rollout, or null when it can.
String? handoffHostBlockedReason(
  Host host, {
  required Map<String, KeyMissingReason> missing,
  required Map<String, Host> byId,
}) {
  if (host.readOnly) {
    return 'Read-only host: add the key by hand';
  }
  final own = missing[host.keyAlias];
  if (own != null) {
    return KeyMissingFailure.copyFor(own);
  }
  for (final jump in jumpChainOf(host, byId)) {
    if (jump.readOnly) {
      return 'Jump host ${jump.alias} is read-only: add the key by hand';
    }
    final reason = missing[jump.keyAlias];
    if (reason != null) {
      return 'Jump host ${jump.alias}: ${KeyMissingFailure.copyFor(reason)}';
    }
  }
  return null;
}

/// The jump hosts in front of [host], nearest first. Stops at a missing id
/// or a loop.
List<Host> jumpChainOf(Host host, Map<String, Host> byId) {
  final out = <Host>[];
  final seen = <String>{host.id};
  var next = host.jumpHostId;
  while (next != null && seen.add(next)) {
    final jump = byId[next];
    if (jump == null) {
      break;
    }
    out.add(jump);
    next = jump.jumpHostId;
  }
  return out;
}

/// Spec §3.6: every host whose key is on this phone, minus read-only hosts.
Set<String> defaultHandoffSelection(
  List<Host> hosts, {
  required Map<String, KeyMissingReason> missing,
}) {
  final byId = {for (final h in hosts) h.id: h};
  return {
    for (final h in hosts)
      if (handoffHostBlockedReason(h, missing: missing, byId: byId) == null)
        h.id,
  };
}

/// Copy for one finished host on the rollout screen. Nothing here says
/// "verified": the old phone only knows the line is in the file.
String rolloutResultCopy(RolloutResult r) {
  return switch (r) {
    RolloutResult.added => 'Key added',
    RolloutResult.alreadyPresent => 'Key already there',
    RolloutResult.symlink => 'Needs manual setup',
    RolloutResult.notWritable => 'Needs manual setup',
    RolloutResult.readOnlyHost => 'Needs manual setup',
    RolloutResult.failed => 'Needs manual setup',
    RolloutResult.unreachable => 'Needs manual setup',
    RolloutResult.skipped => 'Skipped',
  };
}

/// Results where the user adds the key line by hand.
bool rolloutNeedsManualSetup(RolloutResult r) =>
    r != RolloutResult.added &&
    r != RolloutResult.alreadyPresent &&
    r != RolloutResult.skipped;

/// `kelola-handoff-<label>-<YYYYMMDD>.kelola`. The label is sanitized and
/// spaces become `-`, so the name has no spaces or path characters.
String handoffFileName(String label, DateTime day) {
  final safe = sanitizeDeviceLabel(label).replaceAll(' ', '-');
  String two(int n) => n.toString().padLeft(2, '0');
  final date =
      '${day.year.toString().padLeft(4, '0')}${two(day.month)}'
      '${two(day.day)}';
  return 'kelola-handoff-$safe-$date.kelola';
}

/// Builds the bundle (vault records plus the rollout results) and seals it
/// to the scanned QR's `x` and `n`, with the new phone's key fingerprint in
/// the header. Throws [StateError] before Codes match. The result carries
/// the file code the old phone shows.
Future<SealedHandoff> sealBundleForNewPhone({
  required OldPhoneHandoff run,
  required List<VaultRecord> records,
  required String deviceId,
  required Uint8List ownBlob,
  required String oldLabel,
  required Map<String, RolloutResult> rollout,
  required String appVersion,
  required DateTime now,
}) {
  final s = run.requireConfirmed();
  final bundle = buildHandoffBundle(
    records: records,
    deviceId: deviceId,
    info: HandoffBundleInfo(
      oldKey: ownKeyPartOf(ownBlob),
      oldLabel: oldLabel,
      oldKeyFp: OpensshEcdsaP256.fingerprintSha256(ownBlob),
      rollout: rollout,
    ),
  );
  return sealHandoff(
    bundle: bundle,
    newEphPub: SimplePublicKey(s.payload.x, type: KeyPairType.x25519),
    n: s.payload.n,
    info: HandoffHeaderInfo(
      createdAt: now.toUtc(),
      appVersion: appVersion,
      fromLabel: oldLabel,
      toKeyFp: s.fingerprint,
    ),
  );
}
