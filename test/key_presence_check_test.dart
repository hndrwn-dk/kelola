import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/keystore/key_presence.dart';
import 'package:kelola/domain/hosts/host.dart';

/// M60.2 Task 9: which hosts last accepted a key other than this phone's.
void main() {
  late KelolaDatabase db;
  late KeyPresenceCheck check;

  setUp(() {
    db = KelolaDatabase.memory();
    check = KeyPresenceCheck(
      signer: _NoSigner(),
      repository: HostRepository(db),
    );
  });

  tearDown(() => db.close());

  Host host(String id, String? trustedKeyFp) => Host(
    id: id,
    alias: id,
    address: '10.0.0.1',
    port: 22,
    username: 'ops',
    keyAlias: HostRepository.defaultKeyAlias,
    trustedKeyFp: trustedKeyFp,
  );

  test('unknown (null) is not flagged', () async {
    expect(
      await check.hostsTrustingAnotherKey([host('a', null)], 'SHA256:me'),
      isEmpty,
    );
  });

  test('the same key is not flagged', () async {
    expect(
      await check.hostsTrustingAnotherKey([
        host('a', 'SHA256:me'),
      ], 'SHA256:me'),
      isEmpty,
    );
  });

  test('a different key is flagged', () async {
    expect(
      await check.hostsTrustingAnotherKey([
        host('a', 'SHA256:old'),
        host('b', 'SHA256:me'),
        host('c', null),
      ], 'SHA256:me'),
      {'a'},
    );
  });
}

class _NoSigner implements HardwareSigner {
  @override
  Future<HardwareKey> generateKey(String alias) async =>
      throw StateError('not used');

  @override
  Future<Uint8List> sign(String alias, Uint8List data) async =>
      throw StateError('not used');

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {}

  @override
  Future<bool> keyExists(String alias) async => true;

  @override
  Future<void> deleteKey(String alias) async {}
}
