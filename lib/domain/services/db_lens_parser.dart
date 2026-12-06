import 'db_lens.dart';
import 'db_lens_sql.dart';
import 'lens_memo.dart';
import 'service_catalog.dart';

/// M53 §8: parses [DbLensProbe] output. Pure and total: everything here was
/// printed by the host, and it never throws.
///
/// Output format:
/// - `@leg=plain|sudo|nosudo|nosudobin|denied|error|container`,
///   unprefixed, written by the script (first one wins); `nosudo` is
///   `denied` with [DbLens.sudoRefused], `nosudobin` is `denied` with
///   [DbLens.sudoMissing]; `error` (no temporary directory for the sudo
///   leg) is no leg, every section [dbTempFileError];
/// - `|text` host output, one line each: the client's rows, split into
///   sections by the marker rows `kelola:<section>` that the SQL itself
///   selects ([mysqlLensStatements], [postgresLensStatements]).
///
/// Host text cannot forge a section: a marker is a whole line, MySQL `-B`
/// escapes line breaks and tabs inside values, PostgreSQL text goes through
/// `translate`, and every data row has more than one column. MySQL prints
/// each marker twice (header and row); the repeat is skipped. A marker seen
/// again later ends that section instead of reopening it. MySQL sections
/// where empty is an answer end with a `SHOW ERRORS` table; an `Error` row
/// there makes the section an error, never an empty result. Each PostgreSQL
/// section ends with its done row `kelola:<section>:done`; a section
/// without one failed, and is an error. MySQL's `slave` fallback ends with
/// one too: without it, empty replica answers are not read as "not a
/// replica".

const _maxRowsPerSection = 500;
const _maxLineLength = 8192;
const _maxSessions = 50;
const _maxSizes = 10;
const _maxQuery = 120;
const _maxName = 128;

DbLens parseDbLens(
  String stdout, {
  required ServiceId id,
  required DateTime now,
  required String? unitState,
}) {
  try {
    return _parse(stdout, id: id, now: now, unitState: unitState);
  } catch (_) {
    // Defensive only: the parser is written not to throw.
    return DbLens(
      id: id,
      readAt: now,
      unitState: unitState,
      sectionErrors: _all(dbNotRead),
    );
  }
}

Map<DbLensSection, String> _all(String copy) => {
  for (final s in DbLensSection.values) s: copy,
};

DbLens _parse(
  String stdout, {
  required ServiceId id,
  required DateTime now,
  required String? unitState,
}) {
  final pg = id == ServiceId.postgres;
  final names = {
    for (final s in pg ? postgresLensStatements : mysqlLensStatements)
      s.section,
  };

  String? legRaw;
  final sections = <String, List<String>>{};
  final done = <String>{};
  List<String>? cur;
  String? curName;
  for (final raw in stdout.split('\n')) {
    var line = raw.endsWith('\r') ? raw.substring(0, raw.length - 1) : raw;
    if (line.startsWith('|')) {
      line = line.substring(1);
      if (curName != null && line == 'kelola:$curName:done') {
        done.add(curName);
        cur = null;
        curName = null;
        continue;
      }
      if (line.startsWith('kelola:') && names.contains(line.substring(7))) {
        final name = line.substring(7);
        // MySQL -B: the column header repeats the marker.
        if (curName == name && cur != null && cur.isEmpty) continue;
        if (sections.containsKey(name)) {
          cur = null;
          curName = null;
          continue;
        }
        cur = sections[name] = <String>[];
        curName = name;
        continue;
      }
      if (cur != null && cur.length < _maxRowsPerSection) {
        cur.add(
          line.length > _maxLineLength
              ? line.substring(0, _maxLineLength)
              : line,
        );
      }
      continue;
    }
    if (legRaw == null && line.startsWith('@leg=')) legRaw = line.substring(5);
    // Anything else (stderr noise, a cut line) is ignored.
  }

  switch (legRaw) {
    case 'container':
      return DbLens(
        id: id,
        readAt: now,
        unitState: unitState,
        sectionErrors: _all(dbInContainer),
      );
    case 'error':
      // No leg: the memo keeps nothing, and no access copy is shown.
      return DbLens(
        id: id,
        readAt: now,
        unitState: unitState,
        sectionErrors: _all(dbTempFileError),
      );
    case 'denied' || 'nosudo' || 'nosudobin':
      return DbLens(
        id: id,
        readAt: now,
        leg: DbAccess.denied,
        sudoRefused: legRaw == 'nosudo',
        sudoMissing: legRaw == 'nosudobin',
        unitState: unitState,
        sectionErrors: _all(dbNeedsAccess),
      );
    case 'plain' || 'sudo':
      final leg = legRaw == 'plain' ? DbAccess.plain : DbAccess.sudo;
      return pg
          ? _postgres(sections, done, id, now, unitState, leg)
          : _mysql(sections, done, id, now, unitState, leg);
    default:
      return DbLens(
        id: id,
        readAt: now,
        unitState: unitState,
        sectionErrors: _all(dbNotRead),
      );
  }
}

