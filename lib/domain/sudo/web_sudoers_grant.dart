import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/enums.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/probes/php_fpm_lens_probe.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/sudo/kelola_sudoers_spec.dart';
import 'package:kelola/domain/sudo/sudo_flavor.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';
import 'package:kelola/domain/sudo/unit_sudoers_grant.dart';

/// M52 §7b: exact read rules for the web lenses. Written only from a lens,
/// never by Enable Kelola sudo, so it never reads as outdated rules there.
const kelolaWebSudoersPath = '/etc/sudoers.d/kelola-web';

const webGrantOkMarker = 'KELOLA_WEB_GRANT_OK';

/// Printed (with the binary's path, base64) when a binary failed the
/// host-side ownership check; nothing is written then.
const webGrantUntrustedMarker = 'KELOLA_WEB_GRANT_UNTRUSTED';

/// Printed (with the path, base64) for each cert or log path whose
/// directory chain failed the host-side check. Only the lines naming that
/// path are left out; the rest are installed.
const webGrantSkippedMarker = 'KELOLA_WEB_GRANT_SKIPPED';

/// Printed (with the failing path, base64, and a [WebConfigRefusalReason]
/// name) when the server config is not root-controlled. Only the config test
/// lines (`-t`, and `-T` or `-S`) are left out; the rest are installed.
const webGrantConfigMarker = 'KELOLA_WEB_GRANT_CONFIG';

/// Exit status of the grant script when every line was skipped, so nothing
/// was read or written.
const webGrantNothingExit = 6;

/// Most entries (files, directories, links, dump-named files) the config
/// check looks at, across every tree; reaching it counts as untrusted.
const webConfigTrustMaxEntries = 2000;

/// Config roots, module directories and Apache's `envvars` (sourced by
/// `apachectl` as root), checked with their whole trees. nginx's root is the
/// directory of `--conf-path` from `nginx -V`, else `<--prefix>/conf`; with
/// neither, nothing is assumed and the config test is refused. A
/// `--modules-path` from `nginx -V` is checked like [webNginxModuleDirs].
const webNginxModuleDirs = ['/usr/lib/nginx/modules', '/usr/lib64/nginx/modules'];

/// Every match of `/usr/share/nginx/modules*` is checked as well.
const webNginxShareModulesGlob = '/usr/share/nginx/modules';

/// The Debian-family root (its whole tree) and the httpd-family root (see
/// [_httpdShell]).
const webApacheConfigRoots = ['/etc/apache2', '/etc/httpd'];
const webApacheEnvvars = '/etc/apache2/envvars';

/// Older RHEL `apachectl` sources this as root.
const webApacheSysconfig = '/etc/sysconfig/httpd';

/// SUSE's `apache2ctl` sources this as root.
const webApacheSuseSysconfig = '/etc/sysconfig/apache2';

/// The main config files the includes are resolved from: each of the first
/// two that exists (Debian `apache2.conf`; SUSE and Alpine `httpd.conf`), at
/// least one; and the httpd family's.
const webApacheMainConfigs = ['/etc/apache2/apache2.conf', '/etc/apache2/httpd.conf'];
const webHttpdMainConfig = '/etc/httpd/conf/httpd.conf';
const webApacheModuleDirs = [
  '/usr/lib/apache2/modules',
  '/usr/lib64/httpd/modules',
  // Alpine.
  '/usr/lib/apache2',
  // SUSE.
  '/usr/lib64/apache2',
  '/usr/lib64/apache2-prefork',
  '/usr/lib64/apache2-worker',
  '/usr/lib64/apache2-event',
];

/// Why the config test was not granted ([webGrantConfigMarker]).
/// [unsupported]: a config file uses a directive that loads and runs code
/// at config-test time (nginx Perl, njs, Lua; Apache mod_perl), or Apache
/// mod_macro (`<Macro>`, `Use`), whose expansion the include walk cannot
/// follow.
enum WebConfigRefusalReason {
  owner,
  mode,
  cap,
  loop,
  missing,
  unreadable,
  unsupported,
}

/// The first config path that failed the host-side check, and why.
class WebGrantConfigRefusal {
  const WebGrantConfigRefusal({required this.path, required this.reason});

  /// A plain absolute path, or `a config file` when the host's text was not
  /// one.
  final String path;
  final WebConfigRefusalReason reason;
}

/// System directories. A NOPASSWD rule on a binary the login user can
/// replace would be a root shell, and binary paths come from the host's own
/// output, so only these directories are ever granted (not `/usr/local`,
/// which is often group-writable). The grant script also checks on the host
/// that every hop to each binary (each directory, each symlink, the final
/// file) is root-owned and not group- or other-writable
/// ([webBinaryTrustShell]).
const webGrantSystemDirs = {'/usr/bin', '/usr/sbin', '/bin', '/sbin'};

final _userName = RegExp(r'^[a-zA-Z_][a-zA-Z0-9_.-]*$');

/// Spec §7b. Leaves out every sudoers special character (space, `,`, `:`,
/// `=`, `\`, `*`, `?`, `[`, `]`, `!`, `#`) and every shell one.
final _grantPath = RegExp(r'^/[A-Za-z0-9._/+@-]+$');

/// Whether [path] is exactly `<system dir>/<name>`.
bool isGrantableWebBinary(String? path, String name) {
  if (path == null) return false;
  final i = path.lastIndexOf('/');
  if (i <= 0) return false;
  return webGrantSystemDirs.contains(path.substring(0, i)) &&
      path.substring(i + 1) == name;
}

/// Whether a host-reported cert or log [path] may be an argument in a rule.
bool isGrantableWebPath(String path) =>
    path.length <= 4096 &&
    _grantPath.hasMatch(path) &&
    !path.contains('..') &&
    !path.contains('//');

/// How the grant script gates one line ([buildWebGrantScript]).
enum WebGrantLineKind {
  /// Runs the server's config as root (`-t`, `-T`, `-S`, `-M`): installed
  /// only when the config check passes (`KELOLA_CFG`).
  configTest,

  /// Names a cert or log path: installed only when that path's walk passes
  /// (`KELOLA_Pj`).
  path,

  /// M53: PHP-FPM's error log, whose path comes from the FPM main config:
  /// installed only when both the config check and the path's walk pass.
  configPath,

  /// M53 Decision 2: a database lens line. Its argv is fixed text (no host
  /// path), so only its client binary is checked, like every binary
  /// ([webBinaryTrustShell]); never walked as a path, never config-gated.
  db,
}

/// The full sudoers lines (`<user> ALL=(root) NOPASSWD: <bin> <args>`) for
/// the reads [WebLensProbe] and the config test in `ConfigTestedReloadProbe`
/// run under `sudo -n`, byte for byte:
///
/// - `<bin> -t`, and `<nginx> -T` or `<ctl> -S` and `<ctl> -M`;
/// - `<openssl> x509 -noout -enddate -subject -ext subjectAltName -in <cert>`,
///   one per cert;
/// - `<tail> -n 60 <error log>`, `<tail> -n 2000 <access log>`.
///
/// M53, the same file:
/// - PHP-FPM ([unit] picks the binary, as `PhpFpmLensProbe` does):
///   `<php-fpm> -t` and `<tail> -n 200 <error log>`; the tail line only
///   with the `-t` line, since both wait for the PHP-FPM config check.
/// - MariaDB / MySQL: `<client> <args>` as root for each of
///   `dbSudoCalls` (Oracle MySQL's through `/usr/bin/env HOME=/root`);
///   PostgreSQL:
///   `ALL=(postgres) NOPASSWD: <psql> <args>` for each. One line per call
///   ([webDbGrantCommands]: none if any call is over [sudoersArgsMax]). The
///   client is the one `DbLensProbe` runs ([dbLensClient]); the argv is
///   escaped with [sudoersEscapeArgs]. Only when [flavor] is [ClassicSudo]
///   (Decision 2: sudo-rs is not yet known to match an escaped argument
///   with spaces).
///
/// [binaries] and [toolPaths] are as detected on the host. The server binary
/// is the one the probes pick ([safeWebBinary]); a binary or tool gets lines
/// only if it sits in [webGrantSystemDirs] under its own name. A path gets a
/// line only if [isGrantableWebPath]. [certPaths] must be certificate paths
/// (`WebLens.certsByPath` keys), never key paths. Empty when [user] could
/// change the rule, or [id] has no lens lines.
List<String> webGrantLines({
  required String user,
  required ServiceId id,
  required Map<String, String> binaries,
  Map<String, String> toolPaths = const {},
  List<String> certPaths = const [],
  String? errorLog,
  String? accessLog,
  String? unit,
  SudoFlavor? flavor,
}) => [
  for (final e in _webGrantEntries(
    user: user,
    id: id,
    binaries: binaries,
    toolPaths: toolPaths,
    certPaths: certPaths,
    errorLog: errorLog,
    accessLog: accessLog,
    unit: unit,
    flavor: flavor,
  ))
    e.line,
];

typedef _Entry = ({String line, String? path, WebGrantLineKind kind});

/// [webGrantLines], each with the cert or log path it names (null for the
/// server binary's own lines and the database lines) and how it is gated.
List<_Entry> _webGrantEntries({
  required String user,
  required ServiceId id,
  required Map<String, String> binaries,
  required Map<String, String> toolPaths,
  required List<String> certPaths,
  required String? errorLog,
  required String? accessLog,
  required String? unit,
  required SudoFlavor? flavor,
}) {
  // `ALL` in the user field would be every user.
  if (!_userName.hasMatch(user) || user.toUpperCase() == 'ALL') {
    return const [];
  }
  final commands = <({String cmd, String? path, WebGrantLineKind kind})>[];
  var runAs = 'root';
  final tail = toolPaths['tail'];
  final tailOk = isGrantableWebBinary(tail, 'tail');

  switch (id) {
    case ServiceId.nginx || ServiceId.apache:
      final names = webConfigTestBinaryNames(id);
      final bin = safeWebBinary(binaries, names);
      if (bin != null && names.any((n) => isGrantableWebBinary(bin, n))) {
        const k = WebGrantLineKind.configTest;
        commands
          ..add((cmd: '$bin -t', path: null, kind: k))
          ..add((
            cmd: id == ServiceId.apache ? '$bin -S' : '$bin -T',
            path: null,
            kind: k,
          ));
        if (id == ServiceId.apache) {
          commands.add((cmd: '$bin -M', path: null, kind: k));
        }
      }

      final openssl = toolPaths['openssl'];
      if (isGrantableWebBinary(openssl, 'openssl')) {
        for (final p in certPaths) {
          if (!isGrantableWebPath(p)) continue;
          commands.add((
            cmd:
                '$openssl x509 -noout -enddate -subject -ext subjectAltName '
                '-in $p',
            path: p,
            kind: WebGrantLineKind.path,
          ));
        }
      }

      if (tailOk) {
        if (errorLog != null && isGrantableWebPath(errorLog)) {
          commands.add((
            cmd: '$tail -n 60 $errorLog',
            path: errorLog,
            kind: WebGrantLineKind.path,
          ));
        }
        if (accessLog != null && isGrantableWebPath(accessLog)) {
          commands.add((
            cmd: '$tail -n 2000 $accessLog',
            path: accessLog,
            kind: WebGrantLineKind.path,
          ));
        }
      }
    case ServiceId.phpFpm:
      final bin = phpFpmLensBinary(
        DetectedService(
          id: id,
          state: ServiceState.installed,
          unit: unit,
          binaries: binaries,
        ),
      );
      if (bin == null) return const [];
      final name = bin.substring(bin.lastIndexOf('/') + 1);
      if (!isGrantableWebBinary(bin, name)) return const [];
      commands.add((cmd: '$bin -t', path: null, kind: WebGrantLineKind.configTest));
      if (tailOk && errorLog != null && isGrantableWebPath(errorLog)) {
        commands.add((
          cmd: '$tail -n 200 $errorLog',
          path: errorLog,
          kind: WebGrantLineKind.configPath,
        ));
      }
    case ServiceId.mariadb || ServiceId.mysql || ServiceId.postgres:
      if (flavor is! ClassicSudo) return const [];
      final names = dbClientNames(id);
      final client = safeWebBinary(binaries, names);
      if (client == null || !names.any((n) => isGrantableWebBinary(client, n))) {
        return const [];
      }
      // MySQL's lines run the client through env ([dbSudoCalls]): that
      // program must be grantable too.
      if (id == ServiceId.mysql && !isGrantableWebBinary(dbMysqlEnv, 'env')) {
        return const [];
      }
      final cmds = webDbGrantCommands(dbSudoCalls(id, client));
      if (cmds.isEmpty) return const [];
      if (id == ServiceId.postgres) runAs = 'postgres';
      for (final cmd in cmds) {
        commands.add((cmd: cmd, path: null, kind: WebGrantLineKind.db));
      }
  }

  final seen = <String>{};
  return [
    for (final c in commands)
      if (seen.add(c.cmd))
        (
          line: '$user ALL=($runAs) NOPASSWD: ${c.cmd}',
          path: c.path,
          kind: c.kind,
        ),
  ];
}

