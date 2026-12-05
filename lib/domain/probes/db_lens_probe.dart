import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_parser.dart';
import 'package:kelola/domain/services/db_lens_sql.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/units/shell_quote.dart';

/// Client binary names for [id], in preference order; the first is also the
/// bare-name fallback. MariaDB hosts may ship only `mysql` (RF1).
List<String> dbClientNames(ServiceId id) => switch (id) {
  ServiceId.mariadb => const ['mariadb', 'mysql'],
  ServiceId.postgres => const ['psql'],
  _ => const ['mysql'],
};

/// The client the lens runs for [id]: the first detected binary whose path
/// is safe and really names that binary, else the bare name (a constant).
String dbLensClient(ServiceId id, Map<String, String> binaries) {
  final names = dbClientNames(id);
  return safeWebBinary(binaries, names) ?? names.first;
}

/// The exact argv of each client call the lens runs, in order: one per
/// entry of [mysqlLensCalls] / [postgresLensCalls]. With [sudo] each is the
/// argv after `sudo -n` (MySQL) or `sudo -n -u postgres` (PostgreSQL); the
/// sudo grant lines (Decision 2, one per call) are built from that form, so
/// it must stay byte-identical. Without [sudo] it is the plain leg's argv.
/// The first call reads `version` and alone decides the leg.
///
/// MySQL's sudo leg starts with `--no-defaults` (it must be the first
/// option), so the client run as root reads no option files. For Oracle
/// MySQL the sudo leg also fixes the client's home ([dbSudoCalls]). Both
/// legs then pass `--local-infile=0`, so the client loads no local file
/// whatever the server asks. The plain leg keeps reading the login's own
/// client config (`~/.my.cnf`). PostgreSQL's argv is the same for both legs
/// (`-X` already skips `psqlrc`).
///
/// MySQL: one `-e` per call holding its sections' statements, each section
/// preceded by its marker row `SELECT 'kelola:<section>' FROM
/// information_schema.ENGINES LIMIT 1` ([mysqlMarkerSql]), joined with
/// `; `. `--force` keeps going past a statement the server lacks; it comes
/// after `-e`, since the client clears that setting at its first `-e`. `-B`
/// escapes line breaks. `--skip-raw`, `--column-names` and
/// `--skip-vertical` override an option file that would break that escaping
/// or the header-mapped parse.
///
/// PostgreSQL: a `-c` marker row before every statement's `-c`, and after
/// it a done row `kelola:<section>:done`, the two inside `BEGIN` ... `END`:
/// a failed statement aborts that transaction, so its done row never
/// prints. No `ON_ERROR_STOP`, so psql goes on, and one failing statement
/// is a section error only. The
/// connection string is one element with single spaces (sudoers-exact).
/// `-P pager=off` keeps output on stdout whatever the terminal.
List<List<String>> dbClientCalls(
  DbEngine e,
  String client, {
  required bool sudo,
}) => switch (e) {
  DbEngine.mysqlFamily => [
    for (final sections in mysqlLensCalls)
      [
        client,
        if (sudo) '--no-defaults',
        '--local-infile=0',
        '-B',
        '--skip-raw',
        '--column-names',
        '--skip-vertical',
        '--connect-timeout=5',
        '-e',
        _mysqlScript(sections),
        '--force',
      ],
  ],
  DbEngine.postgres => [
    for (final sections in postgresLensCalls)
      [
        client,
        '-X',
        '-A',
        '-t',
        '-q',
        '-P',
        'pager=off',
        '-d',
        'dbname=postgres connect_timeout=5',
        for (final section in sections)
          for (final s in postgresLensStatements)
            if (s.section == section) ...[
              '-c',
              "SELECT 'kelola:${s.section}'",
              '-c',
              'BEGIN',
              '-c',
              s.sql,
              '-c',
              "SELECT 'kelola:${s.section}:done'",
              '-c',
              'END',
            ],
      ],
  ],
};

/// The program Oracle MySQL's sudo-leg client runs under ([dbSudoCalls]).
const dbMysqlEnv = '/usr/bin/env';

/// The one variable [dbMysqlEnv] sets for that client: root's own home.
const dbMysqlHome = 'HOME=/root';

/// The exact argv of each sudo-leg call for [id], with [client] the lens's
/// client ([dbLensClient]): [dbClientCalls] with `sudo: true`, and for
/// [ServiceId.mysql] run as `/usr/bin/env HOME=/root <client> ...`, so the
/// client run as root always has root's home, whatever home sudo passes on,
/// and reads no file from the login's. MariaDB and PostgreSQL are run
/// directly. The sudo grant lines are built from this form.
List<List<String>> dbSudoCalls(ServiceId id, String client) {
  final calls = dbClientCalls(dbEngineFor(id), client, sudo: true);
  if (id != ServiceId.mysql) return calls;
  return [
    for (final argv in calls) [dbMysqlEnv, dbMysqlHome, ...argv],
  ];
}

/// The MySQL marker row for [section]; it reads a table so it clears stale
/// diagnostics (see [mysqlMarkerFrom]).
String mysqlMarkerSql(String section) =>
    "SELECT 'kelola:$section' $mysqlMarkerFrom";

/// One call's `-e` text: each of [sections] as its marker row, then its
/// statements in [mysqlLensStatements] order.
String _mysqlScript(List<String> sections) => [
  for (final section in sections) ...[
    mysqlMarkerSql(section),
    for (final s in mysqlLensStatements)
      if (s.section == section) s.sql,
  ],
].join('; ');

