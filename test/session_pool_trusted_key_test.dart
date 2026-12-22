import 'dart:async';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/domain/enrollment/ephemeral_password.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';

/// M60.2 Task 9: a successful key login records this phone's key
/// fingerprint as the host's `trustedKeyFp`; nothing else does.
void main() {
  late KelolaDatabase db;
  late _CountingRepository repo;
  late Host host;

  final blob = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
  final fp = OpensshEcdsaP256.fingerprintSha256(blob);

  setUp(() async {
    db = KelolaDatabase.memory();
    repo = _CountingRepository(db);
    host = await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
  });

  tearDown(() => db.close());

  test('a key login records the fingerprint', () async {
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => blob);
    await pool.openSession(host);

    final stored = await repo.get(host.id);
    expect(stored!.trustedKeyFp, fp);
    expect(repo.trustedWrites, 1);
  });

  test('a second key login writes nothing', () async {
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => blob);
    await pool.openSession(host);
    await pool.openSession(host);
    await pool.openSession((await repo.get(host.id))!);

    expect(repo.trustedWrites, 1);
  });

  test('a new device key is recorded again', () async {
    var current = blob;
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => current);
    await pool.openSession(host);
    current = Uint8List.fromList(List<int>.generate(32, (i) => 100 + i));
    await pool.openSession(host);

    final stored = await repo.get(host.id);
    expect(stored!.trustedKeyFp, OpensshEcdsaP256.fingerprintSha256(current));
    expect(repo.trustedWrites, 2);
  });

  test('a failed key login records nothing', () async {
    final pool = _FakeAuthPool(
      repository: repo,
      publicBlob: () => blob,
      failAuth: true,
    );
    await expectLater(pool.openSession(host), throwsA(anything));

    expect((await repo.get(host.id))!.trustedKeyFp, isNull);
    expect(repo.trustedWrites, 0);
  });

  test('a password bootstrap session records nothing', () async {
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => blob);
    final password = EphemeralPassword()..set('pw');
    await pool.runPasswordBootstrap<void>(
      host: host,
      password: password,
      onUnknownHostKey: (_, _, _) async => true,
      body: (_) async {},
    );

    expect((await repo.get(host.id))!.trustedKeyFp, isNull);
    expect(repo.trustedWrites, 0);
  });

  test('a database error does not break the login', () async {
    repo.failTrustedWrite = true;
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => blob);

    final client = await pool.openSession(host);
    expect(client, isA<SSHClient>());
    expect(repo.trustedWrites, 1);

    // Not cached after a failure: the next login tries again.
    repo.failTrustedWrite = false;
    await pool.openSession(host);
    expect((await repo.get(host.id))!.trustedKeyFp, fp);
    expect(repo.trustedWrites, 2);
  });

  test('a database error does not break execute', () async {
    repo.failTrustedWrite = true;
    final pool = _FakeAuthPool(repository: repo, publicBlob: () => blob);

    // execute -> _acquire -> openSession; the fake client is closed, so exec
    // itself fails, but never with the database error.
    final error = await pool
        .execute(host, const _EchoProbe())
        .then<Object?>((_) => null, onError: (Object e) => e);
    expect(error, isNot(isA<_TrustedWriteFailure>()));
    expect(repo.trustedWrites, 1);
  });
}

class _TrustedWriteFailure implements Exception {}

class _CountingRepository extends HostRepository {
  _CountingRepository(super.db);

  int trustedWrites = 0;
  bool failTrustedWrite = false;

  @override
  Future<void> setTrustedKeyFp(String id, String fp) async {
    trustedWrites++;
    if (failTrustedWrite) {
      throw _TrustedWriteFailure();
    }
    await super.setTrustedKeyFp(id, fp);
  }
}

class _FakeAuthPool extends SshSessionPool {
  _FakeAuthPool({
    required super.repository,
    required super.publicBlob,
    this.failAuth = false,
  }) : super(signer: _PresentSigner(), hostKeys: HostKeyPolicy(repository));

  final bool failAuth;

  @override
  Future<SSHSocket> connectSocket(
    Host host,
    Set<String> visiting, {
    UnknownHostKeyHandler? onUnknownHostKey,
  }) async {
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
    if (failAuth) {
      throw SSHAuthFailError('All authentication methods failed');
    }
    final client = SSHClient(socket, username: username);
    await client.close();
    return client;
  }
}

class _EchoProbe extends Probe<String> {
  const _EchoProbe();

  @override
  String command(HostFacts facts) => 'echo hi';

  @override
  String parse(String stdout, String stderr, int exitCode) => stdout;

  @override
  RiskLevel get risk => RiskLevel.read;

  @override
  bool get needsSudo => false;

  @override
  String get auditTitle => 'Echo';
}

class _PresentSigner implements HardwareSigner {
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
