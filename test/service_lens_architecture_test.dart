import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/fleet/fleet_gate.dart';
import 'package:kelola/domain/probes/config_tested_reload_probe.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/probes/service_detect_probe.dart';
import 'package:kelola/domain/probes/sudoers_install_probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_sql.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';
import 'package:kelola/domain/sudo/sudoers_install_script.dart';
import 'package:kelola/domain/sudo/kelola_sudo_files.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/web_sudoers_grant.dart';

/// M52 architecture pins: the service lenses stay read-only (apart from the
/// two named mutating probes), never touch private keys, never sit behind the
/// billing gate, and never change the database schema.

/// `schemaVersion` the lenses (M52, M53) were built against. Neither adds a Drift change.
const _schemaVersionPinned = 28;

HostFacts _facts(InitSystem init) => HostFacts(
  osId: 'ubuntu',
  osVersionId: '24.04',
  init: init,
  systemdVersion: init == InitSystem.systemd ? 255 : null,
  pkg: PackageManager.apt,
  fw: FirewallBackend.none,
  hasJournald: init == InitSystem.systemd,
  journalReadable: init == InitSystem.systemd,
  arch: 'x86_64',
);

final _allInits = [for (final i in InitSystem.values) _facts(i)];

String _read(String path) => File(path).readAsStringSync();

