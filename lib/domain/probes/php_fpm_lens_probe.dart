import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/web_lens_probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';
import 'package:kelola/domain/services/php_fpm.dart';
import 'package:kelola/domain/services/php_fpm_lens.dart';
import 'package:kelola/domain/services/php_fpm_lens_parser.dart';
import 'package:kelola/domain/services/service_detection.dart';
import 'package:kelola/domain/units/shell_quote.dart';

/// Keys printed from each pool file; nothing else in a pool file is read.
const phpFpmPoolKeys = [
  'listen',
  'user',
  'group',
  'pm',
  'pm.max_children',
  'pm.start_servers',
  'pm.min_spare_servers',
  'pm.max_spare_servers',
  'pm.max_requests',
  'request_terminate_timeout',
  'slowlog',
];

/// Max pool files read per lens.
const _maxPoolFiles = 100;

String _base(String path) => path.substring(path.lastIndexOf('/') + 1);

/// The FPM binary the lens runs for [s] (Decision 5: the one paired with the
/// unit), only if its path is safe and really names a PHP-FPM binary; else
/// null and the lens runs nothing.
String? phpFpmLensBinary(DetectedService s) {
  final p = phpFpmBinaryFor(s);
  if (p == null) return null;
  final name = _base(p);
  return isPhpFpmBinaryName(name) && isSafeWebBinaryPath(p, name) ? p : null;
}

/// Decision 5: the other installed versions, as version tags (`7.4`), or the
/// binary name when it has none. Display only.
List<String> phpFpmOtherVersions(DetectedService s) => [
  for (final p in phpFpmOtherBinaries(s))
    phpFpmVersionTag(_base(p)) ?? _base(p),
];

/// Shell: the awk program that prints a pool file's `[pool]` headers and the
/// [phpFpmPoolKeys] lines, trimmed, as `key = value`. Comments are skipped.
/// Constant text.
final _poolAwk = [
  "awk -v keys=${shellSingleQuote(phpFpmPoolKeys.join(' '))} '",
  r'  BEGIN { n = split(keys, a, " "); for (j = 1; j <= n; j++) want[a[j]] = 1 }',
  r'  { sub(/\r$/, "") }',
  r'  /^[ \t]*[;#]/ { next }',
  r'  /^[ \t]*\[.*\][ \t]*$/ { l = $0; gsub(/^[ \t]+|[ \t]+$/, "", l); print l; next }',
  r'  { i = index($0, "="); if (i == 0) next',
  r'    k = substr($0, 1, i - 1); gsub(/^[ \t]+|[ \t]+$/, "", k)',
  r'    if (!(k in want)) next',
  r'    v = substr($0, i + 1); gsub(/^[ \t]+|[ \t]+$/, "", v); print k " = " v }',
  "'",
].join('\n');

/// Shell: the awk program that prints the global `error_log` of a
/// php-fpm.conf (before any section, or in `[global]`), without surrounding
/// quotes. PHP-FPM uses the last one it reads, so the last is printed, at
/// END. Constant text; the shell whitelists the value afterwards. Followed by
/// the file path (single-quoted) when run.
const phpFpmErrorLogAwk = [
  r'''awk -v q="'" '{ sub(/\r$/, "") }''',
  r'''  /^[ \t]*\[/ { s = 1; g = ($0 ~ /^[ \t]*\[global\][ \t]*$/); next }''',
  r'''  s && !g { next }''',
  r'''  { i = index($0, "="); if (i == 0) next''',
  r'''    k = substr($0, 1, i - 1); gsub(/^[ \t]+|[ \t]+$/, "", k)''',
  r'''    if (k != "error_log") next''',
  r'''    v = substr($0, i + 1); gsub(/^[ \t]+|[ \t]+$/, "", v); f = substr(v, 1, 1)''',
  r'''    if ((f == "\"" || f == q) && length(v) > 1 && substr(v, length(v), 1) == f) v = substr(v, 2, length(v) - 2)''',
  r'''    last = v; seen = 1 }''',
  r'''  END { if (seen) print last }' ''',
];

/// `'<dir>/'*.conf` from `<dir>/*.conf`: the directory single-quoted, the
/// glob left to the shell.
String _quotedGlob(String glob) {
  final i = glob.lastIndexOf('/');
  return '${shellSingleQuote(glob.substring(0, i + 1))}${glob.substring(i + 1)}';
}

/// M53 Task 6: one read-only exec behind the PHP-FPM lens (Decision 4).
///
/// The host is untrusted. The binary and unit come from detection and are
/// used only after [phpFpmLensBinary] / [safeWebUnit], then single-quoted;
/// without a safe binary the script runs nothing (`@refused=unsafe`). Paths
/// come from [phpFpmPaths] (constant tables). The error log path from the
/// main config reaches a command only as `"$e"`, after a shell whitelist that
/// mirrors `isGrantableWebPath`. Pool names are only ever printed, never used
/// in a command.
///
/// Only the config test (`<bin> -t`) and the log tail
/// (`<tail> -n 200 <log>`) fall back to `sudo -n`, with the same argv. Pool
/// files, the main config and `ps` are plain reads.
///
/// With [allowSudo] false (the Enable flow's read, which only needs the
/// tail path and the error log path) nothing runs under sudo: a failed
/// config test reads as `nosudo` and the log is read plainly.
///
/// Host output is printed with a `|` prefix; see [parsePhpFpmLens].
class PhpFpmLensProbe extends Probe<PhpFpmLens> {
  const PhpFpmLensProbe({required this.service, this.allowSudo = true});

  /// The detected PHP-FPM ([ServiceId.phpFpm]).
  final DetectedService service;

