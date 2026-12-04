import 'php_fpm_lens.dart';
import 'web_lens_parser.dart' show isSafeWebPath, webActiveState, webConfigTestNoSudo;

/// M53 Task 6: parses `PhpFpmLensProbe` output. Pure and total: everything
/// here was printed by the host, and nothing throws.
///
/// The framing is the web lens's: `---NAME---` markers and `@key=value`
/// lines are written by the script; `|text` lines are host output.

const _markers = {
  '---ACTIVE---': PhpFpmSection.active,
  '---CONFTEST---': PhpFpmSection.configTest,
  '---POOLS---': PhpFpmSection.pools,
  '---PROCS---': PhpFpmSection.procs,
  '---ERRLOG---': PhpFpmSection.errorLog,
};

const _maxLogLines = 200;
const _maxConfigErrors = 50;
const _maxLineLength = 2000;
const _maxValueLength = 256;
const _maxPools = 200;

class _Section {
  final data = <String>[];
  final items = <({String? key, String value})>[];

  String? meta(String key) {
    for (final it in items) {
      if (it.key == key) return it.value;
    }
    return null;
  }
}

/// [isSafeWebPath] without `//`: the same test as `isGrantableWebPath`, which
/// the probe's shell whitelist mirrors.
bool _grantablePath(String p) => isSafeWebPath(p) && !p.contains('//');

