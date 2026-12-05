import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/app.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';
import 'package:kelola/domain/sudo/kelola_sudo_files.dart';
import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';
import 'package:kelola/domain/support/support_links.dart';
import 'package:kelola/presentation/screens/host_details_screen.dart';
import 'package:kelola/presentation/screens/web_lens_screen.dart';
import 'package:kelola/presentation/widgets/enable_kelola_sudo_flow.dart';

// Host details → Kelola sudo rules.

const _p = 'hendra ALL=(root) NOPASSWD: ';

const _host = Host(
  id: 'h1',
  alias: 'web01',
  address: '192.168.1.10',
  port: 22,
  username: 'hendra',
  keyAlias: 'kelola-user',
  lastSeenAt: null,
);

const _readOnlyHost = Host(
  id: 'h1',
  alias: 'web01',
  address: '192.168.1.10',
  port: 22,
  username: 'hendra',
  keyAlias: 'kelola-user',
  lastSeenAt: null,
  readOnly: true,
);

const _facts = HostFacts(
  osId: 'ubuntu',
  osVersionId: '24.04',
  init: InitSystem.systemd,
  systemdVersion: 255,
  pkg: PackageManager.apt,
  fw: FirewallBackend.ufw,
  hasJournald: true,
  journalReadable: true,
  arch: 'x86_64',
);

const _readable = KelolaSudoFiles(
  files: [
    KelolaSudoFile(
      path: kelolaSudoersPath,
      state: KelolaSudoFileState.present,
      lines: [
        '$_p/usr/sbin/reboot ""',
        '$_p/usr/bin/systemctl reload nginx.service',
      ],
    ),
    KelolaSudoFile(
      path: kelolaWebSudoersPath,
      state: KelolaSudoFileState.present,
      lines: ['$_p/usr/sbin/nginx -t'],
    ),
  ],
  listed: [],
);

const _hidden = KelolaSudoFiles(
  files: [
    KelolaSudoFile(
      path: kelolaSudoersPath,
      state: KelolaSudoFileState.present,
    ),
  ],
  listed: [
    '/usr/sbin/reboot ""',
    '/usr/bin/systemctl reload nginx.service',
    '/opt/backup/run.sh',
  ],
);