/// Paths use `/` on every OS, so the pins below compare the same on Windows
/// (where `listSync` returns `\`) as on Linux.
List<File> _dartFilesUnder(String dir) => [
  for (final e in Directory(dir).listSync(recursive: true))
    if (e is File && e.path.endsWith('.dart'))
      File(e.path.replaceAll(r'\', '/')),
];

/// Every [WebLensProbe] variant: both servers, with and without detected
/// binaries and unit.
List<WebLensProbe> _webLensProbes() => const [
  WebLensProbe(id: ServiceId.nginx, binaries: {}),
  WebLensProbe(
    id: ServiceId.nginx,
    binaries: {'nginx': '/usr/sbin/nginx'},
    unit: 'nginx.service',
  ),
  WebLensProbe(id: ServiceId.apache, binaries: {}),
  WebLensProbe(
    id: ServiceId.apache,
    binaries: {'apachectl': '/usr/sbin/apachectl', 'httpd': '/usr/sbin/httpd'},
    unit: 'apache2.service',
  ),
  WebLensProbe(
    id: ServiceId.apache,
    binaries: {'httpd': '/usr/sbin/httpd'},
    unit: 'httpd',
  ),
];

List<ConfigTestedReloadProbe> _reloadProbes() => const [
  ConfigTestedReloadProbe(
    id: ServiceId.nginx,
    unit: 'nginx.service',
    testBin: '/usr/sbin/nginx',
  ),
  ConfigTestedReloadProbe(
    id: ServiceId.apache,
    unit: 'apache2.service',
    testBin: '/usr/sbin/apachectl',
  ),
];

/// The one place `sudo` is not an invocation: the shell condition from
/// [webSudoRefusedCondition] that recognises sudo's own refusal lines
/// (`[ "$rc" != 0 ] && { ! command -v sudo ... grep ... }`).
final _refusalCondition = RegExp(r'\[ "\$\w+" != 0 \] && \{[^\n]*\}');

/// [command] with the refusal conditions removed, so that every remaining
/// `sudo` is an invocation.
String _withoutSudoMentions(String command) =>
    command.replaceAll(_refusalCondition, '');

void _expectOnlySudoN(String command, String reason) {
  final stripped = _withoutSudoMentions(command);
  final bad = RegExp(r'(?<![A-Za-z])sudo(?! -n )').allMatches(stripped);
  expect(
    bad.map((m) => stripped.substring(m.start, m.start + 20)).toList(),
    isEmpty,
    reason: reason,
  );
}

void main() {
  group('probe risk and fleet gate', () {
    test(
      'ServiceDetectProbe and WebLensProbe are read, no sudo, fleet-safe',
      () {
        final probes = <Probe<dynamic>>[
          const ServiceDetectProbe(),
          ..._webLensProbes(),
        ];
        for (final p in probes) {
          final r = p.runtimeType.toString();
          expect(p.risk, RiskLevel.read, reason: r);
          expect(p.needsSudo, isFalse, reason: r);
          expect(
            () => assertFleetReadOnly(p, scope: ProbeScope.fleet),
            returnsNormally,
            reason: r,
          );
        }
      },
    );

    test('ConfigTestedReloadProbe is mutate and blocked by the fleet gate', () {
      for (final p in _reloadProbes()) {
        expect(p.risk, RiskLevel.mutate);
        expect(
          () => assertFleetReadOnly(p, scope: ProbeScope.fleet),
          throwsA(isA<FleetReadOnlyViolation>()),
        );
      }
    });

    test(
      'WebSudoersGrantProbe writes sudoers: mutate, blocked on the fleet',
      () {
        final grant = WebSudoersGrant.tryCreate(
          user: 'alice',
          id: ServiceId.nginx,
          binaries: const {'nginx': '/usr/sbin/nginx'},
        )!;
        final p = WebSudoersGrantProbe(grant);
        expect(p.risk, RiskLevel.mutate);
        expect(
          () => assertFleetReadOnly(p, scope: ProbeScope.fleet),
          throwsA(isA<FleetReadOnlyViolation>()),
        );
      },
    );

    test('no probe in the feature is destructive', () {
      final grant = WebSudoersGrant.tryCreate(
        user: 'alice',
        id: ServiceId.apache,
        binaries: const {'apachectl': '/usr/sbin/apachectl'},
      )!;
      // The feature's probe classes, enumerated explicitly.
      final probes = <Probe<dynamic>>[
        const ServiceDetectProbe(),
        ..._webLensProbes(),
        ..._reloadProbes(),
        WebSudoersGrantProbe(grant),
      ];
      for (final p in probes) {
        expect(
          p.risk,
          isNot(RiskLevel.destructive),
          reason: '${p.runtimeType}',
        );
      }
    });
  });

  group('ConfigTestedReloadProbe command order', () {
    test('tests the config with -t and exits 3 before any reload', () {
      for (final p in _reloadProbes()) {
        for (final init in [InitSystem.systemd, InitSystem.openrc]) {
          final reason = '${p.id.name} ${init.name}';
          final cmd = p.command(_facts(init));
          final test = cmd.indexOf(' -t ');
          final guard = cmd.indexOf(r'[ "$rc" = 0 ] || exit 3');
          final reload = cmd.indexOf('reload');
          expect(test, greaterThan(-1), reason: reason);
          expect(guard, greaterThan(test), reason: reason);
          expect(reload, greaterThan(guard), reason: reason);
          // The reload text appears only after the guard, in one place.
          expect(
            cmd.substring(0, guard),
            isNot(contains('reload')),
            reason: reason,
          );
          expect(cmd, contains('exit 3'), reason: reason);
        }
      }
    });

    test('unsupported init and unsafe targets run nothing', () {
      for (final p in _reloadProbes()) {
        final cmd = p.command(_facts(InitSystem.unknown));
        expect(cmd, isNot(contains('reload')));
        expect(cmd, isNot(contains('sudo')));
      }
      const bad = ConfigTestedReloadProbe(
        id: ServiceId.nginx,
        unit: r'nginx; rm -rf /',
        testBin: '/usr/sbin/nginx',
      );
      final cmd = bad.command(_facts(InitSystem.systemd));
      expect(cmd, isNot(contains('reload')));
      expect(cmd, isNot(contains('sudo')));
    });
  });

  group('commands never touch private keys or prompt for sudo', () {
    test('WebLensProbe never mentions a key path', () {
      for (final p in _webLensProbes()) {
        for (final facts in _allInits) {
          final cmd = p.command(facts);
          final reason = '${p.id.name} ${facts.init.name}';
          expect(cmd, isNot(contains('ssl_certificate_key')), reason: reason);
          expect(cmd, isNot(contains('SSLCertificateKeyFile')), reason: reason);
          expect(cmd, isNot(contains('.key')), reason: reason);
        }
      }
    });

    test('every sudo invocation is sudo -n', () {
      var seen = 0;
      for (final p in _webLensProbes()) {
        for (final facts in _allInits) {
          final cmd = p.command(facts);
          seen += 'sudo -n '.allMatches(cmd).length;
          _expectOnlySudoN(cmd, 'WebLensProbe ${p.id.name} ${facts.init.name}');
        }
      }
      for (final p in _reloadProbes()) {
        for (final init in [InitSystem.systemd, InitSystem.openrc]) {
          final cmd = p.command(_facts(init));
          seen += 'sudo -n '.allMatches(cmd).length;
          _expectOnlySudoN(cmd, 'Reload ${p.id.name} ${init.name}');
        }
      }
      // Guards the scan itself: it must actually have seen invocations.
      expect(seen, greaterThan(10));
    });

    // Fix 2: the adm hint is display text the user runs themselves. No probe
    // may carry `usermod`, and the lens reads its log stat and groups plain.
    test('usermod appears in no probe; log stat and id -nG never use sudo', () {
      final probeFiles = _dartFilesUnder('lib/domain/probes');
      expect(probeFiles, isNotEmpty);
      for (final f in probeFiles) {
        expect(f.readAsStringSync(), isNot(contains('usermod')), reason: f.path);
      }
      for (final p in _webLensProbes()) {
        for (final facts in _allInits) {
          final cmd = p.command(facts);
          expect(cmd, isNot(contains('usermod')));
          final plain = [
            for (final l in cmd.split('\n'))
              if (l.contains('stat -L -c') || l.contains('id -nG')) l,
          ];
          expect(plain, hasLength(3), reason: '${p.id.name} ${facts.init.name}');
          for (final l in plain) {
            expect(l, isNot(contains('sudo')), reason: l);
            expect(l, isNot(contains('try ')), reason: l);
          }
        }
      }
      // The screen shows it; it never reaches a probe or the pool.
      final screen = _read('lib/presentation/screens/web_lens_screen.dart');
      expect(screen, contains("'sudo usermod -aG adm \$user'"));
    });
  });

  group('sudo grants', () {
    test('lines are exact-argv, root-only rules with no wildcards', () {
      final inputs = <List<Object?>>[
        [
          ServiceId.nginx,
          {'nginx': '/usr/sbin/nginx'},
          '/var/log/nginx/error.log',
          '/var/log/nginx/access.log',
        ],
        [
          ServiceId.apache,
          {'apachectl': '/usr/sbin/apachectl', 'httpd': '/usr/sbin/httpd'},
          '/var/log/apache2/error.log',
          '/var/log/apache2/access.log',
        ],
        [
          ServiceId.apache,
          {'httpd': '/usr/sbin/httpd'},
          '/var/log/httpd/error_log',
          '/var/log/httpd/access_log',
        ],
      ];
      for (final i in inputs) {
        final lines = webGrantLines(
          user: 'alice',
          id: i[0]! as ServiceId,
          binaries: i[1]! as Map<String, String>,
          toolPaths: const {
            'openssl': '/usr/bin/openssl',
            'tail': '/usr/bin/tail',
          },
          certPaths: const ['/etc/ssl/certs/site.pem'],
          errorLog: i[2] as String?,
          accessLog: i[3] as String?,
        );
        expect(lines.length, greaterThanOrEqualTo(5));
        for (final l in lines) {
          expect(l, startsWith('alice ALL=(root) NOPASSWD: /'));
          for (final c in const ['*', '^', '!', '?', '[']) {
            expect(l, isNot(contains(c)), reason: l);
          }
        }
      }
    });

    test('trust check owners are root everywhere in lib (test-only override unused)', () {
      final calls = <String>[];
      for (final f in _dartFilesUnder('lib')) {
        final src = f.readAsStringSync();
        // The override is never passed, to either entry point.
        expect(src, isNot(contains('owners:')), reason: f.path);
        expect(src, isNot(contains('trustOwners:')), reason: f.path);
        for (final m in RegExp(
          r'(webBinaryTrustShell|buildWebGrantScript)\(',
        ).allMatches(src)) {
          calls.add('${f.path}:${m.start}');
        }
      }
      expect(calls, isNotEmpty);
      final src = _read('lib/domain/sudo/web_sudoers_grant.dart');
      expect(
        src,
        contains(
          "@visibleForTesting List<String> owners = const ['root'],",
        ),
      );
      expect(
        src,
        contains(
          "@visibleForTesting List<String> trustOwners = const ['root'],",
        ),
      );
      // Production script: only root.
      final grant = WebSudoersGrant.tryCreate(
        user: 'alice',
        id: ServiceId.nginx,
        binaries: const {'nginx': '/usr/sbin/nginx'},
        toolPaths: const {'tail': '/usr/bin/tail'},
        errorLog: '/var/log/nginx/error.log',
      )!;
      expect(
        RegExp(r"-user '([^']*)'")
            .allMatches(buildWebGrantScript(grant))
            .map((m) => m.group(1))
            .toSet(),
        {'root'},
      );
    });

    // The web unit gate (reload-grant gate) reuses the same check through the
    // Enable install script; its overrides are test-only too.
    test('web unit gate: overrides are test-only and production checks root only', () {
      final install = _read('lib/domain/sudo/sudoers_install_script.dart');
      expect(
        install,
        contains("@visibleForTesting List<String> trustOwners = const ['root'],"),
      );
      expect(install, contains("@visibleForTesting String configPrefix = '',"));
      final grant = _read('lib/domain/sudo/web_sudoers_grant.dart');
      expect(
        grant,
        contains("@visibleForTesting List<String> owners = const ['root'],"),
      );
      expect(grant, contains("@visibleForTesting String prefix = '',"));
      final script = buildSudoersInstallScript(
        content: '# k\n',
        user: 'alice',
        retireUnits: true,
        webUnitGates: const [
          WebUnitGate(
            unit: 'nginx.service',
            id: ServiceId.nginx,
            binary: '/usr/sbin/nginx',
          ),
          WebUnitGate(unit: 'apache2.service', id: ServiceId.apache),
        ],
      );
      expect(script, contains('kelola_cfg'));
      expect(
        RegExp(r"-user '([^']*)'")
            .allMatches(script)
            .map((m) => m.group(1))
            .toSet(),
        {'root'},
      );
      expect(script, contains('kelola_pre=\n'));
    });

    test('config trust locations are the real ones in lib (test-only prefix unused)', () {
      for (final f in _dartFilesUnder('lib')) {
        final src = f.readAsStringSync();
        expect(src, isNot(contains('configPrefix:')), reason: f.path);
      }
      final src = _read('lib/domain/sudo/web_sudoers_grant.dart');
      expect(src, contains("@visibleForTesting String configPrefix = '',"));
      final grant = WebSudoersGrant.tryCreate(
        user: 'alice',
        id: ServiceId.nginx,
        binaries: const {'nginx': '/usr/sbin/nginx'},
      )!;
      expect(buildWebGrantScript(grant), contains('\nkelola_pre=\n'));
    });

    test('every config test line is gated by the host-side config trust check', () {
      // Whatever the grant holds, a `-t` / `-T` / `-S` line is never merged
      // or confirmed unless the config check passed (fix 1).
      final cases = <WebSudoersGrant?>[
        for (final id in [ServiceId.nginx, ServiceId.apache])
          for (final bins in [
            {'nginx': '/usr/sbin/nginx'},
            {'apachectl': '/usr/sbin/apachectl'},
            {'apache2ctl': '/usr/sbin/apache2ctl', 'httpd': '/usr/sbin/httpd'},
            {'httpd': '/usr/sbin/httpd'},
          ])
            for (final tools in [
              const <String, String>{},
              const {'openssl': '/usr/bin/openssl', 'tail': '/usr/bin/tail'},
            ])
              WebSudoersGrant.tryCreate(
                user: 'alice',
                id: id,
                binaries: bins,
                toolPaths: tools,
                certPaths: const ['/etc/ssl/certs/site.pem'],
                errorLog: '/var/log/x/error.log',
                accessLog: '/var/log/x/access.log',
                configFiles: const ['/etc/nginx/nginx.conf'],
              ),
      ];
      var gated = 0;
      for (final g in cases.nonNulls) {
        final script = buildWebGrantScript(g);
        final config = [
          for (var i = 0; i < g.lines.length; i++)
            if (RegExp(r' -[tTS]$').hasMatch(g.lines[i])) i,
        ];
        if (config.isEmpty) {
          expect(script, isNot(contains('kelola_cfg')));
          continue;
        }
        gated++;
        expect(script, contains('if kelola_cfg; then KELOLA_CFG=1; else'));
        // Round 2: the gate resolves the server's includes on the host,
        // from its main config file, with or without a dump.
        expect(script, contains('kelola_bfs "'));
        expect(script, isNot(contains('eval ')));
        for (final i in config) {
          final v = i == 0 ? 'LINE' : 'LINE$i';
          expect(g.linePaths[i], isNull);
          expect(
            script,
            contains('if [ "\$KELOLA_CFG" = 1 ]; then grep -qxF -- "\$$v" '),
          );
          // Never merged without the gate.
          expect(
            script,
            isNot(contains('\ngrep -qxF -- "\$$v" "\$TMP"')),
          );
        }
      }
      expect(gated, greaterThan(0));
    });

    test('path is the pinned kelola-web file', () {
      expect(kelolaWebSudoersPath, '/etc/sudoers.d/kelola-web');
    });

    test('no line for a binary outside the system directories', () {
      for (final dir in [
        '/usr/local/sbin',
        '/opt/nginx/sbin',
        '/tmp',
        '/home/a',
      ]) {
        expect(
          webGrantLines(
            user: 'alice',
            id: ServiceId.nginx,
            binaries: {'nginx': '$dir/nginx'},
          ),
          isEmpty,
          reason: dir,
        );
        expect(
          webGrantLines(
            user: 'alice',
            id: ServiceId.apache,
            binaries: {'apachectl': '$dir/apachectl'},
          ),
          isEmpty,
          reason: dir,
        );
      }
      // Tools outside the system dirs get no cert or log lines either.
      final lines = webGrantLines(
        user: 'alice',
        id: ServiceId.nginx,
        binaries: const {'nginx': '/usr/sbin/nginx'},
        toolPaths: const {
          'openssl': '/usr/local/bin/openssl',
          'tail': '/opt/bin/tail',
        },
        certPaths: const ['/etc/ssl/certs/site.pem'],
        errorLog: '/var/log/nginx/error.log',
        accessLog: '/var/log/nginx/access.log',
      );
      expect(
        lines.any((l) => l.contains('openssl') || l.contains('tail')),
        isFalse,
      );
      expect(webGrantSystemDirs, {'/usr/bin', '/usr/sbin', '/bin', '/sbin'});
    });
  });

  group('source-text pins', () {
    final gateFree = <String>[
      for (final f in _dartFilesUnder('lib/presentation/services')) f.path,
      'lib/presentation/screens/web_lens_screen.dart',
      'lib/presentation/screens/db_lens_screen.dart',
      'lib/presentation/screens/php_fpm_lens_screen.dart',
      'lib/presentation/fleet/fleet_service_filter.dart',
    ];

    test('lens UI is never behind the billing gate', () {
      expect(gateFree.length, greaterThanOrEqualTo(3));
      for (final path in gateFree) {
        final src = _read(path);
        expect(src, isNot(contains('ProFeature')), reason: path);
        expect(src, isNot(contains('isUnlocked')), reason: path);
      }
    });

    test('fleet_screen never references a lens probe', () {
      // Also pinned in fleet_tile_architecture_test.dart; kept here so the
      // M52 pins stand alone.
      final src = _read('lib/presentation/screens/fleet_screen.dart');
      for (final s in const [
        'WebLensProbe',
        'ServiceDetectProbe',
        'ConfigTestedReloadProbe',
        'DbLensProbe',
        'PhpFpmLensProbe',
      ]) {
        expect(src, isNot(contains(s)));
      }
    });

    test('lens screens use design-system components only', () {
      final paths = [
        'lib/presentation/screens/web_lens_screen.dart',
        'lib/presentation/screens/db_lens_screen.dart',
        'lib/presentation/screens/php_fpm_lens_screen.dart',
        for (final f in _dartFilesUnder('lib/presentation/services')) f.path,
      ];
      for (final path in paths) {
        final src = _read(path);
        for (final banned in const [
          'AlertDialog',
          'ListTile',
          ' Card(',
          'FloatingActionButton',
          'Color(0x',
        ]) {
          expect(src, isNot(contains(banned)), reason: '$path: $banned');
        }
      }
    });

    test('domain code does not import Flutter', () {
      final files = [
        ..._dartFilesUnder('lib/domain/services'),
        File('lib/domain/probes/service_detect_probe.dart'),
        File('lib/domain/probes/web_lens_probe.dart'),
        File('lib/domain/probes/config_tested_reload_probe.dart'),
        File('lib/domain/probes/db_lens_probe.dart'),
        File('lib/domain/probes/php_fpm_lens_probe.dart'),
        File('lib/domain/sudo/sudoers_escape.dart'),
      ];
      final designImporters = <String>[];
      for (final f in files) {
        final src = f.readAsStringSync();
        expect(src, isNot(contains('package:flutter/')), reason: f.path);
        expect(src, isNot(contains('dart:ui')), reason: f.path);
        if (src.contains("package:kelola/design/")) designImporters.add(f.path);
      }
      // The only design import is web_lens.dart's HealthStatus (kelola_theme).
      expect(designImporters, ['lib/domain/services/web_lens.dart']);
      expect(
        _read('lib/domain/services/web_lens.dart'),
        contains("import 'package:kelola/design/kelola_theme.dart';"),
      );
    });
  });

  group('M53 database and PHP-FPM lens probes', () {
    List<DbLensProbe> dbProbes() => [
      for (final id in [ServiceId.mariadb, ServiceId.mysql, ServiceId.postgres])
        for (final sudo in [true, false])
          DbLensProbe(
            id: id,
            binaries: const {},
            allowSudo: sudo,
            unitState: 'active',
          ),
      const DbLensProbe(
        id: ServiceId.mariadb,
        binaries: {'mariadb': '/usr/bin/mariadb'},
        allowSudo: true,
      ),
      const DbLensProbe(
        id: ServiceId.postgres,
        binaries: {'psql': '/usr/bin/psql'},
        allowSudo: true,
      ),
      const DbLensProbe(
        id: ServiceId.mysql,
        binaries: {},
        allowSudo: true,
        inContainer: true,
      ),
    ];

    List<PhpFpmLensProbe> phpProbes() => const [
      PhpFpmLensProbe(
        service: DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.running,
          unit: 'php8.3-fpm.service',
          binaries: {'php-fpm8.3': '/usr/sbin/php-fpm8.3'},
        ),
      ),
      PhpFpmLensProbe(
        service: DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.stopped,
          unit: 'php-fpm.service',
          binaries: {'php-fpm': '/usr/sbin/php-fpm'},
        ),
      ),
      PhpFpmLensProbe(
        service: DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.installed,
        ),
      ),
      PhpFpmLensProbe(
        service: DetectedService(
          id: ServiceId.phpFpm,
          state: ServiceState.running,
          container: 'app',
        ),
      ),
    ];

    test('DbLensProbe and PhpFpmLensProbe are read, no sudo flag, fleet-safe', () {
      final probes = <Probe<dynamic>>[...dbProbes(), ...phpProbes()];
      expect(probes.length, greaterThan(10));
      for (final p in probes) {
        final r = p.runtimeType.toString();
        expect(p.risk, RiskLevel.read, reason: r);
        expect(p.needsSudo, isFalse, reason: r);
        expect(
          () => assertFleetReadOnly(p, scope: ProbeScope.fleet),
          returnsNormally,
          reason: r,
        );
      }
    });

    test('every sudo invocation in the new lens probes is sudo -n', () {
      var seen = 0;
      for (final p in dbProbes()) {
        for (final facts in _allInits) {
          final cmd = p.command(facts);
          seen += 'sudo -n '.allMatches(cmd).length;
          // The DB script also names sudo in its `@leg=sudo` marker echo and
          // in the missing-binary test; neither is an invocation.
          _expectOnlySudoN(
            cmd
                .replaceAll('@leg=sudo', '')
                .replaceAll(dbSudoMissingCondition, ''),
            'DbLensProbe ${p.id.name}',
          );
          if (!p.allowSudo) {
            expect(cmd, isNot(contains('sudo -n')), reason: p.id.name);
          }
        }
      }
      for (final p in phpProbes()) {
        for (final facts in _allInits) {
          final cmd = p.command(facts);
          seen += 'sudo -n '.allMatches(cmd).length;
          _expectOnlySudoN(cmd, 'PhpFpmLensProbe');
        }
      }
      expect(seen, greaterThan(5));
    });

    test('DbLensProbe mentions no password, option file or private key', () {
      for (final p in dbProbes()) {
        final cmd = p.command(_facts(InitSystem.systemd));
        for (final banned in const [
          '--password',
          ' -p',
          'MYSQL_PWD',
          'PGPASSWORD',
          '--defaults-file',
          '.my.cnf',
          '.pgpass',
          'usermod',
        ]) {
          expect(cmd, isNot(contains(banned)), reason: '${p.id.name}: $banned');
        }
      }
    });

    test('the PHP-FPM reload is mutate and blocked by the fleet gate', () {
      const p = ConfigTestedReloadProbe(
        id: ServiceId.phpFpm,
        unit: 'php8.3-fpm.service',
        testBin: '/usr/sbin/php-fpm8.3',
      );
      expect(p.risk, RiskLevel.mutate);
      expect(
        () => assertFleetReadOnly(p, scope: ProbeScope.fleet),
        throwsA(isA<FleetReadOnlyViolation>()),
      );
      for (final init in [InitSystem.systemd, InitSystem.openrc]) {
        final cmd = p.command(_facts(init));
        final test = cmd.indexOf(' -t ');
        final guard = cmd.indexOf(r'[ "$rc" = 0 ] || exit 3');
        final reload = cmd.indexOf('reload');
        expect(test, greaterThan(-1), reason: init.name);
        expect(guard, greaterThan(test), reason: init.name);
        expect(reload, greaterThan(guard), reason: init.name);
        _expectOnlySudoN(cmd, 'phpFpm reload ${init.name}');
      }
    });
  });

  group('M53 lens SQL is metadata only', () {
    final mysql = [for (final s in mysqlLensStatements) s.sql];
    final pg = [for (final s in postgresLensStatements) s.sql];
    final markers = [
      for (final s in {
        for (final e in mysqlLensStatements) e.section,
      })
        mysqlMarkerSql(s),
    ];
    // Every statement that reaches a database client, including the markers.
    final all = [...mysql, ...pg, ...markers];

    // Keywords are banned as upper-case whole words (the statements spell
    // every keyword in upper case, and string literals like 'Sleep' are
    // legitimate); the sleeping functions are banned in any case.
    final bannedWords = RegExp(
      r'\b(INTO|OUTFILE|COPY|PROGRAM|LOAD|GRANT|CREATE|DROP|ALTER|INSERT|'
      r'UPDATE|DELETE|CALL|DO|SET)\b|(sleep|benchmark)\s*\(',
      caseSensitive: true,
    );
    final bannedFragments = RegExp(r'pg_read|lo_|pg_ls_|pg_stat_file|pg_sleep',
        caseSensitive: false);

    test('statements start with SELECT or SHOW only', () {
      for (final s in mysql) {
        expect(s, matches(RegExp(r'^(SELECT|SHOW) ')), reason: s);
      }
      for (final s in pg) {
        // PostgreSQL's server_version is read with SHOW, the one non-SELECT.
        expect(
          s,
          anyOf(startsWith('SELECT '), 'SHOW server_version'),
          reason: s,
        );
      }
      for (final s in markers) {
        expect(s, startsWith("SELECT 'kelola:"), reason: s);
      }
    });

    test('every FROM and JOIN target is a metadata view', () {
      final ok = RegExp(
        r'^(information_schema|performance_schema|pg_catalog)\.\w+$|^pg_stat_\w+$',
        caseSensitive: false,
      );
      var seen = 0;
      for (final s in all) {
        for (final m in RegExp(
          r'\b(?:FROM|JOIN)\s+([^\s(),]+)',
          caseSensitive: false,
        ).allMatches(s)) {
          seen++;
          expect(m.group(1)!, matches(ok), reason: s);
        }
      }
      expect(seen, greaterThan(8));
    });

    test('no write, file, shell or sleep construct and no sudoers-hostile char', () {
      for (final s in all) {
        expect(s, isNot(matches(bannedWords)), reason: s);
        expect(s.toLowerCase(), isNot(matches(RegExp(r'(sleep|benchmark)\s*\('))),
            reason: s);
        expect(s, isNot(matches(bannedFragments)), reason: s);
        for (final c in const [';', '*', r'\', '"', '--', '\n', '\t', '  ']) {
          expect(s, isNot(contains(c)), reason: '$c in $s');
        }
      }
    });

    test('query text columns are cut to 120 characters inside the SQL', () {
      var seen = 0;
      for (final s in all) {
        for (final m in RegExp(r'\b(INFO|query)\b').allMatches(s)) {
          seen++;
          final around = s.substring(
            (m.start - 5).clamp(0, s.length),
            (m.end + 5).clamp(0, s.length),
          );
          expect(
            around.toLowerCase(),
            contains(RegExp(r'left\((info|query),120\)')),
            reason: s,
          );
        }
      }
      expect(seen, 2);
    });

    test('the pinned statements equal the expected lists', () {
      expect([
        for (final s in mysqlLensStatements) '${s.section}|${s.sql}',
      ], [
        'version|SELECT VERSION()',
        'status|SHOW GLOBAL STATUS WHERE Variable_name IN '
            "('Uptime','Threads_connected','Threads_running','Slow_queries',"
            "'Questions','Aborted_connects','Innodb_buffer_pool_read_requests',"
            "'Innodb_buffer_pool_reads')",
        'vars|SHOW GLOBAL VARIABLES WHERE Variable_name IN '
            "('max_connections','read_only')",
        'processlist|SELECT ID,USER,DB,COMMAND,TIME,STATE,LEFT(INFO,120) '
            'FROM information_schema.PROCESSLIST '
            "WHERE COMMAND<>'Sleep' AND ID<>CONNECTION_ID() "
            'ORDER BY TIME DESC LIMIT 20',
        'processlist|SHOW ERRORS',
        'replica|SHOW REPLICA STATUS',
        'replica|SHOW ERRORS',
        'slave|SHOW SLAVE STATUS',
        'slave|SHOW ERRORS',
        "slave|SELECT 'kelola:slave:done' "
            'FROM information_schema.ENGINES LIMIT 1',
        'sizes|SELECT TABLE_SCHEMA AS name,SUM(DATA_LENGTH+INDEX_LENGTH) AS bytes '
            'FROM information_schema.TABLES '
            "WHERE TABLE_SCHEMA NOT IN ('information_schema','performance_schema') "
            'GROUP BY TABLE_SCHEMA ORDER BY bytes DESC LIMIT 10',
        'sizes|SHOW ERRORS',
      ]);
      const flat = "chr(10)||chr(13)||chr(9)||chr(124),repeat(' ',4)";
      expect([
        for (final s in postgresLensStatements) '${s.section}|${s.sql}',
      ], [
        'version|SHOW server_version',
        'start|'
            "SELECT date_part('epoch',now()-pg_postmaster_start_time())::bigint",
        'conns|SELECT count(1),current_setting(\'max_connections\') '
            "FROM pg_stat_activity WHERE backend_type='client backend'",
        'activity|SELECT pid,translate(usename,$flat),translate(datname,$flat),'
            "state,date_part('epoch',now()-query_start)::bigint,"
            "translate(left(query,120),chr(10)||chr(13)||chr(9),repeat(' ',3)) "
            'FROM pg_stat_activity '
            "WHERE state<>'idle' AND backend_type='client backend' "
            'AND pid<>pg_backend_pid() ORDER BY query_start LIMIT 20',
        'replication|'
            "SELECT count(1),max(date_part('epoch',replay_lag))::bigint "
            'FROM pg_stat_replication',
        'recovery|SELECT pg_is_in_recovery(),'
            'CASE WHEN pg_last_wal_receive_lsn()=pg_last_wal_replay_lsn() THEN 0 '
            "ELSE date_part('epoch',now()-pg_last_xact_replay_timestamp())::bigint "
            'END,(SELECT count(1) FROM pg_stat_wal_receiver)',
        'sizes|SELECT translate(datname,$flat),pg_database_size(datname) '
            'FROM pg_stat_database WHERE datname IS NOT NULL '
            "AND has_database_privilege(datname,'CONNECT') "
            'ORDER BY 2 DESC LIMIT 10',
        'dbstat|SELECT sum(blks_hit),sum(blks_read),sum(deadlocks) '
            'FROM pg_stat_database',
      ]);
      expect(mysqlShowErrors, 'SHOW ERRORS');
      expect(
        mysqlMarkerSql('version'),
        "SELECT 'kelola:version' FROM information_schema.ENGINES LIMIT 1",
      );
    });

    test('every generated database sudo command runs the client itself, '
        'never a program that runs another one; only PostgreSQL has any',
        () {
      const wrappers = {
        'env', 'sh', 'bash', 'dash', 'nice', 'nohup', 'timeout', 'stdbuf',
        'xargs', 'sudo', 'su', 'runuser', 'setsid', 'chroot', 'ionice',
        'taskset', 'time', 'busybox',
      };
      const classic = ClassicSudo(1, 9, 15);
      var seen = 0;
      for (final (id, bins) in [
        (ServiceId.mariadb, const {'mariadb': '/usr/bin/mariadb'}),
        (ServiceId.mariadb, const {'mysql': '/usr/bin/mysql'}),
        (ServiceId.mysql, const {'mysql': '/usr/bin/mysql'}),
        (ServiceId.postgres, const {'psql': '/usr/bin/psql'}),
      ]) {
        final client = dbLensClient(id, bins);
        final calls = dbSudoCalls(id, client);
        final lines = webGrantLines(
          user: 'hendr',
          id: id,
          binaries: bins,
          flavor: classic,
        );
        if (id != ServiceId.postgres) {
          // MariaDB and Oracle MySQL: no sudo leg, no line.
          expect(calls, isEmpty, reason: '$id $bins');
          expect(lines, isEmpty, reason: '$id $bins');
          continue;
        }
        expect(lines, hasLength(calls.length), reason: '$id');
        for (final argv in calls) {
          final prog = argv.first.substring(argv.first.lastIndexOf('/') + 1);
          expect(wrappers.contains(prog), isFalse, reason: argv.first);
          expect(argv.first, client);
        }
        for (final l in lines) {
          final cmd = kelolaSudoRuleCommand(l);
          final prog = cmd.split(' ').first;
          expect(
            wrappers.contains(prog.substring(prog.lastIndexOf('/') + 1)),
            isFalse,
            reason: l,
          );
          expect(prog, client, reason: l);
          seen++;
        }
      }
      expect(seen, postgresLensCalls.length);
    });

    test('the client calls carry exactly the pinned SQL', () {
      for (final sudo in [false, true]) {
        final calls =
            dbClientCalls(DbEngine.mysqlFamily, 'mariadb', sudo: sudo);
        expect(calls, hasLength(mysqlLensCalls.length));
        final es = <String>[];
        for (final my in calls) {
          final e = my[my.indexOf('-e') + 1];
          // `--force` last: the client clears it at its first `-e`.
          expect(my.sublist(my.indexOf('-e') + 2), ['--force']);
          expect(my.where((a) => a == '-e'), hasLength(1));
          // The sudo leg reads no option files; the plain leg keeps them.
          // Neither loads a local file.
          expect(my.contains('--no-defaults'), sudo);
          expect(my.contains('--local-infile=0'), isTrue);
          if (sudo) expect(my.sublist(1, 3), ['--no-defaults', '--local-infile=0']);
          es.add(e);
        }
        // Every statement in some call; the -e texts hold nothing else.
        for (final s in mysql) {
          expect(es.any((e) => e.contains(s)), isTrue, reason: s);
        }
        expect(
          es.join('; ').split('; ').where((p) => !markers.contains(p)).toList(),
          [
            for (final sections in mysqlLensCalls)
              for (final section in sections)
                for (final s in mysqlLensStatements)
                  if (s.section == section) s.sql,
          ],
        );
      }
      final cs = [
        for (final pgArgv
            in dbClientCalls(DbEngine.postgres, 'psql', sudo: true))
          for (var i = 0; i < pgArgv.length - 1; i++)
            if (pgArgv[i] == '-c') pgArgv[i + 1],
      ];
      for (final s in pg) {
        expect(cs, contains(s));
      }
      // Besides markers and done rows, only the pinned SQL and the BEGIN /
      // END pair around each statement (its done row shares the
      // transaction).
      final rest = cs.where((c) => !c.startsWith("SELECT 'kelola:")).toList();
      expect(rest.where((c) => c == 'BEGIN'), hasLength(pg.length));
      expect(rest.where((c) => c == 'END'), hasLength(pg.length));
      expect(
        rest.where((c) => c != 'BEGIN' && c != 'END'),
        hasLength(pg.length),
      );
      expect(cs.where((c) => c.startsWith("SELECT 'kelola:")).toList(), [
        for (final sections in postgresLensCalls)
          for (final section in sections) ...[
            "SELECT 'kelola:$section'",
            "SELECT 'kelola:$section:done'",
          ],
      ]);
    });

    test('every database rule stays within sudoersArgsMax', () {
      // sudo-rs refuses a command token over 1,024 bytes (unescaped, path
      // included); the cap on the escaped arguments keeps well under it.
      expect(sudoersArgsMax, lessThanOrEqualTo(900));
      for (final (engine, names) in [
        (DbEngine.mysqlFamily, ['mariadb', 'mysql']),
        (DbEngine.postgres, ['psql']),
      ]) {
        for (final dir in webGrantSystemDirs) {
          for (final name in names) {
            for (final argv in dbClientCalls(engine, '$dir/$name', sudo: true)) {
              final args = sudoersEscapeArgs(argv.sublist(1));
              expect(
                args.length,
                lessThanOrEqualTo(sudoersArgsMax),
                reason: '$dir/$name: ${args.substring(0, 60)}',
              );
              expect(argv.join(' ').length, lessThan(1024));
            }
          }
        }
      }
    });

    test('the database lens has no assistant offer', () {
      final src = _read('lib/presentation/screens/db_lens_screen.dart');
      expect(src, isNot(contains('AssistRequest')));
      expect(src, isNot(contains('assist_flow')));
      expect(src, isNot(contains('redactText')));
    });
  });

  group('no schema or entitlement change', () {
    test('Drift schemaVersion is unchanged by M52 and M53', () {
      expect(
        _read('lib/data/db/database.dart'),
        contains('int get schemaVersion => $_schemaVersionPinned;'),
      );
    });

    test('ProFeature gains no value', () {
      final src = _read('packages/kelola_pro/lib/src/pro_feature.dart');
      expect(
        src.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'enum ProFeature { tunnels, fleetUnlimited, snippetMulti, vaultSync }',
        ),
      );
      expect(RegExp(r'\benum\b').allMatches(src).length, 1);
    });
  });
}
