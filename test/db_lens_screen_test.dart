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
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/probes/sudo_flavor_probe.dart';
import 'package:kelola/domain/probes/sudoers_install_probe.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_parser.dart';
import 'package:kelola/domain/services/db_lens_sql.dart';
import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/presentation/screens/db_lens_screen.dart';
import 'package:kelola/providers.dart';

const _mariadb = DetectedService(
  id: ServiceId.mariadb,
  state: ServiceState.running,
  unit: 'mariadb.service',
  version: '10.11.6',
  binaries: {'mariadb': '/usr/bin/mariadb'},
);

const _mysql = DetectedService(
  id: ServiceId.mysql,
  state: ServiceState.running,
  unit: 'mysql.service',
  version: '8.0.40',
  binaries: {'mysql': '/usr/bin/mysql'},
);

const _postgres = DetectedService(
  id: ServiceId.postgres,
  state: ServiceState.running,
  unit: 'postgresql.service',
  version: '16.4',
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

final _query120 = ('SELECT * FROM orders WHERE customer_id = 42 AND '
        'status IN (1, 2, 3) ORDER BY created_at DESC LIMIT 100 OFFSET 0 '
        'FOR UPDATE')
    .padRight(120, 'x')
    .substring(0, 120);

DbLens _okLens({
  ServiceId id = ServiceId.mariadb,
  DbAccess leg = DbAccess.plain,
  bool? readOnly,
  DbReplica? replica = const DbReplica(
    ioRunning: true,
    sqlRunning: true,
    lagSeconds: 2,
  ),
  Map<DbLensSection, String> sectionErrors = const {},
  int? downstream,
}) =>
    DbLens(
      id: id,
      readAt: DateTime.now().toUtc(),
      leg: leg,
      unitState: 'active',
      version: '10.11.6-MariaDB',
      uptime: const Duration(days: 3),
      connections: 42,
      maxConnections: 151,
      readOnly: readOnly,
      sessions: [
        DbSession(
          id: 11,
          user: 'app',
          db: 'shop',
          command: 'Query',
          time: const Duration(seconds: 75),
          state: 'Sending data',
          query: _query120,
        ),
        const DbSession(
          id: 12,
          user: 'app',
          db: 'shop',
          command: 'Sleep',
          time: Duration(seconds: 300),
        ),
        const DbSession(
          id: 13,
          user: 'report',
          db: 'shop',
          command: 'Query',
          time: Duration(seconds: 3),
          query: 'SELECT 1',
        ),
      ],
      replica: replica,
      downstreamReplicas: downstream,
      sizes: const [
        (name: 'shop', bytes: 3 * 1024 * 1024 * 1024),
        (name: 'wiki', bytes: 512 * 1024 * 1024),
      ],
      hitReads: 992,
      missReads: 8,
      sectionErrors: sectionErrors,
    );

DbLens _denied({
  bool sudoRefused = true,
  bool sudoMissing = false,
  ServiceId id = ServiceId.mariadb,
}) =>
    DbLens(
      id: id,
      readAt: DateTime.now().toUtc(),
      leg: DbAccess.denied,
      sudoRefused: sudoRefused,
      sudoMissing: sudoMissing,
      unitState: 'active',
      sectionErrors: {
        for (final s in DbLensSection.values) s: dbNeedsAccess,
      },
    );

void main() {
  group('dbAllowSudo', () {
    test('denied never tries sudo on its own; asking always does', () {
      expect(dbAllowSudo(cached: null, userAsked: false), isTrue);
      expect(dbAllowSudo(cached: DbAccess.plain, userAsked: false), isTrue);
      expect(dbAllowSudo(cached: DbAccess.sudo, userAsked: false), isTrue);
      expect(dbAllowSudo(cached: DbAccess.denied, userAsked: false), isFalse);
      expect(dbAllowSudo(cached: DbAccess.denied, userAsked: true), isTrue);
    });
  });

  group('dbSetupSql', () {
    test('MariaDB: unix_socket, PROCESS and REPLICATION CLIENT, then '
        'SLAVE MONITOR on its own commented line', () {
      final sql = dbSetupSql(ServiceId.mariadb, 'deploy');
      expect(sql, contains(
        "CREATE USER 'deploy'@'localhost' IDENTIFIED VIA unix_socket;",
      ));
      expect(sql, contains(
        "GRANT PROCESS, REPLICATION CLIENT ON *.* TO 'deploy'@'localhost';",
      ));
      final lines = sql.split('\n');
      final monitor = lines.indexOf(
        "GRANT SLAVE MONITOR ON *.* TO 'deploy'@'localhost';",
      );
      expect(monitor, greaterThan(0));
      expect(lines[monitor - 1], '-- MariaDB 10.5.9 and later');
      expect(sql, isNot(contains('performance_schema')));
    });

    test('MySQL 8: auth_socket, no SLAVE MONITOR', () {
      final sql = dbSetupSql(ServiceId.mysql, 'deploy');
      expect(sql, contains(
        "CREATE USER 'deploy'@'localhost' IDENTIFIED WITH auth_socket;",
      ));
      expect(sql, contains(
        "GRANT PROCESS, REPLICATION CLIENT ON *.* TO 'deploy'@'localhost';",
      ));
      expect(sql, isNot(contains('SLAVE MONITOR')));
    });

    test('a MySQL service whose version says MariaDB gets the MariaDB text',
        () {
      final sql = dbSetupSql(
        ServiceId.mysql,
        'deploy',
        versionHint: '10.11.6-MariaDB-0ubuntu0.24.04.1',
      );
      expect(sql, contains('IDENTIFIED VIA unix_socket'));
    });

    test('PostgreSQL: a login role with pg_monitor', () {
      final sql = dbSetupSql(ServiceId.postgres, 'deploy');
      expect(
        sql,
        'CREATE ROLE "deploy" LOGIN;\nGRANT pg_monitor TO "deploy";',
      );
    });

    test('an unsafe login gets the placeholder', () {
      for (final bad in ["x'; DROP USER root; --", 'a b', '9lives', '']) {
        for (final id in const [
          ServiceId.mariadb,
          ServiceId.mysql,
          ServiceId.postgres,
        ]) {
          final sql = dbSetupSql(id, bad);
          expect(sql, contains('<your-login>'), reason: '$id $bad');
          if (bad.isNotEmpty) {
            expect(sql, isNot(contains(bad)), reason: '$id $bad');
          }
        }
      }
    });

    test('the notes say what the user sees and what needs PROCESS', () {
      final my = dbSetupNotes(ServiceId.mariadb);
      expect(my, contains('Schema sizes show only schemas'));
      expect(my, contains('PROCESS'));
      final pg = dbSetupNotes(ServiceId.postgres);
      expect(pg, contains('Schema sizes show only schemas'));
      expect(pg, contains('pg_monitor'));
    });
  });

  group('dbReadGrantFor', () {
    const host = Host(
      id: 'h1',
      alias: 'db01',
      address: '10.0.0.5',
      port: 22,
      username: 'hendra',
      keyAlias: 'k',
    );

    test('MariaDB and MySQL: no line, even on classic sudo', () {
      for (final service in [_mariadb, _mysql]) {
        expect(
          dbReadGrantFor(
            host: host,
            service: service,
            facts: _facts(),
            flavor: const ClassicSudo(1, 9, 15),
          ),
          isNull,
          reason: '${service.id}',
        );
      }
    });

    test('PostgreSQL runs as postgres', () {
      final lines = dbReadGrantFor(
        host: host,
        service: _postgres,
        facts: _facts(),
        flavor: const ClassicSudo(1, 9, 15),
      );
      expect(lines, hasLength(postgresLensCalls.length));
      for (final l in lines!) {
        expect(l, startsWith('hendra ALL=(postgres) NOPASSWD: /usr/bin/psql '));
      }
    });

    test('sudo-rs, unknown sudo, no facts, a container: nothing', () {
      for (final flavor in const <SudoFlavor?>[
        SudoRs('0.2.13'),
        UnknownSudo(),
        null,
      ]) {
        expect(
          dbReadGrantFor(
            host: host,
            service: _postgres,
            facts: _facts(),
            flavor: flavor,
          ),
          isNull,
        );
      }
      expect(
        dbReadGrantFor(
          host: host,
          service: _postgres,
          facts: null,
          flavor: const ClassicSudo(1, 9, 15),
        ),
        isNull,
      );
      expect(
        dbReadGrantFor(
          host: host,
          service: const DetectedService(
            id: ServiceId.postgres,
            state: ServiceState.running,
            container: 'db',
            binaries: {'psql': '/usr/bin/psql'},
          ),
          facts: _facts(),
          flavor: const ClassicSudo(1, 9, 15),
        ),
        isNull,
      );
    });
  });

  group('stat values', () {
    test('connections', () {
      expect(dbConnectionsValue(_okLens()), '42/151');
      expect(
        dbConnectionsValue(DbLens(id: ServiceId.mariadb, readAt: DateTime(0))),
        'unknown',
      );
    });

    test('replication: lag, primary, standby, n/a, unknown', () {
      expect(dbReplicationValue(_okLens()), 'lag 2s');
      expect(
        dbReplicationValue(_okLens(replica: null, downstream: 2)),
        'primary',
      );
      expect(
        dbReplicationValue(
          _okLens(
            id: ServiceId.postgres,
            replica: const DbReplica(isStandby: true, walReceiver: true),
          ),
        ),
        'standby',
      );
      expect(dbReplicationValue(_okLens(replica: null)), 'n/a');
      expect(
        dbReplicationValue(_okLens(replica: null, downstream: 0)),
        'n/a',
      );
      // C2: never "primary" from missing data.
      expect(
        dbReplicationValue(
          _okLens(
            replica: null,
            downstream: 2,
            sectionErrors: const {
              DbLensSection.replication: dbReplicationDenied,
            },
          ),
        ),
        'unknown',
      );
      expect(dbReplicationValue(_denied()), 'unknown');
    });

    test('hit ratio', () {
      expect(dbHitRatioValue(_okLens()), '99.2%');
      expect(dbHitRatioValue(_denied()), 'unknown');
    });
  });

  group('session filters', () {
    test('all / active / long', () {
      final s = _okLens().sessions;
      expect(filterDbSessions(s, DbSessionFilter.all), hasLength(3));
      expect(
        [for (final x in filterDbSessions(s, DbSessionFilter.active)) x.id],
        [11, 13],
      );
      expect(
        [for (final x in filterDbSessions(s, DbSessionFilter.long)) x.id],
        [11, 12],
      );
    });

    test('PostgreSQL idle is not active', () {
      const s = [
        DbSession(id: 1, state: 'idle', time: Duration(seconds: 5)),
        DbSession(id: 2, state: 'active', time: Duration(seconds: 5)),
      ];
      expect(
        [for (final x in filterDbSessions(s, DbSessionFilter.active)) x.id],
        [2],
      );
    });

    test('empty copy', () {
      expect(dbSessionEmptyCopy(DbSessionFilter.all), 'No sessions.');
      expect(
        dbSessionEmptyCopy(DbSessionFilter.active),
        'No active sessions.',
      );
      expect(
        dbSessionEmptyCopy(DbSessionFilter.long),
        'No sessions running 60 s or more.',
      );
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
        alias: 'db01',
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
      DetectedService service = _mariadb,
      required ServiceLensStore store,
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
            home: DbLensScreen(hostId: host.id, service: service),
          ),
        ),
      );
      await frames(tester);
    }

    Future<void> dispose(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }

    Future<void> pullToRefresh(WidgetTester tester) async {
      unawaited(
        tester
            .state<RefreshIndicatorState>(find.byType(RefreshIndicator))
            .show(),
      );
      await frames(tester, 30);
    }

    Finder pill(String label) => find.byWidgetPredicate(
          (w) => w is FilterPill && w.label == label,
        );

    StatCard card(WidgetTester tester, String label) => tester
        .widgetList<StatCard>(find.byType(StatCard))
        .firstWhere((s) => s.label == label);

    for (final (service, copy, label) in [
      (_mysql, dbMysqlLoginOnlyCopy, 'MySQL'),
      (_mariadb, dbMariadbLoginOnlyCopy, 'MariaDB'),
    ]) {
      testWidgets('$label needs access: setup SQL and a plain Try again, '
          'no sudo, no Enable', (tester) async {
        final store = ServiceLensStore.memory();
        pool.lensFor = (_) => _denied(id: service.id, sudoRefused: false);
        await pumpLens(tester, service: service, store: store);
        // The probe never runs sudo for this service.
        expect(pool.dbCommands.single, isNot(contains('sudo')));
        final err = tester.widget<ActionableError>(find.byType(ActionableError));
        expect(
          err.snippet,
          dbSetupSql(service.id, 'hendra', versionHint: service.version),
        );
        if (service.id == ServiceId.mariadb) {
          expect(
            err.snippet,
            contains("GRANT SLAVE MONITOR ON *.* TO 'hendra'@'localhost';"),
          );
        }
        expect(err.body, contains(copy));
        expect(err.body, isNot(contains('sudo')));
        expect(
          copy,
          "Kelola reads $label only through your login's own access.",
        );
        expect(find.text(dbEnableSudoLabel), findsNothing);
        expect(find.text(dbTryAgainLabel), findsNothing);
        final again = tester.widget<ServiceRow>(
          find.widgetWithText(ServiceRow, dbTryAgainPlainLabel),
        );
        expect(again.meta, isNot(contains('sudo')));
        expect(again.detail, contains(label));
        expect(pool.probes.whereType<SudoFlavorProbe>(), isEmpty);
        // Try again reads once more, still without sudo.
        await tester.tap(find.widgetWithText(ServiceRow, dbTryAgainPlainLabel));
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 50));
        }
        expect(pool.dbCommands, hasLength(2));
        expect(pool.dbCommands.last, isNot(contains('sudo')));
        await dispose(tester);
      });
    }

    testWidgets('a read without a temporary file shows its own error and '
        'remembers no leg', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => parseDbLens(
        '@leg=error\n',
        id: ServiceId.mariadb,
        now: DateTime.utc(2026, 12, 1),
        unitState: 'active',
      );
      await pumpLens(tester, store: store);
      expect(find.textContaining(dbTempFileError), findsWidgets);
      expect(find.text(dbNeedsAccess), findsNothing);
      expect(
        (await store.readMemo(host.id))?.dbAccess[ServiceId.mariadb],
        isNull,
      );
      await dispose(tester);
    });

    testWidgets('RF2: first open tries sudo; denied is remembered; the next '
        'open does not try sudo; pull-to-refresh does', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (p) => _denied(id: ServiceId.postgres, sudoRefused: p.allowSudo);

      await pumpLens(tester, service: _postgres, store: store);
      expect(pool.dbCommands, hasLength(1));
      expect(pool.dbCommands.single, contains('sudo -n'));
      expect(
        (await store.readMemo(host.id))?.dbAccess[ServiceId.postgres],
        DbAccess.denied,
      );
      await dispose(tester);

      pool.dbCommands.clear();
      await pumpLens(tester, service: _postgres, store: store);
      expect(pool.dbCommands, hasLength(1));
      expect(pool.dbCommands.single, isNot(contains('sudo')));

      await pullToRefresh(tester);
      expect(pool.dbCommands, hasLength(2));
      expect(pool.dbCommands.last, contains('sudo -n'));
      await dispose(tester);
    });

    testWidgets('Try again with sudo runs the sudo leg', (tester) async {
      final store = ServiceLensStore.memory();
      await store.updateMemo(
        host.id,
        (m) => m.copyWith(dbAccess: {ServiceId.postgres: DbAccess.denied}),
      );
      pool.lensFor = (p) => _denied(id: ServiceId.postgres, sudoRefused: false);
      await pumpLens(tester, service: _postgres, store: store);
      expect(pool.dbCommands.single, isNot(contains('sudo')));
      expect(find.text(dbTryAgainLabel), findsOneWidget);
      await tester.tap(find.text(dbTryAgainLabel));
      await frames(tester, 20);
      expect(pool.dbCommands, hasLength(2));
      expect(pool.dbCommands.last, contains('sudo -n'));
      await dispose(tester);
    });

    testWidgets('each read stores the leg that answered', (tester) async {
      final store = ServiceLensStore.memory();
      for (final leg in [DbAccess.sudo, DbAccess.plain]) {
        pool.lensFor = (_) => _okLens(leg: leg);
        await pumpLens(tester, store: store);
        expect(
          (await store.readMemo(host.id))?.dbAccess[ServiceId.mariadb],
          leg,
        );
        await dispose(tester);
      }
    });

    testWidgets('needs access (sudo refused, classic sudo): setup SQL with '
        'the login, Enable and Try again rows', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _denied(id: ServiceId.postgres);
      await pumpLens(tester, service: _postgres, store: store);
      expect(find.text(dbNeedsAccess), findsWidgets);
      final err = tester.widget<ActionableError>(find.byType(ActionableError));
      expect(err.title, dbNeedsAccess);
      expect(err.snippet, dbSetupSql(ServiceId.postgres, 'hendra'));
      expect(err.snippet, contains('CREATE ROLE "hendra" LOGIN;'));
      final sql = tester
          .widgetList<SelectableText>(find.byType(SelectableText))
          .firstWhere((t) => t.data == err.snippet);
      expect(sql.style?.fontFamily, KelolaType.mono(color: Colors.white).fontFamily);
      expect(find.byTooltip('Copy'), findsWidgets);
      expect(find.text(dbSetupNotes(ServiceId.postgres)), findsOneWidget);
      expect(find.widgetWithText(ServiceRow, dbEnableSudoLabel), findsOneWidget);
      // The count is the lines the grant builds (one per client call),
      // all in kelola-web. The flow also writes kelola, so that file is the
      // meta.
      final built = webGrantLines(
        user: 'hendra',
        id: ServiceId.postgres,
        binaries: _postgres.binaries,
        flavor: const ClassicSudo(1, 9, 15),
      );
      expect(built, hasLength(postgresLensCalls.length));
      final enable = tester.widget<ServiceRow>(
        find.widgetWithText(ServiceRow, dbEnableSudoLabel),
      );
      expect(
        enable.detail,
        'Adds ${built.length} exact read-only lines, one per client call, '
        'in kelola-web.',
      );
      expect(enable.meta, kelolaSudoersPath);
      expect(find.widgetWithText(ServiceRow, dbTryAgainLabel), findsOneWidget);
      expect(find.text(dbSudoRsCopy), findsNothing);
      // Nothing about sessions or sizes is shown without access.
      expect(find.text('SESSIONS'), findsNothing);
      expect(pool.probes.whereType<SudoFlavorProbe>(), hasLength(1));
      await dispose(tester);
    });

    testWidgets('C3: the database refused root: says so, no Enable',
        (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _denied(id: ServiceId.postgres, sudoRefused: false);
      await pumpLens(tester, service: _postgres, store: store);
      final err = tester.widget<ActionableError>(find.byType(ActionableError));
      expect(err.body, contains('refused the root socket login'));
      expect(err.snippet, contains('CREATE ROLE "hendra" LOGIN;'));
      expect(find.text(dbEnableSudoLabel), findsNothing);
      expect(find.widgetWithText(ServiceRow, dbTryAgainLabel), findsOneWidget);
      expect(
        (await store.readMemo(host.id))?.dbAccess[ServiceId.postgres],
        DbAccess.denied,
      );
      await dispose(tester);
    });

    testWidgets('C4: sudo-rs gets the classic-sudo line, no Enable',
        (tester) async {
      final store = ServiceLensStore.memory();
      pool.flavor = const SudoRs('0.2.13');
      pool.lensFor = (_) => _denied(id: ServiceId.postgres);
      await pumpLens(tester, service: _postgres, store: store);
      expect(find.text(dbSudoRsCopy), findsOneWidget);
      expect(find.text(dbEnableSudoLabel), findsNothing);
      await dispose(tester);
    });

    group('E4: needs access after a cached denied', () {
      Future<ServiceLensStore> deniedStore() async {
        final store = ServiceLensStore.memory();
        await store.updateMemo(
          host.id,
          (m) => m.copyWith(dbAccess: {ServiceId.postgres: DbAccess.denied}),
        );
        return store;
      }

      testWidgets('sudo not tried: reads the flavor, offers Enable and Try '
          'again', (tester) async {
        final store = await deniedStore();
        pool.lensFor = (p) => _denied(id: ServiceId.postgres, sudoRefused: false);
        await pumpLens(tester, service: _postgres, store: store);
        expect(pool.dbCommands.single, isNot(contains('sudo')));
        expect(pool.probes.whereType<SudoFlavorProbe>(), hasLength(1));
        final err = tester.widget<ActionableError>(find.byType(ActionableError));
        expect(err.body, contains('Sudo was not tried'));
        expect(err.body, isNot(contains('refused the root socket login')));
        expect(find.widgetWithText(ServiceRow, dbEnableSudoLabel), findsOneWidget);
        expect(find.widgetWithText(ServiceRow, dbTryAgainLabel), findsOneWidget);
        await dispose(tester);
      });

      testWidgets('sudo not tried on sudo-rs: the classic-sudo copy, no '
          'Enable', (tester) async {
        final store = await deniedStore();
        pool.flavor = const SudoRs('0.2.13');
        pool.lensFor = (p) => _denied(id: ServiceId.postgres, sudoRefused: false);
        await pumpLens(tester, service: _postgres, store: store);
        expect(find.text(dbSudoRsCopy), findsOneWidget);
        expect(find.text(dbEnableSudoLabel), findsNothing);
        expect(find.widgetWithText(ServiceRow, dbTryAgainLabel), findsOneWidget);
        await dispose(tester);
      });

      testWidgets('no sudo binary: its own copy, no Enable', (tester) async {
        final store = ServiceLensStore.memory();
        pool.lensFor = (p) => _denied(id: ServiceId.postgres, sudoRefused: false, sudoMissing: true);
        await pumpLens(tester, service: _postgres, store: store);
        final err = tester.widget<ActionableError>(find.byType(ActionableError));
        expect(err.body, contains('sudo is not installed on this host.'));
        expect(err.body, isNot(contains('refused the root socket login')));
        expect(find.text(dbEnableSudoLabel), findsNothing);
        expect(pool.probes.whereType<SudoFlavorProbe>(), isEmpty);
        await dispose(tester);
      });

      testWidgets('Enable from the lens writes the database line, then reads '
          'again with sudo', (tester) async {
        final store = await deniedStore();
        pool.lensFor = (p) => p.allowSudo
            ? _okLens(id: ServiceId.postgres, leg: DbAccess.sudo)
            : _denied(id: ServiceId.postgres, sudoRefused: false);
        await pumpLens(tester, service: _postgres, store: store);
        await tester.tap(find.widgetWithText(ServiceRow, dbEnableSudoLabel));
        await frames(tester, 12);
        await tester.tap(find.widgetWithText(FilledButton, 'Review and apply'));
        await frames(tester, 8);
        expect(
          find.textContaining(
            'Also adds exact read-only lines for the PostgreSQL lens',
          ),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
        await frames(tester, 8);
        await tester.enterText(find.byType(TextField), 's3cret');
        await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
        await frames(tester, 40);
        final grant = pool.probes.whereType<WebSudoersGrantProbe>().single;
        expect(grant.grant.id, ServiceId.postgres);
        expect(grant.grant.lines, [
          for (final a in dbClientCalls(
            DbEngine.postgres,
            '/usr/bin/psql',
            sudo: true,
          ))
            'hendra ALL=(postgres) NOPASSWD: ${sudoersEscapeArgs(a)}',
        ]);
        expect(grant.grant.lines, hasLength(3));
        // Read again with sudo once the line is in.
        expect(pool.dbCommands.last, contains('sudo -n'));
        await dispose(tester);
      });
    });

    testWidgets('a read-only host gets no Enable', (tester) async {
      await repo.setReadOnly(host.id, true);
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _denied(id: ServiceId.postgres);
      await pumpLens(tester, service: _postgres, store: store);
      expect(find.text(dbEnableSudoLabel), findsNothing);
      expect(find.widgetWithText(ServiceRow, dbTryAgainLabel), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('PostgreSQL setup SQL uses the role form', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _denied(id: ServiceId.postgres);
      await pumpLens(tester, service: _postgres, store: store);
      final err = tester.widget<ActionableError>(find.byType(ActionableError));
      expect(err.snippet, contains('CREATE ROLE "hendra" LOGIN;'));
      await dispose(tester);
    });

    testWidgets('stats, pills with counts, and the empty state',
        (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _okLens(
            sectionErrors: const {},
          );
      await pumpLens(tester, store: store);
      expect(card(tester, 'Connections').value, '42/151');
      expect(card(tester, 'Replication').value, 'lag 2s');
      expect(card(tester, 'Hit ratio').value, '99.2%');
      expect(find.text('SIZES'), findsOneWidget);
      expect(find.text('shop'), findsWidgets);
      expect(find.text('3.0 GB'), findsOneWidget);
      expect(find.text('read just now'), findsOneWidget);

      final pills = tester
          .widgetList<FilterPill>(find.byType(FilterPill))
          .map((p) => p.label)
          .toList();
      expect(pills, ['all 3', 'active 2', 'long 2']);

      await tester.tap(pill('active 2'));
      await frames(tester);
      expect(find.widgetWithText(ServiceRow, 'Session 12'), findsNothing);
      expect(find.widgetWithText(ServiceRow, 'Session 13'), findsOneWidget);
      await dispose(tester);

      pool.lensFor = (_) => DbLens(
            id: ServiceId.mariadb,
            readAt: DateTime.now().toUtc(),
            leg: DbAccess.plain,
            unitState: 'active',
            version: '10.11.6-MariaDB',
          );
      await pumpLens(tester, store: store);
      expect(find.text('No sessions.'), findsOneWidget);
      await tester.tap(pill('long 0'));
      await frames(tester);
      expect(find.text('No sessions running 60 s or more.'), findsOneWidget);
      await tester.tap(pill('active 0'));
      await frames(tester);
      expect(find.text('No active sessions.'), findsOneWidget);
      await dispose(tester);
    });

    testWidgets('a session opens a sheet with its 120-character query in mono',
        (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _okLens();
      await pumpLens(tester, store: store);
      await tester.tap(find.widgetWithText(ServiceRow, 'Session 11'));
      await frames(tester);
      expect(find.byType(KelolaSheet), findsOneWidget);
      final q = find.descendant(
        of: find.byType(KelolaSheet),
        matching: find.text(_query120),
      );
      expect(q, findsOneWidget);
      expect(_query120.length, 120);
      final style = (tester.widget(q) as dynamic).style as TextStyle?;
      expect(
        style?.fontFamily,
        KelolaType.mono(color: Colors.white).fontFamily,
      );
      await dispose(tester);
    });

    testWidgets('read_only=ON is a neutral fact, never green', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _okLens(readOnly: true);
      await pumpLens(tester, store: store);
      final fact = find.text('read_only=ON');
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

    testWidgets('C2: unknown replication shows the section error',
        (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (_) => _okLens(
            replica: null,
            sectionErrors: const {
              DbLensSection.replication: dbReplicationDenied,
            },
          );
      await pumpLens(tester, store: store);
      expect(card(tester, 'Replication').value, 'unknown');
      expect(find.text(dbReplicationDenied), findsOneWidget);
      expect(find.text('primary'), findsNothing);
      await dispose(tester);
    });

    testWidgets('a container shows the not-yet copy', (tester) async {
      final store = ServiceLensStore.memory();
      pool.lensFor = (p) => DbLens(
            id: ServiceId.mariadb,
            readAt: DateTime.now().toUtc(),
          );
      await pumpLens(
        tester,
        store: store,
        service: const DetectedService(
          id: ServiceId.mariadb,
          state: ServiceState.running,
          container: 'shop-db',
          image: 'mariadb:11.4',
        ),
      );
      expect(find.text(dbInContainer), findsOneWidget);
      expect(find.byType(ActionableError), findsNothing);
      expect(await store.readMemo(host.id), isNull);
      await dispose(tester);
    });
  });

  group('source pins', () {
    test('no AlertDialog, ListTile, Card, FAB, hard colour or assistant', () {
      final src = File('lib/presentation/screens/db_lens_screen.dart')
          .readAsStringSync();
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
  final dbCommands = <String>[];
  DbLens Function(DbLensProbe probe)? lensFor;
  SudoFlavor flavor = const ClassicSudo(1, 9, 15);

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
    if (probe is DbLensProbe) {
      final p = probe as DbLensProbe;
      dbCommands.add(p.command(facts ?? _facts()));
      return lensFor!(p) as T;
    }
    if (probe is SudoFlavorProbe) {
      return flavor as T;
    }
    if (probe is SudoersFileExistsProbe) return false as T;
    if (probe is SudoersInstallProbe) {
      return const SudoersInstallResult(ok: true) as T;
    }
    if (probe is WebSudoersGrantProbe) {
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
