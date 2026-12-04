import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/data/services/service_lens_store.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/config_tested_reload_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/web_lens_parser.dart'
    show webConfigTestNoSudo;
import 'package:kelola/domain/sudo_hint.dart';
import 'package:kelola/presentation/screens/php_fpm_lens_screen.dart';
import 'package:kelola/presentation/screens/web_lens_screen.dart'
    show lensReloadDisabledReason;
import 'package:kelola/providers.dart';

/// 8.3 running, 7.4 installed (RF4).
const _fpm = DetectedService(
  id: ServiceId.phpFpm,
  state: ServiceState.running,
  unit: 'php8.3-fpm.service',
  version: '8.3.6',
  binaries: {
    'php-fpm8.3': '/usr/sbin/php-fpm8.3',
    'php-fpm7.4': '/usr/sbin/php-fpm7.4',
  },
);

HostFacts _facts() => const HostFacts(
  osId: 'ubuntu',
  osVersionId: '24.04',
  prettyName: 'Ubuntu 24.04',
  init: InitSystem.systemd,
  systemdVersion: 255,
  pkg: PackageManager.apt,
  fw: FirewallBackend.none,
  hasJournald: true,
  journalReadable: true,
  arch: 'x86_64',
);

const _www = PhpFpmPool(
  name: 'www',
  listen: '/run/php/php8.3-fpm.sock',
  user: 'www-data',
  pm: 'dynamic',
  maxChildren: 5,
  workers: 5,
  rssKb: 102400,
  sourceFile: '/etc/php/8.3/fpm/pool.d/www.conf',
  maxChildrenHits: 2,
);

const _api = PhpFpmPool(
  name: 'api',
  listen: '127.0.0.1:9001',
  user: 'apiuser',
  pm: 'ondemand',
  maxChildren: 10,
  workers: 2,
  rssKb: 40960,
  sourceFile: '/etc/php/8.3/fpm/pool.d/api.conf',
);

PhpFpmLens _lens({
  bool? configOk = true,
  List<String> configErrors = const [],
  List<PhpFpmPool> pools = const [_www, _api],
  List<String> tail = const [
    '[02-Dec-2026 08:00:00] NOTICE: ready to handle connections',
    '[02-Dec-2026 09:00:00] WARNING: [pool www] server reached '
        'pm.max_children setting (5), consider raising it',
    '[02-Dec-2026 09:05:00] WARNING: [pool www] server reached '
        'pm.max_children setting (5), consider raising it',
  ],
  Map<PhpFpmSection, String> sectionErrors = const {},
  String? logPath = '/var/log/php8.3-fpm.log',
}) => PhpFpmLens(
  readAt: DateTime.now().toUtc(),
  activeState: 'active',
  configOk: configOk,
  configErrors: configErrors,
  pools: pools,
  masterPid: 10,
  errorLogTail: tail,
  errorLogPath: logPath,
  otherVersions: const ['7.4'],
  sectionErrors: sectionErrors,
  toolPaths: const {'tail': '/usr/bin/tail'},
);

const _reloadOk =
    '@init=systemd\n---TEST---\n'
    '|NOTICE: configuration file /etc/php/8.3/fpm/php-fpm.conf test is '
    'successful\n'
    '@rc=0\n---RELOAD---\n@rc=0\n---VERIFY---\n|ActiveState=active\n';

