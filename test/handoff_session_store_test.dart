import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/secrets/secret_store.dart';

/// Reads take a while (secure storage on a slow phone), so an unserialized
/// read-then-write can land after a later write.
class _SlowReadStore extends MemorySecretStore {
  @override
  Future<String?> read(String key) async {
    final v = await super.read(key);
    await Future<void>.delayed(const Duration(milliseconds: 30));
    return v;
  }
}

void main() {
  late MemorySecretStore secrets;
  late DateTime now;
  late HandoffSessionStore store;

  setUp(() {
    secrets = MemorySecretStore();
    now = DateTime.utc(2026, 12, 22, 9);
    store = HandoffSessionStore(secrets, now: () => now);
  });

  test('start, then current gives the same key, nonce and label', () async {
    final started = await store.start('Pixel 9');
    expect(started.ephPublic, hasLength(32));
    expect(started.n, hasLength(16));
    expect(started.label, 'Pixel 9');
    expect(started.createdAt, now);
    expect(started.expiresAt, now.add(const Duration(minutes: 60)));

    final again = await store.current();
    expect(again, isNotNull);
    expect(again!.ephPublic, started.ephPublic);
    expect(again.n, started.n);
    expect(again.label, 'Pixel 9');
    expect(again.createdAt, started.createdAt);
    final a = await started.eph.extractPrivateKeyBytes();
    final b = await again.eph.extractPrivateKeyBytes();
    expect(b, a);
  });

  test(
    'a store reloaded from the same secure storage finds the session',
    () async {
      final started = await store.start('Pixel 9');
      now = now.add(const Duration(minutes: 30));
      final reloaded = HandoffSessionStore(secrets, now: () => now);
      final s = await reloaded.current();
      expect(s, isNotNull);
      expect(s!.n, started.n);
    },
  );

  test('the stored key pair works for X25519 with its public half', () async {
    final s = await store.start('Pixel 9');
    final pub = await s.eph.extractPublicKey();
    expect(pub.bytes, s.ephPublic);
    final peer = await X25519().newKeyPair();
    final peerPub = await peer.extractPublicKey();
    final k1 = await X25519().sharedSecretKey(
      keyPair: s.eph,
      remotePublicKey: peerPub,
    );
    final k2 = await X25519().sharedSecretKey(
      keyPair: peer,
      remotePublicKey: SimplePublicKey(s.ephPublic, type: KeyPairType.x25519),
    );
    expect(await k1.extractBytes(), await k2.extractBytes());
  });

  test('stored under one key as JSON with the agreed fields', () async {
    final s = await store.start('Pixel 9');
    final raw = await secrets.read(kHandoffSessionStorageKey);
    expect(kHandoffSessionStorageKey, 'kelola.handoff.session.v1');
    final json = jsonDecode(raw!) as Map<String, dynamic>;
    expect(json.keys.toSet(), {
      'ephPrivate',
      'ephPublic',
      'n',
      'createdAt',
      'label',
    });
    expect(base64Decode(json['ephPublic'] as String), s.ephPublic);
    expect(base64Decode(json['n'] as String), s.n);
    expect(base64Decode(json['ephPrivate'] as String), hasLength(32));
  });

  test('still valid at 60 min, gone and deleted at 60 min + 1 s', () async {
    await store.start('Pixel 9');
    now = now
        .add(const Duration(minutes: 60))
        .subtract(const Duration(seconds: 1));
    expect(await store.current(), isNotNull);
    now = now.add(const Duration(seconds: 2));
    expect(await store.current(), isNull);
    expect(await secrets.read(kHandoffSessionStorageKey), isNull);
  });

  test(
    'a session dated well in the future (clock moved back) is dropped',
    () async {
      await store.start('Pixel 9');
      now = now.subtract(const Duration(minutes: 10));
      expect(await store.current(), isNull);
      expect(await secrets.read(kHandoffSessionStorageKey), isNull);
    },
  );

  test('start overwrites the old session with a fresh key and nonce', () async {
    final first = await store.start('Pixel 9');
    now = now.add(const Duration(minutes: 50));
    final second = await store.start('Pixel 9');
    expect(second.ephPublic, isNot(first.ephPublic));
    expect(second.n, isNot(first.n));
    expect(second.createdAt, now);
    // TTL restarts with the new session.
    now = now.add(const Duration(minutes: 30));
    final cur = await store.current();
    expect(cur, isNotNull);
    expect(cur!.n, second.n);
  });

  test('clear deletes it', () async {
    await store.start('Pixel 9');
    await store.clear();
    expect(await store.current(), isNull);
    expect(await secrets.read(kHandoffSessionStorageKey), isNull);
  });

  test('current with nothing stored is null', () async {
    expect(await store.current(), isNull);
  });

  test('junk or tampered storage is dropped, never thrown', () async {
    final s = await store.start('Pixel 9');
    final good = jsonDecode(
      (await secrets.read(kHandoffSessionStorageKey))!,
    ) as Map<String, dynamic>;
    final cases = <String>[
      'not json',
      '[]',
      '{}',
      jsonEncode({
        ...good,
        'n': base64Encode([1, 2, 3]),
      }),
      jsonEncode({...good, 'ephPrivate': 42}),
      jsonEncode({...good, 'createdAt': 'yesterday'}),
      // Public half that does not belong to the private half.
      jsonEncode({...good, 'ephPublic': base64Encode(List.filled(32, 9))}),
      jsonEncode({...good, 'label': 7}),
    ];
    for (final c in cases) {
      await secrets.write(kHandoffSessionStorageKey, c);
      expect(await store.current(), isNull, reason: c);
      expect(await secrets.read(kHandoffSessionStorageKey), isNull, reason: c);
    }
    expect(s.label, 'Pixel 9');
  });

  test('the label is sanitized on start', () async {
    final s = await store.start('Pixel\n9 <x>');
    expect(s.label, 'Pixel9 x');
  });

  test(
    'setLabel keeps key, nonce and expiry, sanitizes, and persists',
    () async {
      final s = await store.start('Pixel 9');
      now = now.add(const Duration(minutes: 5));
      final u = await store.setLabel('Work <phone>!');
      expect(u, isNotNull);
      expect(u!.label, 'Work phone');
      expect(u.ephPublic, s.ephPublic);
      expect(u.n, s.n);
      expect(u.createdAt, s.createdAt);
      final reloaded = await HandoffSessionStore(
        secrets,
        now: () => now,
      ).current();
      expect(reloaded!.label, 'Work phone');
      expect(reloaded.n, s.n);
      expect(
        await reloaded.eph.extractPrivateKeyBytes(),
        await s.eph.extractPrivateKeyBytes(),
      );
    },
  );

  test('setLabel with no live session is null and writes nothing', () async {
    expect(await store.setLabel('x'), isNull);
    expect(await secrets.read(kHandoffSessionStorageKey), isNull);
  });

  test(
    'setLabel never writes an old session back over a fresh start',
    () async {
      final slow = _SlowReadStore();
      final s = HandoffSessionStore(slow, now: () => now);
      await s.start('Old name');
      // setLabel reads the old session slowly; start runs meanwhile.
      final labelled = s.setLabel('Typed name');
      final fresh = s.start('Fresh');
      final results = await Future.wait<Object?>([labelled, fresh]);
      final started = results[1]! as HandoffSession;
      final stored = await s.current();
      expect(stored, isNotNull);
      expect(stored!.n, started.n, reason: 'the fresh session must survive');
      expect(stored.ephPublic, started.ephPublic);
      expect(stored.label, 'Fresh');
    },
  );

  test('clear waits for a pending write', () async {
    final slow = _SlowReadStore();
    final s = HandoffSessionStore(slow, now: () => now);
    await s.start('Old name');
    final labelled = s.setLabel('Typed name');
    final cleared = s.clear();
    await Future.wait<Object?>([labelled, cleared]);
    expect(await s.current(), isNull);
  });

  test('clearIf deletes only the session with that nonce', () async {
    final first = await store.start('First');
    final second = await store.start('Second');
    await store.clearIf(first.n);
    final kept = await store.current();
    expect(kept, isNotNull);
    expect(kept!.n, second.n);
    await store.clearIf(second.n);
    expect(await secrets.read(kHandoffSessionStorageKey), isNull);
  });

  test('taken tells listeners the nonce of a session a file used up', () async {
    final s = await store.start('Pixel 9');
    final seen = <List<int>>[];
    final sub = store.taken.listen(seen.add);
    addTearDown(sub.cancel);

    // A failed take (wrong nonce) says nothing.
    expect(await store.takeIf(Uint8List.fromList(List.filled(16, 1))), isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(seen, isEmpty);

    expect(await store.takeIf(s.n), isTrue);
    await Future<void>.delayed(Duration.zero);
    expect(seen, [s.n]);

    // A second take of the same session fails and says nothing more.
    expect(await store.takeIf(s.n), isFalse);
    await Future<void>.delayed(Duration.zero);
    expect(seen, hasLength(1));
  });
}