/// The sudoers command of each database lens call in [calls] (the argv
/// after `sudo -n`, client first), escaped with [sudoersEscapeArgs]. All or
/// nothing: empty when any call's escaped argument text is longer than
/// [max] (sudo-rs refuses the whole file over one long token, and a sudo
/// leg missing a call would read only part of the lens), or holds text
/// sudoers cannot match exactly.
List<String> webDbGrantCommands(
  List<List<String>> calls, {
  int max = sudoersArgsMax,
}) {
  final out = <String>[];
  try {
    for (final argv in calls) {
      if (argv.length < 2 || sudoersEscapeArgs(argv.sublist(1)).length > max) {
        return const [];
      }
      out.add(sudoersEscapeArgs(argv));
    }
  } on ArgumentError {
    // A SQL constant sudoers cannot hold exactly: no line at all.
    return const [];
  }
  return out;
}

/// Lens read rules for one service, shown to the user before they are
/// written to [kelolaWebSudoersPath].
class WebSudoersGrant {
  const WebSudoersGrant._({
    required this.id,
    required this.user,
    required this.lines,
    required this.linePaths,
    required this.lineKinds,
    required this.configFiles,
  });

  final ServiceId id;
  final String user;
  final List<String> lines;

  /// For each of [lines], the cert or log path it names, or null (the
  /// server binary's config test lines, the database lines). The grant
  /// script checks each path on the host and leaves out the lines of a path
  /// that fails.
  final List<String?> linePaths;

  /// For each of [lines], how the grant script gates it: the config test
  /// lines are left out unless the server config is root-controlled.
  final List<WebGrantLineKind> lineKinds;

  /// Config files the lens's dump named (`WebLens.configFiles`), each
  /// checked on the host before a config test line is installed. Empty
  /// without a config test line.
  final List<String> configFiles;

  /// Null when [webGrantLines] gives no line. [configFiles] is as the host
  /// reported it; the grant script refuses the config test when one of them
  /// cannot be checked.
  static WebSudoersGrant? tryCreate({
    required String user,
    required ServiceId id,
    required Map<String, String> binaries,
    Map<String, String> toolPaths = const {},
    List<String> certPaths = const [],
    String? errorLog,
    String? accessLog,
    List<String> configFiles = const [],
    String? unit,
    SudoFlavor? flavor,
  }) {
    final entries = _webGrantEntries(
      user: user,
      id: id,
      binaries: binaries,
      toolPaths: toolPaths,
      certPaths: certPaths,
      errorLog: errorLog,
      accessLog: accessLog,
      unit: unit,
      flavor: flavor,
    );
    if (entries.isEmpty) return null;
    final configTest = entries.any((e) => _configGated(e.kind));
    return WebSudoersGrant._(
      id: id,
      user: user,
      lines: List.unmodifiable([for (final e in entries) e.line]),
      linePaths: List.unmodifiable([for (final e in entries) e.path]),
      lineKinds: List.unmodifiable([for (final e in entries) e.kind]),
      configFiles: configTest
          ? List.unmodifiable(configFiles.toSet().toList())
          : const [],
    );
  }

  /// This grant with only the lines in [keep], in order, or null when none
  /// is left. [configFiles] stay only while a config-gated line does.
  WebSudoersGrant? onlyLines(Set<String> keep) {
    final idx = [
      for (var i = 0; i < lines.length; i++)
        if (keep.contains(lines[i])) i,
    ];
    if (idx.isEmpty) return null;
    if (idx.length == lines.length) return this;
    final kinds = [for (final i in idx) lineKinds[i]];
    return WebSudoersGrant._(
      id: id,
      user: user,
      lines: List.unmodifiable([for (final i in idx) lines[i]]),
      linePaths: List.unmodifiable([for (final i in idx) linePaths[i]]),
      lineKinds: List.unmodifiable(kinds),
      configFiles: kinds.any(_configGated) ? configFiles : const [],
    );
  }

  /// The server binary of the config test lines, or null without them.
  /// Without one no config check runs, so [WebGrantLineKind.configPath]
  /// lines never come without it ([_webGrantEntries]).
  String? get configTestBinary {
    for (var i = 0; i < lines.length; i++) {
      if (lineKinds[i] == WebGrantLineKind.configTest) {
        return _binaryOf(lines[i]);
      }
    }
    return null;
  }

  static String _binaryOf(String line) {
    const sep = ' NOPASSWD: ';
    final cmd = line.substring(line.indexOf(sep) + sep.length);
    return cmd.substring(0, cmd.indexOf(' '));
  }

  /// Each distinct binary the lines name, in order: the program, and for a
  /// line that runs the client through [dbMysqlEnv] the client after it, so
  /// the host-side trust walk checks both.
  List<String> get binaries {
    final out = <String>[];
    void add(String bin) {
      if (!out.contains(bin)) out.add(bin);
    }

    for (final l in lines) {
      final bin = _binaryOf(l);
      add(bin);
      if (bin == dbMysqlEnv) {
        const sep = ' NOPASSWD: ';
        final words = l.substring(l.indexOf(sep) + sep.length).split(' ');
        if (words.length > 2 && words[1] == r'HOME\=/root') add(words[2]);
      }
    }
    return out;
  }

  String get linesHash =>
      sha256.convert(utf8.encode(lines.join('\n'))).toString();
}

bool _configGated(WebGrantLineKind k) =>
    k == WebGrantLineKind.configTest || k == WebGrantLineKind.configPath;

/// Remote sh that reads the sudo password on stdin (one line) and adds the
/// grant's lines to [kelolaWebSudoersPath], keeping the lines already there.
/// Same script as the per-unit grant ([buildSudoersGrantScript]), with the
/// host-side checks ([webBinaryTrustShell]) first: every binary must pass or
/// nothing is written; a cert or log path that fails only drops the lines
/// naming it ([webGrantSkippedMarker]). When every line is dropped, the
/// script exits [webGrantNothingExit] before any sudo call.
///
/// The config test lines (`-t`, `-T` / `-S`, `-M`) run the server as root,
/// and it loads the modules its config names, so they are gated too
/// ([_configTrustShell]): when the config is not root-controlled only they
/// are left out ([webGrantConfigMarker]). PHP-FPM's error log line needs
/// both its path walk and that check ([WebGrantLineKind.configPath]). A
/// database line ([WebGrantLineKind.db]) has no gate beyond its client's
/// binary check, so a grant with one never stops early.
///
/// [trustOwners] and [configPrefix] exist for tests only (see
/// [webBinaryTrustShell]; [configPrefix] is put in front of every fixed
/// config root, module directory and `envvars` location).
String buildWebGrantScript(
  WebSudoersGrant g, {
  @visibleForTesting List<String> trustOwners = const ['root'],
  @visibleForTesting String configPrefix = '',
}) {
  final paths = _distinctPaths(g.linePaths, g.lineKinds);
  const cfg = '[ "\$KELOLA_CFG" = 1 ]';
  String p(int i) => '[ "\$KELOLA_P${paths.indexOf(g.linePaths[i]!)}" = 1 ]';
  // Null: always (a database line, once its binary passed).
  final gates = [
    for (final (i, k) in g.lineKinds.indexed)
      switch (k) {
        WebGrantLineKind.configTest => cfg,
        WebGrantLineKind.path => p(i),
        WebGrantLineKind.configPath => '$cfg && ${p(i)}',
        WebGrantLineKind.db => null,
      },
  ];
  final bin = g.configTestBinary;
  // Every line gated and none left: stop before any sudo call.
  final either = <String>[
    for (final (j, path) in paths.indexed)
      for (final (i, k) in g.lineKinds.indexed)
        if (g.linePaths[i] == path)
          k == WebGrantLineKind.path
              ? '[ "\$KELOLA_P$j" = 1 ]'
              : '{ $cfg && [ "\$KELOLA_P$j" = 1 ]; }',
  ];
  final stop = gates.contains(null)
      ? ''
      : '${[
          ...either.toSet(),
          if (bin != null) cfg,
        ].join(' || ')}'
        ' || exit $webGrantNothingExit\n';
  final config = bin == null
      ? ''
      : _configTrustShell(
          g.id,
          bin,
          g.configFiles,
          trustOwners,
          prefix: configPrefix,
        );
  return buildSudoersGrantScript(
    path: kelolaWebSudoersPath,
    header: '# Kelola: lens read rules, one command per line. Safe to edit.',
    lines: g.lines,
    okMarker: webGrantOkMarker,
    preamble: _trustShell(g.binaries, paths, trustOwners) + config + stop,
    lineConditions: gates,
  );
}

