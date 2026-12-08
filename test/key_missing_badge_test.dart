import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/widget/home_widget_bridge.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/widget/home_widget_snapshot.dart';
import 'package:kelola/presentation/screens/enrollment_screen.dart';
import 'package:kelola/presentation/screens/hosts_screen.dart';
import 'package:kelola/providers.dart';

/// M60.1 host list: a host whose key is not on this phone gets a
/// non-blocking badge with one action, Enroll a new key.
void main() {
  late KelolaDatabase db;
  late HostRepository repo;

  setUp(() {
    db = KelolaDatabase.memory();
    repo = HostRepository(db);
  });

  late _NoSshPool pool;

  Future<void> pumpHosts(
    WidgetTester tester, {
    required KeyPresence presence,
    required _RecordingEnrollment enrollment,
  }) async {
    final signer = _PresenceSigner(presence);
    pool = _NoSshPool(repository: repo, signer: signer);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          hardwareSignerProvider.overrideWithValue(signer),
          sessionPoolProvider.overrideWithValue(pool),
          homeWidgetBridgeProvider.overrideWithValue(const _NoopWidgetBridge()),
          enrollmentProvider.overrideWith(() => enrollment),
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

  testWidgets('missing key shows the badge; the host row stays usable',
      (tester) async {
    await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
    await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    final enrollment = _RecordingEnrollment();
    await pumpHosts(
      tester,
      presence: KeyPresence.missing,
      enrollment: enrollment,
    );

    expect(find.byType(HostsScreen), findsOneWidget);
    expect(find.text('edge'), findsOneWidget);
    expect(find.text('KEY NOT ON THIS DEVICE'), findsOneWidget);
    await settleDispose(tester);
  });

  testWidgets('badge action enrolls a new key and opens QR enrollment',
      (tester) async {
    await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
    final host = await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    final enrollment = _RecordingEnrollment();
    await pumpHosts(
      tester,
      presence: KeyPresence.missing,
      enrollment: enrollment,
    );

    await tester.tap(find.text('KEY NOT ON THIS DEVICE'));
    await tester.pumpAndSettle();

    expect(find.text('Key not on this device'), findsOneWidget);
    expect(find.text('Enroll a new key'), findsOneWidget);

    await tester.tap(find.text('Enroll a new key'));
    await tester.pumpAndSettle();

    expect(enrollment.regenerated, 1);
    final screen = tester.widget<EnrollmentScreen>(
      find.byType(EnrollmentScreen),
    );
    expect(screen.hostId, host.id);
    await settleDispose(tester);
  });

  testWidgets('invalidated key: sheet names the biometric change',
      (tester) async {
    await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    await pumpHosts(
      tester,
      presence: KeyPresence.invalidated,
      enrollment: _RecordingEnrollment(),
    );

    await tester.tap(find.text('KEY NOT ON THIS DEVICE'));
    await tester.pumpAndSettle();

    expect(find.text('Key invalidated by biometric change'), findsOneWidget);
    await settleDispose(tester);
  });

  testWidgets('a key that failed to sign gets the badge too', (tester) async {
    // iOS reports an invalidated key as present until it signs.
    final host = await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    await pumpHosts(
      tester,
      presence: KeyPresence.present,
      enrollment: _RecordingEnrollment(),
    );
    expect(find.text('KEY NOT ON THIS DEVICE'), findsNothing);

    pool.noteKeyFailure(host.keyAlias, KeyMissingReason.invalidated);
    await tester.pumpAndSettle();

    expect(find.text('KEY NOT ON THIS DEVICE'), findsOneWidget);
    await tester.tap(find.text('KEY NOT ON THIS DEVICE'));
    await tester.pumpAndSettle();
    expect(find.text('Key invalidated by biometric change'), findsOneWidget);
    await settleDispose(tester);
  });

  testWidgets('a failed new key shows an error with retry, no enrollment',
      (tester) async {
    await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
    await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    final enrollment = _RecordingEnrollment(failTimes: 1);
    await pumpHosts(
      tester,
      presence: KeyPresence.missing,
      enrollment: enrollment,
    );

    await tester.tap(find.text('KEY NOT ON THIS DEVICE'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enroll a new key'));
    await tester.pumpAndSettle();

    expect(find.text('Could not make a new key.'), findsOneWidget);
    expect(find.byType(EnrollmentScreen), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(enrollment.regenerated, 2);
    expect(find.byType(EnrollmentScreen), findsOneWidget);
    await settleDispose(tester);
  });

  testWidgets('present key: no badge', (tester) async {
    await repo.saveDeviceKey(blobB64: 'AAAA', backend: 'strongbox');
    await repo.insert(
      alias: 'edge',
      address: '10.0.0.2',
      port: 22,
      username: 'ops',
    );
    await pumpHosts(
      tester,
      presence: KeyPresence.present,
      enrollment: _RecordingEnrollment(),
    );

    expect(find.text('edge'), findsOneWidget);
    expect(find.text('KEY NOT ON THIS DEVICE'), findsNothing);
    await settleDispose(tester);
  });
}

class _RecordingEnrollment extends EnrollmentController {
  _RecordingEnrollment({this.failTimes = 0});

  int failTimes;
  int regenerated = 0;

  @override
  EnrollmentState build() {
    return EnrollmentState(publicBlob: Uint8List.fromList(List.filled(64, 1)));
  }

  @override
  Future<void> ensureKey() async {}

  @override
  Future<void> regenerateKey() async {
    regenerated++;
    if (failTimes > 0) {
      failTimes--;
      throw StateError('generate_failed');
    }
  }
}

class _PresenceSigner implements HardwareSigner, KeyPresenceSource {
  _PresenceSigner(this.presence);

  final KeyPresence presence;

  @override
  Future<KeyPresence> keyPresence(String alias) async => presence;

  @override
  Future<bool> keyExists(String alias) async =>
      presence != KeyPresence.missing;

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
