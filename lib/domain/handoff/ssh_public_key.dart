import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// The `type base64` part of an OpenSSH public key line, for the three key
/// types handoff accepts. No comment, no options, no newline.
final RegExp kHandoffKeyPartPattern = RegExp(
  r'^(ecdsa-sha2-nistp256|ecdsa-sha2-nistp384|ssh-ed25519) [A-Za-z0-9+/]+={0,2}$',
);

/// `SHA256:<base64 without padding>` of a public-key [blob], the form
/// `ssh-keygen -l` prints.
String sshKeyFingerprint(List<int> blob) {
  final b64 = base64.encode(sha256.convert(blob).bytes).replaceAll('=', '');
  return 'SHA256:$b64';
}

/// Parses [keyPart] (`type base64`) and returns the decoded public-key blob.
///
/// Throws [FormatException] for anything that is not exactly one well-formed
/// key of an allowed type: a type string inside the blob that differs from the
/// prefix, a wrong curve name, a point that is not uncompressed (0x04, 65 or
/// 97 bytes), an ed25519 key that is not 32 bytes, or trailing bytes.
Uint8List parseSshPublicKey(String keyPart) {
  final m = kHandoffKeyPartPattern.firstMatch(keyPart);
  if (m == null || m.end != keyPart.length) {
    throw const FormatException('not an allowed OpenSSH public key part');
  }
  final type = m.group(1)!;
  final b64 = keyPart.substring(type.length + 1);
  final Uint8List blob;
  try {
    blob = base64.decode(b64);
  } on FormatException {
    throw const FormatException('bad base64 in public key');
  }
  final r = _BlobReader(blob);
  final inner = utf8.decode(r.readString(), allowMalformed: true);
  if (inner != type) {
    throw const FormatException('key type inside the blob differs');
  }
  switch (type) {
    case 'ecdsa-sha2-nistp256':
      _checkEcdsa(r, curve: 'nistp256', pointLen: 65);
    case 'ecdsa-sha2-nistp384':
      _checkEcdsa(r, curve: 'nistp384', pointLen: 97);
    default:
      if (r.readString().length != 32) {
        throw const FormatException('ed25519 key must be 32 bytes');
      }
  }
  if (!r.atEnd) {
    throw const FormatException('trailing bytes after the key');
  }
  return blob;
}

void _checkEcdsa(_BlobReader r, {required String curve, required int pointLen}) {
  final name = utf8.decode(r.readString(), allowMalformed: true);
  if (name != curve) {
    throw const FormatException('wrong curve name');
  }
  final q = r.readString();
  if (q.length != pointLen || q[0] != 0x04) {
    throw const FormatException('expected an uncompressed EC point');
  }
}

/// Big-endian, length-prefixed reader. Private on purpose: lib/domain does
/// not import lib/data. Never reads past the end.
class _BlobReader {
  _BlobReader(this._b);

  final Uint8List _b;
  int _pos = 0;

  bool get atEnd => _pos == _b.length;

  Uint8List readString() {
    if (_b.length - _pos < 4) {
      throw const FormatException('truncated key blob');
    }
    final len = (_b[_pos] << 24) |
        (_b[_pos + 1] << 16) |
        (_b[_pos + 2] << 8) |
        _b[_pos + 3];
    _pos += 4;
    if (len > _b.length - _pos) {
      throw const FormatException('truncated key blob');
    }
    final out = Uint8List.sublistView(_b, _pos, _pos + len);
    _pos += len;
    return out;
  }
}
