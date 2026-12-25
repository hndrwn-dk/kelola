import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/domain/containers/container_detail.dart';
import 'package:kelola/domain/containers/container_images.dart';
import 'package:kelola/domain/containers/container_row.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/container_action_probe.dart';
import 'package:kelola/domain/probes/container_images_probe.dart';
import 'package:kelola/domain/probes/container_inspect_probe.dart';
import 'package:kelola/domain/probes/container_prune_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/presentation/screens/container_detail_screen.dart';
import 'package:kelola/presentation/screens/container_images_screen.dart';
import 'package:kelola/providers.dart';

import 'support/fakes.dart';

const _host = Host(
  id: 'h1',
  alias: 'nas-01',
  address: '10.0.0.2',
  port: 22,
  username: 'hendra',
  keyAlias: 'kelola',
);

const _row = ContainerRow(
  id: 'abc',
  names: 'web',
  image: 'nginx',
  state: 'exited',
  status: 'Exited (0)',
);

/// Records presence prompts in the same log as the probes, so tests can check
/// the order.
class _Signer extends NoSshSigner {
  _Signer(this.log);

  final List<String> log;
  bool refuse = false;

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {
    log.add('presence');
    if (refuse) {
      throw StateError('Fingerprint cancelled');
    }
  }
}

class _Pool extends SshSessionPool {
  _Pool(HostRepository repository, _Signer signer, this.onExecute)
      : super(
          repository: repository,
          signer: signer,
          hostKeys: HostKeyPolicy(repository),
          publicBlob: () => Uint8List(0),
        );

  final Object? Function(Probe<dynamic> probe) onExecute;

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
  }) async =>
      onExecute(probe) as T;
}