/// Shell (run after [_trustShell], as the login user, no sudo) that sets
/// `KELOLA_CFG=1` only when everything the config test as root would load
/// is root-controlled; otherwise it prints [webGrantConfigMarker] with the
/// first failing path and reason, and `KELOLA_CFG` stays 0.
///
/// Checked, each through `kelola_walk` (`/` and every hop to it) and then as
/// a tree:
/// - nginx: the directory of `--conf-path` from `<bin> -V` (the binary has
///   passed its own check), else `<--prefix>/conf`; with neither it fails
///   (nothing is assumed). Apache: `/etc/apache2` (its whole tree) and
///   `/etc/httpd` ([_httpdShell], plus [webApacheSysconfig]), each that
///   exists (at least one must), plus [webApacheEnvvars] and
///   [webApacheSuseSysconfig] (each walked strictly as a file when it
///   exists); PHP-FPM: its own branch ([_phpFpmConfigShell]); any other id
///   fails (`unsupported`);
/// - module directories ([webNginxModuleDirs], `--modules-path` from
///   `<bin> -V`, every `/usr/share/nginx/modules*`, [webApacheModuleDirs])
///   that exist; one missing behind a clean chain is skipped, since only
///   root could create it;
/// - every file the server reads as config, found by resolving its include
///   directives on the host from the main config file ([_includeShell]):
///   nginx's conf path; Apache's [webApacheMainConfigs] (each that exists,
///   at least one) and [webHttpdMainConfig]. This does not depend on the
///   app having a dump;
/// - [configFiles] (from the dump), each walked as a file: one that is not a
///   plain path ([isGrantableWebPath]) cannot be checked, so it fails.
///
/// The tree rule: every file and directory owned by root and not group- or
/// other-writable; every symlink owned by root, its target walked hop by
/// hop, and a target directory scanned as its own tree (once; a link to a
/// directory above it is a loop). A directory the login cannot search is
/// not descended (nothing below it is reachable for the login), but it must
/// pass the rule itself; any other `find` error fails. A name with a
/// newline fails. At most [webConfigTrustMaxEntries] entries in all, and
/// `find` is cut off there, so a huge tree stays fast.
///
/// Fail-closed: `set -e` does not apply inside `kelola_cfg` (it runs as an
/// `if` condition), so every step checks its own status.
///
/// [flag] is the variable set to 1 on a pass, and [marker] the text printed
/// before the failing path and reason. With [walkBinary], [bin] itself must
/// pass `kelola_walk` first (the unit gates: [webUnitConfigGateShell]).
String _configTrustShell(
  ServiceId id,
  String bin,
  List<String> configFiles,
  List<String> owners, {
  required String prefix,
  String flag = 'KELOLA_CFG',
  String marker = webGrantConfigMarker,
  bool walkBinary = false,
}) {
  if (prefix.isNotEmpty && !isGrantableWebPath(prefix)) {
    throw ArgumentError.value(prefix, 'prefix');
  }
  String b64(String s) => base64Encode(utf8.encode(s));
  String decoded(String s) => "\"\$(printf '%s' '${b64(s)}' | base64 -d)\"";
  final own = owners.map((o) => "-user '$o'").join(' -o ');
  // Always true; prunes a directory the login cannot search. If `test`
  // itself fails, nothing is pruned and find's own error fails the check.
  const pr = r'\( ! -type d -o ! -exec test ! -x {} \; -o -prune \)';
  final b = StringBuffer()
    ..writeln(
      prefix.isEmpty
          ? 'kelola_pre='
          : "kelola_pre=\$(printf '%s' '${b64(prefix)}' | base64 -d)",
    )
    ..writeln('kelola_cap=$webConfigTrustMaxEntries')
    // $1: a resolved, symlink-free directory that passed kelola_walk.
    ..writeln('kelola_tree() {')
    ..writeln(r'  kelola_left=$((kelola_cap - kelola_n))')
    ..writeln(
      '  kelola_list=\$({ find "\$1" $pr -print 2>/dev/null || echo x; } '
      r'| head -n "$((kelola_left + 1))")',
    )
    ..writeln('  kelola_c=0')
    // Every line is a path under $1; `x` (find failed) or nothing is not.
    ..writeln(r'  while IFS= read -r kelola_l; do')
    ..writeln(
      r'    case "$kelola_l" in /*) ;; *) kelola_no "$1" unreadable; '
      'return 1 ;; esac',
    )
    ..writeln(r'    kelola_c=$((kelola_c + 1))')
    ..writeln('  done <<KELOLA_END')
    ..writeln(r'$kelola_list')
    ..writeln('KELOLA_END')
    ..writeln(
      r'  if [ "$kelola_c" -gt "$kelola_left" ]; then kelola_no "$1" cap; '
      'return 1; fi',
    )
    ..writeln(r'  kelola_n=$((kelola_n + kelola_c))')
    ..writeln(
      '  if [ -n "\$(find "\$1" $pr -name "*\$kelola_nl*" -print 2>/dev/null '
      '| head -n 1)" ]; then kelola_no "\$1" unreadable; return 1; fi',
    )
    // PHP-FPM (`kelola_strict=1`): a directory the login cannot search
    // hides what root would load from it, so it fails instead of pruning.
    ..writeln(r'  if [ "$kelola_strict" = 1 ]; then')
    ..writeln(
      '    kelola_l=\$(find "\$1" $pr -type d ! -exec test -x {} \\; -print '
      '2>/dev/null | head -n 1)',
    )
    ..writeln(
      r'    if [ -n "$kelola_l" ]; then kelola_no "$kelola_l" unreadable; '
      'return 1; fi',
    )
    ..writeln('  fi')
    ..writeln(
      '  kelola_l=\$(find "\$1" $pr ! \\( $own \\) -print 2>/dev/null '
      '| head -n 1)',
    )
    ..writeln(
      r'  if [ -n "$kelola_l" ]; then kelola_no "$kelola_l" owner; return 1; '
      'fi',
    )
    ..writeln(
      '  kelola_l=\$(find "\$1" $pr ! -type l \\( -perm -020 -o -perm -002 '
      r'\) -print 2>/dev/null | head -n 1)',
    )
    ..writeln(
      r'  if [ -n "$kelola_l" ]; then kelola_no "$kelola_l" mode; return 1; '
      'fi',
    )
    // Links: owner checked above; now each target, hop by hop.
    ..writeln(r'  while IFS= read -r kelola_l; do')
    ..writeln(r'    [ -L "$kelola_l" ] || continue')
    ..writeln(r'    kelola_walk "$kelola_l" || return 1')
    ..writeln(
      r'    case "$kelola_l/" in "$cur"/*) kelola_no "$kelola_l" loop; '
      'return 1 ;; esac',
    )
    ..writeln(
      r'    if [ -d "$cur" ]; then kelola_q=$kelola_q$cur$kelola_nl; fi',
    )
    ..writeln('  done <<KELOLA_END')
    ..writeln(r'$kelola_list')
    ..writeln('KELOLA_END')
    ..writeln('}')
    // Scans $1 and every directory a link in it names, each once.
    ..writeln('kelola_scan() {')
    ..writeln(r'  kelola_q=$1$kelola_nl')
    ..writeln(r'  while [ -n "$kelola_q" ]; do')
    ..writeln(r'    kelola_d=${kelola_q%%"$kelola_nl"*}')
    ..writeln(r'    kelola_q=${kelola_q#*"$kelola_nl"}')
    ..writeln(
      r'    case "$kelola_nl$kelola_seen" in '
      r'*"$kelola_nl$kelola_d$kelola_nl"*) continue ;; esac',
    )
    ..writeln(r'    kelola_seen=$kelola_seen$kelola_d$kelola_nl')
    ..writeln(r'    kelola_tree "$kelola_d" || return 1')
    ..writeln('  done')
    ..writeln('}')
    // $1: a config root or module directory. $2: `opt` when it may be
    // absent (missing, or missing behind a clean chain).
    // Always walked, so an absent one is skipped only when the walk itself
    // ends at the missing component (every hop before it clean).
    ..writeln('kelola_root() {')
    ..writeln(r'  if ! kelola_walk "$1"; then')
    ..writeln(
      r'    if [ "$2" = opt ] && [ "$kelola_why" = missing ]; then return 0; '
      'fi',
    )
    ..writeln('    return 1')
    ..writeln('  fi')
    ..writeln(
      r'  if [ ! -d "$cur" ]; then kelola_no "$1" unreadable; return 1; fi',
    )
    ..writeln(r'  kelola_scan "$cur"')
    ..writeln('}')
    // $1: one file (envvars, a dump-named file). $2 as above.
    ..writeln('kelola_file() {')
    ..writeln(
      r'  if [ "$kelola_n" -ge "$kelola_cap" ]; then kelola_no "$1" cap; '
      'return 1; fi',
    )
    ..writeln(r'  kelola_n=$((kelola_n + 1))')
    ..writeln(r'  if kelola_walk "$1"; then return 0; fi')
    ..writeln(
      r'  if [ "$2" = opt ] && [ "$kelola_why" = missing ]; then return 0; fi',
    )
    ..writeln('  return 1')
    ..writeln('}')
    ..write(_includeShell)
    ..write(_httpdShell)
    ..writeln('kelola_cfg() {')
    ..writeln('  kelola_n=0')
    ..writeln('  kelola_seen=')
    ..writeln('  kelola_q=')
    ..writeln('  kelola_dseen=')
    ..writeln('  kelola_pseen=')
    ..writeln('  kelola_at=')
    ..writeln('  kelola_strict=')
    ..writeln('  kelola_why=');
  if (walkBinary && bin.isNotEmpty) {
    b.writeln('  kelola_walk ${decoded(bin)} || return 1');
  }

  // Dump-named files first in Dart: one that cannot be checked, or too
  // many, fails before anything runs.
  final files = configFiles.toSet().toList();
  final bad = files.where((f) => !isGrantableWebPath(f)).firstOrNull;
  if (bad != null) {
    b.writeln('  kelola_no ${decoded(bad)} unreadable; return 1');
  } else if (files.length > webConfigTrustMaxEntries) {
    b.writeln('  kelola_no ${decoded(files.first)} cap; return 1');
  }

  if (id == ServiceId.apache) {
    final deb = '"\$kelola_pre${webApacheConfigRoots[0]}"';
    final rhel = '"\$kelola_pre${webApacheConfigRoots[1]}"';
    b
      ..writeln('  kelola_r=0')
      // Debian family: the whole tree.
      ..writeln('  if [ -e $deb ] || [ -L $deb ]; then')
      ..writeln('    kelola_r=1')
      ..writeln('    kelola_root $deb req || return 1')
      ..writeln('  fi')
      // httpd family: its config trees and top-level entries only.
      ..writeln('  if [ -e $rhel ] || [ -L $rhel ]; then')
      ..writeln('    kelola_r=1')
      ..writeln('    kelola_httpd $rhel || return 1')
      ..writeln(
        '    kelola_file "\$kelola_pre$webApacheSysconfig" opt || return 1',
      )
      ..writeln('  fi')
      ..writeln(
        '  if [ "\$kelola_r" = 0 ]; then kelola_no $deb missing; return 1; fi',
      )
      ..writeln('  kelola_file "\$kelola_pre$webApacheEnvvars" opt || return 1')
      ..writeln(
        '  kelola_file "\$kelola_pre$webApacheSuseSysconfig" opt || return 1',
      );
    for (final d in webApacheModuleDirs) {
      b.writeln('  kelola_root "\$kelola_pre$d" opt || return 1');
    }
    // Includes, from each main config file; relative paths against the
    // config root (the ServerRoot), or a ServerRoot the main file sets.
    b
      ..writeln('  kelola_mode=a')
      ..writeln('  if [ -e $deb ] || [ -L $deb ]; then')
      ..writeln('    kelola_r=0')
      ..writeln(
        '    for kelola_mf in '
        '${webApacheMainConfigs.map((f) => '"\$kelola_pre$f"').join(' ')}; do',
      )
      ..writeln(r'      if [ -e "$kelola_mf" ] || [ -L "$kelola_mf" ]; then')
      ..writeln('        kelola_r=1')
      ..writeln('        kelola_bfs "\$kelola_mf" $deb $deb || return 1')
      ..writeln('      fi')
      ..writeln('    done')
      ..writeln(
        '    if [ "\$kelola_r" = 0 ]; then kelola_no '
        '"\$kelola_pre${webApacheMainConfigs.first}" unreadable; return 1; fi',
      )
      ..writeln('  fi')
      ..writeln('  if [ -e $rhel ] || [ -L $rhel ]; then')
      ..writeln(
        '    kelola_bfs "\$kelola_pre$webHttpdMainConfig" $rhel $rhel '
        '|| return 1',
      )
      ..writeln('  fi');
  } else if (id == ServiceId.phpFpm) {
    _phpFpmConfigShell(b, decoded(bin));
  } else if (id == ServiceId.nginx) {
    b
      ..writeln('  kelola_bin=${decoded(bin)}')
      // Host output from a binary that passed its check: used only as a
      // quoted variable, and only when it is a plain absolute path.
      ..writeln(
        r'  if ! kelola_v=$("$kelola_bin" -V 2>&1); then '
        r'kelola_no "$kelola_bin" unreadable; return 1; fi',
      )
      ..writeln(
        r'  kelola_vopt conf-path || { kelola_no "$kelola_bin" unreadable; '
        'return 1; }',
      )
      ..writeln(r'  kelola_conf=$kelola_o')
      ..writeln(
        r'  kelola_vopt prefix || { kelola_no "$kelola_bin" unreadable; '
        'return 1; }',
      )
      ..writeln(r'  kelola_pfx=${kelola_o%/}')
      // No --conf-path: nginx's own default, <prefix>/conf/nginx.conf.
      // Neither: nothing is assumed.
      ..writeln(r'  if [ -z "$kelola_conf" ]; then')
      ..writeln(
        r'    if [ -z "$kelola_o" ]; then kelola_no "$kelola_bin" unreadable; '
        'return 1; fi',
      )
      ..writeln(r'    kelola_conf=$kelola_pfx/conf/nginx.conf')
      ..writeln('  fi')
      ..writeln(r'  case "$kelola_conf" in')
      ..writeln(r'    /?*/*) kelola_croot=${kelola_conf%/*} ;;')
      ..writeln(r'    *) kelola_no "$kelola_bin" unreadable; return 1 ;;')
      ..writeln('  esac')
      ..writeln(r'  kelola_root "$kelola_croot" req || return 1')
      ..writeln(
        r'  kelola_vopt modules-path || { kelola_no "$kelola_bin" unreadable; '
        'return 1; }',
      )
      ..writeln(
        r'  if [ -n "$kelola_o" ]; then kelola_root "${kelola_o%/}" opt || '
        'return 1; fi',
      );
    for (final d in webNginxModuleDirs) {
      b.writeln('  kelola_root "\$kelola_pre$d" opt || return 1');
    }
    b
      ..writeln(
        '  for kelola_m in "\$kelola_pre"$webNginxShareModulesGlob*; do',
      )
      ..writeln(r'    kelola_root "$kelola_m" opt || return 1')
      ..writeln('  done')
      // Includes, from the main config file: `include` relative to its
      // directory, `load_module` relative to the prefix (none: refused).
      ..writeln('  kelola_mode=n')
      ..writeln(
        r'  kelola_bfs "$kelola_conf" "$kelola_croot" "$kelola_pfx" || '
        'return 1',
      );
  } else {
    // No branch of its own: nothing is known about its config.
    b.writeln('  kelola_no ${decoded(bin)} unsupported; return 1');
  }
  if (bad == null && files.length <= webConfigTrustMaxEntries) {
    for (final f in files) {
      b.writeln('  kelola_file ${decoded(f)} req || return 1');
    }
  }
  b
    ..writeln('}')
    ..writeln('$flag=0')
    ..writeln(
      "if kelola_cfg; then $flag=1; else printf '%s %s %s\\n' "
      "'$marker' "
      r'''"$(printf '%s' "$kelola_at" | base64 | tr -d '\n')" '''
      r'"${kelola_why:-unreadable}"; fi',
    );
  return b.toString();
}