PhpFpmLens parsePhpFpmLens(
  String stdout, {
  required DateTime now,
  List<String> otherVersions = const [],
}) {
  final sections = <PhpFpmSection, _Section>{};
  final top = _Section();
  _Section? tools;
  _Section? cur = top;
  for (final raw in stdout.split('\n')) {
    final line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
    if (line.startsWith('|')) {
      final text = line.substring(1);
      cur?.data.add(text);
      cur?.items.add((key: null, value: text));
      continue;
    }
    if (line == '---TOOLS---') {
      // First occurrence wins, as for the sections.
      cur = tools == null ? (tools = _Section()) : null;
      continue;
    }
    final sec = _markers[line];
    if (sec != null) {
      // First occurrence wins; a repeat would only come from a broken script.
      cur = sections.containsKey(sec) ? null : (sections[sec] = _Section());
      continue;
    }
    if (line.startsWith('@')) {
      final eq = line.indexOf('=');
      if (eq > 1) {
        cur?.items.add((key: line.substring(1, eq), value: line.substring(eq + 1)));
      }
    }
    // Anything else is junk (stderr noise, a cut line): ignored.
  }

  final refused = top.meta('refused');
  if (refused != null) {
    final why = refused == 'container' ? phpFpmInContainer : phpFpmNoSafeBinary;
    return PhpFpmLens(
      readAt: now,
      otherVersions: List.unmodifiable(otherVersions),
      sectionErrors: {for (final s in PhpFpmSection.values) s: why},
    );
  }

  final errors = <PhpFpmSection, String>{};

  // ACTIVE
  final activeState = webActiveState(sections[PhpFpmSection.active]?.data);
  if (activeState == null) {
    errors[PhpFpmSection.active] = 'Could not read the PHP-FPM service state';
  }

  // CONFTEST
  bool? configOk;
  var configErrors = const <String>[];
  final ct = sections[PhpFpmSection.configTest];
  final rc = ct?.meta('rc');
  if (rc == '0') {
    configOk = true;
  } else if (rc == 'nosudo') {
    errors[PhpFpmSection.configTest] = webConfigTestNoSudo;
  } else if (rc != null && _isInt(rc, 4)) {
    configOk = false;
    configErrors = List.unmodifiable(
      [
        for (final l in ct!.data)
          if (l.trim().isNotEmpty) _clip(l),
      ].take(_maxConfigErrors),
    );
  } else {
    errors[PhpFpmSection.configTest] = 'Could not run the config test';
  }

  // ERRLOG (before pools: hits go on the pools)
  final el = sections[PhpFpmSection.errorLog];
  final logPath = el?.meta('path');
  final logOk = el?.meta('read') == 'ok';
  var tail = const <String>[];
  if (logOk) {
    final lines = [
      for (final l in el!.data)
        if (l.isNotEmpty) _clip(l),
    ];
    tail = List.unmodifiable(
      lines.length > _maxLogLines
          ? lines.sublist(lines.length - _maxLogLines)
          : lines,
    );
  } else {
    // D3: missing only when the probe saw the directory and no file, and no
    // stat line says the file is there.
    final missing = el?.meta('missing') == '1' && el?.meta('stat') == null;
    errors[PhpFpmSection.errorLog] = missing
        ? phpFpmLogNotFound
        : phpFpmLogNoAccess;
  }
  final hits = phpFpmLogHits(tail);

  // PROCS
  final pr = sections[PhpFpmSection.procs];
  var procsOk = pr?.meta('read') == 'ok';
  int? masterPid;
  final workers = <String, ({int n, int rss})>{};
  if (procsOk) {
    final rows = <({int pid, int ppid, int rss, String args})>[];
    for (final l in pr!.data) {
      if (_proc(l) case final p?) rows.add(p);
    }
    // The master started with this lens's main config (`@conf`), else the
    // only master. Several masters and none of them this one's (another
    // PHP-FPM version): its workers cannot be told apart, so unknown.
    final masters = [
      for (final p in rows)
        if (p.args.startsWith('php-fpm: master process')) p,
    ];
    final conf = pr.meta('conf');
    final own = conf == null ? null : 'php-fpm: master process ($conf)';
    final master =
        masters.where((p) => p.args == own).firstOrNull ??
        (masters.length == 1 ? masters.single : null);
    if (master == null && masters.length > 1) {
      procsOk = false;
    } else {
      masterPid = master?.pid;
      for (final p in rows) {
        if (!p.args.startsWith('php-fpm: pool ')) continue;
        // Only the chosen master's own workers.
        if (master != null && p.ppid != master.pid) continue;
        final name = p.args.substring(14).trim();
        if (!_isPoolName(name)) continue;
        final w = workers[name] ?? (n: 0, rss: 0);
        if (workers.length >= _maxPools && !workers.containsKey(name)) continue;
        workers[name] = (n: w.n + 1, rss: w.rss + p.rss);
      }
    }
  }
  if (!procsOk) {
    errors[PhpFpmSection.procs] = 'Could not read the PHP-FPM processes';
  }

  // POOLS
  final cfg = _pools(sections[PhpFpmSection.pools]);
  if (cfg.files == 0) errors[PhpFpmSection.pools] = phpFpmPoolsNotRead;

  PhpFpmPool pool(String name, _PoolCfg? c) {
    final w = workers[name];
    final h = hits[name];
    return PhpFpmPool(
      name: name,
      listen: c?.values['listen'],
      user: c?.values['user'],
      pm: c?.values['pm'],
      maxChildren: _smallInt(c?.values['pm.max_children']),
      workers: procsOk ? (w?.n ?? 0) : null,
      rssKb: procsOk ? (w?.rss ?? 0) : null,
      sourceFile: c?.file,
      maxChildrenHits: h?.maxChildren ?? 0,
      busyHits: h?.busy ?? 0,
    );
  }

  final pools = <PhpFpmPool>[
    for (final e in cfg.pools.entries) pool(e.key, e.value),
    // A pool seen running but not in a readable pool file.
    for (final name in workers.keys)
      if (!cfg.pools.containsKey(name)) pool(name, null),
  ];

  return PhpFpmLens(
    readAt: now,
    activeState: activeState,
    configOk: configOk,
    configErrors: configErrors,
    pools: List.unmodifiable(pools),
    masterPid: masterPid,
    errorLogTail: tail,
    errorLogPath: logPath != null && _grantablePath(logPath) ? logPath : null,
    otherVersions: List.unmodifiable(otherVersions),
    sectionErrors: errors,
    toolPaths: _tools(tools),
  );
}

/// R3: `|tail <path>` lines; only a plain absolute path is kept (the web
/// lens's check).
Map<String, String> _tools(_Section? sec) {
  final out = <String, String>{};
  for (final l in sec?.data ?? const <String>[]) {
    final parts = l.trim().split(' ');
    if (parts.length != 2 || parts[0] != 'tail') continue;
    final p = parts[1];
    if (p.length <= 4096 && _toolPath.hasMatch(p) && !p.contains('..')) {
      out['tail'] = p;
    }
  }
  return Map.unmodifiable(out);
}

