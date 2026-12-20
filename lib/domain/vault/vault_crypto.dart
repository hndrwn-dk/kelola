import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:kelola/domain/vault/vault.dart';

/// The passphrase did not open the file. AES-GCM cannot tell a wrong key
/// from a changed byte, so this also covers a file altered after sealing.
class VaultPassphraseException implements Exception {
  @override
  String toString() => 'Vault passphrase was rejected';
}

/// Not a Kelola vault blob, cut short, or carrying values Kelola refuses to
/// use (KDF parameters out of bounds, wrong salt or nonce sizes).
class VaultFileDamaged implements Exception {
  VaultFileDamaged(this.reason);

  final String reason;

  @override
  String toString() => 'Vault file is damaged: $reason';
}

/// A handoff file (`format: kelola-envelope`) given to the passphrase opener.
/// It opens only from Set up from my old phone.
class VaultFileIsHandoff implements Exception {
  @override
  String toString() => 'This is a phone setup file, not a vault blob';
}

class VaultKdfParams {
  const VaultKdfParams({
    required this.memoryKib,
    required this.iterations,
    required this.parallelism,
  });

  static const production = VaultKdfParams(
    memoryKib: 19456,
    iterations: 2,
    parallelism: 1,
  );

  static const test = VaultKdfParams(
    memoryKib: 8,
    iterations: 1,
    parallelism: 1,
  );

  /// M60.3 §4.3: a file names its own KDF cost, so an untrusted file could
  /// ask for gigabytes of memory or minutes of work. These caps are checked
  /// before deriving.
  static const maxMemoryKib = 256 * 1024;
  static const maxIterations = 10;
  static const maxParallelism = 16;

  final int memoryKib;
  final int iterations;
  final int parallelism;

  /// Argon2 needs at least 8 KiB per lane.
  bool get withinBounds =>
      parallelism >= 1 &&
      parallelism <= maxParallelism &&
      memoryKib >= 8 * parallelism &&
      memoryKib <= maxMemoryKib &&
      iterations >= 1 &&
      iterations <= maxIterations;
}

Future<String> sealVault(
  VaultPlaintext plain,
  String passphrase, {
  VaultKdfParams params = VaultKdfParams.production,
  Random? random,
}) async {
  final rng = random ?? Random.secure();
  final salt = Uint8List.fromList([for (var i = 0; i < 16; i++) rng.nextInt(256)]);
  final nonce = Uint8List.fromList([for (var i = 0; i < 12; i++) rng.nextInt(256)]);
  final key = await _derive(passphrase, salt, params);
  final box = await AesGcm.with256bits().encrypt(
    utf8.encode(jsonEncode(encodeVaultPlaintext(plain))),
    secretKey: key,
    nonce: nonce,
  );
  return jsonEncode({
    'vaultSchemaVersion': kVaultSchemaVersion,
    'kdf': 'argon2id',
    'memoryKib': params.memoryKib,
    'iterations': params.iterations,
    'parallelism': params.parallelism,
    'salt': base64Encode(salt),
    'nonce': base64Encode(nonce),
    'mac': base64Encode(box.mac.bytes),
    'ciphertext': base64Encode(box.cipherText),
  });
}

/// Opens a blob from [sealVault], from this build or any earlier one.
///
/// Throws [VaultFileIsHandoff] for a handoff file,
/// [VaultVersionUnsupported] for a newer schema, [VaultFileDamaged]
/// for a blob that is not well formed or asks for an out-of-bounds KDF, and
/// [VaultPassphraseException] when decryption fails.
Future<VaultPlaintext> openVault(String blob, String passphrase) async {
  final header = _parseHeader(blob);
  final key = await _derive(passphrase, header.salt, header.params);
  final List<int> clear;
  try {
    clear = await AesGcm.with256bits().decrypt(
      SecretBox(header.ciphertext, nonce: header.nonce, mac: Mac(header.mac)),
      secretKey: key,
    );
  } on SecretBoxAuthenticationError {
    throw VaultPassphraseException();
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(clear));
  } on FormatException {
    throw VaultFileDamaged('plaintext is not JSON');
  }
  if (decoded is! Map) {
    throw VaultFileDamaged('plaintext is not an object');
  }
  try {
    return decodeVaultPlaintext(Map<String, Object?>.from(decoded));
  } on VaultVersionUnsupported {
    rethrow;
  } catch (_) {
    throw VaultFileDamaged('records are not well formed');
  }
}

class _VaultHeader {
  const _VaultHeader({
    required this.params,
    required this.salt,
    required this.nonce,
    required this.mac,
    required this.ciphertext,
  });

  final VaultKdfParams params;
  final List<int> salt;
  final List<int> nonce;
  final List<int> mac;
  final List<int> ciphertext;
}

_VaultHeader _parseHeader(String blob) {
  final Object? decoded;
  try {
    decoded = jsonDecode(blob);
  } on FormatException {
    throw VaultFileDamaged('not JSON');
  }
  if (decoded is! Map) {
    throw VaultFileDamaged('not an object');
  }
  final header = Map<String, Object?>.from(decoded);
  if (header['format'] == 'kelola-envelope') {
    throw VaultFileIsHandoff();
  }
  final version = header['vaultSchemaVersion'] ?? 0;
  if (version is! int) {
    throw VaultFileDamaged('vaultSchemaVersion is not a number');
  }
  if (version > kVaultSchemaVersion) {
    throw VaultVersionUnsupported(version);
  }
  final kdf = header['kdf'];
  if (kdf != null && kdf != 'argon2id') {
    throw VaultFileDamaged('unknown kdf');
  }
  int intOr(String key, int fallback) {
    final v = header[key];
    if (v == null) {
      return fallback;
    }
    if (v is! int) {
      throw VaultFileDamaged('$key is not a number');
    }
    return v;
  }

  final params = VaultKdfParams(
    memoryKib: intOr('memoryKib', VaultKdfParams.production.memoryKib),
    iterations: intOr('iterations', VaultKdfParams.production.iterations),
    parallelism: intOr('parallelism', VaultKdfParams.production.parallelism),
  );
  if (!params.withinBounds) {
    throw VaultFileDamaged('kdf parameters out of bounds');
  }
  List<int> bytes(String key) {
    final v = header[key];
    if (v is! String) {
      throw VaultFileDamaged('$key missing');
    }
    try {
      return base64Decode(v);
    } on FormatException {
      throw VaultFileDamaged('$key is not base64');
    }
  }

  final salt = bytes('salt');
  final nonce = bytes('nonce');
  final mac = bytes('mac');
  final ciphertext = bytes('ciphertext');
  if (salt.length < 16 || salt.length > 64) {
    throw VaultFileDamaged('salt size');
  }
  if (nonce.length != 12) {
    throw VaultFileDamaged('nonce size');
  }
  if (mac.length != 16) {
    throw VaultFileDamaged('mac size');
  }
  return _VaultHeader(
    params: params,
    salt: salt,
    nonce: nonce,
    mac: mac,
    ciphertext: ciphertext,
  );
}

Future<SecretKey> _derive(
  String passphrase,
  List<int> salt,
  VaultKdfParams params,
) {
  return Argon2id(
    parallelism: params.parallelism,
    memory: params.memoryKib,
    iterations: params.iterations,
    hashLength: 32,
  ).deriveKeyFromPassword(password: passphrase, nonce: salt);
}
