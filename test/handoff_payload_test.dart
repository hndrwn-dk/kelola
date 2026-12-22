import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/ssh_wire.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/ssh_public_key.dart';
import 'package:kelola/domain/handoff/verification_code.dart';

final _now = DateTime.utc(2026, 12, 21, 10);
final _nowSec = _now.millisecondsSinceEpoch ~/ 1000;

Uint8List _p256Blob([int seed = 7]) => OpensshEcdsaP256.publicBlobFromPoint(
      Uint8List.fromList([0x04, ...List.generate(64, (i) => (i * seed + 1) & 0xff)]),
    );

Uint8List _ed25519Blob() => (SshWireWriter()
      ..writeUtf8('ssh-ed25519')
      ..writeString(Uint8List.fromList(List.generate(32, (i) => i + 1))))
    .takeBytes();

String _keyPart(Uint8List blob, [String type = 'ecdsa-sha2-nistp256']) =>
    '$type ${base64Encode(blob)}';

String _qr(Map<String, Object?> json) =>
    'kelola-handoff:${base64Url.encode(utf8.encode(jsonEncode(json))).replaceAll('=', '')}';

String _b64u(List<int> b) => base64Url.encode(b).replaceAll('=', '');

Map<String, Object?> _good({
  String? pk,
  int? ts,
  List<int>? x,
  List<int>? n,
}) =>
    {
      'v': 1,
      't': 'kelola-handoff',
      'pk': pk ?? _keyPart(_p256Blob()),
      'x': _b64u(x ?? List.filled(32, 0x11)),
      'n': _b64u(n ?? List.filled(16, 0x22)),
      'd': 'Pixel 8',
      'ts': ts ?? _nowSec,
    };

final _own = _keyPart(_p256Blob(3));

HandoffQrError? _reject(String raw) {
  try {
    parseHandoffQr(raw, now: _now, ownPkKeyPart: _own);
  } on HandoffQrRejected catch (e) {
    return e.error;
  }
  return null;
}

