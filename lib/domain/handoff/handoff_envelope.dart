import 'dart:convert';
import 'dart:io' show GZipCodec;
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/domain/vault/vault.dart';

/// M60.2 §3.8 with owner note 2: the handoff file the old phone sends.
///
/// ```json
/// {"format": "kelola-envelope", "kind": "handoff", "v": 1,
///  "header": "<base64url of the exact header JSON bytes>",
///  "iv": "<base64, 12 bytes>", "ct": "<base64 ciphertext || 16-byte tag>"}
/// ```
///
/// The header JSON holds `kind`, `ephPub`, `n`, `createdAt`, `appVersion`,
/// `fromLabel` and `toKeyFp`. Its bytes are the AES-GCM AAD. The plaintext is
/// gzip(UTF-8 JSON of [encodeVaultPlaintext]). `dart:io` is used only for
/// in-memory gzip, never for file or network I/O.

const String kHandoffEnvelopeFormat = 'kelola-envelope';
const String kHandoffEnvelopeKind = 'handoff';
const int kHandoffEnvelopeVersion = 1;

/// Largest handoff file accepted, checked before any parsing.
const int kHandoffMaxFileBytes = 16 << 20;

/// Largest decompressed plaintext, enforced while streaming the gzip.
const int kHandoffMaxPlainBytes = 16 << 20;

const String _hkdfInfoLabel = 'kelola-handoff-v1';
const int _ivLength = 12;
const int _tagLength = 16;
const int _nonceLength = 16;
const int _x25519Length = 32;
const int _maxAppVersionLength = 64;
final RegExp _keyFpPattern = RegExp(r'^SHA256:[A-Za-z0-9+/]{43}$');

enum HandoffRejectReason {
  /// Not a handoff envelope at all (a passphrase backup, or anything else).
  notHandoff,

  /// A handoff envelope, but not sealed for this setup session (other key or
  /// nonce, or changed after sealing: AES-GCM cannot tell these apart).
  notThisSession,
}

/// Copy: "This file wasn't made for this setup session".
class HandoffFileNotForSession implements Exception {
  const HandoffFileNotForSession(this.reason);

  final HandoffRejectReason reason;

  @override
  String toString() => 'HandoffFileNotForSession(${reason.name})';
}

/// A handoff envelope whose shape, sizes, encoding or contents are wrong.
class HandoffFileDamaged implements Exception {
  const HandoffFileDamaged(this.reason);

  final String reason;

  @override
  String toString() => 'HandoffFileDamaged($reason)';
}

class HandoffHeaderInfo {
  const HandoffHeaderInfo({
    required this.createdAt,
    required this.appVersion,
    required this.fromLabel,
    required this.toKeyFp,
  });

  final DateTime createdAt;
  final String appVersion;

  /// The old phone's device label, sanitized with [sanitizeDeviceLabel].
  final String fromLabel;

  /// `SHA256:…` of the new phone's device key. The caller checks it.
  final String toKeyFp;
}

class OpenedHandoff {
  const OpenedHandoff({
    required this.plain,
    required this.header,
    required this.headerBytes,
  });

  final VaultPlaintext plain;
  final HandoffHeaderInfo header;

  /// The exact header JSON bytes from the file (the AES-GCM AAD).
  final Uint8List headerBytes;

  /// [handoffFileCode] of [headerBytes]: what the old phone showed.
  String get fileCode => handoffFileCode(headerBytes);
}

/// What [sealHandoff] returns: the file to send and the exact header JSON
/// bytes sealed into it (the AES-GCM AAD), for the file code.
class SealedHandoff {
  const SealedHandoff({required this.file, required this.headerBytes});

  /// The envelope JSON (format unchanged).
  final String file;
  final Uint8List headerBytes;

  /// [handoffFileCode] of [headerBytes], shown on the old phone.
  String get fileCode => handoffFileCode(headerBytes);
}

/// X25519 with the all-zero result (a low-order peer key) refused.
/// Throws [ArgumentError] on that result. Public for the known-answer tests.
Future<SecretKey> handoffSharedSecret(
  SimpleKeyPair keyPair,
  SimplePublicKey peer,
) async {
  if (peer.bytes.length != _x25519Length) {
    throw ArgumentError('X25519 public key must be 32 bytes');
  }
  final shared = await X25519().sharedSecretKey(
    keyPair: keyPair,
    remotePublicKey: SimplePublicKey(peer.bytes, type: KeyPairType.x25519),
  );
  final bytes = await shared.extractBytes();
  var acc = 0;
  for (final b in bytes) {
    acc |= b;
  }
  if (acc == 0) {
    throw ArgumentError('X25519 shared secret is all zero');
  }
  return shared;
}