/// M53: PHP-FPM's config roots, each that exists walked as a whole tree
/// (Debian `/etc/php`, RHEL `/etc/php-fpm.d` and `/etc/php.d`), plus every
/// `/etc/php[0-9]*` (Alpine). At least one of these or of
/// [webPhpConfigFiles] must exist.
const webPhpConfigRoots = ['/etc/php', '/etc/php-fpm.d', '/etc/php.d'];

/// Every match of `/etc/php[0-9]*` and `/usr/lib/php[0-9]*`.
const webPhpVersionedGlob = '[0-9]*';

/// RHEL's FPM main config and php.ini, each walked as a file.
const webPhpConfigFiles = ['/etc/php-fpm.conf', '/etc/php.ini'];

/// Extension directories, each that exists walked as a tree, plus every
/// `/usr/lib/php[0-9]*` (Alpine).
const webPhpModuleDirs = ['/usr/lib/php', '/usr/lib64/php'];

/// The FPM main config the include walk starts from: each that exists, at
/// least one (RHEL, Debian `/etc/php/<v>/fpm/`, Alpine `/etc/php<v>/`).
const webPhpFpmMainConfigGlobs = [
  '/etc/php-fpm.conf',
  '/etc/php/*/fpm/php-fpm.conf',
  '/etc/php[0-9]*/php-fpm.conf',
];

/// `php-fpm -i` keys whose values (plain absolute paths only, else the check
/// fails; `(none)` is none) are read. Each must be in the output, so output
/// that is not phpinfo text fails. The first three are walked: a directory
/// as a tree, else as a file. The last (the compiled php.ini directory) only
/// decides which php.ini root loads ([_phpFpmConfigShell]).
const _phpInfoKeys = [
  'Loaded Configuration File',
  'Scan this dir for additional .ini files',
  'extension_dir',
  'Configuration File (php.ini) Path',
];

/// Every php.ini an FPM build might load (`php-fpm-fcgi.ini` first, as PHP
/// searches): each that exists is read by the include walk whatever `-i`
/// said, so one the login cannot read fails.
const webPhpIniGlobs = [
  '/etc/php/*/fpm/php-fpm-fcgi.ini',
  '/etc/php/*/fpm/php.ini',
  '/etc/php-fpm-fcgi.ini',
  '/etc/php.ini',
  '/etc/php[0-9]*/php-fpm-fcgi.ini',
  '/etc/php[0-9]*/php.ini',
];

/// The PHP-FPM branch of [_configTrustShell]: `php-fpm -t` as root loads the
/// FPM main config and its `include=` files, php.ini, every `.ini` in the
/// scan dir, and the extensions they name. [bin] (decoded shell text) has
/// passed `kelola_walk` (the unit gates walk it first; the grant script
/// trusts it before this runs).
///
/// Root reads files the login cannot, and PHP run as the login silently
/// drops what it cannot read, so everything here fails on what the login
/// cannot read or search (`unreadable`) instead of skipping it: the trees
/// run strict (`kelola_strict=1`: a directory the login cannot search
/// fails), and the include walk reads every file it reaches.
///
/// 1. `"$kelola_bin" -i` runs as the login, no sudo, with `PHPRC` and
///    `PHP_INI_SCAN_DIR` unset (sudo's env_reset drops them for `-t`). Its
///    [_phpInfoKeys] values are taken only when they are plain absolute
///    paths and are only ever quoted variables; the first three are walked.
/// 2. The php.ini root would load is the first that exists of
///    `php-fpm-fcgi.ini` then `php.ini`, each in the resolved binary's
///    directory (symlinks followed, as PHP's realpath does; both read by the
///    include walk whenever they exist) then
///    the compiled directory (which must be searchable); `-i` must name
///    exactly it (or `(none)` when there is none), else `unreadable`.
/// 3. [webPhpConfigRoots], every `/etc/php[0-9]*` and [webPhpConfigFiles],
///    each that exists; none at all is `missing`. [webPhpModuleDirs] and
///    every `/usr/lib/php[0-9]*`, each that exists.
/// 4. `kelola_mode=p` include walk ([_includeShell]) from each
///    [webPhpFpmMainConfigGlobs] match (none is `missing`), from every
///    [webPhpIniGlobs] match and the loaded php.ini, and from every `*.ini`
///    in the scan dir, dot-named ones included (listed with `find`; a scan
///    dir that cannot be listed fails): absolute `include=` followed (a
///    relative one is `unsupported`), and every absolute `extension=` /
///    `zend_extension=` (also as a pool's `php_value[...]` /
///    `php_admin_value[...]`) walked as a file; a pool-level
///    `extension_dir` is `unsupported`.
void _phpFpmConfigShell(StringBuffer b, String bin) {
  const pre = r'"$kelola_pre"';
  const unread = r'{ kelola_no "$kelola_bin" unreadable; return 1; }';
  b
    ..writeln('  kelola_strict=1')
    ..writeln('  kelola_bin=$bin')
    ..writeln(
      r'  if ! kelola_v=$(unset PHPRC PHP_INI_SCAN_DIR; "$kelola_bin" -i '
      r'2>/dev/null); then kelola_no "$kelola_bin" unreadable; return 1; fi',
    );
  for (final (j, k) in _phpInfoKeys.indexed) {
    b
      ..writeln("  kelola_iopt '$k' || $unread")
      ..writeln('  kelola_pi$j=\$kelola_o');
  }
  b
    ..writeln(r'  for kelola_pv in "$kelola_pi0" "$kelola_pi1" "$kelola_pi2"; do')
    ..writeln(r'    [ -n "$kelola_pv" ] || continue')
    ..writeln(r'    if [ -d "$kelola_pv" ]; then')
    ..writeln(r'      kelola_root "$kelola_pv" opt || return 1')
    ..writeln('    else')
    ..writeln(r'      kelola_file "$kelola_pv" opt || return 1')
    ..writeln('    fi')
    ..writeln('  done')
    // Which php.ini root loads; -i (as the login) must agree. PHP searches
    // the directory of the resolved binary (VCWD_REALPATH), so the walk's
    // final, symlink-free path decides it.
    ..writeln(r'  kelola_walk "$kelola_bin" || return 1')
    ..writeln(r'  kelola_pd=${cur%/*}')
    ..writeln(r'  kelola_pd=${kelola_pd:-/}')
    ..writeln(r'  kelola_pc="$kelola_pd/php-fpm-fcgi.ini"')
    ..writeln(r'  if [ -n "$kelola_pi3" ]; then')
    ..writeln(r'    if kelola_walk "$kelola_pi3"; then')
    ..writeln(
      r'      if [ ! -d "$cur" ] || [ ! -x "$cur" ]; then '
      r'kelola_no "$kelola_pi3" unreadable; return 1; fi',
    )
    ..writeln(r'    elif [ "$kelola_why" != missing ]; then')
    ..writeln('      return 1')
    ..writeln('    fi')
    ..writeln(
      r'    kelola_pc="$kelola_pc$kelola_nl$kelola_pi3/php-fpm-fcgi.ini"',
    )
    ..writeln('  fi')
    ..writeln(r'  kelola_pc="$kelola_pc$kelola_nl$kelola_pd/php.ini"')
    ..writeln(
      r'  if [ -n "$kelola_pi3" ]; then kelola_pc="$kelola_pc$kelola_nl'
      r'$kelola_pi3/php.ini"; fi',
    )
    ..writeln('  kelola_pexp=')
    ..writeln(r'  kelola_pc=$kelola_pc$kelola_nl')
    ..writeln(r'  while [ -n "$kelola_pc" ]; do')
    ..writeln(r'    kelola_mf=${kelola_pc%%"$kelola_nl"*}')
    ..writeln(r'    kelola_pc=${kelola_pc#*"$kelola_nl"}')
    ..writeln(
      r'    if [ -e "$kelola_mf" ] || [ -L "$kelola_mf" ]; then '
      r'kelola_pexp=$kelola_mf; break; fi',
    )
    ..writeln('  done')
    ..writeln(r'  if [ "$kelola_pexp" != "$kelola_pi0" ]; then')
    ..writeln(r'    kelola_no "${kelola_pexp:-$kelola_pi0}" unreadable')
    ..writeln('    return 1')
    ..writeln('  fi')
    ..writeln('  kelola_r=0')
    ..writeln(
      '  for kelola_m in '
      '${webPhpConfigRoots.map((d) => '"\$kelola_pre$d"').join(' ')} '
      '$pre/etc/php$webPhpVersionedGlob; do',
    )
    ..writeln(r'    if [ -e "$kelola_m" ] || [ -L "$kelola_m" ]; then kelola_r=1; fi')
    ..writeln(r'    kelola_root "$kelola_m" opt || return 1')
    ..writeln('  done')
    ..writeln(
      '  for kelola_m in '
      '${webPhpConfigFiles.map((f) => '"\$kelola_pre$f"').join(' ')}; do',
    )
    ..writeln(r'    if [ -e "$kelola_m" ] || [ -L "$kelola_m" ]; then kelola_r=1; fi')
    ..writeln(r'    kelola_file "$kelola_m" opt || return 1')
    ..writeln('  done')
    ..writeln(
      '  if [ "\$kelola_r" = 0 ]; then kelola_no '
      '"\$kelola_pre${webPhpConfigRoots.first}" missing; return 1; fi',
    )
    ..writeln(
      '  for kelola_m in '
      '${webPhpModuleDirs.map((d) => '"\$kelola_pre$d"').join(' ')} '
      '$pre/usr/lib/php$webPhpVersionedGlob; do',
    )
    ..writeln(r'    kelola_root "$kelola_m" opt || return 1')
    ..writeln('  done')
    // Includes and extensions, as the FPM config test reads them.
    ..writeln('  kelola_mode=p')
    ..writeln('  kelola_r=0')
    ..writeln(
      '  for kelola_mf in '
      '${webPhpFpmMainConfigGlobs.map((g) => '$pre${_quoteUntilGlob(g)}').join(' ')}; do',
    )
    ..writeln(r'    if [ -e "$kelola_mf" ] || [ -L "$kelola_mf" ]; then')
    ..writeln('      kelola_r=1')
    ..writeln(r"      kelola_bfs " r'"$kelola_mf"' " '' '' || return 1")
    ..writeln('    fi')
    ..writeln('  done')
    ..writeln(
      '  if [ "\$kelola_r" = 0 ]; then kelola_no '
      '"\$kelola_pre${webPhpFpmMainConfigGlobs.first}" missing; return 1; fi',
    )
    ..writeln(
      '  for kelola_mf in '
      '${webPhpIniGlobs.map((g) => '$pre${_quoteUntilGlob(g)}').join(' ')} '
      r'"$kelola_pi0" "$kelola_pd/php-fpm-fcgi.ini" "$kelola_pd/php.ini"; do',
    )
    ..writeln(r'    [ -n "$kelola_mf" ] || continue')
    ..writeln(r'    if [ -e "$kelola_mf" ] || [ -L "$kelola_mf" ]; then')
    ..writeln(r"      kelola_bfs " r'"$kelola_mf"' " '' '' || return 1")
    ..writeln('    fi')
    ..writeln('  done')
    // Every *.ini PHP would scan, dot-named ones too; an unlistable scan
    // dir fails in kelola_ls.
    ..writeln(r'  if [ -n "$kelola_pi1" ]; then')
    ..writeln(r'    if kelola_walk "$kelola_pi1"; then')
    ..writeln(
      r'      if [ ! -d "$cur" ]; then kelola_no "$kelola_pi1" unreadable; '
      'return 1; fi',
    )
    ..writeln(r"      kelola_ls " r'"$cur"' " '*.ini' || return 1")
    ..writeln(r'      kelola_ph=$kelola_hits')
    ..writeln(r'      while [ -n "$kelola_ph" ]; do')
    ..writeln(r'        kelola_mf=${kelola_ph%%"$kelola_nl"*}')
    ..writeln(r'        kelola_ph=${kelola_ph#*"$kelola_nl"}')
    ..writeln(r"        kelola_bfs " r'"$kelola_mf"' " '' '' || return 1")
    ..writeln('      done')
    ..writeln(r'    elif [ "$kelola_why" != missing ]; then')
    ..writeln('      return 1')
    ..writeln('    fi')
    ..writeln('  fi');
}