final _toolPath = RegExp(r'^/[A-Za-z0-9._/+-]+$');

class _PoolCfg {
  _PoolCfg(this.file);
  final String file;
  final values = <String, String>{};
}

/// `@file=<path>` then `[name]` and `key = value` lines. Data after a
/// refused path is dropped. A pool repeated in a later file keeps its first
/// file; later keys win, as in PHP-FPM.
({int files, Map<String, _PoolCfg> pools}) _pools(_Section? sec) {
  var files = 0;
  String? file;
  _PoolCfg? pool;
  final pools = <String, _PoolCfg>{};
  for (final it in sec?.items ?? const <({String? key, String value})>[]) {
    if (it.key == 'file') {
      final ok = _grantablePath(it.value);
      file = ok ? it.value : null;
      pool = null;
      if (ok) files++;
      continue;
    }
    if (it.key != null || file == null) continue;
    final l = it.value.trim();
    if (l.startsWith('[') && l.endsWith(']') && l.length >= 3) {
      final name = l.substring(1, l.length - 1).trim();
      if (!_isPoolName(name) || name == 'global') {
        pool = null;
      } else if (pools.containsKey(name)) {
        pool = pools[name];
      } else if (pools.length < _maxPools) {
        pool = pools[name] = _PoolCfg(file);
      } else {
        pool = null;
      }
      continue;
    }
    final eq = l.indexOf('=');
    if (pool == null || eq <= 0) continue;
    final k = l.substring(0, eq).trim();
    var v = l.substring(eq + 1).trim();
    if (v.length >= 2 &&
        (v.startsWith('"') && v.endsWith('"') ||
            v.startsWith("'") && v.endsWith("'"))) {
      v = v.substring(1, v.length - 1);
    }
    if (k.isEmpty || v.isEmpty || v.length > _maxValueLength) continue;
    pool.values[k] = v;
  }
  return (files: files, pools: pools);
}

/// A pool name as shown: 1..128 characters, no control characters. Host
/// text; never put in a command.
bool _isPoolName(String s) =>
    s.isNotEmpty &&
    s.length <= 128 &&
    s.codeUnits.every((c) => c >= 0x20 && c != 0x7f);

/// A `ps` row in either shape the probe prints: procps
/// `<pid> <ppid> <etimes> <rss> <args>`, or BusyBox `<pid> <ppid> <rss>
/// <args>`, whose rss past 9999 kB reads `32m` or `1.5g` (kB scaled by 1024
/// per step). Args always start with `php-fpm:` (the probe filters on it),
/// so the shapes never overlap.
({int pid, int ppid, int rss, String args})? _proc(String line) {
  final m = RegExp(
    r'^\s*(\d{1,9})\s+(\d{1,9})\s+(\d{1,12})\s+(\d{1,12})\s+(\D.*)$',
  ).firstMatch(line);
  if (m != null) {
    return (
      pid: int.parse(m.group(1)!),
      ppid: int.parse(m.group(2)!),
      rss: int.parse(m.group(4)!),
      args: m.group(5)!.trim(),
    );
  }
  final b = RegExp(
    r'^\s*(\d{1,9})\s+(\d{1,9})\s+(\d{1,6}(?:\.\d)?)([mgt]?)\s+(\D.*)$',
  ).firstMatch(line);
  if (b == null) return null;
  final scale = switch (b.group(4)) {
    'm' => 1 << 10,
    'g' => 1 << 20,
    't' => 1 << 30,
    _ => 1,
  };
  return (
    pid: int.parse(b.group(1)!),
    ppid: int.parse(b.group(2)!),
    rss: (double.parse(b.group(3)!) * scale).round(),
    args: b.group(5)!.trim(),
  );
}

bool _isInt(String s, int maxDigits) =>
    s.isNotEmpty &&
    s.length <= maxDigits &&
    s.codeUnits.every((c) => c >= 48 && c <= 57);

int? _smallInt(String? s) =>
    s != null && _isInt(s, 9) ? int.parse(s) : null;

String _clip(String s) =>
    s.length > _maxLineLength ? s.substring(0, _maxLineLength) : s;
