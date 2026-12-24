import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_import.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/domain/vault/vault_crypto.dart';
import 'package:kelola/presentation/handoff/new_phone_import.dart';

import 'support/handoff_receive_fixtures.dart';

Host _host(String id, {bool readOnly = false}) => Host(
  id: id,
  alias: id,
  address: '10.0.0.1',
  port: 22,
  username: 'ops',
  keyAlias: HostRepository.defaultKeyAlias,
  readOnly: readOnly,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('incoming file bytes (intent channel and picker)', () {
    test('a file at the cap is kept, one byte more is refused', () {
      final ok = IncomingHandoffFile.fromBytes(Uint8List(kHandoffMaxFileBytes));
      expect(ok.problem, isNull);
      expect(ok.bytes, hasLength(kHandoffMaxFileBytes));
      final big = IncomingHandoffFile.fromBytes(
        Uint8List(kHandoffMaxFileBytes + 1),
      );
      expect(big.problem, IncomingFileProblem.tooLarge);
      expect(big.bytes, isNull);
    });

    test('channel messages decode with the Dart-side cap', () {
      final small = decodeIncomingFileMessage({
        'bytes': Uint8List.fromList([1, 2, 3]),
      });
      expect(small!.bytes, [1, 2, 3]);
      expect(
        decodeIncomingFileMessage({
          'bytes': Uint8List(kHandoffMaxFileBytes + 1),
        })!.problem,
        IncomingFileProblem.tooLarge,
      );
      expect(
        decodeIncomingFileMessage({'problem': 'tooLarge'})!.problem,
        IncomingFileProblem.tooLarge,
      );
      expect(
        decodeIncomingFileMessage({'problem': 'notKelola'})!.problem,
        IncomingFileProblem.notKelola,
      );
      for (final junk in <Object?>[
        'x',
        42,
        {'bytes': 'not bytes'},
        {'problem': 'other'},
        <String, Object?>{},
      ]) {
        expect(
          decodeIncomingFileMessage(junk)!.problem,
          IncomingFileProblem.unreadable,
          reason: '$junk',
        );
      }
      expect(decodeIncomingFileMessage(null), isNull);
    });

    test('bytes from the platform channel are read-only and still wipe', () {
      final sent = Uint8List.fromList([9, 9, 9]).asUnmodifiableView();
      final f = decodeIncomingFileMessage({'bytes': sent})!;
      expect(f.bytes, [9, 9, 9]);
      f.wipe();
      expect(f.bytes, [0, 0, 0]);
    });

    test('wipe zeroes the held bytes', () {
      final f = IncomingHandoffFile.fromBytes([9, 9, 9]);
      final held = f.bytes!;
      f.wipe();
      expect(held, [0, 0, 0]);
    });

    test(
      'the channel hands over a pending launch file and later ones',
      () async {
        const name = kIncomingFileChannelName;
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        final calls = <String>[];
        messenger.setMockMethodCallHandler(const MethodChannel(name), (
          call,
        ) async {
          calls.add(call.method);
          return {
            'bytes': Uint8List.fromList([7]),
          };
        });
        addTearDown(
          () => messenger.setMockMethodCallHandler(
            const MethodChannel(name),
            null,
          ),
        );
        final got = <IncomingHandoffFile>[];
        final channel = IncomingHandoffFileChannel();
        await channel.start(got.add);
        expect(calls, ['ready']);
        expect(got.single.bytes, [7]);

        // A later share: Kotlin calls `received`.
        await messenger.handlePlatformMessage(
          name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('received', {
              'bytes': Uint8List.fromList([8, 8]),
            }),
          ),
          (_) {},
        );
        expect(got, hasLength(2));
        expect(got.last.bytes, [8, 8]);
        channel.stop();
      },
    );

    test('the picker streams with a cap and clears its cached copy', () async {
      var streamed = false;
      var clears = 0;
      Future<void> clear() async => clears++;

      // Declared size over the cap: refused before any read.
      final big = await FilePickerHandoffFile(
        pickFiles: (withReadStream) async {
          streamed = withReadStream;
          return FilePickerResult([
            PlatformFile(
              name: 'kelola-handoff-Pixel-7a-20261222.kelola',
              size: kHandoffMaxFileBytes + 1,
              readStream: Stream.value(Uint8List(8)),
            ),
          ]);
        },
        clearTemporaryFiles: clear,
      ).pick();
      expect(streamed, isTrue);
      expect(big!.problem, IncomingFileProblem.tooLarge);
      expect(clears, 1);

      // Declared size wrong (small), stream longer than the cap: reading
      // stops one chunk past the cap.
      var pulled = 0;
      Stream<List<int>> endless() async* {
        while (true) {
          pulled++;
          yield Uint8List(1 << 20);
        }
      }

      final liar = await FilePickerHandoffFile(
        pickFiles: (_) async => FilePickerResult([
          PlatformFile(name: 'a.kelola', size: 3, readStream: endless()),
        ]),
        clearTemporaryFiles: clear,
      ).pick();
      expect(liar!.problem, IncomingFileProblem.tooLarge);
      expect(pulled, lessThanOrEqualTo(kHandoffMaxFileBytes ~/ (1 << 20) + 2));
      expect(clears, 2);

      final ok = await FilePickerHandoffFile(
        pickFiles: (_) async => FilePickerResult([
          PlatformFile(
            name: 'a.kelola',
            size: 3,
            readStream: Stream.fromIterable([
              [1],
              [2, 3],
            ]),
          ),
        ]),
        clearTemporaryFiles: clear,
      ).pick();
      expect(ok!.bytes, [1, 2, 3]);
      expect(
        await FilePickerHandoffFile(
          pickFiles: (_) async => null,
          clearTemporaryFiles: clear,
        ).pick(),
        isNull,
      );
      final noStream = await FilePickerHandoffFile(
        pickFiles: (_) async =>
            FilePickerResult([PlatformFile(name: 'a.kelola', size: 3)]),
        clearTemporaryFiles: () async => throw StateError('no cache'),
      ).pick();
      expect(noStream!.problem, IncomingFileProblem.unreadable);
    });

    test('a capped stream read: exactly the cap is kept', () async {
      final atCap = await readCappedStream(
        Stream.fromIterable([Uint8List(4), Uint8List(4)]),
        maxBytes: 8,
      );
      expect(atCap.bytes, hasLength(8));
      final over = await readCappedStream(
        Stream.fromIterable([Uint8List(4), Uint8List(5)]),
        maxBytes: 8,
      );
      expect(over.problem, IncomingFileProblem.tooLarge);
      final broken = await readCappedStream(
        Stream<List<int>>.error(const FileSystemException('gone')),
      );
      expect(broken.problem, IncomingFileProblem.unreadable);
    });
  });

  group('open: session checks', () {
    late NewPhoneStores phone;
    late MemorySecretStore secrets;
    late DateTime now;
    late HandoffSessionStore sessions;

    setUp(() {
      phone = NewPhoneStores();
      secrets = MemorySecretStore();
      now = DateTime.utc(2026, 12, 22, 9);
      sessions = HandoffSessionStore(secrets, now: () => now);
    });
    tearDown(() => phone.db.close());

    NewPhoneImport importer() => NewPhoneImport(
      sessions: sessions,
      vault: phone.vault,
      hosts: phone.hosts,
      log: phone.log,
      now: () => now,
    );

    test('a file from another session gives the session copy', () async {
      final other = await HandoffSessionStore(
        MemorySecretStore(),
        now: () => now,
      ).start('Other');
      await sessions.start('Pixel 9');
      final bytes = await sealForSession(other, records: [hostRecord('h1')]);
      final imp = importer();
      final err = await imp.open(
        IncomingHandoffFile.fromBytes(bytes),
        ownKeyFp: newPhoneFp,
      );
      expect(err, HandoffOpenError.notForSession);
      expect(
        handoffOpenErrorCopy(err!),
        "This file wasn't made for this setup session",
      );
      expect(imp.isOpen, isFalse);
    });

    test('no session gives the session copy', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      await sessions.clear();
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes(bytes),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
    });

    test('an expired session gives the session copy', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      now = now.add(kHandoffSessionTtl + const Duration(seconds: 1));
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes(bytes),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
    });

    test('a tampered file gives the session copy', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      final m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final ct = base64Decode(m['ct'] as String);
      ct[0] ^= 1;
      m['ct'] = base64Encode(ct);
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes(utf8.encode(jsonEncode(m))),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
    });

    test('a file sealed to another phone key gives the session copy', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(
        s,
        records: [hostRecord('h1')],
        toKeyFp: otherPhoneFp,
      );
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes(bytes),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
      // No device key on this phone at all: same copy.
      final s2 = await sessions.start('Pixel 9');
      final bytes2 = await sealForSession(s2, records: [hostRecord('h1')]);
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes(bytes2),
          ownKeyFp: null,
        ),
        HandoffOpenError.notForSession,
      );
    });

    test('a passphrase backup gives the backup copy', () async {
      await sessions.start('Pixel 9');
      final blob = await sealVault(
        const VaultPlaintext(deviceId: 'd', includeSecrets: false, records: []),
        'correct horse battery',
        params: VaultKdfParams.test,
      );
      final err = await importer().open(
        IncomingHandoffFile.fromBytes(utf8.encode(blob)),
        ownKeyFp: newPhoneFp,
      );
      expect(err, HandoffOpenError.backup);
      expect(handoffOpenErrorCopy(err!), contains('backup'));
    });

    test('an oversized or unreadable incoming file never opens', () async {
      await sessions.start('Pixel 9');
      expect(
        await importer().open(
          const IncomingHandoffFile.problem(IncomingFileProblem.tooLarge),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.tooLarge,
      );
      expect(
        await importer().open(
          IncomingHandoffFile.fromBytes([0xff, 0xfe, 0x00]),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
    });
  });

  group('file code gate', () {
    late NewPhoneStores phone;
    late DateTime now;
    late HandoffSessionStore sessions;
    late NewPhoneImport imp;
    late Uint8List bytes;

    setUp(() async {
      phone = NewPhoneStores();
      now = DateTime.utc(2026, 12, 22, 9);
      sessions = HandoffSessionStore(MemorySecretStore(), now: () => now);
      final s = await sessions.start('Pixel 9');
      bytes = await sealForSession(
        s,
        records: [hostRecord('h1'), pinRecord('h1', 'SHA256:pin-h1')],
        rollout: {'h1': RolloutResult.added},
      );
      imp = NewPhoneImport(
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
    });
    tearDown(() => phone.db.close());

    test('the file code is the one computed from the header bytes', () {
      final m = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      var h = m['header'] as String;
      h = h.padRight(h.length + (4 - h.length % 4) % 4, '=');
      final headerBytes = base64Url.decode(h);
      expect(imp.fileCode, handoffFileCode(headerBytes));
      expect(imp.fileCode, matches(RegExp(r'^[A-Z2-7]{4}(-[A-Z2-7]{4}){3}$')));
    });

    test('import refuses to run before Codes match', () async {
      expect(imp.codesMatched, isFalse);
      await expectLater(
        imp.importNow(),
        throwsA(isA<HandoffCodesNotConfirmed>()),
      );
      expect(await phone.hosts.list(), isEmpty);
      // The session is still there: nothing was used up.
      expect(await sessions.current(), isNotNull);
    });

    test('a code other than the file code is refused', () {
      expect(
        () => imp.confirmCodesMatch('AAAA-AAAA-AAAA-AAAA'),
        throwsStateError,
      );
      expect(imp.codesMatched, isFalse);
      imp.confirmCodesMatch(imp.fileCode!);
      expect(imp.codesMatched, isTrue);
    });

    test('"They don\'t match" discards the plaintext and logs it', () async {
      await imp.rejectCodes();
      expect(imp.isOpen, isFalse);
      expect(imp.fileCode, isNull);
      expect(imp.info, isNull);
      expect(
        () => imp.confirmCodesMatch('AAAA-AAAA-AAAA-AAAA'),
        throwsStateError,
      );
      await expectLater(imp.importNow(), throwsA(isA<StateError>()));
      expect(await phone.hosts.list(), isEmpty);
      final rows = await phone.log.list();
      expect(rows, hasLength(1));
      expect(rows.single.role, 'new');
      expect(rows.single.action, 'bundle');
      expect(rows.single.result, NewPhoneEventResult.codeMismatch.name);
      expect(rows.single.peerLabel, 'Pixel 7a');
      expect(rows.single.hostId, isNull);
    });

    test('discard drops the plaintext without importing', () async {
      imp.discard();
      expect(imp.isOpen, isFalse);
      await expectLater(imp.importNow(), throwsA(isA<StateError>()));
    });
  });

  group('import', () {
    late NewPhoneStores phone;
    late DateTime now;
    late HandoffSessionStore sessions;

    setUp(() {
      phone = NewPhoneStores();
      now = DateTime.utc(2026, 12, 22, 9);
      sessions = HandoffSessionStore(MemorySecretStore(), now: () => now);
    });
    tearDown(() => phone.db.close());

    Future<NewPhoneImport> openAndMatch(
      List<VaultRecord> records, {
      Map<String, RolloutResult> rollout = const {},
    }) async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: records, rollout: rollout);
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
      return imp;
    }

    test(
      'merges, binds the default key alias and clears the session',
      () async {
        final imp = await openAndMatch(
          [
            hostRecord('h1'),
            hostRecord('h2', address: '10.0.0.2'),
            pinRecord('h1', 'SHA256:pin-h1'),
          ],
          rollout: {'h1': RolloutResult.added, 'h2': RolloutResult.symlink},
        );
        final plan = await imp.preview();
        expect(plan.addedOf(VaultRecordKind.host), 2);
        expect(plan.mode, VaultImportMode.merge);
        for (final h in plan.added.where(
          (r) => r.kind == VaultRecordKind.host,
        )) {
          expect(h.payload['keyAlias'], HostRepository.defaultKeyAlias);
        }
        final imported = await imp.importNow();
        final hosts = await phone.hosts.list();
        expect(hosts.map((h) => h.id).toSet(), {'h1', 'h2'});
        for (final h in hosts) {
          expect(h.keyAlias, HostRepository.defaultKeyAlias);
          expect(h.trustedKeyFp, isNull);
        }
        expect(
          (await phone.hosts.pinnedKey('h1'))!.fingerprint,
          'SHA256:pin-h1',
        );
        expect(await sessions.current(), isNull);
        expect(
          {for (final i in imported) i.host.id: i.rollout},
          {'h1': RolloutResult.added, 'h2': RolloutResult.symlink},
        );
        expect(imported.where((i) => i.shouldVerify).map((i) => i.host.id), [
          'h1',
        ]);
        // Plaintext is dropped after import; the seam for revoke stays.
        expect(imp.isOpen, isFalse);
        expect(imp.info!.oldKeyFp, oldPhoneFp);
        expect(imp.imported, isTrue);
        await expectLater(imp.importNow(), throwsA(isA<StateError>()));
        final rows = await phone.log.list();
        expect(rows.single.result, NewPhoneEventResult.imported.name);
      },
    );

    test('the same file content imported twice adds nothing new', () async {
      final records = [
        hostRecord('h1'),
        hostRecord('h2', address: '10.0.0.2'),
        pinRecord('h1', 'SHA256:pin-h1'),
      ];
      await (await openAndMatch(records)).importNow();
      final first = (await phone.hosts.list()).length;
      // Sent again under a fresh session (the first was used up).
      await (await openAndMatch(records)).importNow();
      expect((await phone.hosts.list()).length, first);
      expect(first, 2);
    });

    test('the used-up session refuses the same file again', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      NewPhoneImport mk() => NewPhoneImport(
        sessions: sessions,
        vault: phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      final a = mk();
      await a.open(IncomingHandoffFile.fromBytes(bytes), ownKeyFp: newPhoneFp);
      a.confirmCodesMatch(a.fileCode!);
      await a.importNow();
      expect(
        await mk().open(
          IncomingHandoffFile.fromBytes(bytes),
          ownKeyFp: newPhoneFp,
        ),
        HandoffOpenError.notForSession,
      );
    });

    test('two screens on one session: the second import is refused', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(
        s,
        records: [hostRecord('h1'), hostRecord('h2', address: '10.0.0.2')],
      );
      NewPhoneImport mk() => NewPhoneImport(
        sessions: sessions,
        vault: phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      final a = mk();
      final b = mk();
      for (final imp in [a, b]) {
        expect(
          await imp.open(
            IncomingHandoffFile.fromBytes(bytes),
            ownKeyFp: newPhoneFp,
          ),
          isNull,
        );
        imp.confirmCodesMatch(imp.fileCode!);
      }
      await a.importNow();
      final hostsAfterA = (await phone.hosts.list()).length;
      await expectLater(b.importNow(), throwsA(isA<HandoffSessionGone>()));
      expect(b.isOpen, isFalse);
      expect(b.info, isNull);
      expect(b.imported, isFalse);
      expect((await phone.hosts.list()).length, hostsAfterA);
    });

    test('both imports at once: only one gets the session', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      final imps = [
        for (var i = 0; i < 2; i++)
          NewPhoneImport(
            sessions: sessions,
            vault: phone.vault,
            hosts: phone.hosts,
            log: phone.log,
            now: () => now,
          ),
      ];
      for (final imp in imps) {
        await imp.open(IncomingHandoffFile.fromBytes(bytes), ownKeyFp: newPhoneFp);
        imp.confirmCodesMatch(imp.fileCode!);
      }
      final outcomes = await Future.wait([
        for (final imp in imps)
          imp.importNow().then((_) => 'ok', onError: (Object e) => '$e'),
      ]);
      expect(outcomes..sort(), ['HandoffSessionGone', 'ok']);
    });

    test('a code screen left open past the TTL cannot import', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(s, records: [hostRecord('h1')]);
      final imp = await (() async {
        final i = NewPhoneImport(
          sessions: sessions,
          vault: phone.vault,
          hosts: phone.hosts,
          log: phone.log,
          now: () => now,
        );
        await i.open(IncomingHandoffFile.fromBytes(bytes), ownKeyFp: newPhoneFp);
        i.confirmCodesMatch(i.fileCode!);
        return i;
      })();
      now = now.add(kHandoffSessionTtl + const Duration(seconds: 1));
      await expectLater(imp.importNow(), throwsA(isA<HandoffSessionGone>()));
      expect(imp.isOpen, isFalse);
      expect(await phone.hosts.list(), isEmpty);
    });

    test(
      'a local host with the same address keeps its trust, gets no pin',
      () async {
        final local = await phone.hosts.insert(
          alias: 'mine',
          address: '10.0.0.9',
          port: 22,
          username: 'ops',
          keyAlias: 'my-own-alias',
        );
        final imp = await openAndMatch(
          [
            hostRecord('old-id', address: '10.0.0.9', readOnly: false),
            pinRecord('old-id', 'SHA256:from-file'),
          ],
          rollout: {'old-id': RolloutResult.added},
        );
        final plan = await imp.preview();
        expect(plan.matchedHosts, 1);
        final imported = await imp.importNow();
        final hosts = await phone.hosts.list();
        expect(hosts, hasLength(1));
        expect(hosts.single.id, local.id);
        expect(hosts.single.keyAlias, 'my-own-alias');
        expect(await phone.hosts.pinnedKey(local.id), isNull);
        expect(await phone.hosts.pinnedKey('old-id'), isNull);
        // The rollout result follows the host to its local id.
        expect(imported.single.host.id, local.id);
        expect(imported.single.rollout, RolloutResult.added);
      },
    );

    test(
      'a differing pin is listed as a conflict and the local pin stays',
      () async {
        // Same id as the file's host, so the pin record collides.
        await phone.insertHost('h1');
        await phone.hosts.pinKey(
          hostId: 'h1',
          algorithm: 'ssh-ed25519',
          fingerprint: 'SHA256:local-pin',
        );
        final imp = await openAndMatch([
          hostRecord('h1'),
          pinRecord('h1', 'SHA256:other-pin'),
        ]);
        final plan = await imp.preview();
        expect(plan.pinConflicts.map((c) => c.hostId), ['h1']);
        await imp.importNow();
        expect(
          (await phone.hosts.pinnedKey('h1'))!.fingerprint,
          'SHA256:local-pin',
        );
      },
    );
  });

  group('handoffImportedHosts', () {
    test('matches by id first, then by address, port and user', () {
      final targets = handoffImportedHosts(
        incoming: [
          hostRecord('a'),
          hostRecord('b', address: '10.0.0.5'),
          hostRecord('c', address: '10.0.0.6'),
          pinRecord('a', 'SHA256:x'),
        ],
        rollout: {
          'a': RolloutResult.alreadyPresent,
          'b': RolloutResult.added,
          'c': RolloutResult.readOnlyHost,
        },
        local: [
          _host('a'),
          Host(
            id: 'local-b',
            alias: 'b',
            address: ' 10.0.0.5 ',
            port: 22,
            username: 'ops',
            keyAlias: 'k',
          ),
        ],
      );
      expect(targets.map((t) => t.host.id), ['a', 'local-b']);
      expect(targets.map((t) => t.shouldVerify), [true, true]);
    });

    test('address matches are one to one, like the planner', () {
      // Before import this phone had `local` at 10.0.0.5. The file has two
      // hosts at that address: the planner mapped a1 onto `local` and added
      // a2 under its own id.
      Host at(String id) => Host(
        id: id,
        alias: id,
        address: '10.0.0.5',
        port: 22,
        username: 'ops',
        keyAlias: 'k',
      );
      final targets = handoffImportedHosts(
        incoming: [
          hostRecord('a1', address: '10.0.0.5'),
          hostRecord('a2', address: '10.0.0.5'),
          hostRecord('a3', address: '10.0.0.5'),
        ],
        rollout: {
          'a1': RolloutResult.added,
          'a2': RolloutResult.symlink,
          'a3': RolloutResult.added,
        },
        // a2 listed first, so a first-match lookup would pick it.
        local: [at('a2'), at('local')],
      );
      expect({for (final t in targets) t.host.id: t.rollout}, {
        'a2': RolloutResult.symlink,
        'local': RolloutResult.added,
      });
      // a3 found no unclaimed host: left out, never doubled up.
      expect(targets, hasLength(2));
    });

    test('withHandoffKeyAlias changes added hosts only', () {
      final plan = VaultImportPlan(
        mode: VaultImportMode.merge,
        added: [hostRecord('new'), pinRecord('new', 'SHA256:p')],
        updated: [
          hostRecord('old').copyWith(
            payload: {...hostRecord('old').payload, 'keyAlias': 'mine'},
          ),
        ],
        deletes: const [],
        pinConflicts: const [],
        matchedHosts: 0,
        skippedSnippets: 0,
      );
      final out = withHandoffKeyAlias(plan, 'kelola-user');
      expect(out.added.first.payload['keyAlias'], 'kelola-user');
      expect(out.added.last.payload.containsKey('keyAlias'), isFalse);
      expect(out.updated.single.payload['keyAlias'], 'mine');
      expect(out.mode, VaultImportMode.merge);
    });
  });

  group('VerifyRunner', () {
    late NewPhoneStores phone;
    setUp(() => phone = NewPhoneStores());
    tearDown(() => phone.db.close());

    Future<Map<String, VerifyProgress>> runAll(
      FakeVerifyPool pool,
      List<Host> hosts, {
      int maxParallel = 4,
    }) async {
      final runner = VerifyRunner(
        pool: pool,
        log: phone.log,
        maxParallel: maxParallel,
      );
      final done = <String, VerifyProgress>{};
      await for (final p in runner.check(
        hosts: hosts,
        peerLabel: 'Pixel 7a',
        peerKeyFp: oldPhoneFp,
      )) {
        if (p.state == VerifyState.done) {
          done[p.hostId] = p;
        }
      }
      return done;
    }

    test(
      'maps each outcome to its result and logs one verify row each',
      () async {
        final mismatch = HostKeyMismatchException(
          hostId: 'mm',
          pinnedFingerprint: 'SHA256:pinned',
          seenFingerprint: 'SHA256:seen',
          algorithm: 'ssh-ed25519',
        );
        final pool = FakeVerifyPool(phone.hosts, (h) async {
          switch (h.id) {
            case 'ok':
              return VerifyResult.verified;
            case 'exit1':
              return VerifyResult.authFailed;
            case 'auth':
              throw SSHAuthFailError('All authentication methods failed');
            case 'key':
              throw KeyMissingFailure('kelola-user', KeyMissingReason.missing);
            case 'mm':
              throw mismatch;
            case 'timeout':
              throw ProbeTimeoutException(
                title: 'x',
                timeout: const Duration(seconds: 20),
              );
            case 'down':
              throw SshUnavailableException('Connection refused');
            case 'sock':
              throw const SocketException('No route to host');
            case 'slow':
              throw TimeoutException('slow');
            default:
              throw StateError('boom');
          }
        });
        final ids = [
          'ok',
          'exit1',
          'auth',
          'key',
          'mm',
          'timeout',
          'down',
          'sock',
          'slow',
          'other',
        ];
        final done = await runAll(pool, [for (final id in ids) _host(id)]);
        expect(
          {for (final e in done.entries) e.key: e.value.result},
          {
            'ok': VerifyResult.verified,
            'exit1': VerifyResult.unreachable,
            'auth': VerifyResult.authFailed,
            'key': VerifyResult.authFailed,
            'mm': VerifyResult.hostKeyMismatch,
            'timeout': VerifyResult.unreachable,
            'down': VerifyResult.unreachable,
            'sock': VerifyResult.unreachable,
            'slow': VerifyResult.unreachable,
            'other': VerifyResult.unreachable,
          },
        );
        expect(done['mm']!.mismatch, same(mismatch));
        expect(done['ok']!.errorExcerpt, isNull);
        final rows = await phone.log.list();
        expect(rows, hasLength(ids.length));
        for (final r in rows) {
          expect(r.role, 'new');
          expect(r.action, 'verify');
          expect(r.peerKeyFp, oldPhoneFp);
          expect(r.result, done[r.hostId]!.result!.name);
        }
        // Every host went through verifyFreshKeyAuth with the read probe.
        expect(pool.calls.map((c) => c.host.id).toSet(), ids.toSet());
      },
    );

    test('at most four hosts are checked at once', () async {
      final gates = <String, Completer<VerifyResult>>{};
      final pool = FakeVerifyPool(phone.hosts, (h) {
        final c = Completer<VerifyResult>();
        gates[h.id] = c;
        return c.future;
      });
      final hosts = [for (var i = 0; i < 10; i++) _host('h$i')];
      final runner = VerifyRunner(pool: pool, log: phone.log);
      final done = <String>[];
      final finished = Completer<void>();
      runner
          .check(hosts: hosts, peerLabel: 'Pixel 7a', peerKeyFp: oldPhoneFp)
          .listen((p) {
            if (p.state == VerifyState.done) {
              done.add(p.hostId);
            }
          }, onDone: finished.complete);
      for (var round = 0; round < 20 && done.length < 10; round++) {
        await pumpEventQueue();
        expect(pool.inFlight, lessThanOrEqualTo(4));
        for (final c in gates.values.where((c) => !c.isCompleted).toList()) {
          c.complete(VerifyResult.verified);
        }
      }
      await finished.future;
      expect(done, hasLength(10));
      expect(pool.maxInFlight, 4);
    });

    test('cancelling stops new logins after the running batch', () async {
      final gates = <String, Completer<VerifyResult>>{};
      final pool = FakeVerifyPool(phone.hosts, (h) {
        final c = Completer<VerifyResult>();
        gates[h.id] = c;
        return c.future;
      });
      final runner = VerifyRunner(pool: pool, log: phone.log);
      final sub = runner
          .check(
            hosts: [for (var i = 0; i < 10; i++) _host('h$i')],
            peerLabel: 'Pixel 7a',
            peerKeyFp: oldPhoneFp,
          )
          .listen((_) {});
      await pumpEventQueue();
      expect(pool.calls, hasLength(4));
      await sub.cancel();
      for (final c in gates.values) {
        c.complete(VerifyResult.verified);
      }
      await pumpEventQueue();
      await pumpEventQueue();
      expect(pool.calls, hasLength(4));
    });

    test('more than four in parallel is refused', () {
      expect(
        () => VerifyRunner(
          pool: FakeVerifyPool(phone.hosts, (_) async => VerifyResult.verified),
          log: phone.log,
          maxParallel: 5,
        ),
        throwsArgumentError,
      );
    });

    test('a read-only host is still checked (read probe)', () async {
      final pool = FakeVerifyPool(
        phone.hosts,
        (_) async => VerifyResult.verified,
      );
      final done = await runAll(pool, [_host('ro', readOnly: true)]);
      expect(done['ro']!.result, VerifyResult.verified);
      expect(pool.calls.single.probe.risk.name, 'read');
    });

    test('a host key mismatch never pins the seen key', () async {
      await phone.insertHost('mm');
      await phone.hosts.pinKey(
        hostId: 'mm',
        algorithm: 'ssh-ed25519',
        fingerprint: 'SHA256:pinned',
      );
      final pool = FakeVerifyPool(phone.hosts, (_) async {
        throw HostKeyMismatchException(
          hostId: 'mm',
          pinnedFingerprint: 'SHA256:pinned',
          seenFingerprint: 'SHA256:seen',
          algorithm: 'ssh-ed25519',
        );
      });
      final done = await runAll(pool, [_host('mm')]);
      expect(done['mm']!.result, VerifyResult.hostKeyMismatch);
      expect((await phone.hosts.pinnedKey('mm'))!.fingerprint, 'SHA256:pinned');
    });

    test('the unknown host key handler is passed to the pool', () async {
      Future<bool> handler(String id, String alg, String fp) async => false;
      final pool = FakeVerifyPool(
        phone.hosts,
        (_) async => VerifyResult.verified,
      );
      final runner = VerifyRunner(pool: pool, log: phone.log);
      await runner
          .check(
            hosts: [_host('a')],
            peerLabel: 'Pixel 7a',
            peerKeyFp: oldPhoneFp,
            onUnknownHostKey: handler,
          )
          .drain<void>();
      expect(pool.calls.single.onUnknownHostKey, same(handler));
    });
  });

  group('verified state (seam for revoke)', () {
    late NewPhoneStores phone;
    late HandoffSessionStore sessions;
    final now = DateTime.utc(2026, 12, 22, 9);

    setUp(() {
      phone = NewPhoneStores();
      sessions = HandoffSessionStore(MemorySecretStore(), now: () => now);
    });
    tearDown(() => phone.db.close());

    test('a host is verified only after verifyFreshKeyAuth succeeds', () async {
      final s = await sessions.start('Pixel 9');
      final bytes = await sealForSession(
        s,
        records: [
          hostRecord('a'),
          hostRecord('b', address: '10.0.0.2'),
        ],
        rollout: {'a': RolloutResult.added, 'b': RolloutResult.added},
      );
      final imp = NewPhoneImport(
        sessions: sessions,
        vault: phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      await imp.open(
        IncomingHandoffFile.fromBytes(bytes),
        ownKeyFp: newPhoneFp,
      );
      imp.confirmCodesMatch(imp.fileCode!);
      final imported = await imp.importNow();
      expect(imp.verifiedHostIds, isEmpty);
      final pool = FakeVerifyPool(phone.hosts, (h) async {
        if (h.id == 'a') {
          return VerifyResult.verified;
        }
        throw SSHAuthFailError('denied');
      });
      await imp.verify(VerifyRunner(pool: pool, log: phone.log), [
        for (final i in imported) i.host,
      ]).drain<void>();
      expect(imp.verifiedHostIds, {'a'});
      expect(imp.isVerified('a'), isTrue);
      expect(imp.isVerified('b'), isFalse);
      expect(imp.verifyResults['b'], VerifyResult.authFailed);
    });

    test('verify before import is refused', () async {
      final imp = NewPhoneImport(
        sessions: sessions,
        vault: phone.vault,
        hosts: phone.hosts,
        log: phone.log,
        now: () => now,
      );
      expect(
        () => imp.verify(
          VerifyRunner(
            pool: FakeVerifyPool(
              phone.hosts,
              (_) async => VerifyResult.verified,
            ),
            log: phone.log,
          ),
          [_host('a')],
        ),
        throwsStateError,
      );
    });
  });
}
