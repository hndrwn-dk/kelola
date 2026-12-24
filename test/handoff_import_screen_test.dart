import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/device/device_label.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/handoff/revoke_runner.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/handoff_import_screen.dart';
import 'package:kelola/presentation/handoff/new_phone_qr_screen.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/presentation/screens/host_key_mismatch_screen.dart';
import 'package:kelola/providers.dart';

import 'support/fakes.dart';
import 'support/handoff_receive_fixtures.dart';

/// Row pills render their text in capitals.
Finder _pill(String text) => find.text(text.toUpperCase());

class _FakeLabel extends DeviceLabelSource {
  const _FakeLabel();

  @override
  Future<String> load() async => 'Pixel 9';
}

class _FakePicker implements HandoffFilePicker {
  _FakePicker(this.file);

  final IncomingHandoffFile? file;
  int calls = 0;

  @override
  Future<IncomingHandoffFile?> pick() async {
    calls++;
    return file;
  }
}

/// The key exists on this phone, as it does once a setup code was shown.
class _KeyOnPhoneSigner extends FakePresenceSigner {
  @override
  Future<bool> keyExists(String alias) async => true;
}

void main() {
  late NewPhoneStores phone;
  late MemorySecretStore secrets;
  late DateTime now;
  late HandoffSessionStore sessions;
  late FakeHandoffPool pool;
  late FakePresenceSigner signer;
  late List<String> clipboard;
  const incoming = MethodChannel(kIncomingFileChannelName);

  setUp(() {
    phone = NewPhoneStores();
    secrets = MemorySecretStore();
    now = DateTime.utc(2026, 12, 22, 9);
    sessions = HandoffSessionStore(secrets, now: () => now);
    pool = FakeHandoffPool(phone.hosts, (_) async => VerifyResult.verified);
    signer = FakePresenceSigner(events: pool.events);
    clipboard = [];
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(incoming, null);
    await phone.db.close();
  });

  Future<void> pumpApp(
    WidgetTester tester, {
    Widget home = const SizedBox.shrink(),
    HandoffFilePicker? picker,
    bool saveKey = true,
    VaultStore? vault,
    EnrollmentController Function() enrollment = ReadyEnrollment.new,
  }) async {
    tester.view.physicalSize = const Size(1080, 2640);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    if (saveKey) {
      await tester.runAsync(
        () => phone.hosts.saveDeviceKey(
          blobB64: base64Encode(newPhoneBlob),
          backend: 'tee',
        ),
      );
    }
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard.add((call.arguments as Map)['text'] as String);
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(phone.db),
          vaultStoreProvider.overrideWithValue(vault ?? phone.vault),
          handoffSessionStoreProvider.overrideWithValue(sessions),
          handoffClockProvider.overrideWithValue(() => now),
          deviceLabelSourceProvider.overrideWithValue(const _FakeLabel()),
          enrollmentProvider.overrideWith(enrollment),
          handoffVerifyRunnerProvider.overrideWithValue(
            () => VerifyRunner(pool: pool, log: HandoffEventLog(phone.db)),
          ),
          handoffRevokeRunnerProvider.overrideWithValue(
            () => RevokeRunner(pool: pool, log: HandoffEventLog(phone.db)),
          ),
          hardwareSignerProvider.overrideWithValue(signer),
          if (picker != null)
            handoffFilePickerProvider.overrideWithValue(picker),
        ],
        child: KelolaApp(home: home),
      ),
    );
  }

  /// Lets real async work (crypto, database) finish, then pumps frames.
  Future<void> settle(WidgetTester tester, [int rounds = 8]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
  }

  Future<Uint8List> sealed(
    WidgetTester tester, {
    List<VaultRecord>? records,
    Map<String, RolloutResult> rollout = const {},
  }) async {
    return (await tester.runAsync(() async {
      final s = await sessions.start('Pixel 9');
      return sealForSession(
        s,
        records:
            records ??
            [hostRecord('web'), hostRecord('db', address: '10.0.0.2')],
        rollout: rollout,
      );
    }))!;
  }

  Future<void> openScreen(WidgetTester tester, IncomingHandoffFile file) async {
    final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
    unawaited(nav.push(HandoffImportScreen.route(file)));
    await settle(tester);
  }

  Future<String> fileCodeOnScreen(WidgetTester tester) async {
    final code = find.textContaining(RegExp(r'^[A-Z2-7]{4}(-[A-Z2-7]{4}){3}$'));
    expect(code, findsOneWidget);
    return (tester.widget<Text>(code)).data!;
  }

  group('intent filter → receive screen', () {
    testWidgets('a launch file from the intent channel opens the screen', (
      tester,
    ) async {
      final bytes = await sealed(tester);
      final calls = <String>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(incoming, (call) async {
            calls.add(call.method);
            return call.method == 'ready' ? {'bytes': bytes} : null;
          });
      await pumpApp(tester);
      await settle(tester, 12);
      expect(calls, ['ready']);
      expect(find.byType(HandoffImportScreen), findsOneWidget);
      expect(
        find.text('Check this matches the file code on your old phone.'),
        findsOneWidget,
      );
      // Never auto-imported.
      expect((await tester.runAsync(phone.hosts.list))!, isEmpty);
    });

    testWidgets('a file shared while the app runs opens the screen', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(incoming, (call) async => null);
      await pumpApp(tester);
      await settle(tester);
      expect(find.byType(HandoffImportScreen), findsNothing);
      final bytes = await sealed(tester);
      await tester.runAsync(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              kIncomingFileChannelName,
              const StandardMethodCodec().encodeMethodCall(
                MethodCall('received', {'bytes': bytes}),
              ),
              (_) {},
            ),
      );
      await settle(tester, 12);
      expect(find.byType(HandoffImportScreen), findsOneWidget);
      expect(find.text("They don't match"), findsOneWidget);
    });

    testWidgets("a launch file in a fresh app loads this phone's key before "
        'the login checks', (tester) async {
      signer = _KeyOnPhoneSigner();
      final keys = <Uint8List?>[];
      pool.behaviour = (_) async {
        final scope = ProviderScope.containerOf(
          tester.element(find.byType(HandoffImportScreen)),
        );
        keys.add(scope.read(enrollmentProvider).publicBlob);
        return VerifyResult.verified;
      };
      final bytes = await sealed(
        tester,
        records: [hostRecord('web')],
        rollout: {'web': RolloutResult.added},
      );
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            incoming,
            (call) async => call.method == 'ready' ? {'bytes': bytes} : null,
          );
      await pumpApp(tester, enrollment: EnrollmentController.new);
      await settle(tester, 12);
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      await tester.tap(find.text('Import'));
      await settle(tester, 12);
      expect(keys, [newPhoneBlob]);
      expect(_pill('Verified'), findsOneWidget);
    });

    testWidgets('an oversized intent file is refused with plain copy', (
      tester,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(incoming, (call) async {
            return call.method == 'ready' ? {'problem': 'tooLarge'} : null;
          });
      await pumpApp(tester);
      await settle(tester);
      expect(
        find.text('This file is too large to be from your old phone.'),
        findsOneWidget,
      );
      expect(find.text('Codes match'), findsNothing);
    });
  });

  testWidgets('a file for another session shows the spec copy and offers a '
      'new setup', (tester) async {
    final bytes = await sealed(tester);
    await tester.runAsync(() => sessions.start('Pixel 9'));
    await pumpApp(tester);
    await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
    expect(
      find.text("This file wasn't made for this setup session"),
      findsOneWidget,
    );
    expect(find.text('Start a new setup'), findsOneWidget);
    expect(find.text('Codes match'), findsNothing);
    expect(find.text('Import'), findsNothing);
  });

  testWidgets('file-code gate: no Import until Codes match', (tester) async {
    final bytes = await sealed(tester);
    await pumpApp(tester);
    await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
    final code = await fileCodeOnScreen(tester);
    final codeText = tester.widget<Text>(find.text(code));
    expect(codeText.style?.fontFamily, 'IBMPlexMono');
    expect(codeText.style!.fontSize!, greaterThanOrEqualTo(24));
    expect(find.text('Import'), findsNothing);
    expect(find.text('Codes match'), findsOneWidget);
    expect(find.text("They don't match"), findsOneWidget);

    await tester.tap(find.text('Codes match'));
    await settle(tester);
    expect(find.text('Import'), findsOneWidget);
    expect(find.textContaining('Pixel 7a'), findsWidgets);
    expect(find.text(oldPhoneFp), findsOneWidget);
    expect((await tester.runAsync(phone.hosts.list))!, isEmpty);
  });

  testWidgets("They don't match discards the file and logs it", (tester) async {
    final bytes = await sealed(tester);
    await pumpApp(tester);
    await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
    await tester.tap(find.text("They don't match"));
    await settle(tester);
    expect(find.text('Nothing was imported'), findsOneWidget);
    expect(find.text('Codes match'), findsNothing);
    expect(find.text('Import'), findsNothing);
    final rows = (await tester.runAsync(phone.log.list))!;
    expect(rows.single.result, 'codeMismatch');
    expect((await tester.runAsync(phone.hosts.list))!, isEmpty);
    // The session is kept, so the old phone can send a fresh file.
    expect(await tester.runAsync(sessions.current), isNotNull);
  });

  testWidgets('import merges, clears the session, and labels verified only '
      'after a real login', (tester) async {
    final gates = <String, Completer<VerifyResult>>{};
    pool.behaviour = (h) {
      final c = Completer<VerifyResult>();
      gates[h.id] = c;
      return c.future;
    };
    final bytes = await sealed(
      tester,
      records: [
        hostRecord('web'),
        hostRecord('db', address: '10.0.0.2'),
        hostRecord('ro', address: '10.0.0.3', readOnly: true),
        hostRecord('man', address: '10.0.0.4'),
      ],
      rollout: {
        'web': RolloutResult.added,
        'db': RolloutResult.alreadyPresent,
        'ro': RolloutResult.readOnlyHost,
        'man': RolloutResult.added,
      },
    );
    await pumpApp(tester);
    await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
    await tester.tap(find.text('Codes match'));
    await settle(tester);
    await tester.tap(find.text('Import'));
    await settle(tester, 12);

    final hosts = (await tester.runAsync(phone.hosts.list))!;
    expect(hosts.map((h) => h.id).toSet(), {'web', 'db', 'ro', 'man'});
    expect(await tester.runAsync(sessions.current), isNull);

    // Running, nothing confirmed yet: no "Verified" anywhere.
    expect(_pill('Verified'), findsNothing);
    expect(pool.calls.map((c) => c.host.id).toSet(), {'web', 'db', 'man'});

    gates['web']!.complete(VerifyResult.verified);
    await settle(tester);
    expect(_pill('Verified'), findsOneWidget);

    gates['man']!.completeError(SSHAuthFailError('denied'));
    gates['db']!.completeError(const SocketException('No route to host'));
    await settle(tester);
    expect(_pill('Verified'), findsOneWidget);
    // Auth failed, plus the read-only host the old phone could not reach.
    expect(_pill('Needs manual setup'), findsNWidgets(2));
    expect(_pill('Unreachable'), findsOneWidget);
    final keyLine = find.textContaining(
      RegExp('^${RegExp.escape(newPhoneKeyPart)} kelola:Pixel_9:'),
    );
    expect(keyLine, findsWidgets);

    await tester.tap(find.text('Copy key line').first);
    await tester.pump();
    expect(clipboard.single, startsWith('$newPhoneKeyPart kelola:Pixel_9:'));

    final verifyRows = (await tester.runAsync(phone.log.list))!
        .where((r) => r.action == 'verify')
        .map((r) => '${r.hostId}:${r.result}')
        .toSet();
    expect(verifyRows, {'web:verified', 'man:authFailed', 'db:unreachable'});
  });

  testWidgets('Retry checks an unreachable host again', (tester) async {
    var tries = 0;
    pool.behaviour = (h) async {
      tries++;
      if (tries == 1) {
        throw const SocketException('No route to host');
      }
      return VerifyResult.verified;
    };
    final bytes = await sealed(
      tester,
      records: [hostRecord('web')],
      rollout: {'web': RolloutResult.added},
    );
    await pumpApp(tester);
    await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
    await tester.tap(find.text('Codes match'));
    await settle(tester);
    await tester.tap(find.text('Import'));
    await settle(tester, 12);
    expect(_pill('Unreachable'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    await settle(tester);
    expect(_pill('Verified'), findsOneWidget);
    expect(pool.calls, hasLength(2));
  });

  group('QR screen Import file', () {
    testWidgets('the QR screen has Import file, which opens the picked file', (
      tester,
    ) async {
      // The QR screen reuses a live session, so seal for it up front.
      final bytes = await sealed(tester, records: [hostRecord('web')]);
      final picker = _FakePicker(IncomingHandoffFile.fromBytes(bytes));
      await pumpApp(tester, home: const NewPhoneQrScreen(), picker: picker);
      await settle(tester);
      expect(find.text('Import file'), findsOneWidget);
      await tester.ensureVisible(find.text('Import file'));
      await tester.tap(find.text('Import file'));
      await settle(tester, 12);
      expect(picker.calls, 1);
      expect(find.byType(HandoffImportScreen), findsOneWidget);
      expect(find.text('Codes match'), findsOneWidget);
    });

    testWidgets('a cancelled picker stays on the QR screen', (tester) async {
      final picker = _FakePicker(null);
      await pumpApp(tester, home: const NewPhoneQrScreen(), picker: picker);
      await settle(tester);
      await tester.ensureVisible(find.text('Import file'));
      await tester.tap(find.text('Import file'));
      await settle(tester);
      expect(picker.calls, 1);
      expect(find.byType(HandoffImportScreen), findsNothing);
    });
  });
  group('revoke the old key (Task 11)', () {
    Finder revokeRow(String id) => find.byKey(ValueKey('handoff-revoke-$id'));

    Future<void> importAndCheck(WidgetTester tester) async {
      pool.behaviour = (h) async {
        if (h.id == 'db') {
          throw SSHAuthFailError('denied');
        }
        return VerifyResult.verified;
      };
      final bytes = await sealed(
        tester,
        records: [
          hostRecord('web'),
          hostRecord('db', address: '10.0.0.2'),
          hostRecord('ro', address: '10.0.0.3', readOnly: true),
        ],
        rollout: {
          'web': RolloutResult.added,
          'db': RolloutResult.added,
          'ro': RolloutResult.readOnlyHost,
        },
      );
      await pumpApp(tester);
      await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      await tester.tap(find.text('Import'));
      await settle(tester, 12);
    }

    /// The section sits below the verify rows in a lazy list.
    Future<void> scrollToRevoke(WidgetTester tester) async {
      final button = find.textContaining('Remove old key from');
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
    }

    Future<void> openSheet(WidgetTester tester) async {
      await scrollToRevoke(tester);
      await tester.tap(find.text('Remove old key from 1 host'));
      await tester.pumpAndSettle();
    }

    FilledButton confirmButton(WidgetTester tester) => tester.widget(
      find.ancestor(
        of: find.text('Confirm'),
        matching: find.byType(FilledButton),
      ),
    );

    testWidgets('only verified hosts are listed; the sheet asks for the old '
        'label, then presence, then one host is sent', (tester) async {
      await importAndCheck(tester);
      // The old phone could not add the key to the read-only host; the user
      // added it by hand, then checked it here.
      final checkRo = find.descendant(
        of: find.byKey(const ValueKey('handoff-verify-ro')),
        matching: find.text('Check now'),
      );
      await tester.ensureVisible(checkRo);
      await tester.pumpAndSettle();
      await tester.tap(checkRo);
      await settle(tester);
      await scrollToRevoke(tester);
      expect(revokeRow('web'), findsOneWidget);
      expect(revokeRow('ro'), findsOneWidget);
      // Not verified: never offered.
      expect(revokeRow('db'), findsNothing);
      // The read-only host is listed but never selected.
      expect(
        find.descendant(
          of: revokeRow('ro'),
          matching: find.text('Read-only host. Remove the old key by hand.'),
        ),
        findsOneWidget,
      );
      expect(pool.execCalls, isEmpty);

      await openSheet(tester);
      expect(find.text("Remove the old phone's key from web?"), findsOneWidget);
      expect(find.textContaining('Pixel 7a', findRichText: true), findsWidgets);
      await tester.enterText(find.byType(TextField), 'Pixel 7');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNull);
      expect(signer.calls, 0);

      await tester.enterText(find.byType(TextField), 'Pixel 7a');
      await tester.pump();
      expect(confirmButton(tester).onPressed, isNotNull);
      await tester.tap(find.text('Confirm'));
      await settle(tester);

      expect(signer.calls, 1);
      expect(pool.events, ['presence', 'execute:web']);
      expect(pool.execCalls.map((c) => c.host.id), ['web']);
      expect(
        find.descendant(of: revokeRow('web'), matching: _pill('Removed')),
        findsOneWidget,
      );
      final rows = (await tester.runAsync(phone.log.list))!
          .where((r) => r.action == 'revoke')
          .map((r) => '${r.hostId}:${r.result}')
          .toList();
      expect(rows, ['web:revoked']);
    });

    testWidgets('a refused presence prompt sends nothing', (tester) async {
      signer.refuse = true;
      await importAndCheck(tester);
      await openSheet(tester);
      await tester.enterText(find.byType(TextField), 'Pixel 7a');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await settle(tester);
      expect(signer.calls, 1);
      expect(pool.execCalls, isEmpty);
      expect(find.text('Not confirmed. Nothing was sent.'), findsOneWidget);
    });

    testWidgets('Cancel on the sheet asks nothing and sends nothing', (
      tester,
    ) async {
      await importAndCheck(tester);
      await openSheet(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(signer.calls, 0);
      expect(pool.execCalls, isEmpty);
    });

    testWidgets('nothing to revoke until a host is verified', (tester) async {
      pool.behaviour = (_) async => throw SSHAuthFailError('denied');
      final bytes = await sealed(
        tester,
        records: [hostRecord('web')],
        rollout: {'web': RolloutResult.added},
      );
      await pumpApp(tester);
      await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      await tester.tap(find.text('Import'));
      await settle(tester, 12);
      expect(revokeRow('web'), findsNothing);
      expect(find.textContaining('Remove old key from'), findsNothing);
    });
  });
  group('leaving after import (final fix wave)', () {
    Future<void> importOne(WidgetTester tester, {VaultStore? vault}) async {
      final bytes = await sealed(
        tester,
        records: [hostRecord('web')],
        rollout: {'web': RolloutResult.added},
      );
      await pumpApp(tester, vault: vault);
      await openScreen(tester, IncomingHandoffFile.fromBytes(bytes));
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      await tester.tap(find.text('Import'));
      await settle(tester, 12);
    }

    const sheetCopy =
        "If you leave now, you can't remove the old phone's key here later. "
        "You'd have to remove it from each host by hand.";

    testWidgets('back with the old key still on a verified host asks first; '
        'Stay keeps the screen', (tester) async {
      await importOne(tester);
      expect(
        find.text('Remove the old key before you leave this screen.'),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(sheetCopy), findsOneWidget);
      await tester.tap(find.text('Stay'));
      await tester.pumpAndSettle();
      expect(find.text(sheetCopy), findsNothing);
      expect(find.byType(HandoffImportScreen), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Leave anyway'));
      await tester.pumpAndSettle();
      expect(find.byType(HandoffImportScreen), findsNothing);
    });

    testWidgets('once the old key is removed, back just leaves', (
      tester,
    ) async {
      await importOne(tester);
      final button = find.text('Remove old key from 1 host');
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Pixel 7a');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await settle(tester);
      expect(pool.execCalls, hasLength(1));
      expect(
        find.text('Remove the old key before you leave this screen.'),
        findsNothing,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text(sheetCopy), findsNothing);
      expect(find.byType(HandoffImportScreen), findsNothing);
    });

    testWidgets('a changed host key on revoke shows Details, not a retry', (
      tester,
    ) async {
      pool.revoke = (_) async => throw HostKeyMismatchException(
        hostId: 'web',
        pinnedFingerprint: 'SHA256:pinned',
        seenFingerprint: 'SHA256:seen',
        algorithm: 'ssh-ed25519',
      );
      await importOne(tester);
      final button = find.text('Remove old key from 1 host');
      await tester.scrollUntilVisible(
        button,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Pixel 7a');
      await tester.pump();
      await tester.tap(find.text('Confirm'));
      await settle(tester);
      final row = find.byKey(const ValueKey('handoff-revoke-web'));
      expect(
        find.descendant(
          of: row,
          matching: find.text(
            'The host key changed. Check it before you remove anything.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(of: row, matching: find.text('Remove from this host')),
        findsNothing,
      );
      final details = find.descendant(of: row, matching: find.text('Details'));
      await tester.ensureVisible(details);
      await tester.pumpAndSettle();
      await tester.tap(details);
      await tester.pumpAndSettle();
      expect(find.byType(HostKeyMismatchScreen), findsOneWidget);
    });

    testWidgets('a failed write after the session is used up offers a new '
        'setup and no Import', (tester) async {
      await importOne(tester, vault: FailingApplyVault(phone));
      expect(
        find.text('Could not import. Start a new setup on this phone.'),
        findsOneWidget,
      );
      expect(find.text('Start a new setup'), findsOneWidget);
      final import = tester.widget<KelolaPrimaryButton>(
        find.ancestor(
          of: find.text('Import'),
          matching: find.byType(KelolaPrimaryButton),
        ),
      );
      expect(import.onTap, isNull);
    });
  });
}