// ---------------------------------------------------------------- MySQL

/// The `SHOW ERRORS` header row (`-B`).
const _errorsHeader = 'Level\tCode\tMessage';

/// The section's lines up to the `SHOW ERRORS` table, if any.
List<String>? _mysqlData(Map<String, List<String>> sections, String name) {
  final lines = sections[name];
  if (lines == null) return null;
  final i = lines.indexOf(_errorsHeader);
  return i < 0 ? lines : lines.sublist(0, i);
}

/// Whether the section's `SHOW ERRORS` table holds an `Error` row: the
/// statement failed, so its empty result means nothing.
bool _mysqlFailed(Map<String, List<String>> sections, String name) =>
    _mysqlErrorRows(sections, name).isNotEmpty;

/// The `Error` rows of the section's `SHOW ERRORS` table.
List<String> _mysqlErrorRows(Map<String, List<String>> sections, String name) {
  final lines = sections[name];
  if (lines == null) return const [];
  final i = lines.indexOf(_errorsHeader);
  if (i < 0) return const [];
  return [
    for (final l in lines.skip(i + 1))
      if (l.startsWith('Error\t')) l,
  ];
}

/// Whether `SHOW SLAVE STATUS` failed. Defensive, beside the table-reading
/// markers: a parse error (1064) row identical to the replica section's is
/// the replica error left in the diagnostics area, not a new one (a real
/// 1064 for SLAVE names `SLAVE STATUS`, so its text differs). A repeated
/// privilege error (1227) is real: both spellings are one command.
bool _mysqlSlaveFailed(Map<String, List<String>> sections) {
  final stale = {
    for (final r in _mysqlErrorRows(sections, 'replica'))
      if (r.startsWith('Error\t1064\t')) r,
  };
  return _mysqlErrorRows(sections, 'slave').any((r) => !stale.contains(r));
}

/// Rows of a `-B` section with headers, keyed by lower-case column name;
/// `NULL` reads as null. null when the marker never arrived. A trailing
/// `SHOW ERRORS` table is not part of the rows.
List<Map<String, String?>>? _mysqlRows(
  Map<String, List<String>> sections,
  String name,
) {
  final lines = _mysqlData(sections, name);
  if (lines == null) return null;
  if (lines.isEmpty) return const [];
  final header = [for (final h in lines.first.split('\t')) h.toLowerCase()];
  final rows = <Map<String, String?>>[];
  for (final l in lines.skip(1)) {
    final cols = l.split('\t');
    if (cols.length != header.length) continue;
    rows.add({
      for (var i = 0; i < cols.length; i++)
        header[i]: cols[i] == 'NULL' ? null : cols[i],
    });
  }
  return rows;
}

/// `SHOW ... STATUS / VARIABLES` rows as lower-case name -> value.
Map<String, String> _mysqlVars(List<Map<String, String?>>? rows) => {
  for (final r in rows ?? const <Map<String, String?>>[])
    if (r['variable_name'] case final n?) n.toLowerCase(): ?r['value'],
};

