import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/handoff/revoke_runner.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/presentation/handoff/key_activity_screen.dart';
import 'package:kelola/presentation/handoff/new_phone_import.dart';

import 'support/handoff_receive_fixtures.dart';

/// M60.2 Task 11: the new phone removes the old phone's key, only from hosts
/// a real login verified in this session, after the typed label and a fresh
/// presence prompt.
typedef VaultStoreFactory = VaultStore Function();

void main() {
  late NewPhoneStores phone;
  late DateTime now;
  late HandoffSessionStore sessions;
  late List<String> events;
  late FakeHandoffPool pool;
  late FakePresenceSigner signer;

  setUp(() {
    phone = NewPhoneStores();
    now = DateTime.utc(2026, 12, 22, 9);
    sessions = HandoffSessionStore(MemorySecretStore(), now: () => now);
    events = [];
    pool = FakeHandoffPool(phone.hosts, (h) async {
      if (h.id.startsWith('bad')) {
        throw SSHAuthFailError('denied');
      }
      return VerifyResult.verified;
    }, events: events);
    signer = FakePresenceSigner(events: events);
  });
  tearDown(() => phone.db.close());

  /// Opens, imports and verifies a file with [ids]. Hosts named `bad…` fail
  /// the login; `ro…` hosts are read-only (the read probe still verifies
  /// them).
  Future<NewPhoneImport> importAndVerify(
    List<String> ids, {
    Map<String, Object?> Function(Map<String, Object?> info)? editInfo,
  }) async {
    final s = await sessions.start('Pixel 9');
    var i = 0;
    final bytes = await sealForSession(
      s,
      records: [
        for (final id in ids)
          hostRecord(
            id,
            address: '10.0.1.${++i}',
            readOnly: id.startsWith('ro'),
          ),
      ],
      rollout: {for (final id in ids) id: RolloutResult.added},
      editInfo: editInfo,
    );
    final imp = NewPhoneImport(
      sessions: sessions,
      vault: phone.vault,
      hosts: phone.hosts,
      log: phone.log,
      now: () => now,
    );
    expect(
      await imp.open(
        IncomingHandoffFile.fromBytes(bytes),
        ownKeyFp: newPhoneFp,
      ),
      isNull,
    );
    imp.confirmCodesMatch(imp.fileCode!);
    final imported = await imp.importNow();
    await imp.verify(VerifyRunner(pool: pool, log: phone.log), [
      for (final h in imported) h.host,
    ]).drain<void>();
    return imp;
  }

  RevokeRunner runner() => RevokeRunner(pool: pool, log: phone.log);

  Future<Map<String, RevokeProgress>> runRevoke(
    NewPhoneImport imp,
    List<String> ids, {
    String token = 'Pixel 7a',
  }) async {
    final stream = await imp.revoke(
      runner(),
      ids,
      confirmedToken: token,
      ownKeyPart: newPhoneKeyPart,
      signer: signer,
    );
    final done = <String, RevokeProgress>{};
    await for (final p in stream) {
      if (p.state == RevokeState.done) {
        done[p.hostId] = p;
      }
    }
    return done;
  }

  Future<List<String>> revokeRows() async => [
    for (final r in await phone.log.list())
      if (r.action == 'revoke') '${r.hostId}:${r.result}',
  ];

  test('a host that is not verified in this session is refused', () async {
    final imp = await importAndVerify(['ok', 'bad1']);
    expect(imp.verifiedHostIds, {'ok'});
    for (final ids in [
      ['bad1'],
      ['ok', 'bad1'],
      ['missing'],
      <String>[],
    ]) {
      await expectLater(
        imp.revoke(
          runner(),
          ids,
          confirmedToken: 'Pixel 7a',
          ownKeyPart: newPhoneKeyPart,
          signer: signer,
        ),
        throwsA(isA<HandoffRevokeNotVerified>()),
        reason: '$ids',
      );
    }
    expect(signer.calls, 0);
    expect(pool.execCalls, isEmpty);
    expect(await revokeRows(), isEmpty);
  });

  test('revoke before import or verify is refused', () async {
    final fresh = NewPhoneImport(
      sessions: sessions,
      vault: phone.vault,
      hosts: phone.hosts,
      log: phone.log,
      now: () => now,
    );
    await expectLater(
      fresh.revoke(
        runner(),
        ['ok'],
        confirmedToken: 'Pixel 7a',
        ownKeyPart: newPhoneKeyPart,
        signer: signer,
      ),
      throwsA(isA<HandoffRevokeNotVerified>()),
    );
    expect(signer.calls, 0);
    expect(pool.execCalls, isEmpty);
  });

  test('a typed token that is not the old label runs nothing', () async {
    final imp = await importAndVerify(['ok']);
    for (final token in ['pixel 7a', 'Pixel 7', 'Pixel 7a ', '', 'Pixel 9']) {
      await expectLater(
        imp.revoke(
          runner(),
          ['ok'],
          confirmedToken: token,
          ownKeyPart: newPhoneKeyPart,
          signer: signer,
        ),
        throwsA(isA<HandoffRevokeTokenMismatch>()),
        reason: token,
      );
    }
    expect(signer.calls, 0);
    expect(pool.execCalls, isEmpty);
  });

  test('a refused presence prompt sends nothing', () async {
    final imp = await importAndVerify(['ok']);
    signer.refuse = true;
    await expectLater(
      imp.revoke(
        runner(),
        ['ok'],
        confirmedToken: 'Pixel 7a',
        ownKeyPart: newPhoneKeyPart,
        signer: signer,
      ),
      throwsA(anything),
    );
    expect(signer.calls, 1);
    expect(pool.execCalls, isEmpty);
    expect(await revokeRows(), isEmpty);
    expect(imp.revokeResults, isEmpty);
  });

  test(
    'presence is asked fresh for every revoke, before any execute',
    () async {
      final imp = await importAndVerify(['ok', 'ok2']);
      events.clear();
      await runRevoke(imp, ['ok']);
      await runRevoke(imp, ['ok2']);
      expect(signer.calls, 2);
      expect(events, ['presence', 'execute:ok', 'presence', 'execute:ok2']);
    },
  );

  test("this phone's key must be the one the file was sealed to", () async {
    final imp = await importAndVerify(['ok']);
    for (final own in [oldPhoneKeyPart, 'ecdsa-sha2-nistp256 AAAA', '']) {
      await expectLater(
        imp.revoke(
          runner(),
          ['ok'],
          confirmedToken: 'Pixel 7a',
          ownKeyPart: own,
          signer: signer,
        ),
        throwsArgumentError,
        reason: own,
      );
    }
    expect(signer.calls, 0);
    expect(pool.execCalls, isEmpty);
  });

  test('the probe is destructive, host scope, with the old then the new key '
      'on stdin', () async {
    final imp = await importAndVerify(['ok']);
    await runRevoke(imp, ['ok']);
    final call = pool.execCalls.single;
    expect(call.probe, isA<HandoffRevokeProbe>());
    expect(call.probe.risk, RiskLevel.destructive);
    expect(call.scope, ProbeScope.host);
    expect(
      call.stdinBytes,
      handoffRevokeStdin(oldPhoneKeyPart, newPhoneKeyPart),
    );
    expect(
      utf8.decode(call.stdinBytes!),
      '$oldPhoneKeyPart\n$newPhoneKeyPart\n',
    );
  });

  test('at most four hosts run at once', () async {
    final ids = [for (var i = 0; i < 10; i++) 'h$i'];
    final imp = await importAndVerify(ids);
    expect(imp.verifiedHostIds, ids.toSet());
    final gates = <String, Completer<RevokeResult>>{};
    pool.revoke = (h) {
      final c = Completer<RevokeResult>();
      gates[h.id] = c;
      return c.future;
    };
    final stream = await imp.revoke(
      runner(),
      ids,
      confirmedToken: 'Pixel 7a',
      ownKeyPart: newPhoneKeyPart,
      signer: signer,
    );
    final done = <String>[];
    final finished = Completer<void>();
    stream.listen((p) {
      if (p.state == RevokeState.done) {
        done.add(p.hostId);
      }
    }, onDone: finished.complete);
    for (var round = 0; round < 30 && done.length < ids.length; round++) {
      await pumpEventQueue();
      expect(pool.execInFlight, lessThanOrEqualTo(4));
      for (final c in gates.values.where((c) => !c.isCompleted).toList()) {
        c.complete(RevokeResult.revoked);
      }
    }
    await finished.future;
    expect(done, hasLength(ids.length));
    expect(pool.execMaxInFlight, 4);
    expect(signer.calls, 1);
  });

  test('more than four in parallel is refused', () {
    expect(
      () => RevokeRunner(pool: pool, log: phone.log, maxParallel: 5),
      throwsArgumentError,
    );
  });

  test(
    'a read-only host is never sent and says to remove the key by hand',
    () async {
      final imp = await importAndVerify(['ok', 'ro1']);
      expect(imp.verifiedHostIds, {'ok', 'ro1'});
      final done = await runRevoke(imp, ['ok', 'ro1']);
      expect(pool.execCalls.map((c) => c.host.id), ['ok']);
      expect(done['ro1']!.result, RevokeResult.readOnlyHost);
      expect(
        revokeResultCopy(RevokeResult.readOnlyHost),
        'Read-only host. Remove the old key by hand.',
      );
      expect(imp.revokeResults['ro1'], RevokeResult.readOnlyHost);
    },
  );

  test('one revoke event per host, role new, naming the old phone', () async {
    final imp = await importAndVerify(['ok', 'gone', 'opts', 'ro1']);
    pool.revoke = (h) async => switch (h.id) {
      'gone' => RevokeResult.notPresent,
      'opts' => RevokeResult.oldKeyHasOptions,
      _ => RevokeResult.revoked,
    };
    await runRevoke(imp, ['ok', 'gone', 'opts', 'ro1']);
    final rows = [
      for (final r in await phone.log.list())
        if (r.action == 'revoke') r,
    ];
    expect(rows, hasLength(4));
    expect(
      {for (final r in rows) '${r.hostId}:${r.result}'},
      {
        'ok:revoked',
        'gone:notPresent',
        'opts:oldKeyHasOptions',
        'ro1:readOnlyHost',
      },
    );
    for (final r in rows) {
      expect(r.role, 'new');
      expect(r.peerLabel, 'Pixel 7a');
      expect(r.peerKeyFp, oldPhoneFp);
    }
    // The host rows show the result of this session.
    expect(imp.revokeResults, {
      'ok': RevokeResult.revoked,
      'gone': RevokeResult.notPresent,
      'opts': RevokeResult.oldKeyHasOptions,
      'ro1': RevokeResult.readOnlyHost,
    });
  });

  test(
    'pool errors map to plain results and keep key parts out of the log',
    () async {
      final imp = await importAndVerify(['sock', 'boom', 'slow']);
      pool.revoke = (h) async {
        switch (h.id) {
          case 'sock':
            throw const SocketException('No route to host');
          case 'slow':
            throw TimeoutException('slow');
          default:
            throw StateError('failed near $oldPhoneKeyPart');
        }
      };
      final done = await runRevoke(imp, ['sock', 'boom', 'slow']);
      expect(done['sock']!.result, RevokeResult.unreachable);
      expect(done['slow']!.result, RevokeResult.unreachable);
      expect(done['boom']!.result, RevokeResult.failed);
      for (final r in await phone.log.list()) {
        expect(
          r.errorExcerpt ?? '',
          isNot(contains(base64Encode(oldPhoneBlob))),
        );
      }
    },
  );

  test('every RevokeResult maps to plain words', () {
    final copies = {
      for (final r in RevokeResult.values) r: revokeResultCopy(r),
    };
    for (final e in copies.entries) {
      expect(e.value.trim(), isNotEmpty, reason: e.key.name);
      expect(e.value, isNot(contains(e.key.name)), reason: e.key.name);
    }
    expect(copies.values.toSet(), hasLength(RevokeResult.values.length));
    expect(
      copies[RevokeResult.oldKeyHasOptions],
      'The old key has options on this host. Remove it by hand.',
    );
    expect(
      copies[RevokeResult.refusedNoNewKey],
      "Kept: this phone's key is not in that file",
    );
    expect(copies[RevokeResult.revoked], 'Old key removed');
    for (final r in RevokeResult.values) {
      expect(keyActivityResultWords(r.name), isNot(r.name), reason: r.name);
    }
  });

  test('Key activity names the verify and revoke actions', () {
    expect(keyActivityActionWords('verify', 'new'), 'Check login');
    expect(keyActivityActionWords('revoke', 'new'), 'Remove old key');
  });
  group('fix round 1', () {
    test(
      "a file naming this phone's own key as the old key sends nothing",
      () async {
        final imp = await importAndVerify(
          ['ok'],
          editInfo: (i) => i
            ..['oldKey'] = newPhoneKeyPart
            ..remove('oldKeyFp'),
        );
        expect(imp.verifiedHostIds, {'ok'});
        expect(imp.info!.oldKeyFp, newPhoneFp);
        await expectLater(
          imp.revoke(
            runner(),
            ['ok'],
            confirmedToken: 'Pixel 7a',
            ownKeyPart: newPhoneKeyPart,
            signer: signer,
          ),
          throwsArgumentError,
        );
        expect(signer.calls, 0);
        expect(pool.execCalls, isEmpty);
      },
    );

    test('a file whose oldKeyFp is not its old key opens as damaged', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(
        s,
        records: [hostRecord('ok')],
        editInfo: (i) => i..['oldKeyFp'] = newPhoneFp,
      );
      final imp = NewPhoneImport(
        sessions: sessions,
        vault: phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      expect(
        await imp.open(
          IncomingHandoffFile.fromBytes(bytes),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.damaged,
      );
      expect(imp.isOpen, isFalse);
    });

    test('events name the old phone by the fingerprint of its key', () async {
      final imp = await importAndVerify([
        'ok',
      ], editInfo: (i) => i..remove('oldKeyFp'));
      expect(imp.info!.oldKeyFp, oldPhoneFp);
      await runRevoke(imp, ['ok']);
      final row = (await phone.log.list()).singleWhere(
        (r) => r.action == 'revoke',
      );
      expect(row.peerKeyFp, oldPhoneFp);
    });

    for (final change in ['address', 'username', 'port']) {
      test('a host whose $change changed after the check is refused', () async {
        final imp = await importAndVerify(['ok', 'moved']);
        await (phone.db.update(
          phone.db.hosts,
        )..where((t) => t.id.equals('moved'))).write(switch (change) {
          'address' => const HostsCompanion(address: Value('10.9.9.9')),
          'username' => const HostsCompanion(username: Value('root2')),
          _ => const HostsCompanion(port: Value(2222)),
        });
        expect(imp.isVerified('moved'), isTrue);
        await expectLater(
          imp.revoke(
            runner(),
            ['ok', 'moved'],
            confirmedToken: 'Pixel 7a',
            ownKeyPart: newPhoneKeyPart,
            signer: signer,
          ),
          throwsA(
            isA<HandoffRevokeHostChanged>().having(
              (e) => e.hostIds,
              'hostIds',
              {'moved'},
            ),
          ),
        );
        expect(signer.calls, 0);
        expect(pool.execCalls, isEmpty);
        // The unchanged host alone still works.
        await runRevoke(imp, ['ok']);
        expect(pool.execCalls.map((c) => c.host.id), ['ok']);
      });
    }

    test('the changed-host copy says to check again', () {
      expect(
        kHandoffHostChangedCopy,
        'This host changed after the check. Check it again.',
      );
    });

    test('a second revoke while one runs is refused', () async {
      final imp = await importAndVerify(['ok', 'ok2']);
      // During the presence prompt.
      signer.hold = Completer<void>();
      final first = imp.revoke(
        runner(),
        ['ok'],
        confirmedToken: 'Pixel 7a',
        ownKeyPart: newPhoneKeyPart,
        signer: signer,
      );
      await pumpEventQueue();
      expect(signer.calls, 1);
      await expectLater(
        imp.revoke(
          runner(),
          ['ok2'],
          confirmedToken: 'Pixel 7a',
          ownKeyPart: newPhoneKeyPart,
          signer: signer,
        ),
        throwsA(isA<HandoffRevokeBusy>()),
      );
      expect(signer.calls, 1);
      signer.hold!.complete();
      signer.hold = null;

      // While hosts are running.
      final gate = Completer<RevokeResult>();
      pool.revoke = (_) => gate.future;
      final stream = await first;
      final drained = stream.drain<void>();
      await pumpEventQueue();
      expect(pool.execCalls, hasLength(1));
      await expectLater(
        imp.revoke(
          runner(),
          ['ok2'],
          confirmedToken: 'Pixel 7a',
          ownKeyPart: newPhoneKeyPart,
          signer: signer,
        ),
        throwsA(isA<HandoffRevokeBusy>()),
      );
      gate.complete(RevokeResult.revoked);
      await drained;

      // Free again once the run ended.
      pool.revoke = (_) async => RevokeResult.revoked;
      await runRevoke(imp, ['ok2']);
      expect(pool.execCalls.map((c) => c.host.id), ['ok', 'ok2']);
      expect(signer.calls, 2);
    });

    test('a refused call leaves revoke free for the next one', () async {
      final imp = await importAndVerify(['ok']);
      signer.refuse = true;
      await expectLater(
        imp.revoke(
          runner(),
          ['ok'],
          confirmedToken: 'Pixel 7a',
          ownKeyPart: newPhoneKeyPart,
          signer: signer,
        ),
        throwsA(anything),
      );
      signer.refuse = false;
      await runRevoke(imp, ['ok']);
      expect(pool.execCalls, hasLength(1));
    });

    test('a malformed key part never asks for presence', () async {
      final imp = await importAndVerify(['ok']);
      for (final own in [
        '$newPhoneKeyPart\n',
        '$newPhoneKeyPart me@phone',
        'command="x" $newPhoneKeyPart',
        'ssh-rsa ${base64Encode(newPhoneBlob)}',
      ]) {
        await expectLater(
          imp.revoke(
            runner(),
            ['ok'],
            confirmedToken: 'Pixel 7a',
            ownKeyPart: own,
            signer: signer,
          ),
          throwsArgumentError,
          reason: own,
        );
      }
      expect(signer.calls, 0);
      expect(pool.execCalls, isEmpty);
    });
  });
  group('final fix wave', () {
    Future<NewPhoneImport> openConfirmed({
      List<String> ids = const ['a', 'b'],
      VaultStoreFactory? vault,
    }) async {
      final s = await sessions.start('Pixel 9');
      var i = 0;
      final bytes = await sealForSession(
        s,
        records: [
          for (final id in ids) hostRecord(id, address: '10.0.2.${++i}'),
        ],
        rollout: {for (final id in ids) id: RolloutResult.added},
      );
      final imp = NewPhoneImport(
        sessions: sessions,
        vault: vault?.call() ?? phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      await imp.open(
        IncomingHandoffFile.fromBytes(bytes),
        ownKeyFp: newPhoneFp,
      );
      imp.confirmCodesMatch(imp.fileCode!);
      return imp;
    }

    test('two imports at once on one screen: the second is refused', () async {
      final imp = await openConfirmed();
      final first = imp.importNow();
      await expectLater(imp.importNow(), throwsStateError);
      final hosts = await first;
      expect(hosts.map((h) => h.host.id).toSet(), {'a', 'b'});
      expect(imp.imported, isTrue);
      // The refused call left the file info for verify and revoke intact.
      expect(imp.info, isNotNull);
      expect((await phone.hosts.list()), hasLength(2));
    });

    test('a write that fails after the session is used up says so', () async {
      final imp = await openConfirmed(vault: () => FailingApplyVault(phone));
      await expectLater(imp.importNow(), throwsStateError);
      expect(imp.imported, isFalse);
      expect(imp.sessionUsedUpWithoutImport, isTrue);
      expect(await sessions.current(), isNull);
    });

    test('one verify run at a time', () async {
      final imp = await openConfirmed();
      final imported = await imp.importNow();
      final gate = Completer<VerifyResult>();
      pool.behaviour = (_) => gate.future;
      final hosts = [for (final h in imported) h.host];
      final run = imp.verify(VerifyRunner(pool: pool, log: phone.log), [
        hosts.first,
      ]).drain<void>();
      await pumpEventQueue();
      expect(imp.verifying, isTrue);
      expect(
        () =>
            imp.verify(VerifyRunner(pool: pool, log: phone.log), [hosts.last]),
        throwsA(isA<HandoffVerifyBusy>()),
      );
      gate.complete(VerifyResult.verified);
      await run;
      expect(imp.verifying, isFalse);
      pool.behaviour = (_) async => VerifyResult.verified;
      await imp.verify(VerifyRunner(pool: pool, log: phone.log), [
        hosts.last,
      ]).drain<void>();
      expect(imp.verifiedHostIds, {'a', 'b'});
    });

    test('verify reads the host row again from this phone', () async {
      final imp = await openConfirmed(ids: ['a']);
      final imported = await imp.importNow();
      final stale = imported.single.host;
      await (phone.db.update(phone.db.hosts)..where((t) => t.id.equals('a')))
          .write(const HostsCompanion(address: Value('10.7.7.7')));
      await imp.verify(VerifyRunner(pool: pool, log: phone.log), [
        stale,
      ]).drain<void>();
      expect(pool.calls.single.host.address, '10.7.7.7');
      // Revoke then matches the row as checked.
      await runRevoke(imp, ['a']);
      expect(pool.execCalls.single.host.address, '10.7.7.7');
    });

    test('a changed host key is its own result, linked to the pins', () async {
      final imp = await importAndVerify(['mm']);
      final mismatch = HostKeyMismatchException(
        hostId: 'mm',
        pinnedFingerprint: 'SHA256:pinned',
        seenFingerprint: 'SHA256:seen',
        algorithm: 'ssh-ed25519',
      );
      pool.revoke = (_) async => throw mismatch;
      final done = await runRevoke(imp, ['mm']);
      expect(done['mm']!.result, RevokeResult.hostKeyMismatch);
      expect(done['mm']!.mismatch, same(mismatch));
      expect(
        revokeResultCopy(RevokeResult.hostKeyMismatch),
        'The host key changed. Check it before you remove anything.',
      );
    });
  });
}
