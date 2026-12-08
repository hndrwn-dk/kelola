import 'dart:typed_data';

import 'package:kelola/domain/facts/enums.dart';

abstract class HardwareSigner {
  Future<HardwareKey> generateKey(String alias);

  Future<Uint8List> sign(String alias, Uint8List data);

  /// App-level presence check for destructive actions (single timed key).
  Future<void> confirmPresence({String reason = 'Confirm destructive action'});

  Future<bool> keyExists(String alias);

  Future<void> deleteKey(String alias);
}

class HardwareKey {
  const HardwareKey({
    required this.alias,
    required this.publicKeySpki,
    required this.backend,
    required this.authRequired,
  });

  final String alias;
  final Uint8List publicKeySpki;
  final KeyBackend backend;
  final bool authRequired;
}

class HardwareSignerException implements Exception {
  HardwareSignerException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Whether a key alias can sign on this phone. Runtime only; never persisted.
enum KeyPresence { present, missing, invalidated }

/// Optional deeper check than [HardwareSigner.keyExists]: also reports a key
/// the OS invalidated after a biometric change. Kept apart from
/// [HardwareSigner] so existing signers need not implement it.
abstract class KeyPresenceSource {
  Future<KeyPresence> keyPresence(String alias);
}

/// [KeyPresenceSource.keyPresence] when [signer] offers it, else
/// [HardwareSigner.keyExists].
Future<KeyPresence> keyPresenceOf(HardwareSigner signer, String alias) async {
  if (signer is KeyPresenceSource) {
    return (signer as KeyPresenceSource).keyPresence(alias);
  }
  return await signer.keyExists(alias)
      ? KeyPresence.present
      : KeyPresence.missing;
}
