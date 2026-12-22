import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/device/device_label.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/handoff_share.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/presentation/handoff/handoff_qr_source.dart';
import 'package:kelola/providers.dart';

/// Riverpod wiring for the M60.2 handoff screens.

final handoffSessionStoreProvider = Provider<HandoffSessionStore>((ref) {
  return HandoffSessionStore(
    ref.watch(secretStoreProvider),
    now: ref.watch(handoffClockProvider),
  );
});

final deviceLabelSourceProvider = Provider<DeviceLabelSource>((ref) {
  return const DeviceLabelSource();
});

/// Wall clock for handoff timing (QR refresh, session expiry); tests swap it.
final handoffClockProvider = Provider<DateTime Function()>((ref) {
  return DateTime.now;
});

/// What the new phone shows for one session at one moment.
class NewPhoneQr {
  const NewPhoneQr({
    required this.session,
    required this.qr,
    required this.code,
    required this.extendedCode,
    required this.builtAt,
  });

  final HandoffSession session;

  /// The `kelola-handoff:` string: drawn as the QR and copied as text.
  final String qr;

  /// `XXXX-XXXX`, the same code the old phone shows after scanning.
  final String code;

  /// `XXXX-XXXX-XXXX-XXXX`, the code the old phone shows for pasted text.
  final String extendedCode;
  final DateTime builtAt;
}

/// Builds the QR for [session] from this phone's OpenSSH public blob, with
/// `ts` taken from [now]. Only the public key is used.
NewPhoneQr buildNewPhoneQr({
  required Uint8List publicBlob,
  required HandoffSession session,
  required DateTime now,
}) {
  final payload = HandoffPayload(
    v: 1,
    pk: '${OpensshEcdsaP256.type} ${base64Encode(publicBlob)}',
    x: session.ephPublic,
    n: session.n,
    label: session.label,
    ts: now.toUtc().millisecondsSinceEpoch ~/ 1000,
  );
  return NewPhoneQr(
    session: session,
    qr: encodeHandoffQr(payload),
    code: handoffVerificationCode(publicBlob, session.ephPublic, session.n),
    extendedCode: handoffExtendedVerificationCode(
      publicBlob,
      session.ephPublic,
      session.n,
    ),
    builtAt: now,
  );
}

/// The old phone's QR scanner. Tests swap in a source that injects text.
final handoffQrSourceProvider = Provider<HandoffQrSource>((ref) {
  return const ZxingHandoffQrSource();
});

/// Share sheet for the sealed file. Tests swap the share call.
final handoffFileSharerProvider = Provider<HandoffFileSharer>((ref) {
  return HandoffFileSharer();
});

/// Import file on the new phone's QR screen: the system picker (file bytes in
/// memory, capped at the handoff file size). Tests swap it.
final handoffFilePickerProvider = Provider<HandoffFilePicker>((ref) {
  return const FilePickerHandoffFile();
});
