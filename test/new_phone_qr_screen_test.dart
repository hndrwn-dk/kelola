import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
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

  Future<void> pumpScreen(WidgetTester tester) async {
    // A phone-sized view, so the whole screen is built.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    final db = KelolaDatabase.memory();
    addTearDown(db.close);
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
          enrollmentProvider.overrideWith(_ReadyEnrollment.new),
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

  testWidgets('Copy as text gives the QR string, which the old phone parses', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final raw = await copyQr(tester);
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

  testWidgets('the QR timestamp refreshes every 10 min, the code stays', (
    tester,
  ) async {
    await pumpScreen(tester);
    final s = (await store.current())!;
    final code = handoffVerificationCode(_ownBlob, s.ephPublic, s.n);
    final before = await copyQr(tester);

    now = now.add(kHandoffQrRefresh);
    await tester.pump(const Duration(seconds: 1));

    final after = await copyQr(tester);
    expect(after, isNot(before));
    final p = parseHandoffQr(after, now: now, ownPkKeyPart: _otherKeyPart);
    expect(p.ts, now.millisecondsSinceEpoch ~/ 1000);
    expect(p.n, s.n);
    expect(find.text(code), findsOneWidget);
    expect(find.textContaining('50:00'), findsOneWidget);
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

  testWidgets('PR A: no Import text on the screen', (tester) async {
    await pumpScreen(tester);
    expect(
      find.textContaining(RegExp('import', caseSensitive: false)),
      findsNothing,
    );
    final src = File('lib/presentation/handoff/new_phone_qr_screen.dart')
        .readAsStringSync()
        .replaceAll(
          RegExp(r'''^\s*import\s+['"][^'"]*['"];''', multiLine: true),
          '',
        );
    expect(src.contains(RegExp('import', caseSensitive: false)), isFalse);
  });
}

class _ReadyEnrollment extends EnrollmentController {
  @override
  EnrollmentState build() =>
      EnrollmentState(publicBlob: _ownBlob, backendLabel: 'tee');
}

class _FakeLabel extends DeviceLabelSource {
  const _FakeLabel();

  @override
  Future<String> load() async => 'Pixel 9';
}
