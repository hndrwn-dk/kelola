import 'dart:convert';
import 'dart:typed_data';

import 'package:kelola/domain/handoff/ssh_public_key.dart';

const String kHandoffQrPrefix = 'kelola-handoff:';
const Duration kHandoffQrMaxAge = Duration(seconds: 600);
const Duration kHandoffQrMaxSkew = Duration(seconds: 120);
/// Half of [kHandoffQrMaxAge], so a QR on screen is never close to expiry.
const Duration kHandoffQrRefresh = Duration(minutes: 5);

/// A scanned string longer than this is never a handoff QR (a real one is
/// about 420 characters), so it is refused before any decoding.
const int _maxRawLength = 2048;

enum HandoffQrError {
  notHandoff,
  badVersion,
  badKey,
  selfHandoff,
  badEphemeral,
  badNonce,
  expired,
  fromFuture,
}

class HandoffQrRejected implements Exception {
  const HandoffQrRejected(this.error);

  final HandoffQrError error;

  @override
  String toString() => 'HandoffQrRejected(${error.name})';
}

/// What the new phone puts in its QR. [pk] is the `type base64` part of its
/// OpenSSH public key, [x] its ephemeral X25519 public key (32 bytes), [n] a
/// nonce (16 bytes), [ts] Unix seconds.
class HandoffPayload {
  const HandoffPayload({
    required this.v,
    required this.pk,
    required this.x,
    required this.n,
    required this.label,
    required this.ts,
  });

  final int v;
  final String pk;
  final Uint8List x;
  final Uint8List n;
  final String label;
  final int ts;

  @override
  bool operator ==(Object other) =>
      other is HandoffPayload &&
      other.v == v &&
      other.pk == pk &&
      _bytesEqual(other.x, x) &&
      _bytesEqual(other.n, n) &&
      other.label == label &&
      other.ts == ts;

  @override
  int get hashCode => Object.hash(v, pk, Object.hashAll(x), Object.hashAll(n), label, ts);
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) {
    return false;
  }
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) {
      return false;
    }
  }
  return true;
}

String _b64urlNoPad(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

/// Decodes base64url with or without padding. Throws [FormatException].
Uint8List _b64urlDecode(String s) {
  if (!RegExp(r'^[A-Za-z0-9_-]*={0,2}$').hasMatch(s)) {
    throw const FormatException('not base64url');
  }
  final bare = s.replaceAll('=', '');
  if (bare.length % 4 == 1) {
    throw const FormatException('bad base64url length');
  }
  final padded = bare.padRight(bare.length + (4 - bare.length % 4) % 4, '=');
  return base64Url.decode(padded);
}

String encodeHandoffQr(HandoffPayload p) {
  final json = jsonEncode(<String, Object>{
    'v': p.v,
    't': 'kelola-handoff',
    'pk': p.pk,
    'x': _b64urlNoPad(p.x),
    'n': _b64urlNoPad(p.n),
    'd': p.label,
    'ts': p.ts,
  });
  return '$kHandoffQrPrefix${_b64urlNoPad(utf8.encode(json))}';
}

/// Parses and validates a scanned QR string. [ownPkKeyPart] is this phone's
/// own `type base64` key part; a payload carrying it is refused.
///
/// Extra JSON keys are ignored. A missing or wrong-typed key gives its own
/// field's error (`notHandoff` for the prefix or `t`; a bad or missing `ts`
/// counts as `expired`, as it cannot be fresh).
HandoffPayload parseHandoffQr(
  String raw, {
  required DateTime now,
  required String ownPkKeyPart,
}) {
  if (raw.length > _maxRawLength || !raw.startsWith(kHandoffQrPrefix)) {
    throw const HandoffQrRejected(HandoffQrError.notHandoff);
  }
  final Object? decoded;
  try {
    final bytes = _b64urlDecode(raw.substring(kHandoffQrPrefix.length));
    decoded = jsonDecode(utf8.decode(bytes));
  } on FormatException {
    throw const HandoffQrRejected(HandoffQrError.notHandoff);
  }
  if (decoded is! Map<String, dynamic>) {
    throw const HandoffQrRejected(HandoffQrError.notHandoff);
  }
  final m = decoded;
  if (m['t'] != 'kelola-handoff') {
    throw const HandoffQrRejected(HandoffQrError.notHandoff);
  }
  final v = m['v'];
  if (v is! int || v != 1) {
    throw const HandoffQrRejected(HandoffQrError.badVersion);
  }
  final pk = m['pk'];
  if (pk is! String) {
    throw const HandoffQrRejected(HandoffQrError.badKey);
  }
  try {
    parseSshPublicKey(pk);
  } on FormatException {
    throw const HandoffQrRejected(HandoffQrError.badKey);
  }
  if (pk == ownPkKeyPart.trim()) {
    throw const HandoffQrRejected(HandoffQrError.selfHandoff);
  }
  final x = _fixedBytes(m['x'], 32, HandoffQrError.badEphemeral);
  final n = _fixedBytes(m['n'], 16, HandoffQrError.badNonce);
  final ts = m['ts'];
  // Keep the seconds -> DateTime conversion inside DateTime's range.
  if (ts is! int || ts < 0) {
    throw const HandoffQrRejected(HandoffQrError.expired);
  }
  if (ts > 8000000000000) {
    throw const HandoffQrRejected(HandoffQrError.fromFuture);
  }
  final sent = DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true);
  final age = now.toUtc().difference(sent);
  if (age > kHandoffQrMaxAge) {
    throw const HandoffQrRejected(HandoffQrError.expired);
  }
  if (-age > kHandoffQrMaxSkew) {
    throw const HandoffQrRejected(HandoffQrError.fromFuture);
  }
  final d = m['d'];
  return HandoffPayload(
    v: 1,
    pk: pk,
    x: x,
    n: n,
    label: sanitizeDeviceLabel(d is String ? d : ''),
    ts: ts,
  );
}

Uint8List _fixedBytes(Object? value, int length, HandoffQrError error) {
  if (value is! String) {
    throw HandoffQrRejected(error);
  }
  final Uint8List bytes;
  try {
    bytes = _b64urlDecode(value);
  } on FormatException {
    throw HandoffQrRejected(error);
  }
  if (bytes.length != length) {
    throw HandoffQrRejected(error);
  }
  return bytes;
}

/// Keeps `[A-Za-z0-9 ._-]`, trims, cuts to 32 characters; empty becomes
/// `phone`.
String sanitizeDeviceLabel(String raw) {
  var s = raw.replaceAll(RegExp(r'[^A-Za-z0-9 ._-]'), '').trim();
  if (s.length > 32) {
    s = s.substring(0, 32).trim();
  }
  return s.isEmpty ? 'phone' : s;
}
