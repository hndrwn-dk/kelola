import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/ssh/der_ecdsa.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/ssh/openssh_user_cert.dart';

/// Bridges a hardware-backed P-256 key into dartssh2 via SSHIdentity.custom.
///
/// dartssh2 3.3.1 already hashes-then-signs on the library side for software
/// keys; the challenge passed here is the raw SSH session blob. Android
/// `SHA256withECDSA` and iOS `ecdsaSignatureMessageX962SHA256` hash it once.
class HardwareSshIdentity {
  HardwareSshIdentity({
    required this.signer,
    required this.alias,
    required this.publicBlob,
    this.certificateBlob,
    this.comment = 'kelola',
    this.onKeyMissing,
  });

  final HardwareSigner signer;
  final String alias;
  final Uint8List publicBlob;
  final Uint8List? certificateBlob;
  final String comment;

  /// Told when the key cannot sign, before dartssh2 sees (and may wrap) it.
  final void Function(KeyMissingFailure failure)? onKeyMissing;

  factory HardwareSshIdentity.fromSpki({
    required HardwareSigner signer,
    required String alias,
    required Uint8List spki,
    String comment = 'kelola',
  }) {
    final q = OpensshEcdsaP256.pointFromSpki(spki);
    final blob = OpensshEcdsaP256.publicBlobFromPoint(q);
    return HardwareSshIdentity(
      signer: signer,
      alias: alias,
      publicBlob: blob,
      comment: comment,
    );
  }

  SSHIdentity toIdentity() {
    final cert = certificateBlob;
    return SSHIdentity.custom(
      type: cert == null ? OpensshEcdsaP256.type : kOpenSshEcdsaUserCertType,
      publicKey: SSHRawHostKey(cert ?? publicBlob),
      comment: comment,
      shouldProbe: true,
      signer: (data) async {
        final Uint8List der;
        try {
          der = await signer.sign(alias, data);
        } on KeyMissingFailure catch (e) {
          onKeyMissing?.call(e);
          rethrow;
        }
        final parsed = DerEcdsaSignature.parse(der);
        return SSHRawSignature(parsed.toSshSignature());
      },
    );
  }
}