/// [glob] (a constant) as shell text: the part before its first glob
/// character in double quotes, the rest bare so the shell expands it.
String _quoteUntilGlob(String glob) {
  final i = glob.indexOf(RegExp(r'[*?\[]'));
  if (i < 0) return '"$glob"';
  return '"${glob.substring(0, i)}"${glob.substring(i)}';
}

/// Shell (part of [_configTrustShell]) that resolves the server's includes
/// on the host, as the login, from the main config file:
/// `kelola_bfs MAIN INCLUDE_BASE MODULE_BASE`, with `kelola_mode` `n`
/// (nginx), `a` (Apache) or `p` (PHP-FPM, see below).
///
/// Mode `p` reads ini syntax line by line (`;` / `#` comments and `[section]`
/// lines skipped, `key = value`, a quoted value unquoted): `include=` with an
/// absolute value is `I` (a relative one, which FPM resolves against its
/// prefix, is `U`); an `extension` / `zend_extension` key (also a pool's
/// `php_value[...]` / `php_admin_value[...]`) with an absolute value is `M`,
/// with a plain name (resolved in `extension_dir`, which is walked) nothing,
/// and with anything else (a `/`, which PHP resolves against the working
/// directory, `..`, `${VAR}`, a space) `X`; a non-empty `opcache.preload`,
/// which runs PHP code at startup, is `U`; so is a pool's
/// `php_value[extension_dir]` / `php_admin_value[extension_dir]`, which
/// would move where plain extension names resolve.
///
/// Breadth-first over the config files, each visited once (so an include
/// loop ends), every one walked strictly (`kelola_walk`) and read with a
/// plain `awk` (never sudo): a file the login cannot read cannot be
/// followed, so it fails (`unreadable`). The awk program prints one line per
/// include-type directive (first token matched case-insensitively, comments
/// skipped): `I <pattern>` for nginx `include` / Apache `Include`,
/// `IncludeOptional`; `M <path>` for `load_module` / `LoadModule` /
/// `LoadFile`; `R <path>` for Apache `ServerRoot`; `U` for a directive that
/// loads code at config-test time (nginx: every directive whose name starts
/// with `perl` (`perl`, `perl_modules`, `perl_require`, `perl_set`, ...),
/// `js_import`, `js_include`, `js_path`, `lua_package_path`,
/// `lua_package_cpath`, `init_by_lua*`, `init_worker_by_lua*`; Apache: the
/// `<Perl>` section and every directive whose unquoted name starts with
/// `perl`, any case (`PerlSwitches`, `PerlOptions`, `PerlRequire`,
/// `PerlModule`, `PerlLoadModule`, `PerlPostConfigRequire`,
/// `PerlConfigRequire`, `PerlSetVar`, ...)) or for Apache mod_macro
/// (`<Macro>`, `Use`), whose expansion can include any file: these fail
/// (`unsupported`); `X` for one it cannot
/// evaluate (a value with `$`, a backslash, a newline, a space, `..`, `//`,
/// or any character outside the plain path set plus `*?[]`; a wrong number
/// of arguments; an unterminated quote). nginx is tokenized like nginx does
/// (statements end at `;`, `{`, `}`, across lines; quotes; `#` comments at a
/// token start), Apache line by line (continuation lines joined; `#`
/// comments at a line start; a quoted directive name is unquoted, as Apache
/// does, and one holding `$` (Apache expands `${VAR}` before it reads the
/// name) is `X`). Host text is only ever a quoted variable,
/// checked again in the shell; nothing is evaluated.
///
/// - An include pattern: relative ones resolve against the include base.
///   Without a glob character it names one path. With one, it is expanded
///   level by level without `eval`: the directory before the first glob
///   component, and every directory searched after it, is walked strictly
///   as a directory (so a writable directory that matches nothing yet still
///   fails), then searched with `find <dir> -maxdepth 1 -name <component>`
///   (a match whose name holds a newline fails, including one that ends in
///   a newline, seen as an empty line). Every resulting path is
///   walked strictly: missing behind a clean chain the login can search is
///   skipped (only root could create it); a regular file is queued for
///   reading; a directory has every entry handled the same way (Apache
///   reads a whole directory).
/// - A module path (absolute, or relative to the module base: nginx's
///   prefix, Apache's ServerRoot; nginx without a prefix fails): walked
///   strictly as a file; missing fails.
/// - `ServerRoot` (Apache) is honoured only in the main file, before its
///   first include or module directive; anywhere else it fails.
///
/// Every step counts toward the shared [webConfigTrustMaxEntries] cap.
const _includeShell = r'''
kelola_mode=
kelola_ib=
kelola_mb=
kelola_fq=
kelola_pq=
kelola_fseen=
kelola_dseen=
kelola_pseen=
kelola_hits=
kelola_mainr=
kelola_o=
kelola_awk='
function endtok() { if (intok) { ntok++; t[ntok] = tok; tok = ""; intok = 0 } }
function emit(k, v) {
  if (v ~ ok && index(v, "..") == 0 && index(v, "//") == 0) print k " " v
  else print "X"
}
function unq(v,  f) {
  f = substr(v, 1, 1)
  if (length(v) >= 2 && (f == "\"" || f == sq) && substr(v, length(v), 1) == f) return substr(v, 2, length(v) - 2)
  return v
}
function code(d) {
  return index(d, "perl") == 1 || d == "js_import" || d == "js_include" || d == "js_path" || d == "lua_package_path" || d == "lua_package_cpath" || index(d, "init_by_lua") == 1 || index(d, "init_worker_by_lua") == 1
}
function stmt(  d) {
  if (ntok > 0) {
    d = tolower(t[1])
    if (code(d)) print "U"
    else if (d == "include") { if (ntok == 2) emit("I", t[2]); else print "X" }
    else if (d == "load_module") { if (ntok == 2) emit("M", t[2]); else print "X" }
  }
  ntok = 0
}
function apache(s,  n, a, d, j) {
  sub(/^[ \t]+/, "", s)
  sub(/[ \t]+$/, "", s)
  if (s == "" || substr(s, 1, 1) == "#") return
  n = split(s, a, /[ \t]+/)
  d = tolower(unq(a[1]))
  if (index(d, "$") > 0) { print "X"; return }
  if (d == "use" || d ~ /^<(macro|perl)(>|$)/ || index(d, "perl") == 1) { print "U"; return }
  if (d == "include" || d == "includeoptional") { if (n == 2) emit("I", unq(a[2])); else print "X" }
  else if (d == "loadmodule") { if (n == 3) emit("M", unq(a[3])); else print "X" }
  else if (d == "loadfile") { if (n >= 2) { for (j = 2; j <= n; j++) emit("M", unq(a[j])) } else print "X" }
  else if (d == "serverroot") { if (n == 2) emit("R", unq(a[2])); else print "X" }
}
function ext(k) {
  return k == "extension" || k == "zend_extension" || k == "php_value[extension]" || k == "php_admin_value[extension]" || k == "php_value[zend_extension]" || k == "php_admin_value[zend_extension]"
}
function preload(k) {
  return k == "opcache.preload" || k == "php_value[opcache.preload]" || k == "php_admin_value[opcache.preload]"
}
BEGIN { sq = sprintf("%c", 39); ok = "^[]A-Za-z0-9._/+@*?[-]+$"; ntok = 0; tok = ""; intok = 0; q = ""; buf = "" }
m == "p" {
  s = $0
  sub(/\r$/, "", s)
  sub(/^[ \t]+/, "", s)
  f = substr(s, 1, 1)
  if (s == "" || f == ";" || f == "#" || f == "[") next
  e = index(s, "=")
  if (e == 0) next
  k = substr(s, 1, e - 1)
  v = substr(s, e + 1)
  sub(/[ \t]+$/, "", k)
  k = tolower(unq(k))
  sub(/^[ \t]+/, "", v)
  sub(/[ \t]+$/, "", v)
  v = unq(v)
  if (k == "include") { if (substr(v, 1, 1) == "/") emit("I", v); else print "U" }
  else if (ext(k)) {
    if (substr(v, 1, 1) == "/") emit("M", v)
    else if (v !~ /^[A-Za-z0-9._+@-]+$/ || index(v, "..") > 0) print "X"
  }
  else if (preload(k)) { if (v != "") print "U" }
  else if (k == "php_value[extension_dir]" || k == "php_admin_value[extension_dir]") print "U"
  next
}
m == "a" {
  s = $0
  sub(/\r$/, "", s)
  if (s ~ /\\$/) { buf = buf substr(s, 1, length(s) - 1); next }
  apache(buf s)
  buf = ""
  next
}
{
  s = $0
  n = length(s)
  for (i = 1; i <= n; i++) {
    c = substr(s, i, 1)
    if (q != "") {
      if (c == "\\") { tok = tok c substr(s, i + 1, 1); i++ }
      else if (c == q) q = ""
      else tok = tok c
      continue
    }
    if (c == "\\") { tok = tok c substr(s, i + 1, 1); i++; intok = 1; continue }
    if (!intok && c == "#") break
    if (!intok && (c == "\"" || c == sq)) { q = c; intok = 1; continue }
    if (c == " " || c == "\t" || c == "\r") { endtok(); continue }
    if (c == ";" || c == "{" || c == "}") { endtok(); stmt(); continue }
    tok = tok c
    intok = 1
  }
  if (q != "") tok = tok "\n"
  else endtok()
}
END {
  if (m == "a") { if (buf != "") apache(buf) }
  else if (q != "") print "X"
  else { endtok(); if (ntok > 0) { d = tolower(t[1]); if (code(d)) print "U"; else if (d == "include" || d == "load_module") print "X" } }
}
'
kelola_cnt() {
  if [ "$kelola_n" -ge "$kelola_cap" ]; then kelola_no "$1" cap; return 1; fi
  kelola_n=$((kelola_n + 1))
}
kelola_absent() {
  [ "$kelola_why" = missing ] || return 1
  if [ -x "${cur:-/}" ]; then return 0; fi
  kelola_no "$1" unreadable
  return 1
}
kelola_vopt() {
  kelola_o=
  case "$kelola_v" in *" --$1="*) ;; *) return 0 ;; esac
  kelola_o=${kelola_v#*" --$1="}
  kelola_o=${kelola_o%%" "*}
  kelola_o=${kelola_o%%"$kelola_nl"*}
  case "$kelola_o" in /*) ;; *) return 1 ;; esac
  case "$kelola_o" in *[!A-Za-z0-9._/+@-]*|*..*|*//*) return 1 ;; esac
}
kelola_iopt() {
  kelola_o=
  case "$kelola_nl$kelola_v" in *"$kelola_nl$1 => "*) ;; *) return 1 ;; esac
  kelola_o=$kelola_nl$kelola_v
  kelola_o=${kelola_o#*"$kelola_nl$1 => "}
  kelola_o=${kelola_o%%"$kelola_nl"*}
  kelola_o=${kelola_o%%" => "*}
  if [ "$kelola_o" = '(none)' ]; then kelola_o=; return 0; fi
  case "$kelola_o" in /*) ;; *) return 1 ;; esac
  case "$kelola_o" in *[!A-Za-z0-9._/+@-]*|*..*|*//*) return 1 ;; esac
}
kelola_ls() {
  kelola_hits=
  kelola_left=$((kelola_cap - kelola_n))
  kelola_lst=$({ find "$1" -maxdepth 1 -name "$2" -print 2>/dev/null || echo x; } | head -n "$((kelola_left + 2))"; echo x)
  kelola_lst=${kelola_lst%x}
  [ -n "$kelola_lst" ] || return 0
  kelola_lst=${kelola_lst%"$kelola_nl"}
  kelola_c=0
  while IFS= read -r kelola_e; do
    if [ -z "$kelola_e" ]; then kelola_no "$1" unreadable; return 1; fi
    [ "$kelola_e" != "$1" ] || continue
    case "$kelola_e" in "$1"/*) ;; *) kelola_no "$1" unreadable; return 1 ;; esac
    case "${kelola_e#"$1"/}" in */*) kelola_no "$1" unreadable; return 1 ;; esac
    kelola_c=$((kelola_c + 1))
    if [ "$kelola_c" -gt "$kelola_left" ]; then kelola_no "$1" cap; return 1; fi
    kelola_hits=$kelola_hits$kelola_e$kelola_nl
  done <<KELOLA_END
$kelola_lst
KELOLA_END
}
kelola_ipath() {
  case "$kelola_nl$kelola_pseen" in *"$kelola_nl$1$kelola_nl"*) return 0 ;; esac
  kelola_pseen=$kelola_pseen$1$kelola_nl
  kelola_cnt "$1" || return 1
  if ! kelola_walk "$1"; then
    kelola_absent "$1" || return 1
    return 0
  fi
  if [ -d "$cur" ]; then
    case "$kelola_nl$kelola_dseen" in *"$kelola_nl$cur$kelola_nl"*) return 0 ;; esac
    kelola_dseen=$kelola_dseen$cur$kelola_nl
    kelola_ls "$cur" '*' || return 1
    kelola_pq=$kelola_pq$kelola_hits
  elif [ -f "$cur" ]; then
    kelola_fq=$kelola_fq$cur$kelola_nl
  else
    kelola_no "$1" unreadable
    return 1
  fi
}
kelola_glob() {
  kelola_gr=${1#/}
  kelola_gd=
  while :; do
    if [ -z "$kelola_gr" ]; then kelola_no "$1" unreadable; return 1; fi
    case "$kelola_gr" in
      */*) kelola_gc=${kelola_gr%%/*}; kelola_gn=${kelola_gr#*/} ;;
      *) kelola_gc=$kelola_gr; kelola_gn= ;;
    esac
    case "$kelola_gc" in *[][*?]*) break ;; esac
    kelola_gd=$kelola_gd/$kelola_gc
    kelola_gr=$kelola_gn
  done
  if [ -z "$kelola_gd" ]; then kelola_no "$1" unreadable; return 1; fi
  kelola_gl=$kelola_gd$kelola_nl
  while :; do
    case "$kelola_gr" in
      */*) kelola_gc=${kelola_gr%%/*}; kelola_gr=${kelola_gr#*/} ;;
      *) kelola_gc=$kelola_gr; kelola_gr= ;;
    esac
    kelola_gx=
    while [ -n "$kelola_gl" ]; do
      kelola_gp=${kelola_gl%%"$kelola_nl"*}
      kelola_gl=${kelola_gl#*"$kelola_nl"}
      kelola_cnt "$kelola_gp" || return 1
      if ! kelola_walk "$kelola_gp"; then
        kelola_absent "$kelola_gp" || return 1
        continue
      fi
      [ -d "$cur" ] || continue
      case "$kelola_gc" in
        *[][*?]*)
          kelola_ls "$cur" "$kelola_gc" || return 1
          kelola_gx=$kelola_gx$kelola_hits ;;
        *) kelola_gx=$kelola_gx$cur/$kelola_gc$kelola_nl ;;
      esac
    done
    if [ -z "$kelola_gr" ]; then
      kelola_pq=$kelola_pq$kelola_gx
      return 0
    fi
    kelola_gl=$kelola_gx
  done
}
kelola_inc() {
  kelola_iv=$2
  case "$kelola_iv" in ''|*[!]A-Za-z0-9._/+@*?[-]*|*..*|*//*) kelola_no "$1" unreadable; return 1 ;; esac
  case "$kelola_iv" in /*) ;; *) kelola_iv=$kelola_ib/$kelola_iv ;; esac
  kelola_iv=${kelola_iv%/}
  case "$kelola_iv" in
    *[][*?]*) kelola_glob "$kelola_iv" || return 1 ;;
    *) kelola_pq=$kelola_pq$kelola_iv$kelola_nl ;;
  esac
}
kelola_mod() {
  kelola_iv=$2
  case "$kelola_iv" in ''|*[!A-Za-z0-9._/+@-]*|*..*|*//*) kelola_no "$1" unreadable; return 1 ;; esac
  case "$kelola_iv" in
    /*) ;;
    *)
      if [ -z "$kelola_mb" ]; then kelola_no "$1" unreadable; return 1; fi
      kelola_iv=$kelola_mb/$kelola_iv ;;
  esac
  kelola_cnt "$kelola_iv" || return 1
  kelola_walk "$kelola_iv" || return 1
  if [ ! -f "$cur" ]; then kelola_no "$kelola_iv" unreadable; return 1; fi
}
kelola_read() {
  if [ ! -f "$1" ] || [ ! -r "$1" ]; then kelola_no "$1" unreadable; return 1; fi
  kelola_out=$(awk -v m="$kelola_mode" "$kelola_awk" < "$1" && echo x) || { kelola_no "$1" unreadable; return 1; }
  kelola_out=${kelola_out%x}
  kelola_top=0
  if [ "$1" = "$kelola_mainr" ]; then kelola_top=1; fi
  while IFS= read -r kelola_dl; do
    case "$kelola_dl" in
      '') ;;
      'I '*) kelola_top=0; kelola_inc "$1" "${kelola_dl#I }" || return 1 ;;
      'M '*) kelola_top=0; kelola_mod "$1" "${kelola_dl#M }" || return 1 ;;
      U) kelola_no "$1" unsupported; return 1 ;;
      'R '*)
        kelola_iv=${kelola_dl#R }
        if [ "$kelola_top" != 1 ]; then kelola_no "$1" unreadable; return 1; fi
        case "$kelola_iv" in /*) ;; *) kelola_no "$1" unreadable; return 1 ;; esac
        case "$kelola_iv" in *[!A-Za-z0-9._/+@-]*|*..*|*//*) kelola_no "$1" unreadable; return 1 ;; esac
        kelola_ib=${kelola_iv%/}
        kelola_mb=$kelola_ib ;;
      *) kelola_no "$1" unreadable; return 1 ;;
    esac
  done <<KELOLA_END
$kelola_out
KELOLA_END
}
kelola_bfs() {
  kelola_ib=$2
  kelola_mb=$3
  kelola_fq=
  kelola_pq=
  kelola_fseen=
  kelola_pseen=
  kelola_cnt "$1" || return 1
  if ! kelola_walk "$1"; then
    if [ "$kelola_why" = missing ]; then kelola_no "$1" unreadable; fi
    return 1
  fi
  kelola_mainr=$cur
  kelola_fq=$cur$kelola_nl
  while [ -n "$kelola_fq" ] || [ -n "$kelola_pq" ]; do
    if [ -n "$kelola_pq" ]; then
      kelola_p=${kelola_pq%%"$kelola_nl"*}
      kelola_pq=${kelola_pq#*"$kelola_nl"}
      kelola_ipath "$kelola_p" || return 1
      continue
    fi
    kelola_f=${kelola_fq%%"$kelola_nl"*}
    kelola_fq=${kelola_fq#*"$kelola_nl"}
    case "$kelola_nl$kelola_fseen" in *"$kelola_nl$kelola_f$kelola_nl"*) continue ;; esac
    kelola_fseen=$kelola_fseen$kelola_f$kelola_nl
    kelola_read "$kelola_f" || return 1
  done
}
''';