  /// Whether the config test and the log tail may fall back to `sudo -n`.
  final bool allowSudo;

  @override
  String get auditTitle => 'Read PHP-FPM';

  @override
  bool get needsSudo => false;

  @override
  RiskLevel get risk => RiskLevel.read;

  @override
  Duration get timeout => const Duration(seconds: 20);

  @override
  String command(HostFacts facts) {
    if (service.inContainer) return 'echo @refused=container\nexit 2';
    final bin = phpFpmLensBinary(service);
    if (bin == null) return 'echo @refused=unsafe\nexit 2';
    final unit = service.unit;
    final tag =
        phpFpmVersionTag(_base(bin)) ??
        (unit == null ? null : phpFpmVersionTag(unit));
    final paths = phpFpmPaths(tag, facts);
    return [
      webSbinPathLine,
      'export LC_ALL=C',
      if (allowSudo)
        r'try() { "$@" 2>/dev/null || sudo -n "$@" 2>/dev/null; }'
      else
        r'try() { "$@" 2>/dev/null; }',
      webOutShellFn,
      'B=${shellSingleQuote(bin)}',
      r'T=$(command -v tail 2>/dev/null); case "$T" in /*) ;; *) T=tail ;; esac',
      // R3: the tail the log read runs, for its grant line.
      'echo ---TOOLS---',
      r'''case "$T" in /*) printf '|tail %s\n' "$T" ;; esac''',
      'echo ---ACTIVE---',
      ...webActiveStateLines(unit, facts),
      'echo ---CONFTEST---',
      // Plain first; on failure the same argv under sudo -n, whose output and
      // rc are reported. sudo refusing (not a config error) prints nosudo.
      r'if o=$("$B" -t 2>&1 </dev/null); then r=0; else',
      if (allowSudo) ...[
        r'  o=$(sudo -n "$B" -t 2>&1 </dev/null); r=$?',
        "  if ${webSudoRefusedCondition('r', 'o')}; then r=nosudo; o=; fi",
        r'  case "$r" in nosudo) ;; *) echo @elevated=1 ;; esac',
      ] else
        '  r=nosudo; o=',
      'fi',
      r'out "$o"',
      r'echo "@rc=$r"',
      'echo ---POOLS---',
      // Plain reads only. A file name outside the whitelist is skipped, so
      // `@file=` can never carry host text that is not a safe path.
      'n=0',
      'for f in ${paths.poolGlobs.map(_quotedGlob).join(' ')}; do',
      r'  [ -f "$f" ] && [ -r "$f" ] || continue',
      r'  case "$f" in (*[!-A-Za-z0-9._/+@]*|*..*|*//*) continue ;; esac',
      r'  n=$((n + 1)); [ "$n" -le ' '$_maxPoolFiles' r' ] || break',
      r'  echo "@file=$f"',
      '  out "\$($_poolAwk "\$f" 2>/dev/null | head -n 500)"',
      'done',
      'echo ---PROCS---',
      // The main config this lens reads (constant path): the parser keeps
      // the master started with it and that master's own workers, so
      // another PHP-FPM version with the same pool names is never counted.
      'echo @conf=${shellSingleQuote(paths.mainConf)}',
      // procps: pid, parent pid, uptime, rss, args. BusyBox ps (Alpine) has
      // no etimes and may still exit 0 with no output, so empty output also
      // falls back: pid, parent pid, rss (`32m` past 9999 kB), args (`-e`:
      // every process, not just the session), under a header; uptime
      // unknown. The parser takes both shapes.
      r'if p=$(ps -eo pid=,ppid=,etimes=,rss=,args= 2>/dev/null) && [ -n "$p" ]; then echo @read=ok',
      r'''  out "$(printf '%s\n' "$p" | awk '$5 == "php-fpm:" && ($6 == "master" || $6 == "pool")' | head -n 2000)"''',
      r'elif p=$(ps -e -o pid,ppid,rss,args 2>/dev/null) && [ -n "$p" ]; then echo @read=ok',
      r'''  out "$(printf '%s\n' "$p" | awk 'NR > 1 && $4 == "php-fpm:" && ($5 == "master" || $5 == "pool")' | head -n 2000)"''',
      'else echo @read=fail; fi',
      'echo ---ERRLOG---',
      'e=\$(${phpFpmErrorLogAwk.join('\n')}${shellSingleQuote(paths.mainConf)} 2>/dev/null)',
      // Mirrors isGrantableWebPath: absolute, whitelisted characters, no
      // `..` or `//`, at most 4096 characters. Else the distro default.
      r'case "$e" in (/*) ;; (*) e= ;; esac',
      r'case "$e" in (*[!-A-Za-z0-9._/+@]*|*..*|*//*) e= ;; esac',
      r'[ "${#e}" -le 4096 ] || e=',
      '[ -n "\$e" ] || e=${shellSingleQuote(paths.defaultErrorLog)}',
      r'echo "@path=$e"',
      webLogStatLine('e'),
      // D3: the log's directory is searchable and the file is not there, so
      // a failed read below means missing, not no access. `ld` is the
      // directory the stat line just set.
      r'if [ -x "$ld" ] && [ ! -e "$e" ]; then echo @missing=1; fi',
      r'if o=$(try "$T" -n 200 "$e" </dev/null); then echo @read=ok; out "$o"; else echo @read=fail; fi',
      'true',
    ].join('\n');
  }

  @override
  PhpFpmLens parse(String stdout, String stderr, int exitCode) =>
      parsePhpFpmLens(
        stdout,
        now: DateTime.now(),
        otherVersions: phpFpmOtherVersions(service),
      );
}
