import 'dart:convert';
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
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/probes/sudo_flavor_probe.dart';
import 'package:kelola/domain/probes/sudoers_install_probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/services/web_lens.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/presentation/widgets/enable_kelola_sudo_flow.dart';
import 'package:kelola/providers.dart';

const _p = 'hendra ALL=(root) NOPASSWD: ';

const _nginx = DetectedService(
  id: ServiceId.nginx,
  state: ServiceState.running,
  unit: 'nginx.service',
  binaries: {'nginx': '/usr/sbin/nginx'},
);

const _fpm = DetectedService(
  id: ServiceId.phpFpm,
  state: ServiceState.running,
  unit: 'php8.3-fpm.service',
  binaries: {'php-fpm8.3': '/usr/sbin/php-fpm8.3'},
);

const _mariadb = DetectedService(
  id: ServiceId.mariadb,
  state: ServiceState.running,
  unit: 'mariadb.service',
  binaries: {'mariadb': '/usr/bin/mariadb'},
);

const _mysql = DetectedService(
  id: ServiceId.mysql,
  state: ServiceState.running,
  unit: 'mysql.service',
  binaries: {'mysql': '/usr/bin/mysql'},
);

const _postgres = DetectedService(
  id: ServiceId.postgres,
  state: ServiceState.running,
  unit: 'postgresql.service',
  binaries: {'psql': '/usr/bin/psql'},
);

