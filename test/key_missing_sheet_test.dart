import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/device/device_label.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/widget/home_widget_bridge.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/widget/home_widget_snapshot.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/new_phone_qr_screen.dart';
import 'package:kelola/providers.dart';

/// M60.2 Task 9: a host that last accepted another phone's key gets the
/// "Trusts another key" badge; both key sheets offer the handoff action.
void main() {
  late KelolaDatabase db;
  late HostRepository repo;

  final ownBlob = OpensshEcdsaP256.publicBlobFromPoint(
    Uint8List.fromList([0x04, ...List.generate(64, (i) => (i * 7 + 1) & 0xff)]),
  );
  final ownFp = OpensshEcdsaP256.fingerprintSha256(ownBlob);

  setUp(() {
    db = KelolaDatabase.memory();
    repo = HostRepository(db);
  });

  Future<void> pumpHosts(
    WidgetTester tester, {
    KeyPresence presence = KeyPresence.present,
  }) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await repo.saveDeviceKey(
      blobB64: base64Encode(ownBlob),
      backend: 'strongbox',
    );
    final signer = _PresenceSigner(presence);
    final now = DateTime.utc(2026, 12, 22, 9);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          hardwareSignerProvider.overrideWithValue(signer),
          sessionPoolProvider.overrideWithValue(
            _NoSshPool(repository: repo, signer: signer),
          ),
          homeWidgetBridgeProvider.overrideWithValue(const _NoopWidgetBridge()),
          enrollmentProvider.overrideWith(() => _ReadyEnrollment(ownBlob)),
          handoffSessionStoreProvider.overrideWithValue(
            HandoffSessionStore(MemorySecretStore(), now: () => now),
          ),
          deviceLabelSourceProvider.overrideWithValue(const _FakeLabel()),
          handoffClockProvider.overrideWithValue(() => now),
        ],
        child: const KelolaApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> settleDispose(WidgetTester tester) async {
    await db.close();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  Future<Host> addHost({String? trustedKeyFp}) async {
    final host = await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    if (trustedKeyFp != null) {
      await repo.setTrustedKeyFp(host.id, trustedKeyFp);
    }
    return host;
  }

  group('Trusts another key badge', () {
    testWidgets('shown when the host last accepted another key', (
      tester,
    ) async {
      await addHost(trustedKeyFp: 'SHA256:anotherPhoneKey');
      await pumpHosts(tester);

      expect(find.text('edge'), findsOneWidget);
      expect(find.text('TRUSTS ANOTHER KEY'), findsOneWidget);
      await settleDispose(tester);
    });

    testWidgets('hidden when the host has no recorded key', (tester) async {
      await addHost();
      await pumpHosts(tester);

      expect(find.text('edge'), findsOneWidget);
      expect(find.text('TRUSTS ANOTHER KEY'), findsNothing);
      await settleDispose(tester);
    });

    testWidgets('hidden when the host trusts this phone', (tester) async {
      await addHost(trustedKeyFp: ownFp);
      await pumpHosts(tester);

      expect(find.text('edge'), findsOneWidget);
      expect(find.text('TRUSTS ANOTHER KEY'), findsNothing);
      await settleDispose(tester);
    });

    testWidgets('the key-missing badge wins over it', (tester) async {
      await addHost(trustedKeyFp: 'SHA256:anotherPhoneKey');
      await pumpHosts(tester, presence: KeyPresence.missing);

      expect(find.text('KEY NOT ON THIS DEVICE'), findsOneWidget);
      expect(find.text('TRUSTS ANOTHER KEY'), findsNothing);
      await settleDispose(tester);
    });
  });

  group('sheet actions', () {
    testWidgets('Trusts another key sheet shows both actions', (tester) async {
      await addHost(trustedKeyFp: 'SHA256:anotherPhoneKey');
      await pumpHosts(tester);

      await tester.tap(find.text('TRUSTS ANOTHER KEY'));
      await tester.pumpAndSettle();

      expect(find.text('Trusts another key'), findsOneWidget);
      expect(find.text("Add this phone's key"), findsOneWidget);
      expect(find.text('Set up from my old phone'), findsOneWidget);
      await settleDispose(tester);
    });

    testWidgets('Set up from my old phone opens the QR screen', (tester) async {
      await addHost(trustedKeyFp: 'SHA256:anotherPhoneKey');
      await pumpHosts(tester);

      await tester.tap(find.text('TRUSTS ANOTHER KEY'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Set up from my old phone'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }

      expect(find.byType(NewPhoneQrScreen), findsOneWidget);
      await settleDispose(tester);
    });

    testWidgets("Add this phone's key starts the password key install", (
      tester,
    ) async {
      await addHost(trustedKeyFp: 'SHA256:anotherPhoneKey');
      await pumpHosts(tester);

      await tester.tap(find.text('TRUSTS ANOTHER KEY'));
      await tester.pumpAndSettle();
      await tester.tap(find.text("Add this phone's key"));
      await tester.pumpAndSettle();

      expect(find.text('Install with password'), findsOneWidget);
      await settleDispose(tester);
    });

    testWidgets('key-missing sheet also offers Set up from my old phone', (
      tester,
    ) async {
      await addHost();
      await pumpHosts(tester, presence: KeyPresence.missing);

      await tester.tap(find.text('KEY NOT ON THIS DEVICE'));
      await tester.pumpAndSettle();

      expect(find.text('Enroll a new key'), findsOneWidget);
      expect(find.text('Set up from my old phone'), findsOneWidget);

      await tester.tap(find.text('Set up from my old phone'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      expect(find.byType(NewPhoneQrScreen), findsOneWidget);
      await settleDispose(tester);
    });
  });
}

class _ReadyEnrollment extends EnrollmentController {
  _ReadyEnrollment(this.blob);

  final Uint8List blob;

  @override
  EnrollmentState build() =>
      EnrollmentState(publicBlob: blob, backendLabel: 'strongbox');

  @override
  Future<void> ensureKey() async {}

  @override
  Future<void> regenerateKey() async {}
}

class _FakeLabel extends DeviceLabelSource {
  const _FakeLabel();

  @override
  Future<String> load() async => 'Pixel 9';
}

class _PresenceSigner implements HardwareSigner, KeyPresenceSource {
  _PresenceSigner(this.presence);

  final KeyPresence presence;

  @override
  Future<KeyPresence> keyPresence(String alias) async => presence;

  @override
  Future<bool> keyExists(String alias) async => presence != KeyPresence.missing;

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

class _NoSshPool extends SshSessionPool {
  _NoSshPool({required super.repository, required super.signer})
    : super(
        hostKeys: HostKeyPolicy(repository),
        publicBlob: () => Uint8List(0),
      );

  @override
  Future<T> execute<T>(
    Host host,
    Probe<T> probe, {
    HostFacts? facts,
    UnknownHostKeyHandler? onUnknownHostKey,
    void Function(int done, int? total)? onProgress,
    TransferCancel? cancel,
    ProbeScope scope = ProbeScope.host,
    List<int>? stdinBytes,
  }) async {
    throw StateError('this test must not open SSH');
  }
}

class _NoopWidgetBridge implements HomeWidgetBridge {
  const _NoopWidgetBridge();

  @override
  Future<void> write(HomeWidgetSnapshot snap) async {}
}