void main() {
  late KelolaDatabase db;
  late List<String> log;
  late _Signer signer;
  Object? actionError;
  var state = '';
  var inventory = const ContainerImageInventory(images: []);

  setUp(() {
    db = KelolaDatabase.memory();
    log = [];
    signer = _Signer(log);
    actionError = null;
    state = '';
  });

  tearDown(() => db.close());

  Object? execute(Probe<dynamic> probe) {
    switch (probe) {
      case ContainerInspectProbe():
        log.add('inspect');
        return ContainerDetail(
          name: 'web',
          state: state,
          logs: List.generate(80, (i) => 'line $i').join('\n'),
        );
      case ContainerImagesProbe():
        log.add('images');
        return inventory;
      case ContainerActionProbe(:final verb):
        log.add(verb.name);
      case ContainerPruneProbe():
        log.add('prune');
      default:
        throw StateError('unexpected ${probe.runtimeType}');
    }
    if (actionError != null) {
      throw actionError!;
    }
    if (probe is ContainerActionProbe) {
      state = switch (probe.verb) {
        ContainerVerb.pause => 'paused',
        ContainerVerb.unpause => 'running',
        _ => state,
      };
    }
    return 'ok';
  }

  /// Opens [screen] from a page underneath, so a pop can be seen.
  Future<void> open(WidgetTester tester, Widget screen) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          hardwareSignerProvider.overrideWithValue(signer),
          sessionPoolProvider.overrideWithValue(
            _Pool(HostRepository(db), signer, execute),
          ),
          enrollmentProvider.overrideWith(ReadyEnrollment.new),
        ],
        child: KelolaApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => screen),
              ),
              child: const Text('list'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('list'));
    await tester.pumpAndSettle();
    log.clear();
  }

  Future<void> openDetail(WidgetTester tester, {ContainerRow row = _row}) =>
      open(
        tester,
        ContainerDetailScreen(
          host: _host,
          facts: HostFacts.undiscovered,
          row: row,
        ),
      );

  Future<void> tapAction(WidgetTester tester, String name) async {
    final row = find.widgetWithText(ServiceRow, name);
    await tester.scrollUntilVisible(
      row,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
  }

  Future<void> typeAndConfirm(WidgetTester tester, String token) async {
    await tester.enterText(find.byType(TextField), token);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
  }

  testWidgets('remove asks for presence, then returns to the list',
      (tester) async {
    await openDetail(tester);
    await tapAction(tester, 'Remove');
    await typeAndConfirm(tester, 'web');

    // No inspect after it: the container is gone.
    expect(log, ['presence', 'remove']);
    expect(find.byType(ContainerDetailScreen), findsNothing);
    expect(find.text('list'), findsOneWidget);
  });

  testWidgets('remove does not run when presence is refused', (tester) async {
    signer.refuse = true;
    await openDetail(tester);
    await tapAction(tester, 'Remove');
    await typeAndConfirm(tester, 'web');

    expect(log, ['presence']);
    expect(find.byType(ContainerDetailScreen), findsOneWidget);
  });

  testWidgets('a failed action shows its error on screen, by the buttons',
      (tester) async {
    actionError = KelolaException('container is running');
    await openDetail(tester);
    await tapAction(tester, 'Remove');
    await typeAndConfirm(tester, 'web');

    expect(find.byType(ContainerDetailScreen), findsOneWidget);
    expect(find.text('container is running').hitTestable(), findsOneWidget);
  });

  testWidgets('start stays one confirmation, no presence', (tester) async {
    await openDetail(tester);
    await tapAction(tester, 'Start');
    await tester.tap(find.widgetWithText(FilledButton, 'start'));
    await tester.pumpAndSettle();

    expect(log, ['start', 'inspect']);
  });

  Finder action(String name) => find.widgetWithText(ServiceRow, name);

  testWidgets('a running container offers Pause, then Unpause', (tester) async {
    const app = ContainerRow(
      id: 'abc',
      names: 'web',
      image: 'busybox',
      state: 'running',
      status: 'Up 5 minutes',
    );
    state = 'running';
    await openDetail(tester, row: app);
    await tapAction(tester, 'Pause');
    expect(action('Unpause'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'pause'));
    await tester.pumpAndSettle();
    expect(log, ['pause', 'inspect']);
    log.clear();

    // The list row still says running; what inspect says now decides.
    await tapAction(tester, 'Unpause');
    expect(action('Pause'), findsNothing);
    await tester.tap(find.widgetWithText(FilledButton, 'unpause'));
    await tester.pumpAndSettle();
    expect(log, ['unpause', 'inspect']);
  });

  testWidgets('pausing a container that may carry SSH is destructive',
      (tester) async {
    state = 'running';
    await openDetail(tester); // nginx image
    await tapAction(tester, 'Pause');
    await typeAndConfirm(tester, 'web');

    expect(log, ['presence', 'pause', 'inspect']);
  });

  testWidgets('a stopped container offers neither Pause nor Unpause',
      (tester) async {
    // Inspect does not say, so the list row decides: exited.
    await openDetail(tester);
    await tester.scrollUntilVisible(
      action('Remove'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(action('Start'), findsOneWidget);
    expect(action('Pause'), findsNothing);
    expect(action('Unpause'), findsNothing);
  });

  const images = ContainerImagesScreen(
    host: _host,
    facts: HostFacts.undiscovered,
    engine: 'docker',
  );

  testWidgets('prune shows what it deletes and asks for presence',
      (tester) async {
    inventory = const ContainerImageInventory(
      images: [],
      prunableCount: 2,
      reclaimableBytes: 6510000,
      reclaimableLabel: '6.5MB',
    );
    await open(tester, images);
    expect(find.textContaining('2 untagged · reclaims 6.5MB'), findsOneWidget);
    await tapAction(tester, 'Prune unused images');
    await typeAndConfirm(tester, 'nas-01');

    expect(log, ['presence', 'prune', 'images']);
  });

  testWidgets('prune does not run when presence is refused', (tester) async {
    signer.refuse = true;
    inventory = const ContainerImageInventory(
      images: [],
      prunableCount: 1,
      reclaimableBytes: 100,
      reclaimableLabel: '100B',
    );
    await open(tester, images);
    await tapAction(tester, 'Prune unused images');
    await typeAndConfirm(tester, 'nas-01');

    expect(log, ['presence']);
  });

  testWidgets('prune is off when there is nothing to delete', (tester) async {
    inventory = const ContainerImageInventory(
      images: [],
      prunableCount: 0,
      reclaimableLabel: '0B',
    );
    await open(tester, images);
    expect(find.textContaining('no untagged images'), findsOneWidget);
    await tapAction(tester, 'Prune unused images');

    expect(find.byType(DestructiveConfirmSheet), findsNothing);
    expect(log, isEmpty);
  });
}