/// HKDF-SHA256. Public for the known-answer tests; the envelope always asks
/// for 32 bytes through [deriveHandoffKey].
Future<SecretKey> handoffHkdf({
  required List<int> ikm,
  required List<int> salt,
  required List<int> info,
  int length = 32,
}) {
  return Hkdf(hmac: Hmac.sha256(), outputLength: length).deriveKey(
    secretKey: SecretKey(ikm),
    nonce: salt,
    info: info,
  );
}

/// key = HKDF-SHA256(shared, salt = n,
///                   info = "kelola-handoff-v1" || oldEphPub || newEphPub).
Future<SecretKey> deriveHandoffKey(
  SecretKey shared,
  Uint8List n,
  List<int> oldEphPub,
  List<int> newEphPub,
) async {
  return handoffHkdf(
    ikm: await shared.extractBytes(),
    salt: n,
    info: [...utf8.encode(_hkdfInfoLabel), ...oldEphPub, ...newEphPub],
  );
}

/// AES-256-GCM encrypt. Public for the known-answer tests.
Future<SecretBox> handoffEncrypt(
  List<int> plain, {
  required SecretKey key,
  required List<int> iv,
  required List<int> aad,
}) {
  return AesGcm.with256bits().encrypt(
    plain,
    secretKey: key,
    nonce: iv,
    aad: aad,
  );
}

Future<List<int>> _handoffDecrypt(
  List<int> cipherText,
  List<int> tag, {
  required SecretKey key,
  required List<int> iv,
  required List<int> aad,
}) {
  return AesGcm.with256bits().decrypt(
    SecretBox(cipherText, nonce: iv, mac: Mac(tag)),
    secretKey: key,
    aad: aad,
  );
}

/// Seals [bundle] for the new phone whose QR gave [newEphPub] and [n].
///
/// [oldEph] and [iv] are for tests only (test/handoff_architecture_test.dart
/// refuses them anywhere in lib/). Otherwise a fresh ephemeral key pair
/// and IV are made, and the key pair reference is dropped before returning.
Future<SealedHandoff> sealHandoff({
  required VaultPlaintext bundle,
  required SimplePublicKey newEphPub,
  required Uint8List n,
  required HandoffHeaderInfo info,
  SimpleKeyPair? oldEph,
  List<int>? iv,
}) async {
  if (n.length != _nonceLength) {
    throw ArgumentError('n must be $_nonceLength bytes');
  }
  if (newEphPub.bytes.length != _x25519Length) {
    throw ArgumentError('newEphPub must be $_x25519Length bytes');
  }
  if (!_keyFpPattern.hasMatch(info.toKeyFp)) {
    throw ArgumentError('toKeyFp must be SHA256:<base64>');
  }
  if (info.appVersion.length > _maxAppVersionLength) {
    throw ArgumentError('appVersion is too long');
  }
  final rng = Random.secure();
  final nonce = iv ?? [for (var i = 0; i < _ivLength; i++) rng.nextInt(256)];
  if (nonce.length != _ivLength) {
    throw ArgumentError('iv must be $_ivLength bytes');
  }

  SimpleKeyPair? eph = oldEph ?? await X25519().newKeyPair();
  final oldPub = (await eph.extractPublicKey()).bytes;
  final shared = await handoffSharedSecret(eph, newEphPub);
  // Rule 5: Dart cannot zero the key; only drop the reference.
  eph = null;
  final key = await deriveHandoffKey(shared, n, oldPub, newEphPub.bytes);

  final header = Uint8List.fromList(utf8.encode(jsonEncode(<String, Object>{
    'kind': kHandoffEnvelopeKind,
    'ephPub': _b64urlNoPad(oldPub),
    'n': _b64urlNoPad(n),
    'createdAt': info.createdAt.toUtc().toIso8601String(),
    'appVersion': info.appVersion,
    'fromLabel': sanitizeDeviceLabel(info.fromLabel),
    'toKeyFp': info.toKeyFp,
  })));
  // The opener caps the decompressed JSON and the whole file, so check the
  // same two sizes here: a bundle that seals must also open.
  final json = utf8.encode(jsonEncode(encodeVaultPlaintext(bundle)));
  if (json.length > kHandoffMaxPlainBytes) {
    throw ArgumentError('bundle is too large');
  }
  final plain = GZipCodec().encode(json);
  final box = await handoffEncrypt(plain, key: key, iv: nonce, aad: header);
  final envelope = jsonEncode(<String, Object>{
    'format': kHandoffEnvelopeFormat,
    'kind': kHandoffEnvelopeKind,
    'v': kHandoffEnvelopeVersion,
    'header': _b64urlNoPad(header),
    'iv': base64Encode(nonce),
    'ct': base64Encode([...box.cipherText, ...box.mac.bytes]),
  });
  // All ASCII, so the string length is the UTF-8 length.
  if (envelope.length > kHandoffMaxFileBytes) {
    throw ArgumentError('sealed file is too large');
  }
  return SealedHandoff(
    file: envelope,
    headerBytes: Uint8List.fromList(header),
  );
}