void main() {
  late List<({String path, String? line})> removed;
  late int reads;
  late int checks;
  late int passwordReads;

  setUp(() {
    removed = [];
    reads = 0;
    checks = 0;
    passwordReads = 0;
  });

  Future<void> pump(
    WidgetTester tester, {
    Host host = _host,
    KelolaSudoFiles files = _readable,
    KelolaSudoFiles? afterRemove,
    KelolaSudoFiles withPassword = _readable,
  }) async {
    await tester.binding.setSurfaceSize(const Size(420, 2600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      KelolaApp(
        home: HostDetailsScreen(
          host: host,
          facts: _facts,
          checkSudoRules: () async {
            checks++;
            return false;
          },
          readSudoFiles: () async {
            reads++;
            return removed.isEmpty ? files : (afterRemove ?? files);
          },
          readSudoFilesWithPassword: (_) async {
            passwordReads++;
            return withPassword;
          },
          removeSudoRule: (_, r) async => removed.add(r),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder row(String name) => find.widgetWithText(ServiceRow, name);

  testWidgets('lists each Kelola file with its lines in plain words and mono', (
    tester,
  ) async {
    await pump(tester);
    expect(find.text('KELOLA SUDO RULES'), findsOneWidget);
    // Grouped by file, in file order, each path in mono.
    final kelola = find.text(kelolaSudoersPath);
    final web = find.text(kelolaWebSudoersPath);
    expect(kelola, findsOneWidget);
    expect(web, findsOneWidget);
    expect(find.text(kelolaUnitSudoersPath), findsNothing);
    final mono = KelolaType.mono(color: Colors.white).fontFamily;
    expect(tester.widget<Text>(kelola).style?.fontFamily, mono);
    expect(
      tester.getTopLeft(kelola).dy,
      lessThan(tester.getTopLeft(row('Reload nginx.service')).dy),
    );
    expect(
      tester.getTopLeft(row('Reload nginx.service')).dy,
      lessThan(tester.getTopLeft(web).dy),
    );
    expect(
      tester.getTopLeft(web).dy,
      lessThan(tester.getTopLeft(row('Test the nginx config')).dy),
    );
    // Plain words, then the exact command in mono.
    for (final (words, cmd) in const [
      ('Reboot the host', '/usr/sbin/reboot ""'),
      ('Reload nginx.service', '/usr/bin/systemctl reload nginx.service'),
      ('Test the nginx config', '/usr/sbin/nginx -t'),
    ]) {
      expect(row(words), findsOneWidget);
      final c = find.descendant(of: row(words), matching: find.text(cmd));
      expect(c, findsOneWidget);
      expect(tester.widget<Text>(c).style?.fontFamily, mono);
      expect(tester.widget<ServiceRow>(row(words)).risk, RiskLevel.destructive);
    }
    expect(find.widgetWithText(ServiceRow, 'Remove file'), findsNWidgets(2));
    expect(reads, 1);
  });

  testWidgets('removing one line: the exact command is the token', (tester) async {
    await pump(
      tester,
      afterRemove: const KelolaSudoFiles(
        files: [
          KelolaSudoFile(
            path: kelolaSudoersPath,
            state: KelolaSudoFileState.present,
            lines: ['$_p/usr/sbin/reboot ""'],
          ),
        ],
        listed: [],
      ),
    );
    final checksBefore = checks;
    await tester.tap(row('Reload nginx.service'));
    await tester.pumpAndSettle();
    final sheet = tester.widget<DestructiveConfirmSheet>(
      find.byType(DestructiveConfirmSheet),
    );
    expect(sheet.confirmToken, '/usr/bin/systemctl reload nginx.service');
    expect(sheet.consequence, contains(kelolaSudoersPath));
    // Wrong text: Confirm stays off.
    await tester.enterText(find.byType(TextField), 'nginx.service');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pump();
    expect(removed, isEmpty);
    await tester.enterText(
      find.byType(TextField),
      '/usr/bin/systemctl reload nginx.service',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(removed, [
      (path: kelolaSudoersPath, line: '$_p/usr/bin/systemctl reload nginx.service'),
    ]);
    // Read again, and the outdated-rules row checked again.
    expect(reads, 2);
    expect(checks, greaterThan(checksBefore));
    expect(row('Reload nginx.service'), findsNothing);
    expect(row('Reboot the host'), findsOneWidget);
  });

  group('E1, E3: a long database rule', () {
    final psql = sudoersEscapeArgs(
      dbClientCalls(DbEngine.postgres, '/usr/bin/psql', sudo: true).first,
    );
    final pgLine = 'hendra ALL=(postgres) NOPASSWD: $psql';
    final rootLine = '$_p$psql';
    KelolaSudoFiles files(String line) => KelolaSudoFiles(
      files: [
        KelolaSudoFile(
          path: kelolaWebSudoersPath,
          state: KelolaSudoFileState.present,
          lines: [line, '$_p/usr/sbin/nginx -t'],
        ),
      ],
      listed: const [],
    );

    test('token: the program name past 120 characters, else the command', () {
      expect(psql.length, greaterThan(120));
      expect(kelolaSudoRuleConfirmToken(pgLine), 'psql');
      // Every call's line, of both engines.
      for (final (id, client, name) in [
        (ServiceId.mariadb, '/usr/bin/mariadb', 'mariadb'),
        // Oracle MySQL's lines run the client through env: still `mysql`.
        (ServiceId.mysql, '/usr/bin/mysql', 'mysql'),
        (ServiceId.postgres, '/usr/bin/psql', 'psql'),
      ]) {
        for (final a in dbSudoCalls(id, client)) {
          final cmd = sudoersEscapeArgs(a);
          expect(cmd.length, greaterThan(120));
          expect(kelolaSudoRuleConfirmToken('$_p$cmd'), name);
        }
      }
      expect(
        kelolaSudoRuleConfirmToken('$_p/usr/sbin/nginx -t'),
        '/usr/sbin/nginx -t',
      );
      // A long rule that is not a Kelola database line keeps its whole
      // command (here a certificate read past 120 characters).
      final cert =
          '/usr/bin/openssl x509 -noout -enddate -subject -ext '
          'subjectAltName -in /etc/letsencrypt/live/'
          'a-very-long-hostname.shop.example.com/fullchain.pem';
      expect(cert.length, greaterThan(120));
      expect(kelolaSudoRuleConfirmToken('$_p$cert'), cert);
      // Nor does a long psql rule that is not the lens's argv.
      final other = '/usr/bin/psql -c ${'SELECT 1 ' * 20}';
      expect(kelolaSudoRuleConfirmToken('$_p$other'), other.trim());
    });

    testWidgets('the sheet shows the whole rule in mono and asks for psql', (
      tester,
    ) async {
      await pump(tester, files: files(pgLine));
      await tester.tap(
        row('Read PostgreSQL status as postgres (metadata only), part 1 of 3'),
      );
      await tester.pumpAndSettle();
      final sheet = tester.widget<DestructiveConfirmSheet>(
        find.byType(DestructiveConfirmSheet),
      );
      expect(sheet.confirmToken, 'psql');
      expect(sheet.warning, pgLine);
      final mono = KelolaType.mono(color: Colors.white).fontFamily;
      expect(tester.widget<Text>(find.text(pgLine)).style?.fontFamily, mono);
      expect(sheet.consequence, contains('type psql'));
      // The line says postgres, so the copy may.
      expect(sheet.consequence, contains('as postgres'));
      await tester.enterText(find.byType(TextField), 'psql');
      await tester.pump();
      // The long rule scrolls the sheet; Confirm is below it.
      await tester.ensureVisible(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
      await tester.pumpAndSettle();
      expect(removed, [(path: kelolaWebSudoersPath, line: pgLine)]);
    });

    testWidgets('a psql line that runs as root never says "as postgres"', (
      tester,
    ) async {
      await pump(tester, files: files(rootLine));
      await tester.tap(row(describeKelolaSudoRule(rootLine)));
      await tester.pumpAndSettle();
      final sheet = tester.widget<DestructiveConfirmSheet>(
        find.byType(DestructiveConfirmSheet),
      );
      expect(sheet.consequence, isNot(contains('as postgres')));
      expect(sheet.confirmToken, 'psql');
    });

    testWidgets('a short rule keeps the exact command as token', (
      tester,
    ) async {
      await pump(tester, files: files(pgLine));
      await tester.tap(row('Test the nginx config'));
      await tester.pumpAndSettle();
      final sheet = tester.widget<DestructiveConfirmSheet>(
        find.byType(DestructiveConfirmSheet),
      );
      expect(sheet.confirmToken, '/usr/sbin/nginx -t');
      expect(sheet.warning, 'Type the exact command to confirm.');
    });
  });

  testWidgets('removing a whole file: the file name is the token', (tester) async {
    await pump(tester);
    final remove = find.widgetWithText(ServiceRow, 'Remove file');
    await tester.tap(remove.last);
    await tester.pumpAndSettle();
    final sheet = tester.widget<DestructiveConfirmSheet>(
      find.byType(DestructiveConfirmSheet),
    );
    expect(sheet.confirmToken, 'kelola-web');
    await tester.enterText(find.byType(TextField), 'kelola-web');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pumpAndSettle();
    expect(removed, [(path: kelolaWebSudoersPath, line: null)]);
  });

  testWidgets('read-only host: every action off, and says why', (tester) async {
    await pump(tester, host: _readOnlyHost);
    expect(find.text('Host is read-only.'), findsOneWidget);
    for (final r in tester.widgetList<ServiceRow>(find.byType(ServiceRow))) {
      expect(r.onTap, isNull, reason: r.name);
    }
    await tester.tap(row('Reload nginx.service'));
    await tester.pumpAndSettle();
    expect(find.byType(DestructiveConfirmSheet), findsNothing);
    expect(removed, isEmpty);
  });

  testWidgets('unreadable files: what sudo -n -l reports, and a password read', (
    tester,
  ) async {
    await pump(tester, files: _hidden);
    expect(find.text(kelolaSudoersPath), findsOneWidget);
    expect(
      find.textContaining('The file contents need the sudo password.'),
      findsOneWidget,
    );
    // Kelola's listed rules, read-only; others are not shown.
    expect(row('Reboot the host'), findsOneWidget);
    expect(row('Reload nginx.service'), findsOneWidget);
    expect(find.textContaining('/opt/backup/run.sh'), findsNothing);
    expect(tester.widget<ServiceRow>(row('Reboot the host')).onTap, isNull);
    expect(tester.widget<ServiceRow>(row('Reboot the host')).risk, RiskLevel.read);
    await tester.tap(find.widgetWithText(TextButton, 'Read with password'));
    await tester.pumpAndSettle();
    expect(passwordReads, 1);
    // Now the file lines can be removed.
    expect(tester.widget<ServiceRow>(row('Reload nginx.service')).onTap, isNotNull);
    expect(find.textContaining('need the sudo password'), findsNothing);
  });

  test('the grant copy points to Host details instead of a hand edit', () {
    expect(webOneTapCertsLaterNote, contains(kelolaSudoRulesPlace));
    expect(webOneTapCertsLaterNote, isNot(contains('by hand')));
    expect(
      webOutdatedGrantFix('hendra', const ['/usr/sbin/nginx -t']),
      contains(kelolaSudoRulesPlace),
    );
    expect(kelolaSudoRulesPlace, 'Host details → Kelola sudo rules');
    final faq = kSupportFaq.firstWhere(
      (f) => f.question == 'Why does an action say sudo needs a password?',
    );
    expect(faq.answer, contains('open $kelolaSudoRulesPlace'));
  });

  testWidgets('no Kelola file: says so', (tester) async {
    await pump(tester, files: const KelolaSudoFiles(files: [], listed: []));
    expect(find.text('No Kelola sudo files on this host.'), findsOneWidget);
  });

  testWidgets('without the read callback the section is not shown', (tester) async {
    await tester.pumpWidget(
      const KelolaApp(home: HostDetailsScreen(host: _host, facts: _facts)),
    );
    await tester.pumpAndSettle();
    expect(find.text('KELOLA SUDO RULES'), findsNothing);
  });
}
