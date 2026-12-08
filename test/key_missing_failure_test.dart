import 'dart:async';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/keystore/key_presence.dart';
import 'package:kelola/data/keystore/method_channel_hardware_signer.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/host_facts_probe.dart';
import 'package:kelola/providers.dart';

/// M60.1: a key alias the DB references but the device no longer holds (or
/// holds but can no longer use) is a typed [KeyMissingFailure], and the pool
/// never opens a socket for it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('MethodChannelHardwareSigner maps native key errors', () {
    const channel = MethodChannel('test/hardware_signer');
    late MethodChannelHardwareSigner signer;

    void answer(Object? Function(MethodCall call) handler) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async => handler(call));
    }

    setUp(() => signer = MethodChannelHardwareSigner(channel: channel));

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('missing alias on sign is KeyMissingFailure, not a raw error',
        () async {
      answer((_) => throw PlatformException(code: 'key_missing'));
      await expectLater(
        signer.sign('kelola', Uint8List(4)),
        throwsA(
          isA<KeyMissingFailure>()
              .having((e) => e.alias, 'alias', 'kelola')
              .having((e) => e.reason, 'reason', KeyMissingReason.missing)
              .having((e) => e.message, 'copy', 'Key not on this device'),
        ),
      );
    });

    test('older missing_key code also maps to KeyMissingFailure', () async {
      answer((_) => throw PlatformException(code: 'missing_key'));
      await expectLater(
        signer.sign('kelola', Uint8List(4)),
        throwsA(isA<KeyMissingFailure>()),
      );
    });

    test('invalidated key on sign is KeyMissingFailure with biometric copy',
        () async {
      answer((_) => throw PlatformException(code: 'key_invalidated'));
      await expectLater(
        signer.sign('kelola', Uint8List(4)),
        throwsA(
          isA<KeyMissingFailure>()
              .having((e) => e.reason, 'reason', KeyMissingReason.invalidated)
              .having(
                (e) => e.message,
                'copy',
                'Key invalidated by biometric change',
              ),
        ),
      );
    });

    test('a cancelled prompt stays a PlatformException', () async {
      answer((_) => throw PlatformException(code: 'auth_failed'));
      await expectLater(
        signer.sign('kelola', Uint8List(4)),
        throwsA(isA<PlatformException>()),
      );
    });

    test('keyPresence reads the native answer', () async {
      for (final entry in {
        'present': KeyPresence.present,
        'missing': KeyPresence.missing,
        'invalidated': KeyPresence.invalidated,
      }.entries) {
        answer((call) {
          expect(call.method, 'keyPresence');
          expect(call.arguments, {'alias': 'kelola'});
          return entry.key;
        });
        expect(await signer.keyPresence('kelola'), entry.value);
      }
    });

    test('keyPresence falls back to keyExists on an older native side',
        () async {
      answer((call) {
        if (call.method == 'keyPresence') {
          throw MissingPluginException();
        }
        return false;
      });
      expect(await signer.keyPresence('kelola'), KeyPresence.missing);
    });
  });

  group('pool refuses hosts whose key is gone', () {
    late KelolaDatabase db;
    late HostRepository repo;
    late Host host;

    setUp(() async {
      db = KelolaDatabase.memory();
      repo = HostRepository(db);
      host = await repo.insert(
        alias: 'pi',
        address: '127.0.0.1',
        port: 22,
        username: 'pi',
      );
    });

    tearDown(() => db.close());

    test('missing alias: KeyMissingFailure and no socket', () async {
      final pool = _SocketCountingPool(
        repository: repo,
        signer: _FakeSigner(presence: KeyPresence.missing),
      );
      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(
          isA<KeyMissingFailure>()
              .having((e) => e.reason, 'reason', KeyMissingReason.missing),
        ),
      );
      expect(pool.socketOpens, 0);
    });

    test('invalidated key: KeyMissingFailure and no socket', () async {
      final signer = _FakeSigner(presence: KeyPresence.invalidated);
      final pool = _SocketCountingPool(repository: repo, signer: signer);
      final orphaned = await KeyPresenceCheck(signer: signer, repository: repo)
          .orphanedAliases([host]);
      orphaned.forEach(pool.noteKeyFailure);

      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(
          isA<KeyMissingFailure>()
              .having((e) => e.reason, 'reason', KeyMissingReason.invalidated),
        ),
      );
      expect(pool.socketOpens, 0);
    });

    test('a failure seen while signing blocks the next connect', () async {
      final pool = _SocketCountingPool(
        repository: repo,
        signer: _FakeSigner(presence: KeyPresence.present),
      );
      pool.noteKeyFailure(host.keyAlias, KeyMissingReason.invalidated);
      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(isA<KeyMissingFailure>()),
      );
      expect(pool.socketOpens, 0);

      pool.clearKeyFailures();
      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(isA<_StopAtSocket>()),
      );
      expect(pool.socketOpens, 1);
    });

    test('jump chain: a target with no key never dials the jump host',
        () async {
      final jump = await repo.insert(
        alias: 'bastion',
        address: '127.0.0.2',
        port: 22,
        username: 'ops',
      );
      final target = await repo.insert(
        alias: 'inner',
        address: '10.9.9.9',
        port: 22,
        username: 'ops',
        jumpHostId: jump.id,
      );
      final pool = _SocketCountingPool(
        repository: repo,
        signer: _FakeSigner(presence: KeyPresence.missing),
      );
      await expectLater(
        pool.execute(target, const HostFactsProbe()),
        throwsA(isA<KeyMissingFailure>()),
      );
      expect(pool.socketOpens, 0);
    });

    test('signer failure wrapped by dartssh2 surfaces as KeyMissingFailure',
        () async {
      // dartssh2 3.3.1 wraps a signer exception as
      // SSHAuthAbortError(SSHInternalError(e)) before auth completes.
      final pool = _SignerAbortPool(repository: repo);
      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(
          isA<KeyMissingFailure>()
              .having((e) => e.reason, 'reason', KeyMissingReason.invalidated),
        ),
      );
      expect(pool.socketOpens, 1);
      expect(pool.keyFailureReasons, {
        host.keyAlias: KeyMissingReason.invalidated,
      });

      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(isA<KeyMissingFailure>()),
      );
      expect(pool.socketOpens, 1, reason: 'second try must not dial');
    });

    test('openSession (tunnels, terminal) also unwraps the signer failure',
        () async {
      final pool = _SignerAbortPool(repository: repo);
      await expectLater(
        pool.openSession(host),
        throwsA(isA<KeyMissingFailure>()),
      );
    });

    test('key failure changes are announced once per change', () async {
      final pool = _SocketCountingPool(
        repository: repo,
        signer: _FakeSigner(presence: KeyPresence.present),
      );
      var events = 0;
      final sub = pool.keyFailureChanges.listen((_) => events++);
      pool.noteKeyFailure('a', KeyMissingReason.missing);
      pool.noteKeyFailure('a', KeyMissingReason.missing);
      pool.noteKeyFailure('a', KeyMissingReason.invalidated);
      pool.clearKeyFailures();
      pool.clearKeyFailures();
      await pumpEventQueue();
      expect(events, 3);
      await sub.cancel();
    });

    test('the refusal is audited as a failure', () async {
      final pool = _SocketCountingPool(
        repository: repo,
        signer: _FakeSigner(presence: KeyPresence.missing),
      );
      await expectLater(
        pool.execute(host, const HostFactsProbe()),
        throwsA(isA<KeyMissingFailure>()),
      );
      final rows = await db.select(db.auditRecords).get();
      expect(rows, isNotEmpty);
      expect(rows.last.errorSummary, isNotNull);
    });
  });

  group('orphanedKeysProvider', () {
    test('a scan that started before a key reset does not block the new key',
        () async {
      final db = KelolaDatabase.memory();
      final repo = HostRepository(db);
      await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
      await repo.insert(
        alias: 'edge',
        address: '10.0.0.2',
        port: 22,
        username: 'ops',
      );
      final gate = Completer<void>();
      final signer = _FakeSigner(presence: KeyPresence.missing, gate: gate);
      final pool = _SocketCountingPool(repository: repo, signer: signer);
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          hardwareSignerProvider.overrideWithValue(signer),
          sessionPoolProvider.overrideWithValue(pool),
        ],
      );
      final scan = container.read(orphanedKeysProvider.future);
      await pumpEventQueue();
      // Enroll a new key finishes while the scan waits on the keystore.
      pool.clearKeyFailures();
      gate.complete();
      await scan;
      expect(pool.keyFailureReasons, isEmpty);
      container.dispose();
      await db.close();
    });
  });

  group('KeyPresenceCheck', () {
    late KelolaDatabase db;
    late HostRepository repo;

    setUp(() {
      db = KelolaDatabase.memory();
      repo = HostRepository(db);
    });

    tearDown(() => db.close());

    Future<Host> addHost(String alias) => repo.insert(
          alias: alias,
          address: '10.0.0.1',
          port: 22,
          username: 'ops',
        );

    test('first host before any key: not orphaned', () async {
      final host = await addHost('new');
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.missing),
        repository: repo,
      );
      expect(await check.orphanedAliases([host]), isEmpty);
      expect(await check.missingOrphan(host.keyAlias), isNull);
    });

    test('recorded device key gone: orphaned', () async {
      final host = await addHost('old');
      await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.missing),
        repository: repo,
      );
      expect(
        await check.orphanedAliases([host]),
        {host.keyAlias: KeyMissingReason.missing},
      );
      expect(await check.missingOrphan(host.keyAlias), isA<KeyMissingFailure>());
    });

    test('restored host with a pinned host key and no device key: orphaned',
        () async {
      final host = await addHost('restored');
      await repo.pinKey(
        hostId: host.id,
        algorithm: 'ssh-ed25519',
        fingerprint: 'fp',
      );
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.missing),
        repository: repo,
      );
      expect(
        await check.orphanedAliases([host]),
        {host.keyAlias: KeyMissingReason.missing},
      );
    });

    test('invalidated key is orphaned even on first run', () async {
      final host = await addHost('bio');
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.invalidated),
        repository: repo,
      );
      expect(
        await check.orphanedAliases([host]),
        {host.keyAlias: KeyMissingReason.invalidated},
      );
    });

    test('a present key is never orphaned', () async {
      final host = await addHost('ok');
      await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.present),
        repository: repo,
      );
      expect(await check.orphanedAliases([host]), isEmpty);
    });

    test('a native error reads as present, so nothing is blocked by mistake',
        () async {
      final host = await addHost('err');
      await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
      final check = KeyPresenceCheck(
        signer: _FakeSigner(presence: KeyPresence.present, throwOnCheck: true),
        repository: repo,
      );
      expect(await check.orphanedAliases([host]), isEmpty);
    });
  });
}