/// Shell (part of [_configTrustShell]): `kelola_httpd <root>` checks the
/// httpd family's `/etc/httpd`, whose stock `state`, `run` and `logs` link
/// to directories that are not config (`state` is apache's own 0700
/// directory), so its whole tree can never pass:
/// - the root walked strictly; every top-level entry (not followed) owned
///   by root, and a top-level file or directory not group- or
///   other-writable;
/// - `conf`, `conf.d`, `conf.modules.d` and every other top-level directory
///   scanned as config trees (links followed, as the tree rule does);
/// - `modules` (a link) scanned as a module directory;
/// - any other top-level link (`state`, `run`, `logs`): owner only, its
///   target not scanned. What the server reads through one is reached by the
///   include resolver ([_includeShell]) and checked there.
const _httpdShell = r'''
kelola_httpd() {
  kelola_walk "$1" || return 1
  if [ ! -d "$cur" ]; then kelola_no "$1" unreadable; return 1; fi
  kelola_hr=$cur
  kelola_ls "$kelola_hr" '*' || return 1
  kelola_hl=$kelola_hits
  while [ -n "$kelola_hl" ]; do
    kelola_he=${kelola_hl%%"$kelola_nl"*}
    kelola_hl=${kelola_hl#*"$kelola_nl"}
    kelola_cnt "$kelola_he" || return 1
    kelola_link_ok "$kelola_he" || { kelola_no "$kelola_he" owner; return 1; }
    if [ -L "$kelola_he" ]; then
      case "${kelola_he##*/}" in
        conf|conf.d|conf.modules.d) kelola_root "$kelola_he" req || return 1 ;;
        modules) kelola_root "$kelola_he" opt || return 1 ;;
      esac
    elif [ -d "$kelola_he" ]; then
      kelola_root "$kelola_he" req || return 1
    elif ! kelola_ok "$kelola_he"; then
      kelola_bad "$kelola_he"
      return 1
    fi
  done
}
''';