const _containerDb = DetectedService(
  id: ServiceId.postgres,
  state: ServiceState.running,
  container: 'db',
  binaries: {'psql': '/usr/bin/psql'},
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

/// Root lines of the shape earlier builds wrote for MariaDB (the lens has no
/// sudo leg now); the sheet footer only reads their run-as.
final _mariadbLines = [
  for (final a in dbClientCalls(DbEngine.mysqlFamily, '/usr/bin/mariadb', sudo: true))
    '$_p${sudoersEscapeArgs(a)}',
];

void main() {
  test('enable sudo flow has no group picker; always applies default set', () {
    final src = File(
      'lib/presentation/widgets/enable_kelola_sudo_flow.dart',
    ).readAsStringSync();
    expect(src, isNot(contains('FilterPill')));
    expect(src, isNot(contains('preselected')));
    expect(src, contains('defaultKelolaSudoersGroups'));
    expect(src, contains('Review and apply'));
  });

  test('lens services: host services with a lens, one per id, by id', () {
    expect(
      enableLensServices([_fpm, _mariadb, _containerDb, _nginx], null)
          .map((s) => s.id),
      [ServiceId.nginx, ServiceId.mariadb, ServiceId.phpFpm],
    );
    expect(enableLensLabel([_nginx]), 'nginx lens');
    expect(
      enableLensLabel([_nginx, _mariadb, _fpm]),
      'nginx, MariaDB and PHP-FPM lenses',
    );
  });

  test('lensGrantSheetFooter: run-as and config test from the lines', () {
    const pg = 'hendra ALL=(postgres) NOPASSWD: /usr/bin/psql -X';
    expect(
      lensGrantSheetFooter(['$_p/usr/sbin/nginx -t', '$_p/usr/sbin/nginx -T']),
      webGrantSheetFooter,
    );
    expect(
      lensGrantSheetFooter(['$_p/usr/sbin/php-fpm8.3 -t']),
      webGrantSheetFooter,
    );
    expect(
      lensGrantSheetFooter(_mariadbLines),
      'These rules let this login run the listed commands as root.',
    );
    expect(
      lensGrantSheetFooter([pg]),
      'These rules let this login run the listed commands as postgres.',
    );
    expect(
      lensGrantSheetFooter([..._mariadbLines, pg]),
      'These rules let this login run the listed commands as root (the '
      'PostgreSQL line as postgres).',
    );
    // A tail line alone is no config test.
    expect(
      lensGrantSheetFooter(['$_p/usr/bin/tail -n 60 /var/log/nginx/error.log']),
      'These rules let this login run the listed commands as root.',
    );
  });

  group('one tap on a LEMP host (M53 Task 11)', () {
    late KelolaDatabase db;
    late HostRepository repo;
    late _Pool pool;
    late Host host;
    late ServiceLensStore store;

    setUp(() async {
      db = KelolaDatabase.memory();
      repo = HostRepository(db);
      pool = _Pool(repository: repo);
      host = await repo.insert(
        alias: 'web01',
        address: '192.168.1.10',
        port: 22,
        username: 'hendra',
      );
      await repo.saveFacts(host.id, _facts());
      store = ServiceLensStore.memory();
      await store.write(
        host.id,
        ServiceDetection(
          services: const [_nginx, _fpm, _mariadb, _containerDb],
          listeningPorts: const [],
          readAt: DateTime.now().toUtc(),
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    Future<void> frames(WidgetTester tester, [int n = 12]) async {
      for (var i = 0; i < n; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
    }

    Future<void> pumpLauncher(
      WidgetTester tester, {
      DetectedService? current,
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
            serviceLensStoreProvider.overrideWith((ref) async => store),
            hardwareSignerProvider.overrideWithValue(_BoomSigner()),
            enrollmentProvider.overrideWith(_ReadyEnrollment.new),
          ],
          child: KelolaApp(
            home: Consumer(
              builder: (context, ref, _) => Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: () => runEnableKelolaSudoFlow(
                      context: context,
                      ref: ref,
                      host: host,
                      webService: current,
                    ),
                    child: const Text('go'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await frames(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'go'));
      await frames(tester, 12);
    }

    Future<void> applyAll(WidgetTester tester) async {
      await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
      await frames(tester, 8);
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await frames(tester, 8);
      await tester.enterText(find.byType(TextField), 's3cret');
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await frames(tester, 40);
      for (var i = 0; i < 3; i++) {
        final add = find.widgetWithText(FilledButton, 'Add lines');
        if (add.evaluate().isEmpty) break;
        await tester.tap(add);
        await frames(tester, 40);
      }
    }

    Future<void> dispose(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }

    testWidgets(
      'the preview lists the nginx and PHP-FPM lens lines, none for '
      'MariaDB, and one password writes each',
      (tester) async {
        pool.flavor = const ClassicSudo(1, 9, 15);
        await pumpLauncher(tester);
        expect(
          find.textContaining(
            '# path: $kelolaWebSudoersPath  mode: 0440\n'
            '$_p/usr/sbin/nginx -t\n'
            '$_p/usr/sbin/nginx -T\n'
            '$_p/usr/sbin/php-fpm8.3 -t',
          ),
          findsOneWidget,
        );
        // MariaDB has no sudo leg; the container's PostgreSQL gets nothing.
        expect(find.textContaining('/usr/bin/mariadb'), findsNothing);
        expect(find.textContaining('/usr/bin/psql'), findsNothing);
        expect(find.text(enableDbClassicOnlyCopy), findsNothing);

        await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
        await frames(tester, 8);
        expect(
          find.textContaining(
            'Also adds exact read-only lines for the nginx and PHP-FPM '
            'lenses to $kelolaWebSudoersPath.',
          ),
          findsOneWidget,
        );
        // The PHP-FPM unit lines come with the config gate.
        expect(
          find.textContaining(
            'Service lines for nginx.service and php8.3-fpm.service are kept '
            'only if',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
        await frames(tester, 8);
        expect(pool.probes.whereType<SudoersInstallProbe>(), isEmpty);

        await tester.tap(find.widgetWithText(FilledButton, 'go'));
        await frames(tester, 12);
        await applyAll(tester);

        final install = pool.probes.whereType<SudoersInstallProbe>().single;
        expect(install.webUnitGates.map((g) => (g.unit, g.id)), [
          ('nginx.service', ServiceId.nginx),
          ('php8.3-fpm.service', ServiceId.phpFpm),
        ]);
        expect(
          install.webUnitGates.last.binary,
          '/usr/sbin/php-fpm8.3',
        );
        expect(install.spec.content, contains('php8.3-fpm.service'));

        final grants = pool.probes.whereType<WebSudoersGrantProbe>().toList();
        final byId = {for (final g in grants) g.grant.id: g.grant.lines};
        expect(byId[ServiceId.nginx], [
          '$_p/usr/sbin/nginx -t',
          '$_p/usr/sbin/nginx -T',
        ]);
        expect(byId.containsKey(ServiceId.mariadb), isFalse);
        // PHP-FPM is read again for its log, which the user then added.
        expect(byId[ServiceId.phpFpm], [
          '$_p/usr/sbin/php-fpm8.3 -t',
          '$_p/usr/bin/tail -n 200 /var/log/php8.3-fpm.log',
        ]);
        expect(pool.probes.whereType<PhpFpmLensProbe>(), hasLength(1));
        // The read that finds the log path never falls back to sudo.
        expect(
          pool.probes.whereType<PhpFpmLensProbe>().single.allowSudo,
          isFalse,
        );
        expect(pool.probes.whereType<WebLensProbe>(), hasLength(1));
        expect(find.text('sudoers installed · verified'), findsOneWidget);
        // Each write used the one password, from stdin only.
        expect(pool.grantStdins.toSet(), {utf8.encode('s3cret\n').join(',')});
        await dispose(tester);
      },
    );

    testWidgets('PHP-FPM log lines found after the preview are asked for', (
      tester,
    ) async {
      pool.flavor = const ClassicSudo(1, 9, 15);
      await pumpLauncher(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
      await frames(tester, 8);
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await frames(tester, 8);
      await tester.enterText(find.byType(TextField), 's3cret');
      await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
      await frames(tester, 40);
      // nginx's own read named no extra file; PHP-FPM names its log.
      expect(find.text(webExtraLinesTitle(_fpm)), findsOneWidget);
      expect(find.text('Add PHP-FPM log lines?'), findsOneWidget);
      expect(
        find.text(
          '$kelolaWebSudoersPath\n'
          '$_p/usr/bin/tail -n 200 /var/log/php8.3-fpm.log',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(OutlinedButton, 'Skip'));
      await frames(tester, 40);
      final fpm = pool.probes
          .whereType<WebSudoersGrantProbe>()
          .where((g) => g.grant.id == ServiceId.phpFpm)
          .single;
      expect(fpm.grant.lines, ['$_p/usr/sbin/php-fpm8.3 -t']);
      await dispose(tester);
    });

    testWidgets(
      'sudo-rs: no database line, and the preview says to use the setup SQL',
      (tester) async {
        await tester.runAsync(
          () => store.write(
            host.id,
            ServiceDetection(
              services: const [_nginx, _fpm, _postgres],
              listeningPorts: const [],
              readAt: DateTime.now().toUtc(),
            ),
          ),
        );
        pool.flavor = const SudoRs('0.2.13');
        await pumpLauncher(tester, current: _postgres);
        expect(find.textContaining('/usr/bin/psql'), findsNothing);
        expect(find.text(enableDbClassicOnlyCopy), findsOneWidget);
        expect(
          enableDbClassicOnlyCopy,
          'Database rules need classic sudo; use the setup SQL in the lens.',
        );
        await applyAll(tester);
        final ids = pool.probes
            .whereType<WebSudoersGrantProbe>()
            .map((g) => g.grant.id);
        expect(ids, isNot(contains(ServiceId.postgres)));
        expect(ids, containsAll([ServiceId.nginx, ServiceId.phpFpm]));
        await dispose(tester);
      },
    );

    for (final (db, client) in [
      (_mysql, '/usr/bin/mysql'),
      (_mariadb, '/usr/bin/mariadb'),
    ]) {
      for (final flavor in <SudoFlavor>[
        const ClassicSudo(1, 9, 15),
        const SudoRs('0.2.13'),
      ]) {
        testWidgets('${descriptorFor(db.id).label}: no database line and no '
            'classic-sudo note (${flavor.runtimeType})', (tester) async {
          await tester.runAsync(
            () => store.write(
              host.id,
              ServiceDetection(
                services: [_nginx, db],
                listeningPorts: const [],
                readAt: DateTime.now().toUtc(),
              ),
            ),
          );
          pool.flavor = flavor;
          await pumpLauncher(tester, current: db);
          expect(find.textContaining(client), findsNothing);
          expect(find.text(enableDbClassicOnlyCopy), findsNothing);
          await applyAll(tester);
          final ids = pool.probes
              .whereType<WebSudoersGrantProbe>()
              .map((g) => g.grant.id);
          expect(ids, isNot(contains(db.id)));
          await dispose(tester);
        });
      }
    }

    testWidgets('an unknown sudo gets no database line either', (tester) async {
      await tester.runAsync(
        () => store.write(
          host.id,
          ServiceDetection(
            services: const [_nginx, _postgres],
            listeningPorts: const [],
            readAt: DateTime.now().toUtc(),
          ),
        ),
      );
      pool.flavor = const UnknownSudo();
      await pumpLauncher(tester);
      expect(find.textContaining('/usr/bin/psql'), findsNothing);
      expect(find.text(enableDbClassicOnlyCopy), findsOneWidget);
      await dispose(tester);
    });

    group('the confirm sheet says who the lens rules run as', () {
      const configSentence = 'The config test loads modules';

      Future<String> footer(
        WidgetTester tester,
        List<DetectedService> services,
      ) async {
        // Real async: the store's write does not finish under fake time.
        await tester.runAsync(
          () => store.write(
            host.id,
            ServiceDetection(
              services: services,
              listeningPorts: const [],
              readAt: DateTime.now().toUtc(),
            ),
          ),
        );
        pool.flavor = const ClassicSudo(1, 9, 15);
        await pumpLauncher(tester);
        await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
        await frames(tester, 8);
        final t = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data ?? '')
            .where((d) => d.startsWith('These rules let this login'))
            .toList();
        expect(t, hasLength(1));
        return t.single;
      }

      testWidgets('PostgreSQL only: as postgres, no config-test sentence', (
        tester,
      ) async {
        final f = await footer(tester, const [_postgres]);
        expect(
          f,
          'These rules let this login run the listed commands as postgres.',
        );
        await dispose(tester);
      });

      testWidgets('MariaDB only: no lens rules, so no footer', (
        tester,
      ) async {
        await tester.runAsync(
          () => store.write(
            host.id,
            ServiceDetection(
              services: const [_mariadb],
              listeningPorts: const [],
              readAt: DateTime.now().toUtc(),
            ),
          ),
        );
        pool.flavor = const ClassicSudo(1, 9, 15);
        await pumpLauncher(tester);
        expect(find.textContaining('/usr/bin/mariadb'), findsNothing);
        await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
        await frames(tester, 8);
        expect(
          find.textContaining('These rules let this login'),
          findsNothing,
        );
        expect(find.textContaining('MariaDB lens'), findsNothing);
        await dispose(tester);
      });

      testWidgets('web and PostgreSQL: as root, PostgreSQL as postgres, and '
          'the config-test sentence', (tester) async {
        final f = await footer(tester, const [_nginx, _postgres]);
        expect(
          f,
          startsWith(
            'These rules let this login run the listed commands as root '
            '(the PostgreSQL line as postgres). $configSentence',
          ),
        );
        await dispose(tester);
      });
    });

    for (final error in <Object>[
      StateError('connection reset'),
      KelolaException('timed out'),
    ]) {
      testWidgets('a lens rule write that fails (${error.runtimeType}) is '
          'not reported as verified, and says where to check', (tester) async {
        pool.flavor = const ClassicSudo(1, 9, 15);
        pool.grantErrors = {ServiceId.phpFpm: error};
        await pumpLauncher(tester);
        await applyAll(tester);
        expect(find.text('sudoers installed · verified'), findsNothing);
        expect(find.text(enableLensUnconfirmedSnack), findsOneWidget);
        expect(
          find.textContaining(
            'PHP-FPM: could not confirm its lens rules in '
            '$kelolaWebSudoersPath.',
            findRichText: true,
          ),
          findsOneWidget,
        );
        // nginx's lines still went in.
        expect(
          pool.probes
              .whereType<WebSudoersGrantProbe>()
              .map((g) => g.grant.id),
          contains(ServiceId.nginx),
        );
        await dispose(tester);
      });
    }

    testWidgets('a refused PHP-FPM unit gate says which unit and why', (
      tester,
    ) async {
      pool.flavor = const ClassicSudo(1, 9, 15);
      pool.installRefusals = const [
        WebUnitRefusal(
          unit: 'php8.3-fpm.service',
          refusal: WebGrantConfigRefusal(
            path: '/etc/php/8.3/fpm/pool.d/www.conf',
            reason: WebConfigRefusalReason.mode,
          ),
        ),
      ];
      await pumpLauncher(tester);
      await applyAll(tester);
      expect(
        find.textContaining(
          'php8.3-fpm.service start, stop, restart and reload not granted: '
          '/etc/php/8.3/fpm/pool.d/www.conf is writable by group or others.',
          findRichText: true,
        ),
        findsOneWidget,
      );
      await dispose(tester);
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
  final grantStdins = <String>[];
  SudoFlavor flavor = const ClassicSudo(1, 9, 15);
  List<WebUnitRefusal> installRefusals = const [];
  Map<ServiceId, Object> grantErrors = const {};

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
    if (probe is SudoersFileExistsProbe) return false as T;
    if (probe is SudoFlavorProbe) return flavor as T;
    if (probe is SudoersInstallProbe) {
      return SudoersInstallResult(ok: true, unitRefusals: installRefusals)
          as T;
    }
    if (probe is WebLensProbe) {
      return WebLens(
            id: ServiceId.nginx,
            readAt: DateTime.now().toUtc(),
            activeState: 'active',
            configOk: true,
          )
          as T;
    }
    if (probe is PhpFpmLensProbe) {
      return PhpFpmLens(
            readAt: DateTime.now().toUtc(),
            activeState: 'active',
            configOk: true,
            errorLogPath: '/var/log/php8.3-fpm.log',
            toolPaths: const {'tail': '/usr/bin/tail'},
          )
          as T;
    }
    if (probe is WebSudoersGrantProbe) {
      grantStdins.add((stdinBytes ?? const []).join(','));
      final error = grantErrors[(probe as WebSudoersGrantProbe).grant.id];
      if (error != null) throw error;
      return probe.parse(webGrantOkMarker, '', 0);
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
