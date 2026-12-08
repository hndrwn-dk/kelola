import 'web_lens.dart' show HealthStatus;

/// M53 Task 6: PHP-FPM lens data model, with the Decision 4 severity table in
/// [PhpFpmLens.findings].

enum PhpFpmSection { active, configTest, pools, procs, errorLog }

/// [PhpFpmLens.sectionErrors] for the pools when no pool file was read.
const phpFpmPoolsNotRead = 'Could not read the pool config';

/// [PhpFpmLens.sectionErrors] for the error log when the file is not there
/// (its directory was searchable and the file absent). The screen shows the
/// path after it.
const phpFpmLogNotFound = 'Log file not found';

/// [PhpFpmLens.sectionErrors] for the error log when it exists (or could not
/// be checked) and neither a plain nor a `sudo -n` read worked.
const phpFpmLogNoAccess =
    'Could not read the PHP-FPM error log: no access with or without sudo -n';

/// Every section, when the probe refused to run (no safe binary).
const phpFpmNoSafeBinary = 'No safe PHP-FPM binary detected; nothing was run';

/// Every section, for PHP-FPM in a container (Decision 6).
const phpFpmInContainer = 'in a container · lens not available yet';

/// One pool, from its pool file (plain read) and `ps`. Every string is host
/// text: shown in mono, never put in a command.
class PhpFpmPool {
  const PhpFpmPool({
    required this.name,
    this.listen,
    this.user,
    this.pm,
    this.maxChildren,
    this.workers,
    this.rssKb,
    this.sourceFile,
    this.maxChildrenHits = 0,
    this.busyHits = 0,
  });

  final String name;
  final String? listen;
  final String? user;

  /// `static`, `dynamic` or `ondemand`, as written.
  final String? pm;
  final int? maxChildren;

  /// `php-fpm: pool <name>` processes; null when `ps` was not read.
  final int? workers;

  /// Summed RSS of [workers], in KiB; null when `ps` was not read.
  final int? rssKb;

  /// The pool file; null for a pool seen only in `ps`.
  final String? sourceFile;

  /// Log tail lines `[pool <name>] server reached pm.max_children`.
  final int maxChildrenHits;

  /// Log tail lines `[pool <name>] seems busy`.
  final int busyHits;
}

enum PhpFpmFindingLevel { failed, warning, fact }

/// Which Decision 4 row produced a finding; screens branch on this, never on
/// copy.
enum PhpFpmFindingKind {
  serviceNotActive,
  configTestFailed,
  maxChildrenReached,
  seemsBusy,
  workerSegfault,

  /// Neutral facts.
  poolCount,
  workerCount,
  alsoInstalled,
}

class PhpFpmFinding {
  const PhpFpmFinding({
    required this.kind,
    required this.level,
    required this.message,
    this.subject,
  });

  final PhpFpmFindingKind kind;
  final PhpFpmFindingLevel level;
  final String message;
  final String? subject;
}

final _poolTag = RegExp(r'\[pool ([^\]]{1,128})\] ');

/// Per pool name, in first-seen order: log tail lines that say the pool
/// reached `pm.max_children` (also the older `max_children` wording) or
/// `seems busy`.
Map<String, ({int maxChildren, int busy})> phpFpmLogHits(List<String> lines) {
  final out = <String, ({int maxChildren, int busy})>{};
  for (final l in lines) {
    final m = _poolTag.firstMatch(l);
    if (m == null) continue;
    final rest = l.substring(m.end);
    final maxC =
        rest.startsWith('server reached pm.max_children') ||
        rest.startsWith('server reached max_children');
    final busy = rest.startsWith('seems busy');
    if (!maxC && !busy) continue;
    final name = m.group(1)!;
    final cur = out[name] ?? (maxChildren: 0, busy: 0);
    out[name] = (
      maxChildren: cur.maxChildren + (maxC ? 1 : 0),
      busy: cur.busy + (busy ? 1 : 0),
    );
  }
  return out;
}

/// Log tail lines where a worker exited on SIGSEGV.
int phpFpmSegfaults(List<String> lines) => lines
    .where((l) => l.contains('exited on signal 11') || l.contains('(SIGSEGV'))
    .length;

class PhpFpmLens {
  PhpFpmLens({
    required this.readAt,
    this.activeState,
    this.configOk,
    this.configErrors = const [],
    this.pools = const [],
    this.masterPid,
    this.errorLogTail = const [],
    this.errorLogPath,
    this.otherVersions = const [],
    this.sectionErrors = const {},
    this.toolPaths = const {},
  });