/// The cert and log paths the lines name, each once, in order. A database
/// line names none, whatever [linePaths] holds for it.
List<String> _distinctPaths(
  List<String?> linePaths,
  List<WebGrantLineKind> kinds,
) {
  final out = <String>[];
  for (final (i, p) in linePaths.indexed) {
    if (kinds[i] == WebGrantLineKind.db) continue;
    if (p != null && !out.contains(p)) out.add(p);
  }
  return out;
}

/// Max symlinks followed per binary (Linux's own limit); more fails.
const webTrustMaxHops = 40;

final _ownerName = RegExp(r'^[a-z_][a-z0-9_-]{0,31}$');

/// Shell (for `set -eu`) that stops the grant unless every one of
/// [binaries] is trusted on the host, then checks each of [paths]. Each path
/// is walked one component at a time, following each symlink by hand (plain `readlink`, at most
/// [webTrustMaxHops]; a relative target resolves against the link's
/// directory), and:
/// - `/`, every directory passed through and the final file must be owned by
///   root and neither group- nor other-writable;
/// - every symlink passed through must be owned by root (a link's own mode
///   is always 0777, so only its owner counts; its directory is checked as
///   above, so nobody else can replace it).
///
/// So no hop of the chain sudo re-resolves on every run can be repointed by
/// anyone but root. Fail-closed: a missing tool, empty output, a missing
/// path, too many hops or a link target with a newline (which `\$(...)`
/// would cut) all count as untrusted. On the first failing binary it prints
/// [webGrantUntrustedMarker] and the path (base64) and exits 5, before the
/// sudoers file is read or written.
///
/// [paths] (cert and log files, passed as command arguments) get the same
/// walk, except that the final file only has to be a regular file: logs are
/// often owned by the server's user, and `tail` / `openssl` only read it.
/// Everything that decides which file that is (`/`, each directory, each
/// symlink, including a final symlink) is checked as above, so the login
/// user cannot point the path at another file such as `/etc/shadow`. Path
/// number `j` sets `KELOLA_Pj=1` when it passes; when it fails it prints
/// [webGrantSkippedMarker] and the path (base64) and the grant continues
/// without the lines naming it.
///
/// Plain `find`, no sudo: system binaries are readable. Only POSIX `find`
/// options that busybox also has (`-maxdepth`, `-user`, `-perm -mode`; not
/// `-perm /mode`). Binaries travel base64-encoded, never as shell text.
///
/// [owners] exists for tests only (so the permission checks run without
/// root); [buildWebGrantScript] always uses root.
String webBinaryTrustShell(
  List<String> binaries, {
  List<String> paths = const [],
  @visibleForTesting List<String> owners = const ['root'],
}) => _trustShell(binaries, paths, owners);

String _trustShell(
  List<String> binaries,
  List<String> paths,
  List<String> owners,
) {
  if (owners.isEmpty || !owners.every(_ownerName.hasMatch)) {
    throw ArgumentError.value(owners, 'owners');
  }
  String finds(String extra) => owners
      .map(
        (o) =>
            '[ -n "\$(find "\$1" -maxdepth 0 -user \'$o\'$extra '
            '2>/dev/null)" ]',
      )
      .join(' || ');
  final b = StringBuffer()
    // A directory or the final file.
    ..writeln('kelola_ok() { ${finds(' ! -perm -020 ! -perm -002')}; }')
    // A symlink: owner only.
    ..writeln('kelola_link_ok() { ${finds('')}; }')
    // A newline, for spotting one in a link target.
    ..writeln(r"kelola_nl=$(printf '\nx'); kelola_nl=${kelola_nl%x}")
    // Where and why the last walk failed (the config check reports it).
    ..writeln('kelola_at=')
    ..writeln('kelola_why=')
    ..writeln(r'kelola_no() { kelola_at=$1; kelola_why=$2; }')
    ..writeln(
      r'kelola_bad() { kelola_at=$1; '
      r'if kelola_link_ok "$1"; then kelola_why=mode; '
      'else kelola_why=owner; fi; }',
    )
    // $1: the path. $2: `path` for a cert or log (final file: any owner).
    ..writeln('kelola_walk() {')
    ..writeln(
      r'  case "$1" in /*) ;; *) kelola_no "$1" unreadable; return 1 ;; esac',
    )
    ..writeln('  kelola_ok / || { kelola_bad /; return 1; }')
    // cur: resolved, symlink-free prefix ('' = /). rest: still to walk.
    ..writeln('  cur=')
    ..writeln(r'  rest=${1#/}')
    ..writeln('  hops=0')
    ..writeln('  last=')
    ..writeln(r'  while [ -n "$rest" ]; do')
    ..writeln(r'    case "$rest" in')
    ..writeln(r'      */*) c=${rest%%/*}; rest=${rest#*/} ;;')
    ..writeln(r'      *) c=$rest; rest= ;;')
    ..writeln('    esac')
    ..writeln(r'    case "$c" in')
    ..writeln("      ''|.) continue ;;")
    ..writeln(r'      ..) cur=${cur%/*}; last=dir; continue ;;')
    ..writeln('    esac')
    ..writeln(r'    cand=$cur/$c')
    ..writeln(r'    if [ -L "$cand" ]; then')
    ..writeln(
      r'      kelola_link_ok "$cand" || { kelola_no "$cand" owner; return 1; }',
    )
    ..writeln(r'      hops=$((hops + 1))')
    ..writeln(
      '      [ "\$hops" -le $webTrustMaxHops ] || '
      '{ kelola_no "\$cand" loop; return 1; }',
    )
    // `x` keeps readlink's own trailing newline, so a target that itself
    // ends in a newline is seen (and refused) instead of cut.
    ..writeln(
      r'      t=$(readlink "$cand" 2>/dev/null && echo x) || '
      r'{ kelola_no "$cand" unreadable; return 1; }',
    )
    ..writeln(r'      t=${t%x}')
    ..writeln(
      r'      case "$t" in *"$kelola_nl") t=${t%?} ;; '
      r'*) kelola_no "$cand" unreadable; return 1 ;; esac',
    )
    ..writeln(
      r'      case "$t" in *"$kelola_nl"*) kelola_no "$cand" unreadable; '
      'return 1 ;; esac',
    )
    ..writeln(
      r'      [ -n "$t" ] || { kelola_no "$cand" unreadable; return 1; }',
    )
    ..writeln(r'      case "$t" in /*) cur=; t=${t#/} ;; esac')
    ..writeln(r'      if [ -n "$rest" ]; then rest=$t/$rest; else rest=$t; fi')
    ..writeln(r'    elif [ -e "$cand" ]; then')
    ..writeln(r'      if [ -z "$rest" ] && [ "${2-}" = path ]; then')
    ..writeln(
      r'        [ -f "$cand" ] || { kelola_no "$cand" unreadable; return 1; }',
    )
    ..writeln(r'      elif ! kelola_ok "$cand"; then')
    ..writeln(r'        kelola_bad "$cand"; return 1')
    ..writeln('      fi')
    ..writeln(r'      cur=$cand')
    ..writeln('      last=file')
    ..writeln('    else')
    ..writeln(r'      kelola_no "$cand" missing; return 1')
    ..writeln('    fi')
    ..writeln('  done')
    // Ends on a checked path, never on `/` or a `..`; a cert or log on a
    // regular file.
    ..writeln(
      r'  [ -n "$cur" ] && [ "$last" = file ] || '
      r'{ kelola_no "$1" unreadable; return 1; }',
    )
    ..writeln(r'  [ "${2-}" != path ] || [ -f "$cur" ]')
    ..writeln('}')
    ..writeln('kelola_trust() {')
    ..writeln(r'  if kelola_walk "$1"; then return 0; fi')
    ..writeln(
      "  printf '%s %s\\n' '$webGrantUntrustedMarker' "
      r'''"$(printf '%s' "$1" | base64 | tr -d '\n')"''',
    )
    ..writeln('  exit 5')
    ..writeln('}');
  for (final bin in binaries) {
    final b64 = base64Encode(utf8.encode(bin));
    b.writeln("kelola_trust \"\$(printf '%s' '$b64' | base64 -d)\"");
  }
  for (final (j, p) in paths.indexed) {
    final b64 = base64Encode(utf8.encode(p));
    b
      ..writeln('KELOLA_P$j=0')
      ..writeln(
        'if kelola_walk "\$(printf \'%s\' \'$b64\' | base64 -d)" path; '
        'then KELOLA_P$j=1; else '
        "printf '%s %s\\n' '$webGrantSkippedMarker' '$b64'; fi",
      );
  }
  return b.toString();
}

/// The binary named after [webGrantUntrustedMarker] in [stdout], if any:
/// the decoded path when it is a plain absolute path, else `a binary`.
/// Null when the marker is absent.
String? webGrantUntrustedBinary(String stdout) {
  for (final line in const LineSplitter().convert(stdout)) {
    if (!line.startsWith('$webGrantUntrustedMarker ') &&
        line != webGrantUntrustedMarker) {
      continue;
    }
    final raw = line.substring(webGrantUntrustedMarker.length).trim();
    try {
      final path = utf8.decode(base64Decode(raw));
      if (isGrantableWebPath(path)) return path;
    } on FormatException {
      // Fall through.
    }
    return 'a binary';
  }
  return null;
}

String webGrantUntrustedCopy(String binary) =>
    'Not granted: $binary is not root-owned or is writable by others.';

/// The paths named after each [webGrantSkippedMarker] in [stdout], in
/// order, once each: the decoded path when it is a plain absolute path,
/// else `a path`.
List<String> webGrantSkippedPaths(String stdout) {
  final out = <String>[];
  for (final line in const LineSplitter().convert(stdout)) {
    if (!line.startsWith('$webGrantSkippedMarker ') &&
        line != webGrantSkippedMarker) {
      continue;
    }
    final raw = line.substring(webGrantSkippedMarker.length).trim();
    var path = 'a path';
    try {
      final p = utf8.decode(base64Decode(raw));
      if (isGrantableWebPath(p)) path = p;
    } on FormatException {
      // Stays `a path`.
    }
    if (!out.contains(path)) out.add(path);
  }
  return out;
}

String webGrantSkippedCopy(String path) =>
    'Not granted: $path is in a directory that is not root-owned or is '
    'writable by others.';

/// [webGrantSkippedCopy] split around the path, so a screen can set the
/// path in mono.
({String lead, String path, String tail}) webGrantSkippedCopyParts(
  String path,
) => (
  lead: 'Not granted: ',
  path: path,
  tail:
      ' is in a directory that is not root-owned or is writable by others.',
);

/// The refusal after [webGrantConfigMarker] in [stdout] (the first one), or
/// null without one. Host text is only displayed: the path is kept when it
/// is a plain absolute path (else `a config file`), an unknown reason reads
/// as [WebConfigRefusalReason.unreadable].
WebGrantConfigRefusal? webGrantConfigRefusal(String stdout) {
  for (final line in const LineSplitter().convert(stdout)) {
    if (!line.startsWith('$webGrantConfigMarker ') &&
        line != webGrantConfigMarker) {
      continue;
    }
    final words = line
        .substring(webGrantConfigMarker.length)
        .trim()
        .split(' ');
    var path = 'a config file';
    try {
      final p = utf8.decode(base64Decode(words.first));
      if (isGrantableWebPath(p)) path = p;
    } on FormatException {
      // Stays `a config file`.
    }
    var reason = WebConfigRefusalReason.unreadable;
    if (words.length == 2) {
      for (final r in WebConfigRefusalReason.values) {
        if (r.name == words[1]) reason = r;
      }
    }
    return WebGrantConfigRefusal(path: path, reason: reason);
  }
  return null;
}

