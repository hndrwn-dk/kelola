import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/entitlement/entitlement.dart';
import 'package:kelola/presentation/handoff/key_activity_screen.dart';
import 'package:kelola/presentation/handoff_routes.dart';
import 'package:kelola/presentation/screens/settings_screen.dart';
import 'package:kelola/providers.dart';

class _FakeEntitlement implements Entitlement {
  @override
  String get sourceLabel => 'std';
  @override
  String? get priceLabel => null;
  @override
  bool isUnlocked(ProFeature feature) => true;
  @override
  Stream<void> get changes => const Stream.empty();
  @override
  void initialize() {}
  @override
  Future<ProPurchaseResult> purchase() async => ProPurchaseResult.unavailable;
  @override
  Future<ProPurchaseResult> restore() async => ProPurchaseResult.unavailable;
  @override
  void dispose() {}
}

void main() {
  late KelolaDatabase db;
  late HostRepository repo;

  setUp(() {
    db = KelolaDatabase.memory();
    repo = HostRepository(db);
  });
  tearDown(() async {
    debugDefaultTargetPlatformOverride = null;
    await db.close();
  });

  Future<void> pump(WidgetTester tester, Widget home,
      {Map<String, WidgetBuilder> routes = const {}}) async {
    await tester.binding.setSurfaceSize(const Size(800, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          entitlementProvider.overrideWithValue(_FakeEntitlement()),
          databaseProvider.overrideWithValue(db),
        ],
        child: MaterialApp(
          theme: buildKelolaDarkTheme(),
          home: home,
          routes: routes,
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 60));
    }
  }

  group('Settings Security group', () {
    final routes = <String, WidgetBuilder>{
      newPhoneHandoffRoute: (_) => const Scaffold(body: Text('NEW PHONE')),
      oldPhoneHandoffRoute: (_) => const Scaffold(body: Text('OLD PHONE')),
      keyActivityRoute: (_) => const Scaffold(body: Text('ACTIVITY')),
    };

    for (final entry in {
      'Move to a new phone': 'OLD PHONE',
      'Set up from my old phone': 'NEW PHONE',
      'Key activity': 'ACTIVITY',
    }.entries) {
      testWidgets('${entry.key} pushes its route on Android', (tester) async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        await pump(tester, const SettingsScreen(), routes: routes);
        expect(find.text('SECURITY'), findsOneWidget);
        final row = find.text(entry.key);
        await tester.ensureVisible(row);
        await tester.tap(row);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(entry.value), findsOneWidget);
        debugDefaultTargetPlatformOverride = null;
      });
    }

    testWidgets('no Security group on iOS', (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await pump(tester, const SettingsScreen(), routes: routes);
      expect(find.text('SECURITY'), findsNothing);
      expect(find.text('Move to a new phone'), findsNothing);
      expect(find.text('Set up from my old phone'), findsNothing);
      expect(find.text('Key activity'), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('KeyActivityScreen', () {
    testWidgets('empty state is plain copy', (tester) async {
      await pump(tester, const KeyActivityScreen());
      expect(find.text('No key activity yet.'), findsOneWidget);
    });

    testWidgets('lists rows newest first, read-only', (tester) async {
      await tester.runAsync(() async {
        final host = await repo.insert(
          alias: 'web-1',
          address: '10.0.0.5',
          port: 22,
          username: 'ops',
          keyAlias: HostRepository.defaultKeyAlias,
        );
        var t = DateTime.utc(2026, 12, 22, 9);
        Future<void> add(String label, String action, String result,
            {String? hostId, String? excerpt}) async {
          await HandoffEventLog(db, clock: () => t).record(
            role: 'old',
            peerLabel: label,
            peerKeyFp: 'SHA256:abc$label',
            hostId: hostId,
            action: action,
            result: result,
            errorExcerpt: excerpt,
          );
          t = t.add(const Duration(minutes: 1));
        }

        await add('First', 'rollout', 'added', hostId: host.id);
        await add('Second', 'bundle', 'shared');
        await add('Third', 'rollout', 'failed',
            hostId: host.id, excerpt: 'Permission denied');
      });
      await pump(tester, const KeyActivityScreen());

      final first = tester.getTopLeft(find.text('First')).dy;
      final second = tester.getTopLeft(find.text('Second')).dy;
      final third = tester.getTopLeft(find.text('Third')).dy;
      expect(third, lessThan(second));
      expect(second, lessThan(first));
      expect(find.textContaining('web-1'), findsWidgets);
      expect(find.textContaining('Permission denied'), findsOneWidget);
      expect(find.textContaining('SHA256:abcFirst'), findsOneWidget);
      expect(find.text('No key activity yet.'), findsNothing);
      // Read-only: nothing to delete or tap.
      expect(find.byIcon(Icons.delete), findsNothing);
      expect(find.byIcon(Icons.delete_outline), findsNothing);
      expect(find.textContaining('Delete'), findsNothing);
      expect(find.textContaining('Clear'), findsNothing);
      expect(find.byType(Dismissible), findsNothing);
    });
  });
}