/// Opens a file from [sealHandoff] with this setup session's ephemeral key
/// pair [newEph] and nonce [n].
///
/// Throws [HandoffFileNotForSession] (not an envelope, or GCM failure, a low
/// order key or another `n`), [HandoffFileDamaged] (shape, sizes, encoding,
/// gzip over [kHandoffMaxPlainBytes], plaintext) or [VaultVersionUnsupported]
/// (`v` newer than 1). The caller checks [HandoffHeaderInfo.toKeyFp].
Future<OpenedHandoff> openHandoff(
  String raw, {
  required SimpleKeyPair newEph,
  required Uint8List n,
}) async {
  if (_utf8Length(raw) > kHandoffMaxFileBytes) {
    throw const HandoffFileDamaged('file too large');
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } on FormatException {
    throw const HandoffFileNotForSession(HandoffRejectReason.notHandoff);
  }
  if (decoded is! Map ||
      decoded['format'] != kHandoffEnvelopeFormat ||
      decoded['kind'] != kHandoffEnvelopeKind) {
    throw const HandoffFileNotForSession(HandoffRejectReason.notHandoff);
  }
  final v = decoded['v'];
  if (v is! int) {
    throw const HandoffFileDamaged('v is not a number');
  }
  if (v > kHandoffEnvelopeVersion) {
    throw VaultVersionUnsupported(v);
  }
  if (v < 1) {
    throw const HandoffFileDamaged('v out of range');
  }

  final headerBytes = _b64urlField(decoded['header'], 'header');
  final iv = _b64Field(decoded['iv'], 'iv');
  final ct = _b64Field(decoded['ct'], 'ct');
  if (iv.length != _ivLength) {
    throw const HandoffFileDamaged('iv size');
  }
  if (ct.length < _tagLength) {
    throw const HandoffFileDamaged('ct size');
  }

  final Map<String, Object?> header;
  try {
    final h = jsonDecode(utf8.decode(headerBytes));
    if (h is! Map) {
      throw const FormatException('header is not an object');
    }
    header = Map<String, Object?>.from(h);
  } on FormatException {
    throw const HandoffFileDamaged('header is not JSON');
  }
  // Rule 4: the outer kind is unauthenticated, the inner one is in the AAD.
  if (header['kind'] != kHandoffEnvelopeKind) {
    throw const HandoffFileDamaged('header kind does not match');
  }
  final oldPub = _b64urlField(header['ephPub'], 'ephPub');
  final headerN = _b64urlField(header['n'], 'n');
  if (oldPub.length != _x25519Length) {
    throw const HandoffFileDamaged('ephPub size');
  }
  if (headerN.length != _nonceLength) {
    throw const HandoffFileDamaged('n size');
  }
  if (n.length != _nonceLength || !_bytesEqual(headerN, n)) {
    throw const HandoffFileNotForSession(HandoffRejectReason.notThisSession);
  }

  final SecretKey shared;
  try {
    shared = await handoffSharedSecret(
      newEph,
      SimplePublicKey(oldPub, type: KeyPairType.x25519),
    );
  } on ArgumentError {
    throw const HandoffFileNotForSession(HandoffRejectReason.notThisSession);
  }
  final newPub = (await newEph.extractPublicKey()).bytes;
  final key = await deriveHandoffKey(shared, n, oldPub, newPub);
  final List<int> clear;
  try {
    clear = await _handoffDecrypt(
      ct.sublist(0, ct.length - _tagLength),
      ct.sublist(ct.length - _tagLength),
      key: key,
      iv: iv,
      aad: headerBytes,
    );
  } on SecretBoxAuthenticationError {
    throw const HandoffFileNotForSession(HandoffRejectReason.notThisSession);
  }

  final info = _headerInfo(header);
  final Object? json;
  try {
    json = jsonDecode(utf8.decode(gunzipHandoffCapped(clear)));
  } on FormatException {
    throw const HandoffFileDamaged('plaintext is not JSON');
  }
  if (json is! Map) {
    throw const HandoffFileDamaged('plaintext is not an object');
  }
  final VaultPlaintext plain;
  try {
    plain = decodeVaultPlaintext(Map<String, Object?>.from(json));
  } on VaultVersionUnsupported {
    rethrow;
  } catch (_) {
    throw const HandoffFileDamaged('records are not well formed');
  }
  return OpenedHandoff(
    plain: plain,
    header: info,
    headerBytes: Uint8List.fromList(headerBytes),
  );
}

