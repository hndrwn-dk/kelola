import 'dart:convert';
import 'dart:io' show GZipCodec;
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';

/// M60.2 §3.8 with owner note 2: the handoff file envelope. Known-answer
/// vectors go through the same helpers [sealHandoff] and [openHandoff] use.
void main() {
  Uint8List hex(String s) {
    final clean = s.replaceAll(RegExp(r'\s'), '');
    return Uint8List.fromList([
      for (var i = 0; i < clean.length; i += 2)
        int.parse(clean.substring(i, i + 2), radix: 16),
    ]);
  }

  String toHex(List<int> b) =>
      b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

  group('known-answer vectors', () {
    test('RFC 7748 §6.1 X25519', () async {
      final alice = await X25519().newKeyPairFromSeed(hex(
        '77076d0a7318a57d3c16c17251b26645df4c2f87ebc0992ab177fba51db92c2a',
      ));
      final alicePub = await alice.extractPublicKey();
      expect(
        toHex(alicePub.bytes),
        '8520f0098930a754748b7ddcb43ef75a0dbf3a0d26381af4eba4a98eaa9b4e6a',
      );
      final bobPub = SimplePublicKey(
        hex('de9edb7d7b7dc1b4d35b61c2ece435373f8343c85b78674dadfc7e146f882b4f'),
        type: KeyPairType.x25519,
      );
      final shared = await handoffSharedSecret(alice, bobPub);
      expect(
        toHex(await shared.extractBytes()),
        '4a5d9d5ba4ce2de1728e3bf480350f25e07e21c947d19e3376f09b3c1e161742',
      );
    });

    test('RFC 5869 test case 1 HKDF-SHA256', () async {
      final okm = await handoffHkdf(
        ikm: List.filled(22, 0x0b),
        salt: hex('000102030405060708090a0b0c'),
        info: hex('f0f1f2f3f4f5f6f7f8f9'),
        length: 42,
      );
      expect(
        toHex(await okm.extractBytes()),
        '3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf'
        '34007208d5b887185865',
      );
    });

    test('AES-256-GCM zero key, zero IV, 16 zero bytes', () async {
      final box = await handoffEncrypt(
        List.filled(16, 0),
        key: SecretKey(List.filled(32, 0)),
        iv: List.filled(12, 0),
        aad: const [],
      );
      expect(toHex(box.cipherText), 'cea7403d4d606b6e074ec5d3baf39d18');
      expect(toHex(box.mac.bytes), 'd0d1c8a799996bf0265b98b5d48ab919');
    });

    test('deriveHandoffKey is HKDF(shared, salt n, info label||old||new)',
        () async {
      final shared = SecretKey(List.generate(32, (i) => i));
      final n = Uint8List.fromList(List.generate(16, (i) => 0xa0 + i));
      final oldPub = List.generate(32, (i) => 0x40 + i);
      final newPub = List.generate(32, (i) => 0x80 + i);
      final key = await deriveHandoffKey(shared, n, oldPub, newPub);
      final expected = await Hkdf(hmac: Hmac.sha256(), outputLength: 32)
          .deriveKey(
        secretKey: shared,
        nonce: n,
        info: [...utf8.encode('kelola-handoff-v1'), ...oldPub, ...newPub],
      );
      expect(await key.extractBytes(), await expected.extractBytes());
      expect(await key.extractBytes(), hasLength(32));
    });

    test('deriveHandoffKey fixed-hex vector (independent HKDF)', () async {
      // Same inputs as above. Expected value computed once with Python
      // `cryptography` 45.0.5 (not the Dart package under test):
      //   python -I -c "from cryptography.hazmat.primitives.kdf.hkdf import HKDF; from cryptography.hazmat.primitives import hashes; print(HKDF(algorithm=hashes.SHA256(), length=32, salt=bytes(0xa0+i for i in range(16)), info=b'kelola-handoff-v1'+bytes(0x40+i for i in range(32))+bytes(0x80+i for i in range(32))).derive(bytes(range(32))).hex())"
      final key = await deriveHandoffKey(
        SecretKey(List.generate(32, (i) => i)),
        Uint8List.fromList(List.generate(16, (i) => 0xa0 + i)),
        List.generate(32, (i) => 0x40 + i),
        List.generate(32, (i) => 0x80 + i),
      );
      expect(
        toHex(await key.extractBytes()),
        'ae601476821cd49ce23e1195a1c0394931f93e422b43ba185f1dcda88f85d27a',
      );
    });

    test('handoffFileCode vector', () {
      // headerBytes = ASCII {"kind":"handoff"} (18 bytes, written out below).
      // Independent cross-check in Git Bash (coreutils), run 22 Dec 2026; it
      // prints 5H4SITLNRFEDFXMQ, the code without its dashes:
      //   { printf 'kelola-handoff-file-v1'; printf '%s' '{"kind":"handoff"}'; } | sha256sum | cut -d' ' -f1 | xxd -r -p | base32 | cut -c1-16
      final header = Uint8List.fromList([
        0x7b, 0x22, 0x6b, 0x69, 0x6e, 0x64, 0x22, 0x3a, 0x22, //
        0x68, 0x61, 0x6e, 0x64, 0x6f, 0x66, 0x66, 0x22, 0x7d,
      ]);
      expect(utf8.decode(header), '{"kind":"handoff"}');
      expect(handoffFileCode(header), '5H4S-ITLN-RFED-FXMQ');
    });
  });

  // Fixed session material.
  final n = Uint8List.fromList(List.generate(16, (i) => i + 1));
  const toKeyFp = 'SHA256:47DEQpj8HBSa+/TImW+5JCeuQeRkm5NMpJWZG3hSuFU';
  final info = HandoffHeaderInfo(
    createdAt: DateTime.utc(2026, 12, 21, 10, 30),
    appVersion: '0.9.1',
    fromLabel: 'Pixel 7a',
    toKeyFp: toKeyFp,
  );

  VaultPlaintext bundle() => VaultPlaintext(
        deviceId: 'old-phone',
        includeSecrets: false,
        records: [
          VaultRecord(
            id: 'h1',
            kind: VaultRecordKind.host,
            updatedAt: DateTime.utc(2026, 12, 1),
            deviceId: 'old-phone',
            payload: const {'label': 'web-1', 'hostname': '10.0.0.5'},
          ),
        ],
        extras: const {'handoff': {'note': 'x'}},
      );

  late SimpleKeyPair newEph;
  late SimplePublicKey newPub;
  late SimpleKeyPair oldEph;
  final iv = List.generate(12, (i) => 0x30 + i);

  setUp(() async {
    newEph = await X25519().newKeyPairFromSeed(List.generate(32, (i) => 7 + i));
    newPub = await newEph.extractPublicKey();
    oldEph = await X25519().newKeyPairFromSeed(List.generate(32, (i) => 99 - i));
  });

  Future<SealedHandoff> sealed({
    VaultPlaintext? plain,
    HandoffHeaderInfo? hdr,
  }) =>
      sealHandoff(
        bundle: plain ?? bundle(),
        newEphPub: newPub,
        n: n,
        info: hdr ?? info,
        oldEph: oldEph,
        iv: iv,
      );

  Future<String> seal({VaultPlaintext? plain, HandoffHeaderInfo? hdr}) async =>
      (await sealed(plain: plain, hdr: hdr)).file;

  Map<String, Object?> outer(String raw) =>
      Map<String, Object?>.from(jsonDecode(raw) as Map);

  Uint8List b64url(String s) =>
      base64Url.decode(s.padRight(s.length + (4 - s.length % 4) % 4, '='));

  String enc64url(List<int> b) => base64Url.encode(b).replaceAll('=', '');

  group('seal and open', () {
    test('round trip gives the same plaintext and header', () async {
      final raw = await seal();
      final o = outer(raw);
      expect(o['format'], 'kelola-envelope');
      expect(o['kind'], 'handoff');
      expect(o['v'], 1);
      expect(o.keys.toSet(), {'format', 'kind', 'v', 'header', 'iv', 'ct'});
      final header =
          jsonDecode(utf8.decode(b64url(o['header']! as String))) as Map;
      expect(header['kind'], 'handoff');
      expect(header['fromLabel'], 'Pixel 7a');
      expect(header['toKeyFp'], toKeyFp);
      expect(b64url(header['n']! as String), n);
      expect(b64url(header['ephPub']! as String),
          (await oldEph.extractPublicKey()).bytes);

      final opened = await openHandoff(raw, newEph: newEph, n: n);
      expect(opened.header.fromLabel, 'Pixel 7a');
      expect(opened.header.appVersion, '0.9.1');
      expect(opened.header.toKeyFp, toKeyFp);
      expect(opened.header.createdAt, DateTime.utc(2026, 12, 21, 10, 30));
      expect(
        jsonEncode(encodeVaultPlaintext(opened.plain)),
        jsonEncode(encodeVaultPlaintext(bundle())),
      );
    });

    test('same inputs seal to the same bytes', () async {
      expect(await seal(), await seal());
    });

    test('both sides compute the same file code from the header bytes',
        () async {
      final s = await sealed();
      final o = outer(s.file);
      // The exposed bytes are the exact AAD carried in the file.
      expect(s.headerBytes, b64url(o['header']! as String));
      expect(s.fileCode, handoffFileCode(s.headerBytes));
      expect(s.fileCode, matches(RegExp(r'^([A-Z2-7]{4}-){3}[A-Z2-7]{4}$')));
      final opened = await openHandoff(s.file, newEph: newEph, n: n);
      expect(opened.headerBytes, s.headerBytes);
      expect(opened.fileCode, s.fileCode);
    });

    test('a changed header gives a different file code', () async {
      final a = await sealed();
      final b = await sealed(
        hdr: HandoffHeaderInfo(
          createdAt: info.createdAt.add(const Duration(seconds: 1)),
          appVersion: info.appVersion,
          fromLabel: info.fromLabel,
          toKeyFp: toKeyFp,
        ),
      );
      expect(b.headerBytes, isNot(a.headerBytes));
      expect(b.fileCode, isNot(a.fileCode));
      final flipped = Uint8List.fromList(a.headerBytes);
      flipped[flipped.length - 2] ^= 0x01;
      expect(handoffFileCode(flipped), isNot(a.fileCode));
    });

    test('without test overrides each seal uses a fresh key and IV', () async {
      final a = (await sealHandoff(
              bundle: bundle(), newEphPub: newPub, n: n, info: info))
          .file;
      final b = (await sealHandoff(
              bundle: bundle(), newEphPub: newPub, n: n, info: info))
          .file;
      expect(outer(a)['iv'], isNot(outer(b)['iv']));
      expect(outer(a)['header'], isNot(outer(b)['header']));
      final opened = await openHandoff(a, newEph: newEph, n: n);
      expect(opened.plain.records.single.id, 'h1');
    });

    test('fromLabel is sanitized when sealing', () async {
      final raw = await seal(
        hdr: HandoffHeaderInfo(
          createdAt: info.createdAt,
          appVersion: info.appVersion,
          fromLabel: 'Pix\nel"; rm -rf /',
          toKeyFp: toKeyFp,
        ),
      );
      final opened = await openHandoff(raw, newEph: newEph, n: n);
      expect(opened.header.fromLabel, 'Pixel rm -rf');
    });

    test('sealing refuses bad inputs', () async {
      await expectLater(
        sealHandoff(
            bundle: bundle(),
            newEphPub: newPub,
            n: Uint8List(15),
            info: info,
            oldEph: oldEph),
        throwsArgumentError,
      );
      await expectLater(
        sealHandoff(
            bundle: bundle(),
            newEphPub: newPub,
            n: n,
            info: info,
            oldEph: oldEph,
            iv: List.filled(11, 0)),
        throwsArgumentError,
      );
      await expectLater(
        seal(
          hdr: HandoffHeaderInfo(
            createdAt: info.createdAt,
            appVersion: info.appVersion,
            fromLabel: 'x',
            toKeyFp: 'MD5:abc',
          ),
        ),
        throwsArgumentError,
      );
    });
  });

  group('seal-side size caps', () {
    VaultPlaintext withPayload(String text) => VaultPlaintext(
          deviceId: 'old-phone',
          includeSecrets: false,
          records: [
            VaultRecord(
              id: 'h1',
              kind: VaultRecordKind.host,
              updatedAt: DateTime.utc(2026, 12, 1),
              deviceId: 'old-phone',
              payload: {'label': 'web-1', 'note': text},
            ),
          ],
          extras: const {},
        );

    int plainLength(VaultPlaintext p) =>
        utf8.encode(jsonEncode(encodeVaultPlaintext(p))).length;

    test('plaintext JSON over the plain cap is refused before gzip', () async {
      // Compresses to almost nothing, so only a check on the JSON (not on
      // the gzip output) can refuse it.
      final big = withPayload('a' * (kHandoffMaxPlainBytes + 1));
      expect(plainLength(big), greaterThan(kHandoffMaxPlainBytes));
      await expectLater(seal(plain: big), throwsArgumentError);
    });

    test('an envelope over the file cap is refused', () async {
      // Printable ASCII without '"' or '\': JSON keeps it as is, and it is
      // close to random, so gzip and base64 make it larger than the JSON.
      final rng = Random(42);
      const alphabet =
          ' !#\$%&\'()*+,-./0123456789:;<=>?@ABCDEFGHIJKLMNOPQRSTUVWXYZ'
          '[]^_`abcdefghijklmnopqrstuvwxyz{|}~';
      final codes = List<int>.generate(
        kHandoffMaxPlainBytes - 4096,
        (_) => alphabet.codeUnitAt(rng.nextInt(alphabet.length)),
      );
      final big = withPayload(String.fromCharCodes(codes));
      expect(plainLength(big), lessThanOrEqualTo(kHandoffMaxPlainBytes));
      await expectLater(seal(plain: big), throwsArgumentError);
    });
  });

  group('low-order peer key', () {
    final zeroPub = SimplePublicKey(List.filled(32, 0), type: KeyPairType.x25519);

    test('sealing to an all-zero shared secret is refused', () async {
      await expectLater(
        sealHandoff(
            bundle: bundle(),
            newEphPub: zeroPub,
            n: n,
            info: info,
            oldEph: oldEph,
            iv: iv),
        throwsArgumentError,
      );
    });

    test('a file whose ephemeral key is low order is not for this session',
        () async {
      final o = outer(await seal());
      final header = Map<String, Object?>.from(
          jsonDecode(utf8.decode(b64url(o['header']! as String))) as Map);
      header['ephPub'] = enc64url(List.filled(32, 0));
      o['header'] = enc64url(utf8.encode(jsonEncode(header)));
      await expectLater(
        openHandoff(jsonEncode(o), newEph: newEph, n: n),
        throwsA(isA<HandoffFileNotForSession>().having(
            (e) => e.reason, 'reason', HandoffRejectReason.notThisSession)),
      );
    });
  });

  group('tampering', () {
    Matcher notForSession() => throwsA(isA<HandoffFileNotForSession>()
        .having((e) => e.reason, 'reason', HandoffRejectReason.notThisSession));

    Future<String> flipIn(String field, int byteIndex) async {
      final o = outer(await seal());
      final bytes = field == 'header'
          ? b64url(o[field]! as String)
          : base64Decode(o[field]! as String);
      bytes[byteIndex] ^= 0x01;
      o[field] = field == 'header' ? enc64url(bytes) : base64Encode(bytes);
      return jsonEncode(o);
    }

    test('one bit in ct', () async {
      final raw = await flipIn('ct', 0);
      await expectLater(openHandoff(raw, newEph: newEph, n: n), notForSession());
    });

    test('one bit in the GCM tag', () async {
      final len = base64Decode(outer(await seal())['ct']! as String).length;
      final raw = await flipIn('ct', len - 1);
      await expectLater(openHandoff(raw, newEph: newEph, n: n), notForSession());
    });

    test('one bit in iv', () async {
      final raw = await flipIn('iv', 5);
      await expectLater(openHandoff(raw, newEph: newEph, n: n), notForSession());
    });

    test('one bit in each fromLabel character of the header', () async {
      final o = outer(await seal());
      final headerBytes = b64url(o['header']! as String);
      final headerText = utf8.decode(headerBytes);
      final start = headerText.indexOf('"fromLabel":"') + '"fromLabel":"'.length;
      const label = 'Pixel 7a';
      expect(headerText.substring(start, start + label.length), label);
      for (var i = 0; i < label.length; i++) {
        final tampered = Uint8List.fromList(headerBytes);
        tampered[start + i] ^= 0x01;
        final copy = Map<String, Object?>.from(o)
          ..['header'] = enc64url(tampered);
        await expectLater(
          openHandoff(jsonEncode(copy), newEph: newEph, n: n),
          notForSession(),
          reason: 'char $i',
        );
      }
    });

    test('another session nonce', () async {
      final raw = await seal();
      final other = Uint8List.fromList(n)..[0] ^= 0xff;
      await expectLater(
          openHandoff(raw, newEph: newEph, n: other), notForSession());
    });

    test('another session key', () async {
      final raw = await seal();
      final otherEph = await X25519().newKeyPair();
      await expectLater(
          openHandoff(raw, newEph: otherEph, n: n), notForSession());
    });

    test('outer kind backup is not a handoff file', () async {
      final o = outer(await seal())..['kind'] = 'backup';
      await expectLater(
        openHandoff(jsonEncode(o), newEph: newEph, n: n),
        throwsA(isA<HandoffFileNotForSession>().having(
            (e) => e.reason, 'reason', HandoffRejectReason.notHandoff)),
      );
    });

    test('inner kind that disagrees with the outer kind is damaged', () async {
      final o = outer(await seal());
      final header = Map<String, Object?>.from(
          jsonDecode(utf8.decode(b64url(o['header']! as String))) as Map);
      header['kind'] = 'backup';
      o['header'] = enc64url(utf8.encode(jsonEncode(header)));
      await expectLater(
        openHandoff(jsonEncode(o), newEph: newEph, n: n),
        throwsA(isA<HandoffFileDamaged>()),
      );
    });

    test('v 2 needs a newer Kelola', () async {
      final o = outer(await seal())..['v'] = 2;
      await expectLater(
        openHandoff(jsonEncode(o), newEph: newEph, n: n),
        throwsA(isA<VaultVersionUnsupported>()),
      );
    });

    test('garbage shapes are damaged, never a crash', () async {
      final good = outer(await seal());
      final cases = <String>[
        jsonEncode({...good, 'v': '1'}),
        jsonEncode({...good, 'v': 0}),
        jsonEncode({...good, 'iv': 'not base64!'}),
        jsonEncode({...good, 'iv': base64Encode(List.filled(16, 0))}),
        jsonEncode({...good, 'ct': base64Encode(List.filled(8, 0))}),
        jsonEncode({...good, 'ct': 7}),
        jsonEncode({...good, 'header': '***'}),
        jsonEncode({...good, 'header': enc64url(utf8.encode('[1,2]'))}),
        jsonEncode({...good, 'header': enc64url(utf8.encode('{"kind":"handoff"}'))}),
        jsonEncode({
          ...good,
          'header': enc64url(utf8.encode(jsonEncode({
            'kind': 'handoff',
            'ephPub': enc64url(List.filled(31, 1)),
            'n': enc64url(n),
          }))),
        }),
      ];
      for (final c in cases) {
        await expectLater(
          openHandoff(c, newEph: newEph, n: n),
          throwsA(isA<HandoffFileDamaged>()),
          reason: c,
        );
      }
    });

    test('non-JSON and non-envelope input is not a handoff file', () async {
      for (final c in ['', 'hello', '[]', '{"kind":"handoff"}', '{"format":"x"}']) {
        await expectLater(
          openHandoff(c, newEph: newEph, n: n),
          throwsA(isA<HandoffFileNotForSession>().having(
              (e) => e.reason, 'reason', HandoffRejectReason.notHandoff)),
          reason: c,
        );
      }
    });

    test('input over the file cap is refused before parsing', () async {
      final big = 'x' * (kHandoffMaxFileBytes + 1);
      await expectLater(
        openHandoff(big, newEph: newEph, n: n),
        throwsA(isA<HandoffFileDamaged>()),
      );
    });
  });

  group('vault and handoff never open each other', () {
    test('openVault on a handoff file throws VaultFileIsHandoff', () async {
      final raw = await seal();
      await expectLater(
        openVault(raw, 'any passphrase'),
        throwsA(isA<VaultFileIsHandoff>()),
      );
      expect(
        vaultOpenErrorCopy(VaultFileIsHandoff()),
        'This is a phone setup file. Open it from Set up from my old phone.',
      );
    });

    test('openHandoff on a vault blob is not a handoff file', () async {
      final blob = await sealVault(bundle(), 'pass phrase',
          params: VaultKdfParams.test);
      await expectLater(
        openHandoff(blob, newEph: newEph, n: n),
        throwsA(isA<HandoffFileNotForSession>().having(
            (e) => e.reason, 'reason', HandoffRejectReason.notHandoff)),
      );
    });
  });

  group('gzip cap', () {
    final bomb = GZipCodec().encode(Uint8List(17 << 20));

    test('streaming gunzip stops at the cap', () {
      var lastTotal = 0;
      expect(
        () => gunzipHandoffCapped(bomb, onProgress: (t) => lastTotal = t),
        throwsA(isA<HandoffFileDamaged>()),
      );
      expect(lastTotal, greaterThan(kHandoffMaxPlainBytes));
      // Stopped within one output chunk of the cap, well short of 17 MiB.
      expect(lastTotal, lessThan(kHandoffMaxPlainBytes + (1 << 20)));
    });

    test('streaming gunzip passes data under the cap', () {
      final small = GZipCodec().encode(utf8.encode('hello'));
      expect(utf8.decode(gunzipHandoffCapped(small)), 'hello');
    });

    test('a sealed bomb opens as damaged', () async {
      // Built by hand with the same primitives, since sealHandoff only takes a
      // VaultPlaintext.
      final oldPub = await oldEph.extractPublicKey();
      final shared = await handoffSharedSecret(oldEph, newPub);
      final key = await deriveHandoffKey(shared, n, oldPub.bytes, newPub.bytes);
      final header = utf8.encode(jsonEncode({
        'kind': 'handoff',
        'ephPub': enc64url(oldPub.bytes),
        'n': enc64url(n),
        'createdAt': '2026-12-21T10:30:00.000Z',
        'appVersion': '0.9.1',
        'fromLabel': 'Pixel',
        'toKeyFp': toKeyFp,
      }));
      final box = await handoffEncrypt(bomb, key: key, iv: iv, aad: header);
      final raw = jsonEncode({
        'format': 'kelola-envelope',
        'kind': 'handoff',
        'v': 1,
        'header': enc64url(header),
        'iv': base64Encode(iv),
        'ct': base64Encode([...box.cipherText, ...box.mac.bytes]),
      });
      await expectLater(
        openHandoff(raw, newEph: newEph, n: n),
        throwsA(isA<HandoffFileDamaged>()),
      );
    });

    test('a sealed non-gzip plaintext or bad header field is damaged',
        () async {
      final oldPub = await oldEph.extractPublicKey();
      final shared = await handoffSharedSecret(oldEph, newPub);
      final key = await deriveHandoffKey(shared, n, oldPub.bytes, newPub.bytes);
      Future<String> build(List<int> plain, {String createdAt =
          '2026-12-21T10:30:00.000Z', String fp = toKeyFp}) async {
        final header = utf8.encode(jsonEncode({
          'kind': 'handoff',
          'ephPub': enc64url(oldPub.bytes),
          'n': enc64url(n),
          'createdAt': createdAt,
          'appVersion': '0.9.1',
          'fromLabel': 'Pixel',
          'toKeyFp': fp,
        }));
        final box = await handoffEncrypt(plain, key: key, iv: iv, aad: header);
        return jsonEncode({
          'format': 'kelola-envelope',
          'kind': 'handoff',
          'v': 1,
          'header': enc64url(header),
          'iv': base64Encode(iv),
          'ct': base64Encode([...box.cipherText, ...box.mac.bytes]),
        });
      }

      final gzJson = GZipCodec().encode(utf8.encode('[1]'));
      final cases = <String>[
        await build(utf8.encode('{}')),
        await build(gzJson),
        await build(GZipCodec().encode(utf8.encode('not json'))),
        await build(GZipCodec().encode(utf8.encode('{"records":[{"updatedAt":"x"}]}'))),
        await build(GZipCodec().encode(utf8.encode('{}')),
            createdAt: 'not a date'),
        await build(GZipCodec().encode(utf8.encode('{}')), fp: 'MD5:x'),
      ];
      for (final c in cases) {
        await expectLater(
          openHandoff(c, newEph: newEph, n: n),
          throwsA(isA<HandoffFileDamaged>()),
        );
      }
    });
  });
}
