import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const String _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/// RFC 4648 base32, upper case, without padding.
String base32Rfc4648(List<int> bytes) {
  final out = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | (byte & 0xff);
    bits += 8;
    while (bits >= 5) {
      out.write(_alphabet[(buffer >> (bits - 5)) & 31]);
      bits -= 5;
    }
    buffer &= (1 << bits) - 1;
  }
  if (bits > 0) {
    out.write(_alphabet[(buffer << (5 - bits)) & 31]);
  }
  return out.toString();
}

/// The code both phones show: first 8 base32 characters of
/// SHA-256("kelola-handoff-v1" || pkBlob || x || n), as `XXXX-XXXX`.
String handoffVerificationCode(Uint8List pkBlob, Uint8List x, Uint8List n) {
  return _codeOf(_handoffDigest(pkBlob, x, n), 8);
}

/// The longer code for a setup QR that arrived as pasted text: first 16
/// base32 characters of the same hash, as `XXXX-XXXX-XXXX-XXXX`. Its first
/// 8 characters are [handoffVerificationCode].
String handoffExtendedVerificationCode(
  Uint8List pkBlob,
  Uint8List x,
  Uint8List n,
) {
  return _codeOf(_handoffDigest(pkBlob, x, n), 16);
}

List<int> _handoffDigest(Uint8List pkBlob, Uint8List x, Uint8List n) {
  final input = BytesBuilder(copy: false)
    ..add(utf8.encode('kelola-handoff-v1'))
    ..add(pkBlob)
    ..add(x)
    ..add(n);
  return sha256.convert(input.takeBytes()).bytes;
}

/// The file code the old phone shows after sealing: first 16 base32
/// characters of SHA-256("kelola-handoff-file-v1" || headerBytes), as
/// `XXXX-XXXX-XXXX-XXXX`. [headerBytes] are the exact header JSON bytes
/// (the AES-GCM AAD), so the new phone computes the same code from the file
/// it opens.
String handoffFileCode(Uint8List headerBytes) {
  final input = BytesBuilder(copy: false)
    ..add(utf8.encode('kelola-handoff-file-v1'))
    ..add(headerBytes);
  return _codeOf(sha256.convert(input.takeBytes()).bytes, 16);
}

/// The first [length] base32 characters of [digest], in groups of 4
/// joined by `-`.
String _codeOf(List<int> digest, int length) {
  final s = base32Rfc4648(digest).substring(0, length);
  return [
    for (var i = 0; i < length; i += 4) s.substring(i, i + 4),
  ].join('-');
}