/// `Config test not granted: <path> <why>.`, split around the path.
({String lead, String path, String tail}) webGrantConfigCopyParts(
  WebGrantConfigRefusal r,
) => (
  lead: 'Config test not granted: ',
  path: r.path,
  tail: switch (r.reason) {
    WebConfigRefusalReason.owner => ' is not root-owned.',
    WebConfigRefusalReason.mode => ' is writable by group or others.',
    WebConfigRefusalReason.cap => ' has too many config files to check.',
    WebConfigRefusalReason.loop => ' is a symlink loop.',
    WebConfigRefusalReason.missing => ' is missing.',
    WebConfigRefusalReason.unreadable => ' could not be checked.',
    WebConfigRefusalReason.unsupported =>
      ' uses a directive that loads code at config-test time, which Kelola '
          'cannot check.',
  },
);

String webGrantConfigCopy(WebGrantConfigRefusal r) {
  final p = webGrantConfigCopyParts(r);
  return '${p.lead}${p.path}${p.tail}';
}

/// What the host left out of a web grant whose other lines were installed.
class WebGrantResult {
  const WebGrantResult({this.skipped = const [], this.config});

  /// Cert and log paths whose lines were left out ([webGrantSkippedPaths]).
  final List<String> skipped;

  /// Why the config test lines were left out, or null when they went in
  /// (or were not asked for).
  final WebGrantConfigRefusal? config;
}

/// Every line of a web grant was left out by the host-side checks, so
/// nothing was read or written. [message] is the copy, one line each.
class WebGrantRefusedException extends KelolaException {
  WebGrantRefusedException({this.skipped = const [], this.config})
    : super(
        [
          if (config != null) webGrantConfigCopy(config),
          ...skipped.map(webGrantSkippedCopy),
        ].join('\n'),
      );

  final List<String> skipped;
  final WebGrantConfigRefusal? config;
}

/// `php-fpm`, `php8.3-fpm` / `php83-fpm`, `php-fpm83`: a PHP-FPM unit name
/// without `.service`, whole name only.
final _phpFpmUnit = RegExp(r'^(?:php-fpm|php\d+(?:\.\d+)?-fpm|php-fpm\d+)$');

/// Which web server a systemd [unit] starts: `nginx` / `nginx.service`,
/// Apache's `apache2` / `httpd`, or PHP-FPM's `php-fpm`, `php8.3-fpm`,
/// `php-fpm83` (each with or without `.service`). Null for anything else,
/// including look-alikes such as `nginx-exporter`, `php-fpm-exporter` or
/// `php8.3-fpm-extra`.
ServiceId? webServerForUnit(String unit) {
  final base = unit.endsWith('.service')
      ? unit.substring(0, unit.length - '.service'.length)
      : unit;
  if (_phpFpmUnit.hasMatch(base)) return ServiceId.phpFpm;
  return switch (base) {
    'nginx' => ServiceId.nginx,
    'apache2' || 'httpd' => ServiceId.apache,
    _ => null,
  };
}

/// Whether [bin] may be the config-test binary the gates run for [id]: for
/// nginx and Apache one of [webConfigTestBinaryNames] in
/// [webGrantSystemDirs]; for PHP-FPM a [isPhpFpmBinaryName] there. Never for
/// another id.
bool _gateBinaryOk(ServiceId id, String? bin) {
  if (bin == null) return false;
  if (id == ServiceId.phpFpm) {
    final name = bin.substring(bin.lastIndexOf('/') + 1);
    return isPhpFpmBinaryName(name) && isGrantableWebBinary(bin, name);
  }
  return webConfigTestBinaryNames(id).any((n) => isGrantableWebBinary(bin, n));
}

/// A web server or PHP-FPM unit whose lifecycle lines (start, stop, restart,
/// reload) Kelola writes only when its config is root-controlled: a start,
/// restart or reload as root loads the same config and modules as the
/// config test ([_configTrustShell]), and Apache's stop goes through
/// `apachectl`, which sources `envvars` as root.
class WebUnitGate {
  const WebUnitGate({required this.unit, required this.id, this.binary});

  /// As detected or as the hint named it; [isSudoersSafeUnitName].
  final String unit;
  final ServiceId id;

  /// The server binary the check asks for its config paths (nginx `-V`,
  /// PHP-FPM `-i`), as [configTestBinaryFor] picks it; it must pass its own
  /// walk. Null when unknown: nginx and PHP-FPM then fail closed, Apache
  /// needs none.
  final String? binary;
}

/// The gates for the host's own web server and PHP-FPM units in [services]
/// (never a container), plus [hintUnit] when it is one, one per unit. Empty
/// when none is, so nothing changes for other hosts.
List<WebUnitGate> webUnitGatesFor({
  required Iterable<DetectedService> services,
  String? hintUnit,
}) {
  final out = <WebUnitGate>[];
  void add(String? unit, ServiceId? id, DetectedService? s) {
    if (unit == null || id == null) return;
    if (!isSudoersSafeUnitName(unit) || unit.contains(r'\')) return;
    if (webServerForUnit(unit) != id) return;
    if (out.any((g) => g.unit == unit)) return;
    out.add(
      WebUnitGate(
        unit: unit,
        id: id,
        binary: s == null ? null : configTestBinaryFor(s),
      ),
    );
  }

  for (final s in services) {
    if (s.inContainer) continue;
    add(s.unit, s.id, s);
  }
  if (hintUnit != null) {
    final id = webServerForUnit(hintUnit);
    final known = services.where((s) => !s.inContainer && s.id == id);
    // The hint's own unit picks the binary (PHP-FPM pairs by its version).
    add(
      hintUnit,
      id,
      known.isEmpty
          ? null
          : DetectedService(
              id: known.first.id,
              state: known.first.state,
              unit: hintUnit,
              binaries: known.first.binaries,
            ),
    );
  }
  return out;
}

/// The exact `/etc/sudoers.d/kelola` lines [user] gets for [unit]
/// ([exactUnitCommands]).
List<String> webUnitLines(String user, String unit) => [
  for (final c in exactUnitCommands(InitSystem.systemd, [unit]))
    '$user ALL=(root) NOPASSWD: $c',
];

/// Shell (for `set -eu`, as the login, no sudo) that sets `KELOLA_U<j>=1`
/// for each of [gates] whose config passes the config test's check
/// ([_configTrustShell], with the binary walked first). A failing gate
/// prints `<marker> <unit b64> <path b64> <reason>` and leaves `KELOLA_U<j>`
/// at 0. nginx or PHP-FPM with no grantable binary ([_gateBinaryOk]), and
/// any other id, fails closed without running anything.
///
/// [owners] and [prefix] exist for tests only, as in [buildWebGrantScript].
String webUnitConfigGateShell(
  List<WebUnitGate> gates,
  String marker, [
  @visibleForTesting List<String> owners = const ['root'],
  @visibleForTesting String prefix = '',
]) {
  if (gates.isEmpty) return '';
  String b64(String s) => base64Encode(utf8.encode(s));
  final b = StringBuffer(_trustShell(const [], const [], owners));
  for (final (j, g) in gates.indexed) {
    final m = '$marker ${b64(g.unit)}';
    final bin = g.binary;
    if (g.id != ServiceId.apache && !_gateBinaryOk(g.id, bin)) {
      b
        ..writeln('KELOLA_U$j=0')
        ..writeln("printf '%s %s %s\n' '$m' - unreadable");
      continue;
    }
    b.write(
      _configTrustShell(
        g.id,
        bin ?? '',
        const [],
        owners,
        prefix: prefix,
        flag: 'KELOLA_U$j',
        marker: m,
        walkBinary: true,
      ),
    );
  }
  return b.toString();
}

/// One web unit whose lifecycle lines the host left out, and why.
class WebUnitRefusal {
  const WebUnitRefusal({required this.unit, required this.refusal});

  final String unit;
  final WebGrantConfigRefusal refusal;
}

/// `<unit> start, stop, restart and reload not granted: <path> <why>.`,
/// split around the path.
({String lead, String path, String tail}) webUnitRefusalCopyParts(
  WebUnitRefusal r,
) {
  final p = webGrantConfigCopyParts(r.refusal);
  return (
    lead: '${r.unit} start, stop, restart and reload not granted: ',
    path: p.path,
    tail: p.tail,
  );
}

String webUnitRefusalCopy(WebUnitRefusal r) {
  final p = webUnitRefusalCopyParts(r);
  return '${p.lead}${p.path}${p.tail}';
}

/// The config test rules (`<bin> -t`, `-T`, `-S`, Apache's `-M`; PHP-FPM's
/// `-t`) that a `sudo -n -l` listing ([listed], from [parseSudoListing])
/// grants for [id]'s binaries in [webGrantSystemDirs]. Lines granted before
/// PR #3 stay on hosts; the web lens checks them against today's config.
List<String> webListedConfigTestLines({
  required List<String> listed,
  required ServiceId id,
}) {
  final names = webConfigTestBinaryNames(id);
  final flags = switch (id) {
    ServiceId.nginx => const ['-t', '-T', '-S'],
    ServiceId.apache => const ['-t', '-T', '-S', '-M'],
    ServiceId.phpFpm => const ['-t'],
    _ => const <String>[],
  };
  bool binOk(String bin) {
    if (id != ServiceId.phpFpm) {
      return names.any((n) => isGrantableWebBinary(bin, n));
    }
    final name = bin.substring(bin.lastIndexOf('/') + 1);
    return isPhpFpmBinaryName(name) && isGrantableWebBinary(bin, name);
  }

  final out = <String>[];
  for (final raw in listed) {
    final rule = normalizeSudoRule(raw).trim();
    final parts = rule.split(' ');
    if (parts.length != 2) continue;
    if (!flags.contains(parts[1])) continue;
    if (!binOk(parts[0])) continue;
    if (!out.contains(rule)) out.add(rule);
  }
  return out;
}

/// Printed by [WebConfigTrustProbe] when the config passes.
const webConfigTrustOkMarker = 'KELOLA_WEB_CONFIG_TRUSTED';

/// Read-only: runs the config test's host-side check ([_configTrustShell])
/// as the login, without sudo and without writing anything. Returns the
/// refusal, or null when the config passes or no verdict came back.
class WebConfigTrustProbe extends Probe<WebGrantConfigRefusal?> {
  const WebConfigTrustProbe({required this.id, required this.binary});

  final ServiceId id;

  /// The server binary (`/usr/sbin/nginx`, `/usr/sbin/php-fpm8.3`); must be
  /// grantable for nginx and PHP-FPM ([_gateBinaryOk]).
  final String binary;

  @override
  String get auditTitle => 'Checked web server config ownership';

  @override
  String command(HostFacts facts) {
    if (id != ServiceId.apache && !_gateBinaryOk(id, binary)) {
      return 'exit 2';
    }
    return 'set -eu\n'
        '${_trustShell(const [], const [], const ['root'])}'
        '${_configTrustShell(id, binary, const [], const ['root'], prefix: '', walkBinary: true)}'
        "if [ \"\$KELOLA_CFG\" = 1 ]; then printf '%s\n' "
        "'$webConfigTrustOkMarker'; fi\n";
  }

  @override
  WebGrantConfigRefusal? parse(String stdout, String stderr, int exitCode) {
    if (exitCode != 0) return null;
    return webGrantConfigRefusal(stdout);
  }

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.read;
}