class _StopAtSocket implements Exception {
  const _StopAtSocket();
}

class _SocketCountingPool extends SshSessionPool {
  _SocketCountingPool({
    required super.repository,
    required super.signer,
  }) : super(
          hostKeys: HostKeyPolicy(repository),
          publicBlob: () => Uint8List(8),
        );

  int socketOpens = 0;

  @override
  Future<SSHSocket> connectSocket(
    Host host,
    Set<String> visiting, {
    UnknownHostKeyHandler? onUnknownHostKey,
  }) async {
    socketOpens++;
    throw const _StopAtSocket();
  }
}

class _SignerAbortPool extends SshSessionPool {
  _SignerAbortPool({required super.repository})
      : super(
          signer: _FakeSigner(presence: KeyPresence.present),
          hostKeys: HostKeyPolicy(repository),
          publicBlob: () => Uint8List(8),
        );

  int socketOpens = 0;

  @override
  Future<SSHSocket> connectSocket(
    Host host,
    Set<String> visiting, {
    UnknownHostKeyHandler? onUnknownHostKey,
  }) async {
    socketOpens++;
    return _DummySocket();
  }

  @override
  Future<SSHClient> createAndAuthenticateClient({
    required SSHSocket socket,
    required String username,
    required List<SSHIdentity>? identities,
    required Future<bool> Function(String type, Uint8List fingerprint)
        onVerifyHostKey,
    FutureOr<String?> Function()? onPasswordRequest,
    SSHAgentHandler? agentHandler,
  }) async {
    throw SSHAuthAbortError(
      'Connection closed before authentication',
      SSHInternalError(
        KeyMissingFailure('kelola-user', KeyMissingReason.invalidated),
      ),
    );
  }
}