  final String? activeState;

  /// null = the test could not run.
  final bool? configOk;
  final List<String> configErrors;
  final List<PhpFpmPool> pools;
  final int? masterPid;
  final List<String> errorLogTail;
  final String? errorLogPath;

  /// R3: tool name -> absolute path (`tail`), as `command -v` printed it;
  /// the error log grant line uses it.
  final Map<String, String> toolPaths;

  /// Other installed PHP-FPM versions (Decision 5): `also installed`.
  final List<String> otherVersions;
  final Map<PhpFpmSection, String> sectionErrors;
  final DateTime readAt;

  /// Worst finding (facts never count). [HealthStatus.unknown] while the
  /// unit is starting or reloading, or when no section could be read.
  HealthStatus get overall {
    final all = findings;
    if (all.any((f) => f.level == PhpFpmFindingLevel.failed)) {
      return HealthStatus.failed;
    }
    if (all.any((f) => f.level == PhpFpmFindingLevel.warning)) {
      return HealthStatus.warning;
    }
    if (_transitionalStates.contains(activeState)) return HealthStatus.unknown;
    final readSomething = PhpFpmSection.values.any(
      (s) => !sectionErrors.containsKey(s),
    );
    return readSomething ? HealthStatus.healthy : HealthStatus.unknown;
  }

  /// Decision 4, ordered failed, warning, fact.
  List<PhpFpmFinding> get findings {
    final failed = <PhpFpmFinding>[];
    final warning = <PhpFpmFinding>[];
    final facts = <PhpFpmFinding>[];

    final state = activeState;
    if (state != null &&
        !_runningStates.contains(state) &&
        !_transitionalStates.contains(state)) {
      failed.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.serviceNotActive,
          level: PhpFpmFindingLevel.failed,
          message: 'Service not active',
          subject: state,
        ),
      );
    }

    if (configOk == false) {
      failed.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.configTestFailed,
          level: PhpFpmFindingLevel.failed,
          message: 'Config test failed',
          subject: configErrors.isEmpty ? null : configErrors.first,
        ),
      );
    }

    // From the log itself, so a pool whose file could not be read still
    // gets its finding.
    final hits = phpFpmLogHits(errorLogTail);
    hits.forEach((name, h) {
      if (h.maxChildren > 0) {
        warning.add(
          PhpFpmFinding(
            kind: PhpFpmFindingKind.maxChildrenReached,
            level: PhpFpmFindingLevel.warning,
            message: 'Reached pm.max_children',
            subject: name,
          ),
        );
      }
    });
    hits.forEach((name, h) {
      if (h.busy > 0) {
        warning.add(
          PhpFpmFinding(
            kind: PhpFpmFindingKind.seemsBusy,
            level: PhpFpmFindingLevel.warning,
            message: 'Pool seems busy',
            subject: name,
          ),
        );
      }
    });

    final segv = phpFpmSegfaults(errorLogTail);
    if (segv > 0) {
      warning.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.workerSegfault,
          level: PhpFpmFindingLevel.warning,
          message: segv == 1
              ? 'A worker exited on SIGSEGV'
              : '$segv workers exited on SIGSEGV',
        ),
      );
    }

    if (pools.isNotEmpty) {
      facts.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.poolCount,
          level: PhpFpmFindingLevel.fact,
          message: pools.length == 1 ? '1 pool' : '${pools.length} pools',
        ),
      );
    }
    if (!sectionErrors.containsKey(PhpFpmSection.procs)) {
      final n = pools.fold<int>(0, (a, p) => a + (p.workers ?? 0));
      facts.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.workerCount,
          level: PhpFpmFindingLevel.fact,
          message: n == 1 ? '1 worker' : '$n workers',
        ),
      );
    }
    if (otherVersions.isNotEmpty) {
      facts.add(
        PhpFpmFinding(
          kind: PhpFpmFindingKind.alsoInstalled,
          level: PhpFpmFindingLevel.fact,
          message: 'Also installed',
          subject: otherVersions.join(', '),
        ),
      );
    }

    return [...failed, ...warning, ...facts];
  }
}

const _runningStates = {'active', 'refreshing', 'started', 'running'};

/// systemd on the way up or mid-reload: no finding either way.
const _transitionalStates = {'activating', 'reloading'};