void main() {
  group('helpers', () {
    test('Log stat: warnings, ok, unknown', () {
      expect(phpFpmLogValue(_lens()), '1 warning');
      expect(
        phpFpmLogValue(
          _lens(
            tail: const [
              '[x] WARNING: [pool www] server reached pm.max_children',
              '[x] WARNING: [pool api] seems busy (you may need to raise it)',
            ],
          ),
        ),
        '2 warnings',
      );
      expect(phpFpmLogValue(_lens(tail: const [])), 'ok');
      expect(
        phpFpmLogValue(
          _lens(
            tail: const [],
            sectionErrors: const {PhpFpmSection.errorLog: phpFpmLogNoAccess},
          ),
        ),
        'unknown',
      );
    });

    test('Pools and Workers stats', () {
      expect(phpFpmPoolsValue(_lens()), '2');
      expect(phpFpmWorkersValue(_lens()), '7');
      expect(
        phpFpmPoolsValue(
          _lens(
            pools: const [],
            sectionErrors: const {PhpFpmSection.pools: phpFpmPoolsNotRead},
          ),
        ),
        'unknown',
      );
      expect(
        phpFpmWorkersValue(
          _lens(
            sectionErrors: const {
              PhpFpmSection.procs: 'Could not read the PHP-FPM processes',
            },
          ),
        ),
        'unknown',
      );
    });

    test('pool filters', () {
      final l = _lens();
      expect(filterPhpFpmPools(l.pools, PhpFpmPoolFilter.all), hasLength(2));
      expect(
        filterPhpFpmPools(l.pools, PhpFpmPoolFilter.warning).single.name,
        'www',
      );
      expect(
        phpFpmPoolEmptyCopy(PhpFpmPoolFilter.warning),
        'No pools with warnings.',
      );
    });

    test('error log lines split by level', () {
      final w = phpFpmErrorLogLine(
        '[02-Dec-2026 09:00:00] WARNING: [pool www] seems busy',
      );
      expect(w.timestamp, '02-Dec-2026 09:00:00');
      expect(w.message, '[pool www] seems busy');
      expect(w.kind, JournalLineKind.warning);
      expect(
        phpFpmErrorLogLine('[d] ERROR: unable to bind').kind,
        JournalLineKind.error,
      );
      final junk = phpFpmErrorLogLine('garbage');
      expect(junk.message, 'garbage');
      expect(junk.kind, JournalLineKind.info);
    });

    test('reload disabled reasons', () {
      expect(
        lensReloadDisabledReason(
          readOnly: true,
          service: _fpm,
          configOk: true,
        ),
        'Host is read-only.',
      );
      expect(
        lensReloadDisabledReason(
          readOnly: false,
          service: _fpm,
          configOk: false,
        ),
        'Config test failed.',
      );
      expect(
        lensReloadDisabledReason(
          readOnly: false,
          service: _fpm,
          configOk: null,
        ),
        isNull,
      );
      // Unit 8.3, only a 7.4 binary: unsafe target.
      expect(
        lensReloadDisabledReason(
          readOnly: false,
          service: const DetectedService(
            id: ServiceId.phpFpm,
            state: ServiceState.running,
            unit: 'php8.3-fpm.service',
            binaries: {'php-fpm7.4': '/usr/sbin/php-fpm7.4'},
          ),
          configOk: true,
        ),
        'Service unit unknown.',
      );
    });

    test('phpFpmReadGrantFor: the -t and tail lines; none without facts or '
        'in a container', () {
      final host = Host(
        id: 'h',
        alias: 'web01',
        address: '10.0.0.5',
        port: 22,
        username: 'hendra',
        keyAlias: 'k',
      );
      final lines = phpFpmReadGrantFor(
        host: host,
        service: _fpm,
        facts: _facts(),
        lens: _lens(),
      );
      expect(lines, [
        'hendra ALL=(root) NOPASSWD: /usr/sbin/php-fpm8.3 -t',
        'hendra ALL=(root) NOPASSWD: /usr/bin/tail -n 200 '
            '/var/log/php8.3-fpm.log',
      ]);
      expect(
        phpFpmReadGrantFor(host: host, service: _fpm, facts: null),
        isNull,
      );
      expect(
        phpFpmReadGrantFor(
          host: host,
          service: const DetectedService(
            id: ServiceId.phpFpm,
            state: ServiceState.running,
            container: 'app',
            image: 'php:8.3-fpm',
          ),
          facts: _facts(),
        ),
        isNull,
      );
    });

    group('E5: phpFpmLensReadGrantOffer, per failing section', () {
      const host = Host(
        id: 'h',
        alias: 'web01',
        address: '10.0.0.5',
        port: 22,
        username: 'hendra',
        keyAlias: 'k',
      );
      PhpFpmLens lens(
        Map<PhpFpmSection, String> errors, {
        Map<String, String> tools = const {'tail': '/usr/bin/tail'},
        String? logPath = '/var/log/php8.3-fpm.log',
      }) => PhpFpmLens(
        readAt: DateTime.now().toUtc(),
        activeState: 'active',
        errorLogPath: logPath,
        sectionErrors: errors,
        toolPaths: tools,
      );
      bool offer(PhpFpmLens l, {bool noFacts = false}) =>
          phpFpmLensReadGrantOffer(
            host: host,
            service: _fpm,
            facts: noFacts ? null : _facts(),
            lens: l,
          );

      test('config test refused by sudo: the -t line covers it', () {
        expect(
          offer(lens(const {PhpFpmSection.configTest: webConfigTestNoSudo})),
          isTrue,
        );
      });

      test('log without access: only when a tail line can be written', () {
        const noAccess = {PhpFpmSection.errorLog: phpFpmLogNoAccess};
        expect(offer(lens(noAccess)), isTrue);
        // No tail path read: the -t line alone does not fix the log.
        expect(offer(lens(noAccess, tools: const {})), isFalse);
        // A log path no sudoers rule can hold.
        expect(offer(lens(noAccess, logPath: '/var/log/php fpm.log')), isFalse);
      });

      test('nothing failing, or a missing log: no offer', () {
        expect(offer(lens(const {})), isFalse);
        expect(
          offer(lens(const {PhpFpmSection.errorLog: phpFpmLogNotFound})),
          isFalse,
        );
        expect(
          offer(
            lens(const {PhpFpmSection.configTest: webConfigTestNoSudo}),
            noFacts: true,
          ),
          isFalse,
        );
      });
    });
  });

  group('screen', () {
    late KelolaDatabase db;
    late HostRepository repo;
    late _Pool pool;
    late Host host;

    setUp(() async {
      db = KelolaDatabase.memory();
      repo = HostRepository(db);
      pool = _Pool(repository: repo);
      host = await repo.insert(
        alias: 'web01',
        address: '192.168.1.20',
        port: 22,
        username: 'hendra',
      );
      await repo.saveFacts(host.id, _facts());
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> frames(WidgetTester tester, [int n = 12]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> pumpLens(
      WidgetTester tester, {
      DetectedService service = _fpm,
    }) async {
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            hostRepositoryProvider.overrideWithValue(repo),
            sessionPoolProvider.overrideWithValue(pool),
            serviceLensStoreProvider.overrideWith(
              (ref) async => ServiceLensStore.memory(),
            ),
            hardwareSignerProvider.overrideWithValue(_BoomSigner()),
            enrollmentProvider.overrideWith(_ReadyEnrollment.new),
          ],
          child: KelolaApp(
            home: PhpFpmLensScreen(hostId: host.id, service: service),
          ),
        ),
      );
      await frames(tester);
    }

    Future<void> dispose(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }

    Finder reloadRow() => find.widgetWithText(ServiceRow, 'Reload PHP-FPM');

    ServiceRow reloadWidget(WidgetTester tester) =>
        tester.widget<ServiceRow>(reloadRow());

    StatCard card(WidgetTester tester, String label) => tester
        .widgetList<StatCard>(find.byType(StatCard))
        .firstWhere((s) => s.label == label);

    Finder pill(String label) =>
        find.byWidgetPredicate((w) => w is FilterPill && w.label == label);

    testWidgets('reads the paired binary; stats, band and facts', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens();
      await pumpLens(tester);
      final p = pool.probes.whereType<PhpFpmLensProbe>().single;
      expect(p.service.unit, 'php8.3-fpm.service');
      expect(card(tester, 'Pools').value, '2');
      expect(card(tester, 'Workers').value, '7');
      expect(card(tester, 'Log').value, '1 warning');
      expect(find.text('Reached pm.max_children'), findsOneWidget);
      expect(find.text('read just now'), findsOneWidget);
      expect(find.text('Also installed'), findsOneWidget);
      expect(find.text('7.4'), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('pool count is a neutral fact, never green', (tester) async {
      pool.lensFor = (_) => _lens(tail: const []);
      await pumpLens(tester);
      final fact = find.text('2 pools');
      expect(fact, findsOneWidget);
      expect(
        find.ancestor(of: fact, matching: find.byType(RiskBand)),
        findsNothing,
      );
      final ctx = tester.element(fact);
      final text = tester.widget<Text>(fact);
      expect(text.style?.color, isNot(ctx.kc.forHealth(HealthStatus.healthy)));
      for (final s in tester.widgetList<StatCard>(find.byType(StatCard))) {
        expect(s.status, isNot(HealthStatus.healthy), reason: s.label);
      }
      await dispose(tester);
    });

    testWidgets('pills with counts and the empty state', (tester) async {
      pool.lensFor = (_) => _lens();
      await pumpLens(tester);
      final pills = tester
          .widgetList<FilterPill>(find.byType(FilterPill))
          .map((p) => p.label)
          .toList();
      expect(pills, ['all 2', 'warning 1']);
      await tester.tap(pill('warning 1'));
      await frames(tester);
      expect(find.widgetWithText(ServiceRow, 'www'), findsOneWidget);
      expect(find.widgetWithText(ServiceRow, 'api'), findsNothing);
      await dispose(tester);

      pool.lensFor = (_) => _lens(pools: const [_api], tail: const []);
      await pumpLens(tester);
      await tester.tap(pill('warning 0'));
      await frames(tester);
      expect(find.text('No pools with warnings.'), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('a pool opens a sheet with its details in mono', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens();
      await pumpLens(tester);
      await tester.tap(find.widgetWithText(ServiceRow, 'api'));
      await frames(tester);
      expect(find.byType(KelolaSheet), findsOneWidget);
      final mono = KelolaType.mono(color: Colors.white).fontFamily;
      for (final v in [
        '127.0.0.1:9001',
        'apiuser',
        'ondemand',
        '10',
        '2',
        '40.0 MB',
        '/etc/php/8.3/fpm/pool.d/api.conf',
      ]) {
        final f = find.descendant(
          of: find.byType(KelolaSheet),
          matching: find.text(v),
        );
        expect(f, findsOneWidget, reason: v);
        expect(tester.widget<Text>(f).style?.fontFamily, mono, reason: v);
      }
      await dispose(tester);
    });

    testWidgets('error log: tail lines, missing file, no access', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens();
      await pumpLens(tester);
      expect(find.text('ERROR LOG'), findsOneWidget);
      expect(
        find.textContaining('ready to handle connections', findRichText: true),
        findsOneWidget,
      );
      await dispose(tester);

      pool.lensFor = (_) => _lens(
        tail: const [],
        sectionErrors: const {PhpFpmSection.errorLog: phpFpmLogNotFound},
      );
      await pumpLens(tester);
      expect(find.text('Log file not found: '), findsOneWidget);
      final path = find.text('/var/log/php8.3-fpm.log');
      expect(path, findsWidgets);
      expect(card(tester, 'Log').value, 'unknown');
      // A missing file is not a sudo problem: no hint.
      expect(find.byType(ActionableError), findsNothing);
      await dispose(tester);
    });

    testWidgets('a lens read sudo refused shows the PHP-FPM web-services hint', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens(
        configOk: null,
        sectionErrors: const {PhpFpmSection.configTest: webConfigTestNoSudo},
      );
      await pumpLens(tester);
      final err = tester.widget<KelolaError>(find.byType(KelolaError));
      final hint = SudoHintContext.tryParse(err.message);
      expect(hint.kind, SudoHintKind.webServices);
      expect(hint.target, 'php-fpm');
      expect(err.onEnableSudo, isNotNull);
      expect(find.textContaining('could not read PHP-FPM'), findsOneWidget);
      await dispose(tester);

      // Read-only: the hint never points at a grant.
      await repo.setReadOnly(host.id, true);
      await pumpLens(tester);
      expect(find.byType(KelolaError), findsNothing);
      expect(
        find.textContaining('host is read-only in Kelola'),
        findsOneWidget,
      );
      expect(find.text('Enable Kelola sudo'), findsNothing);
      await dispose(tester);
    });

    testWidgets('E5: a log without access and no tail path offers no Enable', (
      tester,
    ) async {
      pool.lensFor = (_) => PhpFpmLens(
        readAt: DateTime.now().toUtc(),
        activeState: 'active',
        configOk: true,
        errorLogPath: '/var/log/php8.3-fpm.log',
        sectionErrors: const {PhpFpmSection.errorLog: phpFpmLogNoAccess},
      );
      await pumpLens(tester);
      final err = tester.widget<KelolaError>(find.byType(KelolaError));
      expect(err.onEnableSudo, isNull);
      await dispose(tester);

      // With the tail path the log line can be written: Enable is offered.
      pool.lensFor = (_) => _lens(
        sectionErrors: const {PhpFpmSection.errorLog: phpFpmLogNoAccess},
      );
      await pumpLens(tester);
      expect(
        tester.widget<KelolaError>(find.byType(KelolaError)).onEnableSudo,
        isNotNull,
      );
      await dispose(tester);
    });

    testWidgets('reload disabled with "Host is read-only."', (tester) async {
      await repo.setReadOnly(host.id, true);
      pool.lensFor = (_) => _lens();
      await pumpLens(tester);
      final row = reloadWidget(tester);
      expect(row.risk, RiskLevel.mutate);
      expect(row.onTap, isNull);
      expect(row.detail, 'Host is read-only.');
      await dispose(tester);
    });

    testWidgets('a failed config test disables reload', (tester) async {
      pool.lensFor = (_) => _lens(
        configOk: false,
        configErrors: const ['ERROR: [/etc/php/8.3/fpm/pool.d/www.conf:5] '
            'value is NULL for a ZEND_INI_PARSER_ENTRY'],
      );
      await pumpLens(tester);
      expect(reloadWidget(tester).onTap, isNull);
      expect(reloadWidget(tester).detail, 'Config test failed.');
      expect(find.text('Config test failed'), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('RF4: reload confirms, tests the paired binary, re-reads', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens();
      pool.reloadStdout = _reloadOk;
      await pumpLens(tester);
      await tester.ensureVisible(reloadRow());
      await tester.tap(reloadRow());
      await frames(tester, 6);
      final dialog = find.byType(MutateConfirmDialog);
      expect(dialog, findsOneWidget);
      expect(
        find.descendant(
          of: dialog,
          matching: find.text('Reload php8.3-fpm.service?'),
        ),
        findsOneWidget,
      );
      await tester.tap(
        find.descendant(of: dialog, matching: find.text('reload')),
      );
      await frames(tester, 12);
      final p = pool.probes.whereType<ConfigTestedReloadProbe>().single;
      expect(p.id, ServiceId.phpFpm);
      expect(p.testBin, '/usr/sbin/php-fpm8.3');
      expect(p.auditTitle, 'Reloaded PHP-FPM (config tested)');
      final cmd = p.command(_facts());
      expect(cmd, contains("sudo -n '/usr/sbin/php-fpm8.3' -t"));
      expect(cmd, isNot(contains('php-fpm7.4')));
      expect(pool.probes.map((p) => p.runtimeType).toList(), [
        PhpFpmLensProbe,
        ConfigTestedReloadProbe,
        PhpFpmLensProbe,
      ]);
      await dispose(tester);
    });

    testWidgets('a reload whose config test fails shows the output, '
        'nothing reloaded', (tester) async {
      pool.lensFor = (_) => _lens();
      pool.reloadStdout =
          '@init=systemd\n---TEST---\n'
          '|ERROR: failed to open configuration file\n@rc=78\n';
      pool.reloadExit = 3;
      await pumpLens(tester);
      await tester.ensureVisible(reloadRow());
      await tester.tap(reloadRow());
      await frames(tester, 6);
      await tester.tap(
        find.descendant(
          of: find.byType(MutateConfirmDialog),
          matching: find.text('reload'),
        ),
      );
      await frames(tester, 12);
      expect(
        find.text('Config test failed. Nothing was reloaded.'),
        findsOneWidget,
      );
      expect(
        find.text('ERROR: failed to open configuration file'),
        findsOneWidget,
      );
      await dispose(tester);
    });

    testWidgets('pull to refresh after a failed reload test drops the old '
        'failure box', (tester) async {
      pool.lensFor = (_) => _lens();
      pool.reloadStdout =
          '@init=systemd\n---TEST---\n'
          '|ERROR: failed to open configuration file\n@rc=78\n';
      pool.reloadExit = 3;
      await pumpLens(tester);
      await tester.ensureVisible(reloadRow());
      await tester.tap(reloadRow());
      await frames(tester, 6);
      await tester.tap(
        find.descendant(
          of: find.byType(MutateConfirmDialog),
          matching: find.text('reload'),
        ),
      );
      await frames(tester, 12);
      expect(
        find.text('Config test failed. Nothing was reloaded.'),
        findsOneWidget,
      );
      final indicator = tester.state<RefreshIndicatorState>(
        find.byType(RefreshIndicator),
      );
      unawaited(indicator.show());
      await frames(tester, 12);
      expect(
        find.text('Config test failed. Nothing was reloaded.'),
        findsNothing,
      );
      expect(
        find.text('ERROR: failed to open configuration file'),
        findsNothing,
      );
      await dispose(tester);
    });

    testWidgets('a container shows the not-yet copy and runs nothing', (
      tester,
    ) async {
      pool.lensFor = (_) => _lens();
      await pumpLens(
        tester,
        service: const DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.running,
          container: 'app',
          image: 'php:8.3-fpm',
        ),
      );
      expect(find.text(phpFpmInContainer), findsOneWidget);
      expect(pool.probes, isEmpty);
      await dispose(tester);
    });
  });

  group('source pins', () {
    test('no AlertDialog, ListTile, Card, FAB, hard colour or assistant', () {
      final src = File(
        'lib/presentation/screens/php_fpm_lens_screen.dart',
      ).readAsStringSync();
      for (final banned in const [
        'AlertDialog',
        'ListTile',
        ' Card(',
        'FloatingActionButton',
        'Color(0x',
        'ProFeature',
        'isUnlocked',
        'package:kelola/data/llm/',
        'assist',
        'Assist',
      ]) {
        expect(src, isNot(contains(banned)), reason: banned);
      }
      expect(src, contains('kelolaScrollPadding('));
      expect(src, contains('KelolaSheet('));
      expect(src, contains('confirmUnitAction('));
      expect(src, contains('verb: UnitVerb.reload'));
    });
  });
}

class _Pool extends SshSessionPool {
  _Pool({required super.repository})
    : super(
        signer: _BoomSigner(),
        hostKeys: HostKeyPolicy(repository),
        publicBlob: () => Uint8List(0),
      );

  final probes = <Probe<dynamic>>[];
  PhpFpmLens Function(PhpFpmLensProbe probe)? lensFor;
  String? reloadStdout;
  int reloadExit = 0;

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
    probes.add(probe);
    if (probe is PhpFpmLensProbe) {
      return lensFor!(probe as PhpFpmLensProbe) as T;
    }
    if (probe is ConfigTestedReloadProbe) {
      return probe.parse(reloadStdout!, '', reloadExit);
    }
    throw StateError('unexpected probe ${probe.runtimeType}');
  }
}

class _ReadyEnrollment extends EnrollmentController {
  @override
  EnrollmentState build() {
    return EnrollmentState(publicBlob: Uint8List.fromList(List.filled(64, 1)));
  }
}

class _BoomSigner implements HardwareSigner {
  @override
  Future<HardwareKey> generateKey(String alias) async {
    throw StateError('no key');
  }

  @override
  Future<Uint8List> sign(String alias, Uint8List data) async {
    throw StateError('no key');
  }

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {}

  @override
  Future<bool> keyExists(String alias) async => false;

  @override
  Future<void> deleteKey(String alias) async {}
}
