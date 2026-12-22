import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart' show KelolaType;
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/db/tunnel_repository.dart';
import 'package:kelola/data/device/device_label.dart';
import 'package:kelola/data/fleet/fleet_probe_selection_store.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/handoff_share.dart';
import 'package:kelola/data/handoff/rollout_runner.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/vault/vault_store.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/handoff/handoff_bundle.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/verification_code.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/handoff_host_select_screen.dart';
import 'package:kelola/presentation/handoff/handoff_qr_source.dart';
import 'package:kelola/presentation/handoff/handoff_rollout_screen.dart';
import 'package:kelola/presentation/handoff/old_phone_handoff.dart';
import 'package:kelola/presentation/handoff/old_phone_scan_screen.dart';
import 'package:kelola/providers.dart';
import 'package:share_plus/share_plus.dart' show ShareResultStatus;

import 'support/fakes.dart';

Uint8List _blob(int seed) => OpensshEcdsaP256.publicBlobFromPoint(
  Uint8List.fromList([
    0x04,
    ...List.generate(64, (i) => (i * seed + 1) & 0xff),
  ]),
);

/// The old phone (this phone) and the new phone have different keys.
final _oldBlob = _blob(5);
final _newBlob = _blob(3);
final _oldKeyPart = ownKeyPartOf(_oldBlob);
final _newKeyPart = ownKeyPartOf(_newBlob);
final _newFp = OpensshEcdsaP256.fingerprintSha256(_newBlob);

/// Shared order of presence prompts and host calls.
final List<String> _events = [];

class _Signer implements HardwareSigner {
  int presence = 0;
  bool refuse = false;

  @override
  Future<void> confirmPresence({String reason = ''}) async {
    presence++;
    _events.add('presence');
    if (refuse) {
      throw StateError('cancelled');
    }
  }

  @override
  Future<Uint8List> sign(String alias, Uint8List data) =>
      throw StateError('no signing in this test');

  @override
  Future<bool> keyExists(String alias) async => true;

  @override
  Future<HardwareKey> generateKey(String alias) =>
      throw StateError('no key generation in this test');

  @override
  Future<void> deleteKey(String alias) async {}
}

/// Answers each host from [results], or waits on [gates] when one is set.
class _Pool extends SshSessionPool {
  _Pool(HostRepository repo)
    : super(
        repository: repo,
        signer: NoSshSigner(),
        hostKeys: HostKeyPolicy(repo),
        publicBlob: () => Uint8List(8),
      );

  final Map<String, RolloutResult> results = {};
  final Map<String, Completer<RolloutResult>> gates = {};
  final List<String> calls = [];
  final List<String> stdin = [];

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
    calls.add(host.alias);
    _events.add('execute:${host.alias}');
    stdin.add(utf8.decode(stdinBytes ?? const []));
    if (host.readOnly && probe.risk != RiskLevel.read) {
      throw ReadOnlyViolation(probe);
    }
    final gate = gates[host.alias];
    if (gate != null) {
      return await gate.future as T;
    }
    return (results[host.alias] ?? RolloutResult.added) as T;
  }
}

/// Injects QR text in place of the camera.
class _TextQrSource extends HandoffQrSource {
  int builds = 0;
  ValueChanged<String>? _onText;
  VoidCallback? _onUnavailable;

  void emit(String raw) => _onText!(raw);
  void unavailable() => _onUnavailable!();

  @override
  Widget build(
    BuildContext context, {
    required ValueChanged<String> onText,
    required VoidCallback onUnavailable,
  }) {
    builds++;
    _onText = onText;
    _onUnavailable = onUnavailable;
    return const SizedBox(key: Key('fake-camera'), height: 100);
  }
}

/// A log whose insert always fails.
class _BrokenLog extends HandoffEventLog {
  _BrokenLog(super.db);

  @override
  Future<void> record({
    required String role,
    required String peerLabel,
    required String peerKeyFp,
    String? hostId,
    required String action,
    required String result,
    String? errorExcerpt,
  }) async {
    throw StateError('insert failed for $peerKeyFp');
  }
}

class _Sharer extends HandoffFileSharer {
  String? name;
  String? contents;
  HandoffShareOutcome outcome = HandoffShareOutcome.shared;

  @override
  Future<HandoffShareOutcome> share({
    required String fileName,
    required String contents,
  }) async {
    name = fileName;
    this.contents = contents;
    return outcome;
  }
}

class _OldEnrollment extends EnrollmentController {
  @override
  EnrollmentState build() =>
      EnrollmentState(publicBlob: _oldBlob, backendLabel: 'tee');
}