void main() {
  test('round trip; size of the real P-256 payload', () {
    final blob = _p256Blob();
    final line = OpensshEcdsaP256.authorizedKeysLine(blob);
    final pk = line.split(' ').take(2).join(' ');
    final p = HandoffPayload(
      v: 1,
      pk: pk,
      x: Uint8List.fromList(List.filled(32, 0x11)),
      n: Uint8List.fromList(List.filled(16, 0x22)),
      label: 'Pixel 8',
      ts: _nowSec,
    );
    final qr = encodeHandoffQr(p);
    expect(qr, startsWith('kelola-handoff:'));
    // The key part fits in 400 chars; the whole QR (label "Pixel 8") is
    // 422 chars, over the spec's 400 target; reported to owner.
    expect(pk.length, lessThanOrEqualTo(400));
    expect(qr.length, 422);
    final longest = HandoffPayload(
      v: 1,
      pk: pk,
      x: p.x,
      n: p.n,
      label: 'a' * 32,
      ts: _nowSec,
    );
    expect(encodeHandoffQr(longest).length, lessThanOrEqualTo(460));
    expect(
      parseHandoffQr(qr, now: _now, ownPkKeyPart: _own),
      equals(p),
    );
  });

  test('prefix, version and t are checked', () {
    expect(_reject('hello'), HandoffQrError.notHandoff);
    expect(_reject('kelola-handoff:@@@'), HandoffQrError.notHandoff);
    expect(_reject(_qr({..._good(), 'v': 2})), HandoffQrError.badVersion);
    expect(_reject(_qr({..._good(), 't': 'other'})), HandoffQrError.notHandoff);
    expect(_reject(_qr({..._good()}..remove('t'))), HandoffQrError.notHandoff);
    expect(_reject('kelola-handoff:${_b64u(utf8.encode('[1]'))}'),
        HandoffQrError.notHandoff);
    expect(_reject('kelola-handoff:${'A' * 3000}'), HandoffQrError.notHandoff);
  });

  test('extra keys are ignored; wrong-typed keys give their field error', () {
    expect(_reject(_qr({..._good(), 'zzz': 1})), isNull);
    expect(_reject(_qr({..._good(), 'pk': 5})), HandoffQrError.badKey);
    expect(_reject(_qr({..._good(), 'x': 5})), HandoffQrError.badEphemeral);
    expect(_reject(_qr({..._good(), 'n': null})), HandoffQrError.badNonce);
    expect(_reject(_qr({..._good(), 'ts': 'now'})), HandoffQrError.expired);
    expect(_reject(_qr({..._good(), 'v': '1'})), HandoffQrError.badVersion);
  });

  test('a bad pk is badKey', () {
    final blob = _p256Blob();
    final good = _keyPart(blob);
    final wrongInner = _keyPart(_ed25519Blob(), 'ecdsa-sha2-nistp256');
    final truncated = _keyPart(Uint8List.sublistView(blob, 0, blob.length - 5));
    final trailing = _keyPart(Uint8List.fromList([...blob, 0]));
    final cases = <String>[
      '$good user@x',
      '$good\nssh-ed25519 AAAA',
      '$good\n',
      'command="x" $good',
      'ssh-rsa AAAAB3NzaC1yc2E',
      wrongInner,
      truncated,
      trailing,
      '',
    ];
    for (final pk in cases) {
      expect(_reject(_qr(_good(pk: pk))), HandoffQrError.badKey, reason: pk);
    }
    expect(_reject(_qr(_good(pk: _keyPart(_ed25519Blob(), 'ssh-ed25519')))),
        isNull);
  });

  test('own key is selfHandoff, trimmed', () {
    final pk = _keyPart(_p256Blob(3));
    expect(
      () => parseHandoffQr(_qr(_good(pk: pk)), now: _now, ownPkKeyPart: '$pk \n'),
      throwsA(isA<HandoffQrRejected>()
          .having((e) => e.error, 'error', HandoffQrError.selfHandoff)),
    );
  });

  test('x and n sizes; unpadded and padded base64url both decode', () {
    expect(_reject(_qr(_good(x: List.filled(31, 1)))), HandoffQrError.badEphemeral);
    expect(_reject(_qr(_good(x: List.filled(33, 1)))), HandoffQrError.badEphemeral);
    expect(_reject(_qr(_good(n: List.filled(15, 1)))), HandoffQrError.badNonce);
    expect(_reject(_qr({..._good(), 'x': '!!!'})), HandoffQrError.badEphemeral);
    expect(_reject(_qr({..._good(), 'x': 'A'})), HandoffQrError.badEphemeral);
    final padded = {..._good(), 'n': base64Url.encode(List.filled(16, 0x22))};
    expect(_reject(_qr(padded)), isNull);
  });

  test('freshness window', () {
    expect(_reject(_qr(_good(ts: _nowSec - 601))), HandoffQrError.expired);
    expect(_reject(_qr(_good(ts: _nowSec - 600))), isNull);
    expect(_reject(_qr(_good(ts: _nowSec + 121))), HandoffQrError.fromFuture);
    expect(_reject(_qr(_good(ts: _nowSec + 120))), isNull);
    expect(_reject(_qr(_good(ts: 1 << 60))), HandoffQrError.fromFuture);
    expect(_reject(_qr(_good(ts: -5))), HandoffQrError.expired);
  });

  test('sanitizeDeviceLabel', () {
    expect(sanitizeDeviceLabel('Pixel 8 Pro; rm -rf ~ \$(id)'),
        'Pixel 8 Pro rm -rf  id');
    expect(sanitizeDeviceLabel('a' * 100), 'a' * 32);
    expect(sanitizeDeviceLabel('  \$;;  '), 'phone');
    expect(sanitizeDeviceLabel(''), 'phone');
  });

  test('parseSshPublicKey accepts the three types and checks the blob', () {
    final p256 = _p256Blob();
    expect(parseSshPublicKey(_keyPart(p256)), p256);
    final ed = _ed25519Blob();
    expect(parseSshPublicKey(_keyPart(ed, 'ssh-ed25519')), ed);
    final p384 = (SshWireWriter()
          ..writeUtf8('ecdsa-sha2-nistp384')
          ..writeUtf8('nistp384')
          ..writeString(Uint8List.fromList([0x04, ...List.filled(96, 5)])))
        .takeBytes();
    expect(parseSshPublicKey(_keyPart(p384, 'ecdsa-sha2-nistp384')), p384);
    // Wrong curve name for the type, and a compressed point.
    final wrongCurve = (SshWireWriter()
          ..writeUtf8('ecdsa-sha2-nistp256')
          ..writeUtf8('nistp384')
          ..writeString(Uint8List.fromList([0x04, ...List.filled(64, 5)])))
        .takeBytes();
    expect(() => parseSshPublicKey(_keyPart(wrongCurve)), throwsFormatException);
    final compressed = (SshWireWriter()
          ..writeUtf8('ecdsa-sha2-nistp256')
          ..writeUtf8('nistp256')
          ..writeString(Uint8List.fromList([0x02, ...List.filled(64, 5)])))
        .takeBytes();
    expect(() => parseSshPublicKey(_keyPart(compressed)), throwsFormatException);
    final shortEd = (SshWireWriter()
          ..writeUtf8('ssh-ed25519')
          ..writeString(Uint8List(31)))
        .takeBytes();
    expect(() => parseSshPublicKey(_keyPart(shortEd, 'ssh-ed25519')),
        throwsFormatException);
    // A length prefix that points past the end must not read out of range.
    final lying = Uint8List.fromList([0xff, 0xff, 0xff, 0xff, 1, 2, 3]);
    expect(() => parseSshPublicKey(_keyPart(lying)), throwsFormatException);
  });

  test('base32Rfc4648 matches the RFC 4648 vector (no padding)', () {
    expect(base32Rfc4648(utf8.encode('foobar')), 'MZXW6YTBOI');
    expect(base32Rfc4648(utf8.encode('f')), 'MY');
    expect(base32Rfc4648(const <int>[]), '');
  });

  test('verification code vector', () {
    // Inputs, written out as bytes (not built by the code under test):
    //   pkBlob = ASCII "blob"
    //   x      = 32 bytes of 0x11
    //   n      = 16 bytes of 0x22
    // Independent cross-check, run 21 Dec 2026 in Git Bash (coreutils); it
    // prints ESDIJWWP, which is the code without its dash:
    //   { printf 'kelola-handoff-v1blob'; head -c 32 /dev/zero | tr '\0' '\021'; head -c 16 /dev/zero | tr '\0' '\042'; } | sha256sum | cut -d' ' -f1 | xxd -r -p | base32 | cut -c1-8
    final pkBlob = Uint8List.fromList([0x62, 0x6c, 0x6f, 0x62]);
    final x = Uint8List.fromList([
      0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, //
      0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
      0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
      0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11, 0x11,
    ]);
    final n = Uint8List.fromList([
      0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22, //
      0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22, 0x22,
    ]);
    expect(x.length, 32);
    expect(n.length, 16);
    expect(handoffVerificationCode(pkBlob, x, n), 'ESDI-JWWP');
  });

  test('extended verification code vector', () {
    // Same inputs as the verification code vector. Independent cross-check,
    // run 22 Dec 2026 in Git Bash (coreutils); it prints ESDIJWWPR64IOVD4,
    // the extended code without its dashes:
    //   { printf 'kelola-handoff-v1blob'; head -c 32 /dev/zero | tr '\0' '\021'; head -c 16 /dev/zero | tr '\0' '\042'; } | sha256sum | cut -d' ' -f1 | xxd -r -p | base32 | cut -c1-16
    final pkBlob = Uint8List.fromList([0x62, 0x6c, 0x6f, 0x62]);
    final x = Uint8List.fromList(List.filled(32, 0x11));
    final n = Uint8List.fromList(List.filled(16, 0x22));
    final extended = handoffExtendedVerificationCode(pkBlob, x, n);
    expect(extended, 'ESDI-JWWP-R64I-OVD4');
    expect(extended, matches(RegExp(r'^([A-Z2-7]{4}-){3}[A-Z2-7]{4}$')));
    // The headline code is the extended code's first two groups.
    expect(extended.substring(0, 9), handoffVerificationCode(pkBlob, x, n));
  });
}