/// Gunzips [gz] in a stream, throwing [HandoffFileDamaged] once the output
/// passes [maxBytes] or the input is not gzip. [onProgress] sees the running
/// output total after each chunk (tests use it to show the stop point).
List<int> gunzipHandoffCapped(
  List<int> gz, {
  int maxBytes = kHandoffMaxPlainBytes,
  void Function(int total)? onProgress,
}) {
  final sink = _CappedSink(maxBytes, onProgress);
  final input = GZipCodec().decoder.startChunkedConversion(sink);
  const step = 64 * 1024;
  try {
    for (var i = 0; i < gz.length; i += step) {
      input.addSlice(gz, i, min(i + step, gz.length), false);
    }
    input.close();
  } on _CapExceeded {
    throw const HandoffFileDamaged('plaintext over the size cap');
  } on HandoffFileDamaged {
    rethrow;
  } catch (_) {
    throw const HandoffFileDamaged('plaintext is not gzip');
  }
  return sink.takeBytes();
}

class _CapExceeded implements Exception {
  const _CapExceeded();
}

class _CappedSink implements Sink<List<int>> {
  _CappedSink(this.maxBytes, this.onProgress);

  final int maxBytes;
  final void Function(int total)? onProgress;
  final BytesBuilder _out = BytesBuilder(copy: true);
  int _total = 0;
  bool _closed = false;

  @override
  void add(List<int> chunk) {
    _total += chunk.length;
    onProgress?.call(_total);
    if (_total > maxBytes) {
      throw const _CapExceeded();
    }
    _out.add(chunk);
  }

  @override
  void close() {
    _closed = true;
  }

  List<int> takeBytes() {
    if (!_closed) {
      throw const HandoffFileDamaged('gzip stream did not end');
    }
    return _out.takeBytes();
  }
}

HandoffHeaderInfo _headerInfo(Map<String, Object?> header) {
  final createdAtRaw = header['createdAt'];
  final appVersion = header['appVersion'];
  final fromLabel = header['fromLabel'];
  final toKeyFp = header['toKeyFp'];
  if (createdAtRaw is! String ||
      appVersion is! String ||
      fromLabel is! String ||
      toKeyFp is! String) {
    throw const HandoffFileDamaged('header fields missing');
  }
  final createdAt = DateTime.tryParse(createdAtRaw);
  if (createdAt == null) {
    throw const HandoffFileDamaged('createdAt is not a date');
  }
  if (appVersion.length > _maxAppVersionLength) {
    throw const HandoffFileDamaged('appVersion too long');
  }
  if (!_keyFpPattern.hasMatch(toKeyFp)) {
    throw const HandoffFileDamaged('toKeyFp is not a fingerprint');
  }
  return HandoffHeaderInfo(
    createdAt: createdAt.toUtc(),
    appVersion: appVersion,
    // Sealed sanitized; sanitized again so a hand-made file shows nothing else.
    fromLabel: sanitizeDeviceLabel(fromLabel),
    toKeyFp: toKeyFp,
  );
}

int _utf8Length(String s) {
  var n = 0;
  for (final r in s.runes) {
    n += r < 0x80
        ? 1
        : r < 0x800
            ? 2
            : r < 0x10000
                ? 3
                : 4;
  }
  return n;
}

String _b64urlNoPad(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

Uint8List _b64urlField(Object? value, String name) {
  if (value is! String || !RegExp(r'^[A-Za-z0-9_-]*={0,2}$').hasMatch(value)) {
    throw HandoffFileDamaged('$name is not base64url');
  }
  final bare = value.replaceAll('=', '');
  if (bare.length % 4 == 1) {
    throw HandoffFileDamaged('$name is not base64url');
  }
  try {
    return base64Url.decode(
      bare.padRight(bare.length + (4 - bare.length % 4) % 4, '='),
    );
  } on FormatException {
    throw HandoffFileDamaged('$name is not base64url');
  }
}

Uint8List _b64Field(Object? value, String name) {
  if (value is! String) {
    throw HandoffFileDamaged('$name missing');
  }
  try {
    return base64Decode(value);
  } on FormatException {
    throw HandoffFileDamaged('$name is not base64');
  }
}

bool _bytesEqual(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  var acc = 0;
  for (var i = 0; i < a.length; i++) {
    acc |= a[i] ^ b[i];
  }
  return acc == 0;
}