/// Undoes `-B` escaping for display: line breaks and tabs become spaces.
String _mysqlUnescape(String s) {
  if (!s.contains(r'\')) return s;
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    final ch = s[i];
    if (ch == r'\' && i + 1 < s.length) {
      final n = s[++i];
      b.write(switch (n) {
        'n' || 't' || 'r' => ' ',
        '0' => '',
        _ => n,
      });
    } else {
      b.write(ch);
    }
  }
  return b.toString();
}

DbLens _mysql(
  Map<String, List<String>> sections,
  Set<String> done,
  ServiceId id,
  DateTime now,
  String? unitState,
  DbAccess leg,
) {
  final errors = <DbLensSection, String>{};

  final versionRows = _mysqlRows(sections, 'version');
  final version = _text(versionRows?.firstOrNull?['version()'], 200);
  if (version == null) {
    errors[DbLensSection.version] =
        versionRows == null ? dbNotRead : dbNotAvailable;
  }

  final statusRows = _mysqlRows(sections, 'status');
  final varsRows = _mysqlRows(sections, 'vars');
  final status = _mysqlVars(statusRows);
  final vars = _mysqlVars(varsRows);

  final uptimeS = _count(status['uptime']);
  final connections = _count(status['threads_connected']);
  final maxConnections = _count(vars['max_connections']);
  if (connections == null || maxConnections == null) {
    errors[DbLensSection.connections] =
        statusRows == null || varsRows == null ? dbNotRead : dbNotAvailable;
  }
  final readOnly = switch (vars['read_only']?.toUpperCase()) {
    'ON' || '1' => true,
    'OFF' || '0' => false,
    _ => null,
  };

  final requests = _count(status['innodb_buffer_pool_read_requests']);
  final reads = _count(status['innodb_buffer_pool_reads']);
  int? hit;
  int? miss;
  if (requests != null && reads != null) {
    miss = reads;
    hit = requests > reads ? requests - reads : 0;
  } else {
    errors[DbLensSection.cache] = statusRows == null ? dbNotRead : dbNotAvailable;
  }

  final procRows = _mysqlRows(sections, 'processlist');
  if (procRows == null) {
    errors[DbLensSection.sessions] = dbNotRead;
  } else if (_mysqlFailed(sections, 'processlist')) {
    errors[DbLensSection.sessions] = dbNotAvailable;
  }
  final sessions = <DbSession>[];
  for (final r in procRows ?? const <Map<String, String?>>[]) {
    if (sessions.length >= _maxSessions) break;
    final sid = _count(r['id']);
    if (sid == null) continue;
    final q = r['left(info,120)'];
    sessions.add(
      DbSession(
        id: sid,
        user: _text(r['user'], _maxName),
        db: _text(r['db'], _maxName),
        command: _text(r['command'], _maxName),
        time: Duration(seconds: _count(r['time']) ?? 0),
        state: _text(r['state'], _maxName),
        query: q == null ? null : _text(_mysqlUnescape(q), _maxQuery),
      ),
    );
  }

  final replicaRows = _mysqlRows(sections, 'replica');
  final slaveRows = _mysqlRows(sections, 'slave');
  // One row per channel (multi-source replication): the replica is as
  // stopped as its worst channel and as late as its latest.
  final repRows = (replicaRows?.isNotEmpty ?? false)
      ? replicaRows!
      : (slaveRows?.isNotEmpty ?? false)
      ? slaveRows!
      : null;
  DbReplica? replica;
  if (repRows != null) {
    bool? running(String a, String b) {
      bool? all;
      for (final r in repRows) {
        if (!r.containsKey(a) && !r.containsKey(b)) continue;
        final v = (r[a] ?? r[b]) == 'Yes';
        all = (all ?? true) && v;
      }
      return all;
    }

    int? lag;
    for (final r in repRows) {
      final v = _count(
        r['seconds_behind_source'] ?? r['seconds_behind_master'],
      );
      if (v != null && (lag == null || v > lag)) lag = v;
    }
    replica = DbReplica(
      ioRunning: running('replica_io_running', 'slave_io_running'),
      sqlRunning: running('replica_sql_running', 'slave_sql_running'),
      lagSeconds: lag,
    );
  } else if (slaveRows == null) {
    // The stream ended before the fallback ran: whether this is a replica
    // is unknown.
    errors[DbLensSection.replication] = dbNotRead;
  } else if (_mysqlFailed(sections, 'replica') &&
      _mysqlSlaveFailed(sections)) {
    // Both statements failed (privilege, or neither exists): unknown, never
    // "not a replica". One failing alone is an old or new server lacking
    // that spelling; the other answered.
    errors[DbLensSection.replication] = dbReplicationDenied;
  } else if (!done.contains('slave')) {
    // No done row: the fallback may not have finished, so an empty answer
    // is no proof this is not a replica.
    errors[DbLensSection.replication] = dbNotRead;
  }

  final sizesRows = _mysqlRows(sections, 'sizes');
  if (sizesRows == null) {
    errors[DbLensSection.sizes] = dbNotRead;
  } else if (_mysqlFailed(sections, 'sizes')) {
    errors[DbLensSection.sizes] = dbNotAvailable;
  }
  final sizes = _topSizes([
    for (final r in sizesRows ?? const <Map<String, String?>>[])
      if (_text(r['name'], _maxName) case final n?)
        if (_count(r['bytes']) case final b?) (name: n, bytes: b),
  ]);

  return DbLens(
    id: id,
    readAt: now,
    leg: leg,
    unitState: unitState,
    version: version,
    uptime: uptimeS == null ? null : Duration(seconds: uptimeS),
    connections: connections,
    maxConnections: maxConnections,
    readOnly: readOnly,
    sessions: sessions,
    replica: replica,
    sizes: sizes,
    hitReads: hit,
    missReads: miss,
    sectionErrors: errors,
  );
}

// ----------------------------------------------------------- PostgreSQL

/// `-A -t` rows of [n] `|`-separated fields. With [lastFree], the last field
/// takes the rest of the line (it may hold `|`). null when the marker never
/// arrived.
List<List<String>>? _pgRows(
  Map<String, List<String>> sections,
  String name,
  int n, {
  bool lastFree = false,
}) {
  final lines = sections[name];
  if (lines == null) return null;
  final rows = <List<String>>[];
  for (final l in lines) {
    final parts = <String>[];
    var start = 0;
    while (parts.length < n - 1) {
      final i = l.indexOf('|', start);
      if (i < 0) break;
      parts.add(l.substring(start, i));
      start = i + 1;
    }
    if (parts.length != n - 1) continue;
    final last = l.substring(start);
    if (!lastFree && last.contains('|')) continue;
    parts.add(last);
    rows.add(parts);
  }
  return rows;
}

/// The lens section each PostgreSQL section feeds, where a failure shows.
const _pgSectionOf = {
  'version': DbLensSection.version,
  'conns': DbLensSection.connections,
  'activity': DbLensSection.sessions,
  'replication': DbLensSection.replication,
  'recovery': DbLensSection.replication,
  'sizes': DbLensSection.sizes,
  'dbstat': DbLensSection.cache,
};

DbLens _postgres(
  Map<String, List<String>> printed,
  Set<String> done,
  ServiceId id,
  DateTime now,
  String? unitState,
  DbAccess leg,
) {
  final errors = <DbLensSection, String>{};
  // Only a section whose done row arrived is read: the statement and that
  // row share a transaction, so without it the statement failed (psql goes
  // on to the next -c), and its rows, if any, mean nothing.
  final sections = {
    for (final e in printed.entries)
      if (done.contains(e.key)) e.key: e.value,
  };

  final versionLines = sections['version'];
  final version = _text(versionLines?.firstOrNull, 200);
  if (version == null) {
    errors[DbLensSection.version] =
        versionLines == null ? dbNotRead : dbNotAvailable;
  }

  final startRows = _pgRows(sections, 'start', 1);
  final uptimeS = _count(startRows?.firstOrNull?.first);

  final connRows = _pgRows(sections, 'conns', 2);
  final conn = connRows?.firstOrNull;
  final connections = _count(conn?[0]);
  final maxConnections = _count(conn?[1]);
  if (connections == null || maxConnections == null) {
    errors[DbLensSection.connections] =
        connRows == null ? dbNotRead : dbNotAvailable;
  }

  final actRows = _pgRows(sections, 'activity', 6, lastFree: true);
  if (actRows == null) errors[DbLensSection.sessions] = dbNotRead;
  final sessions = <DbSession>[];
  for (final r in actRows ?? const <List<String>>[]) {
    if (sessions.length >= _maxSessions) break;
    final pid = _count(r[0]);
    if (pid == null) continue;
    sessions.add(
      DbSession(
        id: pid,
        user: _text(r[1], _maxName),
        db: _text(r[2], _maxName),
        time: Duration(seconds: _count(r[4]) ?? 0),
        state: _text(r[3], _maxName),
        query: _text(r[5], _maxQuery),
      ),
    );
  }

  final replRows = _pgRows(sections, 'replication', 2);
  final downstream = _count(replRows?.firstOrNull?[0]);

  final recRows = _pgRows(sections, 'recovery', 3);
  final rec = recRows?.firstOrNull;
  final inRecovery = switch (rec?[0]) {
    't' => true,
    'f' => false,
    _ => null,
  };
  DbReplica? replica;
  if (inRecovery == true) {
    final receivers = _count(rec![2]);
    replica = DbReplica(
      isStandby: true,
      lagSeconds: _count(rec[1]),
      walReceiver: receivers == null ? null : receivers > 0,
    );
  }
  if (inRecovery == null) {
    errors[DbLensSection.replication] =
        recRows == null ? dbNotRead : dbNotAvailable;
  }

  final sizesRows = _pgRows(sections, 'sizes', 2);
  if (sizesRows == null) errors[DbLensSection.sizes] = dbNotRead;
  final sizes = _topSizes([
    for (final r in sizesRows ?? const <List<String>>[])
      if (_text(r[0], _maxName) case final n?)
        if (_count(r[1]) case final b?) (name: n, bytes: b),
  ]);

  final statRows = _pgRows(sections, 'dbstat', 3);
  final stat = statRows?.firstOrNull;
  final hit = _count(stat?[0]);
  final miss = _count(stat?[1]);
  if (hit == null || miss == null) {
    errors[DbLensSection.cache] = statRows == null ? dbNotRead : dbNotAvailable;
  }

  for (final name in printed.keys) {
    if (done.contains(name)) continue;
    if (_pgSectionOf[name] case final section?) {
      errors[section] = dbNotAvailable;
    }
  }

  return DbLens(
    id: id,
    readAt: now,
    leg: leg,
    unitState: unitState,
    version: version,
    uptime: uptimeS == null ? null : Duration(seconds: uptimeS),
    connections: connections,
    maxConnections: maxConnections,
    inRecovery: inRecovery,
    sessions: sessions,
    replica: replica,
    downstreamReplicas: downstream,
    sizes: sizes,
    hitReads: hit,
    missReads: miss,
    deadlocks: _count(stat?[2]),
    sectionErrors: errors,
  );
}

// --------------------------------------------------------------- shared

/// A non-negative integer, else null (junk, overflow, negative).
int? _count(String? s) {
  if (s == null) return null;
  final t = s.trim();
  if (t.isEmpty || t.length > 19) return null;
  final v = int.tryParse(t);
  return v == null || v < 0 ? null : v;
}

/// Trimmed and capped; empty reads as null.
String? _text(String? s, int max) {
  if (s == null) return null;
  final t = s.trim();
  if (t.isEmpty) return null;
  return t.length > max ? t.substring(0, max) : t;
}

List<({String name, int bytes})> _topSizes(
  List<({String name, int bytes})> all,
) {
  final sorted = [...all]..sort((a, b) => b.bytes.compareTo(a.bytes));
  return sorted.take(_maxSizes).toList();
}