class _Label extends DeviceLabelSource {
  const _Label();

  @override
  Future<String> load() async => 'Old Pixel';
}

void main() {
  late KelolaDatabase db;
  late HostRepository repo;
  late _Pool pool;
  late _Signer signer;
  late _TextQrSource qr;
  late _Sharer sharer;
  late DateTime now;
  late HandoffSession session;
  late String qrText;
  late Map<String, KeyMissingReason> missing;

  setUp(() async {
    _events.clear();
    db = KelolaDatabase.memory();
    repo = HostRepository(db);
    pool = _Pool(repo);
    signer = _Signer();
    qr = _TextQrSource();
    sharer = _Sharer();
    now = DateTime.utc(2026, 12, 22, 9);
    missing = {};
    session = await HandoffSessionStore(
      MemorySecretStore(),
      now: () => now,
    ).start('Pixel 9');
    qrText = buildNewPhoneQr(
      publicBlob: _newBlob,
      session: session,
      now: now,
    ).qr;
  });
  tearDown(() => db.close());

  Future<Host> addHost(
    WidgetTester tester,
    String alias, {
    bool readOnly = false,
    String keyAlias = HostRepository.defaultKeyAlias,
    String? jump,
    List<String> tags = const [],
  }) async {
    return (await tester.runAsync(() async {
      final h = await repo.insert(
        alias: alias,
        address: '10.0.0.${alias.length}',
        port: 22,
        username: 'ops',
        keyAlias: keyAlias,
        jumpHostId: jump,
      );
      if (readOnly) {
        await repo.setReadOnly(h.id, true);
      }
      if (tags.isNotEmpty) {
        await repo.setHostTags(h.id, tags);
      }
      return (await repo.get(h.id))!;
    }))!;
  }

  /// Real time for the database and crypto, then frames.
  Future<void> settle(WidgetTester tester, [int rounds = 8]) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      // Route transitions run on the fake clock.
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  Future<void> pumpApp(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(1080, 4000);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          hostRepositoryProvider.overrideWithValue(repo),
          hardwareSignerProvider.overrideWithValue(signer),
          enrollmentProvider.overrideWith(_OldEnrollment.new),
          sessionPoolProvider.overrideWithValue(pool),
          orphanedKeysProvider.overrideWith((ref) async => missing),
          handoffQrSourceProvider.overrideWithValue(qr),
          handoffFileSharerProvider.overrideWithValue(sharer),
          handoffClockProvider.overrideWithValue(() => now),
          deviceLabelSourceProvider.overrideWithValue(const _Label()),
          vaultStoreProvider.overrideWithValue(
            VaultStore(
              db: db,
              hosts: repo,
              tunnels: TunnelRepository(db),
              selectionOf: () async => FleetProbeSelectionStore.memory(),
            ),
          ),
        ],
        child: KelolaApp(home: home),
      ),
    );
    await settle(tester, 4);
  }

  Future<void> scanToCompare(WidgetTester tester, {String? raw}) async {
    await pumpApp(tester, const OldPhoneScanScreen());
    expect(qr.builds, 0, reason: 'no camera before the user asks to scan');
    await tester.tap(find.text('Scan the QR'));
    await tester.pump();
    expect(qr.builds, greaterThan(0));
    qr.emit(raw ?? qrText);
    await tester.pump();
  }

  Future<void> toSelection(WidgetTester tester) async {
    await scanToCompare(tester);
    await tester.tap(find.text('Codes match'));
    await settle(tester);
  }

  Future<void> continueAndConfirm(WidgetTester tester) async {
    await tester.tap(find.text('Continue'));
    await settle(tester, 4);
    await tester.tap(find.text('Continue').last);
    await settle(tester);
  }

  OldPhoneHandoff newRun() => OldPhoneHandoff(
    ownKeyPart: _oldKeyPart,
    now: () => now,
    log: HandoffEventLog(db),
  );

  group('scan and code gate', () {
    testWidgets('the compare view shows the code computed here', (
      tester,
    ) async {
      await scanToCompare(tester);
      final code = handoffVerificationCode(
        _newBlob,
        session.ephPublic,
        session.n,
      );
      expect(find.text(code), findsOneWidget);
      expect(find.text(_newFp), findsOneWidget);
      expect(find.text('Pixel 9'), findsOneWidget);
      expect(find.text('Codes match'), findsOneWidget);
      expect(find.text('They don\'t match'), findsOneWidget);
      expect(find.text('Choose hosts'), findsNothing);
      expect(pool.calls, isEmpty);
    });

    testWidgets('host selection opens only after Codes match', (tester) async {
      await toSelection(tester);
      expect(find.text('Choose hosts'), findsOneWidget);
    });

    test('the controller refuses the rollout before Codes match', () async {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      final runner = RolloutRunner(pool: pool, log: HandoffEventLog(db));
      final host = Host(
        id: 'h1',
        alias: 'web',
        address: '10.0.0.1',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
      );
      expect(() => run.startRollout(runner, [host]), throwsStateError);
      expect(run.keyLine, throwsStateError);
      expect(
        () => sealBundleForNewPhone(
          run: run,
          records: const [],
          deviceId: 'd',
          ownBlob: _oldBlob,
          oldLabel: 'Old',
          rollout: const {},
          appVersion: '',
          now: now,
        ),
        throwsStateError,
      );
      expect(pool.calls, isEmpty);
      run.confirmCodesMatch(run.scanned!.code);
      await run.startRollout(runner, [host]).toList();
      expect(pool.calls, ['web']);
    });

    test('Codes match must name the code of the scanned QR', () {
      final run = newRun();
      expect(() => run.confirmCodesMatch('AAAA-AAAA'), throwsStateError);
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      expect(() => run.confirmCodesMatch('AAAA-AAAA'), throwsStateError);
      expect(run.codesMatched, isFalse);
      run.confirmCodesMatch(run.scanned!.code);
      expect(run.codesMatched, isTrue);
    });

    testWidgets('a double tap on Codes match opens one host list', (
      tester,
    ) async {
      await scanToCompare(tester);
      // Both taps land before a frame, so the framework's pointer absorbing
      // cannot stop the second one; the screen has to.
      final button = tester.widget<KelolaPrimaryButton>(
        find.widgetWithText(KelolaPrimaryButton, 'Codes match'),
      );
      button.onTap!();
      button.onTap!();
      await settle(tester);
      expect(find.text('Choose hosts'), findsOneWidget);
      // A second route would sit offstage under the first.
      expect(
        find.byType(HandoffHostSelectScreen, skipOffstage: false),
        findsOneWidget,
      );
    });

    test('a failed mismatch log still drops the payload; prints the type',
        () async {
      final printed = <String>[];
      final saved = debugPrint;
      debugPrint = (String? m, {int? wrapWidth}) => printed.add(m ?? '');
      addTearDown(() => debugPrint = saved);
      final run = OldPhoneHandoff(
        ownKeyPart: _oldKeyPart,
        now: () => now,
        log: _BrokenLog(db),
      );
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      await run.rejectCodes();
      expect(run.scanned, isNull);
      expect(printed, hasLength(1));
      expect(printed.single, startsWith('handoff event log write failed: '));
      expect(printed.single, isNot(contains(_newFp)));
    });

    test('a camera scan confirms with the 8-character code only', () {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      final s = run.scanned!;
      expect(s.pasted, isFalse);
      expect(s.compareCode, s.code);
      expect(s.code, matches(RegExp(r'^[A-Z2-7]{4}-[A-Z2-7]{4}$')));
      expect(() => run.confirmCodesMatch(s.extendedCode), throwsStateError);
      expect(run.codesMatched, isFalse);
      run.confirmCodesMatch(s.code);
      expect(run.codesMatched, isTrue);
    });

    test('pasted text refuses the 8-character code', () async {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.paste), isNull);
      final s = run.scanned!;
      expect(s.pasted, isTrue);
      expect(() => run.confirmCodesMatch(s.code), throwsStateError);
      expect(run.codesMatched, isFalse);
      expect(run.requireConfirmed, throwsStateError);
      final runner = RolloutRunner(pool: pool, log: HandoffEventLog(db));
      final host = Host(
        id: 'h1',
        alias: 'web',
        address: '10.0.0.1',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
      );
      expect(() => run.startRollout(runner, [host]), throwsStateError);
      expect(pool.calls, isEmpty);
    });

    test('pasted text confirms with the 16-character code', () async {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.paste), isNull);
      final s = run.scanned!;
      expect(
        s.extendedCode,
        handoffExtendedVerificationCode(_newBlob, session.ephPublic, session.n),
      );
      expect(s.compareCode, s.extendedCode);
      run.confirmCodesMatch(s.extendedCode);
      expect(run.codesMatched, isTrue);
      final runner = RolloutRunner(pool: pool, log: HandoffEventLog(db));
      final host = Host(
        id: 'h1',
        alias: 'web',
        address: '10.0.0.1',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
      );
      await run.startRollout(runner, [host]).toList();
      expect(pool.calls, ['web']);
    });

    test('a pasted QR after a camera scan needs the long code', () {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      run.confirmCodesMatch(run.scanned!.code);
      expect(run.accept(qrText, via: HandoffQrInput.paste), isNull);
      expect(run.codesMatched, isFalse);
      expect(() => run.confirmCodesMatch(run.scanned!.code), throwsStateError);
    });

    test('a new QR drops an earlier Codes match', () {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      run.confirmCodesMatch(run.scanned!.code);
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      expect(run.codesMatched, isFalse);
      expect(run.requireConfirmed, throwsStateError);
    });

    testWidgets('selection and rollout screens refuse an unconfirmed run', (
      tester,
    ) async {
      final run = newRun();
      expect(run.accept(qrText, via: HandoffQrInput.camera), isNull);
      await addHost(tester, 'web');
      await pumpApp(
        tester,
        HandoffHostSelectScreen(run: run, ownBlob: _oldBlob),
      );
      expect(
        find.text('Check the code with the new phone first.'),
        findsOneWidget,
      );
      expect(find.text('Continue'), findsNothing);

      final host = (await tester.runAsync(repo.list))!.single;
      await pumpApp(
        tester,
        HandoffRolloutScreen(
          run: run,
          hosts: [host],
          ownBlob: _oldBlob,
          oldLabel: 'Old',
        ),
      );
      expect(
        find.text('Check the code with the new phone first.'),
        findsOneWidget,
      );
      expect(find.text('Send to new phone'), findsNothing);
      expect(pool.calls, isEmpty);
    });

    testWidgets('They don\'t match clears the payload and logs it', (
      tester,
    ) async {
      await scanToCompare(tester);
      await tester.tap(find.text('They don\'t match'));
      await settle(tester);
      final code = handoffVerificationCode(
        _newBlob,
        session.ephPublic,
        session.n,
      );
      expect(find.text(code), findsNothing);
      expect(find.text('Codes match'), findsNothing);
      expect(find.text('Scan the QR'), findsOneWidget);
      final rows = (await tester.runAsync(HandoffEventLog(db).list))!;
      expect(rows, hasLength(1));
      expect(rows.single.action, 'rollout');
      expect(rows.single.result, 'codeMismatch');
      expect(rows.single.hostId, isNull);
      expect(rows.single.peerKeyFp, _newFp);
      expect(pool.calls, isEmpty);
    });

    testWidgets('no camera falls back to pasting, which trims the text', (
      tester,
    ) async {
      await pumpApp(tester, const OldPhoneScanScreen());
      await tester.tap(find.text('Scan the QR'));
      await tester.pump();
      qr.unavailable();
      await tester.pump();
      expect(find.byKey(const Key('fake-camera')), findsNothing);
      expect(find.textContaining('camera is not available'), findsOneWidget);
      // The fallback names a direct channel, not any messaging app.
      expect(
        find.textContaining('Nearby Share or Quick Share'),
        findsOneWidget,
      );
      await tester.enterText(find.byType(TextField), '  $qrText\n');
      await tester.tap(find.text('Check'));
      await tester.pump();
      expect(find.text('Codes match'), findsOneWidget);
    });

    testWidgets('pasted text shows the 16-character code to compare', (
      tester,
    ) async {
      await pumpApp(tester, const OldPhoneScanScreen());
      await tester.tap(find.text('Paste the QR text'));
      await tester.pump();
      await tester.enterText(find.byType(TextField), qrText);
      await tester.tap(find.text('Check'));
      await tester.pump();
      final long = handoffExtendedVerificationCode(
        _newBlob,
        session.ephPublic,
        session.n,
      );
      final short = handoffVerificationCode(
        _newBlob,
        session.ephPublic,
        session.n,
      );
      expect(find.text(long), findsOneWidget);
      expect(find.text(short), findsNothing);
      expect(find.text('CODE FOR PASTED TEXT'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(long)).style?.fontFamily,
        KelolaType.mono(color: Colors.white).fontFamily,
      );
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      expect(find.text('Choose hosts'), findsOneWidget);
    });

    testWidgets('a camera scan shows the 8-character code only', (
      tester,
    ) async {
      await scanToCompare(tester);
      final long = handoffExtendedVerificationCode(
        _newBlob,
        session.ephPublic,
        session.n,
      );
      expect(find.text(long), findsNothing);
      expect(find.text('CODE FOR PASTED TEXT'), findsNothing);
    });
  });

  group('refused QR copy', () {
    String encode({
      int v = 1,
      String? pk,
      Uint8List? x,
      Uint8List? n,
      DateTime? at,
    }) {
      return encodeHandoffQr(
        HandoffPayload(
          v: v,
          pk: pk ?? _newKeyPart,
          x: x ?? session.ephPublic,
          n: n ?? session.n,
          label: 'Pixel 9',
          ts: (at ?? now).millisecondsSinceEpoch ~/ 1000,
        ),
      );
    }

    final cases = <String, (String Function(), String)>{
      'not a handoff QR': (
        () => 'https://example.com',
        'This is not a Kelola setup QR.',
      ),
      'newer version': (
        () => encode(v: 2),
        'This QR comes from a newer Kelola. Update Kelola on this phone.',
      ),
      'bad key': (
        () => encode(pk: 'ssh-rsa AAAA'),
        'This QR holds a key Kelola can\'t use.',
      ),
      'own key': (
        () => encode(pk: _oldKeyPart),
        'This is this phone\'s own key. Scan the QR on the new phone.',
      ),
      'bad x': (
        () => encode(x: Uint8List(31)),
        'This QR is damaged. Start again on the new phone.',
      ),
      'bad n': (
        () => encode(n: Uint8List(15)),
        'This QR is damaged. Start again on the new phone.',
      ),
      'expired': (
        () => encode(at: now.subtract(const Duration(seconds: 601))),
        'QR expired, refresh on new phone',
      ),
      'from the future': (
        () => encode(at: now.add(const Duration(seconds: 121))),
        'This QR is dated in the future. Check the clock on both phones.',
      ),
    };

    test('every HandoffQrError has copy and expired is the spec text', () {
      for (final e in HandoffQrError.values) {
        expect(handoffQrErrorCopy(e), isNotEmpty);
      }
      expect(
        handoffQrErrorCopy(HandoffQrError.expired),
        'QR expired, refresh on new phone',
      );
    });

    for (final entry in cases.entries) {
      testWidgets('${entry.key} shows its copy', (tester) async {
        await scanToCompare(tester, raw: entry.value.$1());
        expect(find.text(entry.value.$2), findsOneWidget);
        expect(find.text('Codes match'), findsNothing);
      });
    }
  });

  group('selection', () {
    testWidgets('preselects usable hosts; read-only and keyless are off', (
      tester,
    ) async {
      await addHost(tester, 'web');
      await addHost(tester, 'db', readOnly: true);
      await addHost(tester, 'old', keyAlias: 'lost-key');
      missing = {'lost-key': KeyMissingReason.missing};
      await toSelection(tester);
      expect(find.text('1 of 3 selected'), findsOneWidget);
      expect(find.text('Read-only host: add the key by hand'), findsOneWidget);
      expect(find.text(KeyMissingFailure.missingCopy), findsOneWidget);
      // Tapping a disabled row changes nothing.
      await tester.tap(find.text('db'));
      await tester.pump();
      expect(find.text('1 of 3 selected'), findsOneWidget);
      await tester.tap(find.text('Select none'));
      await tester.pump();
      expect(find.text('0 of 3 selected'), findsOneWidget);
      await tester.tap(find.text('Select all'));
      await tester.pump();
      expect(find.text('1 of 3 selected'), findsOneWidget);
    });

    testWidgets('read-only hosts never reach the pool', (tester) async {
      await addHost(tester, 'web');
      await addHost(tester, 'db', readOnly: true);
      await toSelection(tester);
      await continueAndConfirm(tester);
      expect(pool.calls, ['web']);
    });

    testWidgets('a host behind a keyless jump host is off; a jump host is '
        'picked with its host', (tester) async {
      final bastion = await addHost(tester, 'bastion');
      await addHost(tester, 'inner', jump: bastion.id);
      final lost = await addHost(tester, 'lost', keyAlias: 'lost-key');
      await addHost(tester, 'behind-lost', jump: lost.id);
      missing = {'lost-key': KeyMissingReason.invalidated};
      await toSelection(tester);
      expect(find.text('2 of 4 selected'), findsOneWidget);
      expect(
        find.text('Jump host lost: ${KeyMissingFailure.invalidatedCopy}'),
        findsOneWidget,
      );
      expect(find.text('via bastion'), findsOneWidget);
      await tester.tap(find.text('Select none'));
      await tester.pump();
      await tester.tap(find.text('inner'));
      await tester.pump();
      expect(find.text('2 of 4 selected'), findsOneWidget);
    });

    test('a host behind a read-only jump host is blocked', () {
      const bastion = Host(
        id: 'b',
        alias: 'bastion',
        address: '10.0.0.1',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
        readOnly: true,
      );
      const inner = Host(
        id: 'i',
        alias: 'inner',
        address: '10.0.0.2',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
        jumpHostId: 'b',
      );
      const deep = Host(
        id: 'd',
        alias: 'deep',
        address: '10.0.0.3',
        port: 22,
        username: 'ops',
        keyAlias: 'kelola-user',
        jumpHostId: 'i',
      );
      final byId = {for (final h in [bastion, inner, deep]) h.id: h};
      expect(
        handoffHostBlockedReason(inner, missing: const {}, byId: byId),
        'Jump host bastion is read-only: add the key by hand',
      );
      expect(
        handoffHostBlockedReason(deep, missing: const {}, byId: byId),
        'Jump host bastion is read-only: add the key by hand',
      );
      expect(
        defaultHandoffSelection([bastion, inner, deep], missing: const {}),
        isEmpty,
      );
    });

    testWidgets('group chips filter with counts; no hosts gives an empty '
        'state', (tester) async {
      await addHost(tester, 'web1', tags: ['web']);
      await addHost(tester, 'web2', tags: ['web']);
      await addHost(tester, 'db1', tags: ['db']);
      await toSelection(tester);
      expect(find.text('ALL 3'), findsOneWidget);
      expect(find.text('WEB 2'), findsOneWidget);
      expect(find.text('DB 1'), findsOneWidget);
      await tester.tap(find.text('DB 1'));
      await tester.pump();
      expect(find.text('db1'), findsOneWidget);
      expect(find.text('web1'), findsNothing);
      // The filter only narrows the list, not the selection.
      expect(find.text('3 of 3 selected'), findsOneWidget);
    });

    testWidgets('no hosts: empty state and Continue is off', (tester) async {
      await toSelection(tester);
      expect(find.text('No hosts'), findsOneWidget);
      final button = tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Continue'),
      );
      expect(button.onPressed, isNull);
    });

    testWidgets('the summary copy is exact and presence comes before any '
        'host', (tester) async {
      await addHost(tester, 'web');
      await addHost(tester, 'api');
      await toSelection(tester);
      await tester.tap(find.text('Continue'));
      await settle(tester, 4);
      expect(
        find.text(handoffSummaryText('Pixel 9', _newFp, 2), findRichText: true),
        findsOneWidget,
      );
      expect(
        handoffSummaryText('Pixel 9', _newFp, 2),
        'Add key for Pixel 9 ($_newFp) to 2 hosts',
      );
      expect(signer.presence, 0);
      expect(pool.calls, isEmpty);
      await tester.tap(find.text('Continue').last);
      await settle(tester);
      expect(signer.presence, 1);
      expect(_events.first, 'presence');
      expect(_events.where((e) => e == 'presence'), hasLength(1));
      expect(pool.calls.toSet(), {'web', 'api'});
    });

    testWidgets('refused presence sends nothing', (tester) async {
      signer.refuse = true;
      await addHost(tester, 'web');
      await toSelection(tester);
      await continueAndConfirm(tester);
      expect(signer.presence, 1);
      expect(pool.calls, isEmpty);
      expect(find.text('Not confirmed. Nothing was sent.'), findsOneWidget);
    });
  });

  group('rollout', () {
    testWidgets('rows follow the runner; manual rows show the key line', (
      tester,
    ) async {
      await addHost(tester, 'web');
      await addHost(tester, 'link');
      pool.gates['web'] = Completer<RolloutResult>();
      pool.results['link'] = RolloutResult.symlink;
      await toSelection(tester);
      await continueAndConfirm(tester);
      expect(find.text('Adding the new key'), findsOneWidget);
      expect(find.text('WORKING'), findsOneWidget);
      expect(find.text('NEEDS MANUAL SETUP'), findsOneWidget);
      final keyLine = pool.stdin.first.trim();
      expect(keyLine, startsWith('$_newKeyPart kelola:Pixel_9:2026-12-22'));
      expect(find.text(keyLine), findsOneWidget);
      expect(find.text('Copy key line'), findsOneWidget);
      expect(find.text('Send to new phone'), findsNothing);

      pool.gates['web']!.complete(RolloutResult.added);
      await settle(tester);
      expect(find.text('KEY ADDED'), findsOneWidget);
      expect(find.text('Key added: 1 · Needs manual setup: 1'), findsOneWidget);
      expect(find.text('Send to new phone'), findsOneWidget);
      expect(
        find.text(
          'Sends your host list, sealed so only the new phone can open '
          'it. No private keys or passwords are in it.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Cancel skips queued hosts; running ones finish', (
      tester,
    ) async {
      for (var i = 0; i < 6; i++) {
        await addHost(tester, 'h$i');
        pool.gates['h$i'] = Completer<RolloutResult>();
      }
      await toSelection(tester);
      await continueAndConfirm(tester);
      expect(find.text('WORKING'), findsNWidgets(4));
      expect(find.text('WAITING'), findsNWidgets(2));
      await tester.tap(find.text('Cancel'));
      await settle(tester, 2);
      expect(find.text('SKIPPED'), findsNWidgets(2));
      for (final g in pool.gates.values) {
        if (!g.isCompleted) {
          g.complete(RolloutResult.added);
        }
      }
      await settle(tester);
      expect(pool.calls, hasLength(4));
      expect(find.text('KEY ADDED'), findsNWidgets(4));
      expect(
        find.text('Key added: 4 · Needs manual setup: 0 · Skipped: 2'),
        findsOneWidget,
      );
    });

    testWidgets('nothing in the old-phone flow says verified', (tester) async {
      await addHost(tester, 'web');
      await addHost(tester, 'ro', readOnly: true);
      final verified = find.textContaining(
        RegExp('verif', caseSensitive: false),
        findRichText: true,
      );
      await scanToCompare(tester);
      expect(verified, findsNothing);
      await tester.tap(find.text('Codes match'));
      await settle(tester);
      expect(verified, findsNothing);
      await continueAndConfirm(tester);
      expect(verified, findsNothing);
      await tester.tap(find.text('Send to new phone'));
      await settle(tester, 12);
      expect(verified, findsNothing);
      for (final f in [
        'lib/presentation/handoff/old_phone_scan_screen.dart',
        'lib/presentation/handoff/handoff_host_select_screen.dart',
        'lib/presentation/handoff/handoff_rollout_screen.dart',
        'lib/presentation/handoff/old_phone_handoff.dart',
      ]) {
        // Comments may explain why the word is absent; code and copy may not.
        final code = File(f)
            .readAsStringSync()
            .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
        expect(code.toLowerCase(), isNot(contains('verified')), reason: f);
      }
    });
  });

  group('bundle', () {
    testWidgets('sealed to the scanned QR, opens with the new session', (
      tester,
    ) async {
      final web = await addHost(tester, 'web', tags: ['prod']);
      final ro = await addHost(tester, 'ro', readOnly: true);
      final link = await addHost(tester, 'link');
      pool.results['link'] = RolloutResult.notWritable;
      await toSelection(tester);
      await tester.tap(find.text('Continue'));
      await settle(tester, 4);
      await tester.enterText(find.byType(TextField).last, 'Old Pixel 7');
      await tester.tap(find.text('Continue').last);
      await settle(tester);
      await tester.tap(find.text('Send to new phone'));
      await settle(tester, 12);

      expect(sharer.name, 'kelola-handoff-Old-Pixel-7-20261222.kelola');
      expect(find.textContaining('Sent.'), findsOneWidget);
      final raw = sharer.contents!;
      final opened = (await tester.runAsync(
        () => openHandoff(raw, newEph: session.eph, n: session.n),
      ))!;
      expect(opened.header.toKeyFp, _newFp);
      expect(opened.header.fromLabel, 'Old Pixel 7');
      // The old phone shows the code the new phone computes from the file.
      expect(find.text('File code'), findsOneWidget);
      expect(find.text(opened.fileCode), findsOneWidget);
      expect(
        tester.widget<Text>(find.text(opened.fileCode)).style?.fontFamily,
        KelolaType.mono(color: Colors.white).fontFamily,
      );
      expect(
        find.text(
          'Your new phone will show this code before it imports. '
          'Only import if they match.',
        ),
        findsOneWidget,
      );
      final info = parseHandoffInfo(opened.plain);
      expect(info.oldKey, _oldKeyPart);
      expect(info.oldKeyFp, OpensshEcdsaP256.fingerprintSha256(_oldBlob));
      expect(info.oldLabel, 'Old Pixel 7');
      expect(info.rollout, {
        web.id: RolloutResult.added,
        link.id: RolloutResult.notWritable,
      });
      final hosts = opened.plain.records
          .where((r) => r.kind == VaultRecordKind.host)
          .toList();
      expect(hosts.map((r) => r.id).toSet(), {web.id, ro.id, link.id});
      for (final h in hosts) {
        expect(h.payload.containsKey('keyAlias'), isFalse);
        expect(h.payload.containsKey('sshCertificate'), isFalse);
        expect(h.payload.containsKey('trustedKeyFp'), isFalse);
      }

      // Another session (other key and nonce) cannot open it.
      final other = (await tester.runAsync(
        () => HandoffSessionStore(
          MemorySecretStore(),
          now: () => now,
        ).start('Other'),
      ))!;
      final refused = await tester.runAsync(() async {
        try {
          await openHandoff(raw, newEph: other.eph, n: other.n);
          return null;
        } catch (e) {
          return e;
        }
      });
      expect(refused, isA<HandoffFileNotForSession>());

      final rows = (await tester.runAsync(HandoffEventLog(db).list))!;
      final bundleRow = rows.firstWhere((r) => r.action == 'bundle');
      expect(bundleRow.result, 'shared');
      expect(bundleRow.peerKeyFp, _newFp);
      expect(bundleRow.hostId, isNull);
    });

    testWidgets('the same bundle imported twice adds nothing the second time', (
      tester,
    ) async {
      await addHost(tester, 'web');
      await addHost(tester, 'api');
      await toSelection(tester);
      await continueAndConfirm(tester);
      await tester.tap(find.text('Send to new phone'));
      await settle(tester, 12);
      final opened = (await tester.runAsync(
        () => openHandoff(sharer.contents!, newEph: session.eph, n: session.n),
      ))!;
      final newDb = KelolaDatabase.memory();
      addTearDown(newDb.close);
      final newRepo = HostRepository(newDb);
      final store = VaultStore(
        db: newDb,
        hosts: newRepo,
        tunnels: TunnelRepository(newDb),
        selectionOf: () async => FleetProbeSelectionStore.memory(),
      );
      Future<int> importOnce() async {
        final plan = planVaultImport(
          local: await store.localRecords(),
          incoming: opened.plain.records,
          mode: VaultImportMode.merge,
          now: now,
        );
        await store.applyPlan(plan);
        return (await newRepo.list()).length;
      }

      final first = (await tester.runAsync(importOnce))!;
      final second = (await tester.runAsync(importOnce))!;
      expect(first, 2);
      expect(second, 2);
    });

    testWidgets('a dismissed share sheet is logged and can be retried', (
      tester,
    ) async {
      sharer.outcome = HandoffShareOutcome.dismissed;
      await addHost(tester, 'web');
      await toSelection(tester);
      await continueAndConfirm(tester);
      await tester.tap(find.text('Send to new phone'));
      await settle(tester, 12);
      expect(find.textContaining('Not sent.'), findsOneWidget);
      final rows = (await tester.runAsync(HandoffEventLog(db).list))!;
      expect(rows.firstWhere((r) => r.action == 'bundle').result, 'dismissed');
    });
  });

  group('file name and share file', () {
    test('file name format', () {
      expect(
        handoffFileName('Pixel 7a', DateTime(2026, 1, 5)),
        'kelola-handoff-Pixel-7a-20260105.kelola',
      );
      expect(
        handoffFileName('../../etc', DateTime(2026, 12, 22)),
        'kelola-handoff-....etc-20261222.kelola',
      );
    });

    test('the temp file exists while sharing and is gone after', () async {
      final root = await Directory.systemTemp.createTemp('handoff-share-');
      addTearDown(() => root.delete(recursive: true));
      String? seenPath;
      String? seenText;
      final sharer = HandoffFileSharer(
        tempDir: () async => root,
        share: (file) async {
          seenPath = file.path;
          seenText = await File(file.path).readAsString();
          return ShareResultStatus.success;
        },
      );
      final out = await sharer.share(
        fileName: 'kelola-handoff-a-20261222.kelola',
        contents: '{"x":1}',
      );
      expect(out, HandoffShareOutcome.shared);
      expect(seenText, '{"x":1}');
      expect(seenPath, endsWith('kelola-handoff-a-20261222.kelola'));
      expect(File(seenPath!).existsSync(), isFalse);
      expect(root.listSync(), isEmpty);
    });

    test('the temp file is deleted when sharing throws', () async {
      final root = await Directory.systemTemp.createTemp('handoff-share-');
      addTearDown(() => root.delete(recursive: true));
      final sharer = HandoffFileSharer(
        tempDir: () async => root,
        share: (_) async => throw PlatformException(code: 'x'),
      );
      await expectLater(
        sharer.share(fileName: 'a.kelola', contents: 'x'),
        throwsA(isA<PlatformException>()),
      );
      expect(root.listSync(), isEmpty);
    });

    test('a file name with a path is refused', () async {
      final sharer = HandoffFileSharer(
        tempDir: () async => Directory.systemTemp,
        share: (_) async => ShareResultStatus.success,
      );
      for (final bad in ['', '../a.kelola', 'a/b.kelola', r'a\b.kelola']) {
        await expectLater(
          sharer.share(fileName: bad, contents: 'x'),
          throwsArgumentError,
          reason: bad,
        );
      }
    });
  });
}