/// Shell condition: the host has no `sudo` command. Constant text.
const dbSudoMissingCondition = '! command -v sudo >/dev/null 2>&1';

/// M53 §8: one read-only exec behind the MariaDB / MySQL / PostgreSQL lens.
/// No stored password, ever: the plain client first (`~/.my.cnf`,
/// `~/.pgpass`, peer / unix_socket auth), then, only when [allowSudo], the
/// same argv under `sudo -n` (`sudo -n -u postgres` for PostgreSQL). The
/// first of [dbClientCalls] picks the leg; the other calls run on that leg
/// only, and their output is read as one.
///
/// The host is untrusted: the client path came from its output and is used
/// only after [isSafeWebBinaryPath], then single-quoted. Everything else in
/// the command is constant text. Host output gets the `|` prefix; the
/// script's own `@leg=` line does not. See [parseDbLens].
class DbLensProbe extends Probe<DbLens> {
  const DbLensProbe({
    required this.id,
    required this.binaries,
    required this.allowSudo,
    this.inContainer = false,
    this.unitState,
  });

  /// [ServiceId.mariadb], [ServiceId.mysql] or [ServiceId.postgres].
  final ServiceId id;

  /// Binary name -> absolute path, as detected on the host.
  final Map<String, String> binaries;

  /// Whether the `sudo -n` leg may run. False: no `sudo` in the command.
  final bool allowSudo;

  /// The service runs in a container: no lens yet (Decision 6).
  final bool inContainer;

  /// The unit's state from detection, for the §8d severity.
  final String? unitState;

  bool get _pg => id == ServiceId.postgres;

  @override
  String get auditTitle => switch (id) {
    ServiceId.mariadb => 'Read MariaDB',
    ServiceId.postgres => 'Read PostgreSQL',
    _ => 'Read MySQL',
  };

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.read;

  /// Room for every client run of the sudo leg: plain call 1, then each
  /// call under sudo, each with its own 5 s connect timeout. A timeout
  /// drops the whole read.
  @override
  Duration get timeout => const Duration(seconds: 40);

  @override
  String command(HostFacts facts) {
    if (inContainer) return 'echo @leg=container';
    final client = dbLensClient(id, binaries);
    final engine = _pg ? DbEngine.postgres : DbEngine.mysqlFamily;
    final sudoPrefix = _pg ? 'sudo -n -u postgres' : 'sudo -n';
    // The client itself is always `"$C"`; anything before it (env and
    // its one variable, for MySQL's sudo leg) and after it is constant.
    String call(List<String> argv) {
      final at = argv.indexOf(client);
      String q(Iterable<String> a) => a.map(shellSingleQuote).join(' ');
      final head = q(argv.take(at));
      return '${head.isEmpty ? '' : '$head '}"\$C" ${q(argv.skip(at + 1))}';
    }

    final plain = [
      for (final argv in dbClientCalls(engine, client, sudo: false))
        call(argv),
    ];
    final root = [
      for (final argv in dbSudoCalls(id, client)) '$sudoPrefix ${call(argv)}',
    ];
    // The calls after the first, on the leg the first one chose.
    String rest(List<String> leg, String indent) => [
      for (final c in leg.skip(1))
        '\n$indent  o=\$($c 2>/dev/null </dev/null); out "\$o"',
    ].join();
    return [
      webSbinPathLine,
      'export LC_ALL=C',
      webOutShellFn,
      'C=${shellSingleQuote(client)}',
      // Plain leg: the login's own client config or socket auth. Call 1
      // alone decides the leg; the rest run on it.
      'o=\$(${plain.first} 2>/dev/null </dev/null)',
      'case "\$o" in *kelola:version*) echo @leg=plain; out "\$o"'
          '${rest(plain, '')} ;;',
      if (allowSudo) ...[
        // Call 1 under sudo runs once: its rows, its stderr and its status
        // come from that one run, kept apart in files of a private (0700)
        // directory. The rows alone are printed; stderr only tells a
        // refusal from a server that said no.
        // A host without sudo is told apart first (E4): no grant can help
        // there, and nothing runs.
        '*) if $dbSudoMissingCondition; then echo @leg=nosudobin',
        // The directory goes on exit or on a signal too; the script goes on
        // after a signal, and later reads simply find nothing. No directory
        // is its own leg (`error`), never `denied`.
        '  else o=; e=; r=1; t=\$(mktemp -d 2>/dev/null) || t=',
        '  if [ -n "\$t" ] && [ -d "\$t" ]; then',
        '    trap \'rm -rf "\$t"\' EXIT INT TERM HUP',
        '    ${root.first} >"\$t/o" 2>"\$t/e" </dev/null; r=\$?',
        '    o=\$(cat "\$t/o" 2>/dev/null); e=\$(cat "\$t/e" 2>/dev/null)',
        '    rm -rf "\$t"; trap - EXIT INT TERM HUP',
        '    case "\$o" in *kelola:version*) echo @leg=sudo; out "\$o"'
            '${rest(root, '    ')} ;;',
        // No version: sudo refused, or it ran and the server said no. Only
        // sudo's own lines tell which.
        '    *) if ${webSudoRefusedCondition('r', 'e')}; then '
            'echo @leg=nosudo; else echo @leg=denied; fi ;;',
        '    esac',
        '  else echo @leg=error; fi; fi ;;',
      ] else
        '*) echo @leg=denied ;;',
      'esac',
      'true',
    ].join('\n');
  }

  @override
  DbLens parse(String stdout, String stderr, int exitCode) =>
      parseDbLens(stdout, id: id, now: DateTime.now(), unitState: unitState);
}
