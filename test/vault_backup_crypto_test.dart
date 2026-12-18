import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';

/// M60.3 §4.3: what opening a backup file does with good, wrong, damaged,
/// hostile and future files.
void main() {
  const fixturePassphrase = 'fixture passphrase 0.9.0';
  String fixture() =>
      File('test/fixtures/vault/v090_backup.kelola').readAsStringSync();

  group('0.9.0 backup file', () {
    test('still opens, with every record it held', () async {
      final plain = await openVault(fixture(), fixturePassphrase);
      final kinds = plain.records.map((r) => r.kind).toSet();
      expect(kinds, {
        VaultRecordKind.host,
        VaultRecordKind.hostKey,
        VaultRecordKind.snippet,
        VaultRecordKind.hostTag,
        VaultRecordKind.tunnel,
        VaultRecordKind.env,
      });
      final host = plain.records.firstWhere(
        (r) => r.kind == VaultRecordKind.host,
      );
      expect(host.payload['alias'], 'web-090');
      expect(host.payload['address'], '192.0.2.10');
      // 0.9.0 stripped snippet bodies and env values.
      final snippet = plain.records.firstWhere(
        (r) => r.kind == VaultRecordKind.snippet,
      );
      expect(snippet.payload.containsKey('template'), isFalse);
      final env = plain.records.firstWhere((r) => r.kind == VaultRecordKind.env);
      expect(env.payload.containsKey('value'), isFalse);
    });

    test('has no export metadata, which the preview shows as unknown', () async {
      final info = vaultBackupInfo(await openVault(fixture(), fixturePassphrase));
      expect(info.exportedAt, isNull);
      expect(info.appVersion, isNull);
      expect(info.exporterKeyFingerprint, isNull);
      expect(info.counts[VaultRecordKind.host], 1);
      expect(info.counts[VaultRecordKind.hostKey], 1);
    });

    test('rejects the wrong passphrase', () async {
      await expectLater(
        openVault(fixture(), 'not the passphrase at all'),
        throwsA(isA<VaultPassphraseException>()),
      );
    });
  });

  group('damaged files', () {
    Map<String, Object?> header() =>
        Map<String, Object?>.from(jsonDecode(fixture()) as Map);

    Future<void> expectDamaged(String blob) => expectLater(
          openVault(blob, fixturePassphrase),
          throwsA(isA<VaultFileDamaged>()),
        );

    test('a truncated file is damaged, not a wrong passphrase', () async {
      final full = fixture();
      await expectDamaged(full.substring(0, full.length ~/ 2));
      await expectDamaged('');
      await expectDamaged('not json at all');
      await expectDamaged('[1, 2, 3]');
    });

    test('a missing or ill-typed field is damaged', () async {
      for (final key in ['salt', 'nonce', 'mac', 'ciphertext']) {
        await expectDamaged(jsonEncode(header()..remove(key)));
        await expectDamaged(jsonEncode(header()..[key] = 42));
      }
      await expectDamaged(jsonEncode(header()..['salt'] = '!!not base64!!'));
      await expectDamaged(jsonEncode(header()..['vaultSchemaVersion'] = '1'));
      await expectDamaged(jsonEncode(header()..['kdf'] = 'pbkdf2'));
      await expectDamaged(jsonEncode(header()..['memoryKib'] = 'lots'));
    });

    test('wrong salt, nonce or mac lengths are damaged', () async {
      await expectDamaged(jsonEncode(header()..['salt'] = base64Encode([1, 2, 3])));
      await expectDamaged(
        jsonEncode(header()..['nonce'] = base64Encode(List.filled(8, 1))),
      );
      await expectDamaged(
        jsonEncode(header()..['mac'] = base64Encode(List.filled(4, 1))),
      );
    });

    test('a flipped bit in the header or ciphertext fails to open', () async {
      for (final key in ['salt', 'nonce', 'mac', 'ciphertext']) {
        final h = header();
        final bytes = base64Decode(h[key]! as String);
        bytes[bytes.length - 1] ^= 0x01;
        h[key] = base64Encode(bytes);
        // GCM cannot tell a changed byte from a wrong key.
        await expectLater(
          openVault(jsonEncode(h), fixturePassphrase),
          throwsA(isA<VaultPassphraseException>()),
          reason: key,
        );
      }
    });
  });

  group('KDF bounds are checked before deriving (DoS guard)', () {
    Map<String, Object?> header() => Map<String, Object?>.from(
          jsonDecode(
            File('test/fixtures/vault/v090_backup.kelola').readAsStringSync(),
          ) as Map,
        );

    test('limits match the spec', () {
      expect(VaultKdfParams.maxMemoryKib, 256 * 1024);
      expect(VaultKdfParams.maxIterations, 10);
      expect(VaultKdfParams.production.withinBounds, isTrue);
      expect(VaultKdfParams.test.withinBounds, isTrue);
    });

    test('out-of-range parameters fail fast as damaged', () async {
      final cases = <String, Object>{
        'memoryKib': 256 * 1024 + 1,
        'iterations': 11,
        'parallelism': 17,
      };
      for (final entry in cases.entries) {
        final sw = Stopwatch()..start();
        await expectLater(
          openVault(
            jsonEncode(header()..[entry.key] = entry.value),
            fixturePassphrase,
          ),
          throwsA(isA<VaultFileDamaged>()),
          reason: entry.key,
        );
        // Refused before Argon2id runs: no 4 GB allocation, no long wait.
        expect(sw.elapsedMilliseconds, lessThan(2000), reason: entry.key);
      }
      for (final key in ['memoryKib', 'iterations', 'parallelism']) {
        await expectLater(
          openVault(jsonEncode(header()..[key] = 0), fixturePassphrase),
          throwsA(isA<VaultFileDamaged>()),
          reason: '$key = 0',
        );
      }
    });

    test('a file at the limits is not refused by the bounds check', () {
      const atLimit = VaultKdfParams(
        memoryKib: VaultKdfParams.maxMemoryKib,
        iterations: VaultKdfParams.maxIterations,
        parallelism: VaultKdfParams.maxParallelism,
      );
      expect(atLimit.withinBounds, isTrue);
    });
  });

  test('a newer backup asks for an update', () async {
    final h = Map<String, Object?>.from(jsonDecode(fixture()) as Map)
      ..['vaultSchemaVersion'] = kVaultSchemaVersion + 1;
    Object? error;
    try {
      await openVault(jsonEncode(h), fixturePassphrase);
    } catch (e) {
      error = e;
    }
    expect(error, isA<VaultVersionUnsupported>());
    expect(vaultOpenErrorCopy(error!), 'Update Kelola to open this backup.');
  });

  test('each failure has its own copy', () {
    expect(
      vaultOpenErrorCopy(VaultPassphraseException()),
      'Wrong passphrase, or the file was changed.',
    );
    expect(
      vaultOpenErrorCopy(VaultFileDamaged('x')),
      'This file is not a Kelola backup, or it is damaged.',
    );
    expect(
      vaultOpenErrorCopy(StateError('boom')),
      'Could not open this backup.',
    );
  });

  test('a new backup round-trips its metadata as extras', () async {
    final plain = withBackupMetadata(
      const VaultPlaintext(deviceId: 'd', includeSecrets: false, records: []),
      exportedAt: DateTime.utc(2026, 12, 19, 8),
      appVersion: '0.9.0 · build 127',
      exporterKeyFingerprint: 'SHA256:abc',
    );
    final sealed = await sealVault(plain, 'a long passphrase', params: VaultKdfParams.test);
    final info = vaultBackupInfo(await openVault(sealed, 'a long passphrase'));
    expect(info.exportedAt, DateTime.utc(2026, 12, 19, 8));
    expect(info.appVersion, '0.9.0 · build 127');
    expect(info.exporterKeyFingerprint, 'SHA256:abc');
    // Still schema 1: 0.9.0 keeps unknown fields as extras and opens it.
    final header = jsonDecode(sealed) as Map;
    expect(header['vaultSchemaVersion'], 1);
  });
}
