import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/device/device_label.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/new_phone_qr_screen.dart';
import 'package:kelola/providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

Uint8List _p256Blob([int seed = 7]) => OpensshEcdsaP256.publicBlobFromPoint(
  Uint8List.fromList([
    0x04,
    ...List.generate(64, (i) => (i * seed + 1) & 0xff),
  ]),
);

final _ownBlob = _p256Blob();
final _otherKeyPart = 'ecdsa-sha2-nistp256 ${base64Encode(_p256Blob(3))}';

void main() {
  late MemorySecretStore secrets;
  late DateTime now;
  late HandoffSessionStore store;
  late List<String> clipboard;

  setUp(() {
    secrets = MemorySecretStore();
    now = DateTime.utc(2026, 12, 22, 9);
    store = HandoffSessionStore(secrets, now: () => now);
    clipboard = [];
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    String backend = 'tee',
    EnrollmentController Function()? enrollment,
  }) async {
    // A phone-sized view (1080 x 2640, a tall phone), so the whole screen
    // is built and on screen.
    tester.view.physicalSize = const Size(1080, 2640);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = KelolaDatabase.memory();
    addTearDown(db.close);
    await tester.runAsync(
      () =>
          HostRepository(db)
              .saveDeviceKey(blobB64: base64Encode(_ownBlob), backend: backend),
    );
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
          databaseProvider.overrideWithValue(db),
          enrollmentProvider.overrideWith(enrollment ?? _ReadyEnrollment.new),
          handoffSessionStoreProvider.overrideWithValue(store),
          deviceLabelSourceProvider.overrideWithValue(const _FakeLabel()),
          handoffClockProvider.overrideWithValue(() => now),
        ],
        child: const KelolaApp(home: NewPhoneQrScreen()),
      ),
    );
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }

  Future<String> copyQr(WidgetTester tester) async {
    await tester.tap(find.text('Copy as text'));
    await tester.pump();
    return clipboard.last;
  }

  testWidgets('shows the QR and the verification code in large mono', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = await store.current();
    expect(s, isNotNull);
    expect(s!.label, 'Pixel 9');
    final code = handoffVerificationCode(_ownBlob, s.ephPublic, s.n);
    expect(code, matches(RegExp(r'^[A-Z2-7]{4}-[A-Z2-7]{4}$')));
    final codeText = tester.widget<Text>(find.text(code));
    expect(codeText.style?.fontFamily, 'IBMPlexMono');
    expect(codeText.style!.fontSize!, greaterThanOrEqualTo(24));
    final qr = tester.widget<QrImageView>(find.byType(QrImageView));
    expect(qr.errorCorrectionLevel, QrErrorCorrectLevel.M);
    expect(find.text('Waiting for your old phone'), findsOneWidget);
    expect(find.text('Start again'), findsOneWidget);
    expect(find.text('Copy as text'), findsOneWidget);
    // Countdown to the 60 min expiry.
    expect(find.textContaining('60:00'), findsOneWidget);
  });

  testWidgets('shows the extended code for pasted text below the code', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final code = handoffVerificationCode(_ownBlob, s.ephPublic, s.n);
    final extended = handoffExtendedVerificationCode(
      _ownBlob,
      s.ephPublic,
      s.n,
    );
    expect(extended, matches(RegExp(r'^([A-Z2-7]{4}-){3}[A-Z2-7]{4}$')));
    expect(extended, startsWith(code));
    expect(find.text('For pasted text'), findsOneWidget);
    final codeText = tester.widget<Text>(find.text(code));
    final extendedText = tester.widget<Text>(find.text(extended));
    expect(extendedText.style?.fontFamily, 'IBMPlexMono');
    expect(extendedText.style!.fontSize!, lessThan(codeText.style!.fontSize!));
    // Below the headline code.
    expect(
      tester.getTopLeft(find.text(extended)).dy,
      greaterThan(tester.getTopLeft(find.text(code)).dy),
    );
  });

  testWidgets('Copy as text gives the QR string, which the old phone parses', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final raw = await copyQr(tester);
    // The copy names a direct channel, not any messaging app.
    expect(find.textContaining('Nearby Share or Quick Share'), findsOneWidget);
    final p = parseHandoffQr(raw, now: now, ownPkKeyPart: _otherKeyPart);
    expect(p.pk, 'ecdsa-sha2-nistp256 ${base64Encode(_ownBlob)}');
    expect(p.x, s.ephPublic);
    expect(p.n, s.n);
    expect(p.label, 'Pixel 9');
    expect(
      handoffVerificationCode(_ownBlob, p.x, p.n),
      handoffVerificationCode(_ownBlob, s.ephPublic, s.n),
    );
  });

  testWidgets('re-reads a live session instead of making a new one', (
    tester,
  ) async {
    final existing = await store.start('Old label');
    now = now.add(const Duration(minutes: 20));
    await pumpScreen(tester);
    final code = handoffVerificationCode(
      _ownBlob,
      existing.ephPublic,
      existing.n,
    );
    expect(find.text(code), findsOneWidget);
    expect(find.textContaining('40:00'), findsOneWidget);
  });

  testWidgets('Start again makes a new session and the screen shows it', (
    tester,
  ) async {
    await pumpScreen(tester);
    final first = (await store.current())!;
    final firstCode = handoffVerificationCode(
      _ownBlob,
      first.ephPublic,
      first.n,
    );
    expect(find.text(firstCode), findsOneWidget);
    now = now.add(const Duration(minutes: 5));

    await tester.tap(find.text('Start again'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }

    final second = (await store.current())!;
    expect(second.n, isNot(first.n));
    final secondCode = handoffVerificationCode(
      _ownBlob,
      second.ephPublic,
      second.n,
    );
    expect(find.text(firstCode), findsNothing);
    expect(find.text(secondCode), findsOneWidget);
    expect(find.textContaining('60:00'), findsOneWidget);
    final p = parseHandoffQr(
      await copyQr(tester),
      now: now,
      ownPkKeyPart: _otherKeyPart,
    );
    expect(p.n, second.n);
  });

  testWidgets('the QR timestamp refreshes every 5 min, the code stays', (
    tester,
  ) async {
    expect(kHandoffQrRefresh, const Duration(minutes: 5));
    await pumpScreen(tester);
    final s = (await store.current())!;
    final code = handoffVerificationCode(_ownBlob, s.ephPublic, s.n);
    final before = await copyQr(tester);

    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 1));

    final after = await copyQr(tester);
    expect(after, isNot(before));
    final p0 = parseHandoffQr(
      before,
      now: now.subtract(const Duration(minutes: 5)),
      ownPkKeyPart: _otherKeyPart,
    );
    final p = parseHandoffQr(after, now: now, ownPkKeyPart: _otherKeyPart);
    expect(p.ts, now.millisecondsSinceEpoch ~/ 1000);
    expect(p.ts - p0.ts, 300);
    // Only ts moved: same key, x, n and label, so the same code.
    expect(p.pk, p0.pk);
    expect(p.x, p0.x);
    expect(p.x, s.ephPublic);
    expect(p.n, s.n);
    expect(p.label, p0.label);
    expect(find.text(code), findsOneWidget);
    expect(find.textContaining('55:00'), findsOneWidget);
  });

  testWidgets('after 60 min the QR goes and Start again brings a new one', (
    tester,
  ) async {
    await pumpScreen(tester);
    now = now.add(const Duration(minutes: 60, seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Copy as text'), findsNothing);
    expect(find.textContaining('expired'), findsOneWidget);

    await tester.tap(find.text('Start again'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(find.byType(QrImageView), findsOneWidget);
    expect(await store.current(), isNotNull);
  });

  testWidgets('when the countdown runs out the stored session is deleted', (
    tester,
  ) async {
    await pumpScreen(tester);
    expect(await secrets.read(kHandoffSessionStorageKey), isNotNull);
    now = now.add(const Duration(minutes: 60, seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.textContaining('expired'), findsOneWidget);
    // Read storage directly: current() would delete it on its own.
    expect(await secrets.read(kHandoffSessionStorageKey), isNull);
  });

  testWidgets('a setup failure shows plain copy, not the raw error', (
    tester,
  ) async {
    await pumpScreen(tester, enrollment: _BrokenEnrollment.new);
    expect(
      find.text('Could not set up this phone for the move. Try again.'),
      findsOneWidget,
    );
    expect(find.textContaining('PlatformException'), findsNothing);
    expect(find.textContaining('keystore-secret-detail'), findsNothing);
  });

  testWidgets('PR B: the screen offers Import file', (tester) async {
    await pumpScreen(tester);
    expect(find.text('Import file'), findsOneWidget);
    // It only opens the picked file on the import screen; nothing on this
    // screen imports.
    final src = File('lib/presentation/handoff/new_phone_qr_screen.dart')
        .readAsStringSync();
    expect(src, contains('HandoffImportScreen.route('));
    expect(src, isNot(contains('importNow(')));
    expect(src, isNot(contains('applyPlan(')));
  });

  testWidgets('backend tee: no StrongBox text, says TEE', (tester) async {
    await pumpScreen(tester, backend: 'tee');
    expect(find.text('Key stored in TEE'), findsOneWidget);
    expect(find.textContaining('StrongBox'), findsNothing);
  });

  testWidgets('backend strongbox: says StrongBox', (tester) async {
    await pumpScreen(tester, backend: 'strongbox');
    expect(find.text('Key stored in StrongBox'), findsOneWidget);
  });

  testWidgets('the label field defaults to the device model and edits d only', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final code = handoffVerificationCode(_ownBlob, s.ephPublic, s.n);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Pixel 9',
    );
    final before = parseHandoffQr(
      await copyQr(tester),
      now: now,
      ownPkKeyPart: _otherKeyPart,
    );
    expect(before.label, 'Pixel 9');

    await tester.enterText(find.byType(TextField), 'Work <phone>!');
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    final after = parseHandoffQr(
      await copyQr(tester),
      now: now,
      ownPkKeyPart: _otherKeyPart,
    );
    expect(after.label, 'Work phone');
    expect(after.x, before.x);
    expect(after.n, before.n);
    expect(find.text(code), findsOneWidget);
    // Stored in the session, so a reopened screen keeps it.
    final stored = (await store.current())!;
    expect(stored.label, 'Work phone');
    expect(stored.n, s.n);

    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Work phone',
    );
  });

  testWidgets('Start again keeps the edited label', (tester) async {
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextField), 'Work phone');
    await tester.pump();
    await tester.tap(find.text('Start again'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect((await store.current())!.label, 'Work phone');
  });

  testWidgets('once a file uses the session, the QR goes and it says so', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    // What a successful import does with this screen still open.
    expect(await store.takeIf(s.n), isTrue);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(QrImageView), findsNothing);
    expect(find.text('Waiting for your old phone'), findsNothing);
    expect(find.text('Copy as text'), findsNothing);
    expect(find.textContaining('Expires in'), findsNothing);
    expect(find.text('This code was used'), findsOneWidget);

    await tester.tap(find.text('Start again'));
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    expect(find.byType(QrImageView), findsOneWidget);
    final fresh = await store.current();
    expect(fresh, isNotNull);
    expect(fresh!.n, isNot(s.n));
  });

  testWidgets('a take for another session leaves the QR showing', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final other = Uint8List.fromList(List.filled(16, 9));
    expect(await store.takeIf(other), isFalse);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('This code was used'), findsNothing);
    expect((await store.current())!.n, s.n);
  });
}

class _ReadyEnrollment extends EnrollmentController {
  @override
  EnrollmentState build() =>
      EnrollmentState(publicBlob: _ownBlob, backendLabel: 'tee');
}

class _BrokenEnrollment extends EnrollmentController {
  @override
  EnrollmentState build() => const EnrollmentState();

  @override
  Future<void> ensureKey() async {
    throw PlatformException(code: 'E', message: 'keystore-secret-detail');
  }
}

class _FakeLabel extends DeviceLabelSource {
  const _FakeLabel();

  @override
  Future<String> load() async => 'Pixel 9';
}