class _DummySocket implements SSHSocket {
  final _controller = StreamController<Uint8List>();

  @override
  Stream<Uint8List> get stream => _controller.stream;

  @override
  StreamSink<List<int>> get sink => _controller.sink;

  @override
  Future<void> get done => _controller.done;

  @override
  Future<void> close() async {
    await _controller.close();
  }

  @override
  void destroy() {
    _controller.close();
  }

  @override
  Future<void> flush() async {}
}

class _FakeSigner implements HardwareSigner, KeyPresenceSource {
  _FakeSigner({
    required this.presence,
    this.throwOnCheck = false,
    this.gate,
  });

  final KeyPresence presence;
  final bool throwOnCheck;
  final Completer<void>? gate;

  @override
  Future<KeyPresence> keyPresence(String alias) async {
    await gate?.future;
    if (throwOnCheck) {
      throw PlatformException(code: 'boom');
    }
    return presence;
  }

  @override
  Future<bool> keyExists(String alias) async {
    if (throwOnCheck) {
      throw PlatformException(code: 'boom');
    }
    return presence != KeyPresence.missing;
  }

  @override
  Future<HardwareKey> generateKey(String alias) async =>
      throw StateError('not in this test');

  @override
  Future<Uint8List> sign(String alias, Uint8List data) async =>
      throw StateError('must not sign');

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {}

  @override
  Future<void> deleteKey(String alias) async {}
}
