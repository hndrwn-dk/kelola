/// M53 §8b: the fixed SQL behind the database lens. Constants only.
///
/// Rules (pinned by tests, and by the exact-argv sudo lines built from them):
/// - metadata only: `information_schema`, `performance_schema`, `pg_catalog`,
///   `pg_stat_*`, functions with no `FROM`, and `SHOW`; never row data;
/// - query text is cut to 120 characters inside the SQL;
/// - one statement each, with none of `* ? [ ] \ ! # "`, no `--`, no `;` and
///   no token beginning with `-` (sudoers wildcards and escapes, client
///   commands, option look-alikes). The hit ratio is computed in Dart, since
///   `*` is a sudoers wildcard;
/// - PostgreSQL text that could hold a line break (names, query text) goes
///   through `translate`, so host text can never start a line of its own;
/// - no run of two or more spaces, no tab or line break: sudoers collapses
///   unescaped whitespace runs in a command argument, while sudo compares
///   the space-joined argv byte for byte. Space runs are built in SQL
///   (`repeat(' ',4)`).
library;

/// Name columns: line breaks, tabs and `|` (the `-A` separator) to spaces.
const _pgFlat = "chr(10)||chr(13)||chr(9)||chr(124),repeat(' ',4)";

/// MySQL: the errors of the statement just before, as a `Level Code Message`
/// table in the same section. With `--force` and stderr dropped, a failing
/// statement would otherwise read as an empty result.
const mysqlShowErrors = 'SHOW ERRORS';

/// MySQL: the tail of every marker row, `SELECT 'kelola:<section>' ` +
/// this. MariaDB (and MySQL 5.6) clear the diagnostics area only on a
/// statement that uses a table or raises a message; a table-less marker
/// would let one section's error reappear in the next section's
/// [mysqlShowErrors]. `information_schema.ENGINES` is readable by every
/// user and never empty. No alias: the column header repeats the marker,
/// which the parser skips.
const mysqlMarkerFrom = 'FROM information_schema.ENGINES LIMIT 1';

/// MariaDB / MySQL, run as the `--force -B` calls of [mysqlLensCalls]
/// (headers on; columns are mapped by name). `replica` is MySQL 8.0.22+ /
/// MariaDB 10.5.1+; `slave` is the fallback for older servers (MySQL 8.4
/// dropped it).
///
/// Where an empty result is a real answer (sessions, replica, sizes), the
/// statement is followed by [mysqlShowErrors] under the same section; an
/// entry repeating the previous section gets no marker row of its own.
const List<({String section, String sql})> mysqlLensStatements = [
  (section: 'version', sql: 'SELECT VERSION()'),
  (
    section: 'status',
    sql:
        'SHOW GLOBAL STATUS WHERE Variable_name IN '
        "('Uptime','Threads_connected','Threads_running','Slow_queries',"
        "'Questions','Aborted_connects','Innodb_buffer_pool_read_requests',"
        "'Innodb_buffer_pool_reads')",
  ),
  (
    section: 'vars',
    sql:
        'SHOW GLOBAL VARIABLES WHERE Variable_name IN '
        "('max_connections','read_only')",
  ),
  (
    section: 'processlist',
    sql:
        'SELECT ID,USER,DB,COMMAND,TIME,STATE,LEFT(INFO,120) '
        'FROM information_schema.PROCESSLIST '
        "WHERE COMMAND<>'Sleep' AND ID<>CONNECTION_ID() "
        'ORDER BY TIME DESC LIMIT 20',
  ),
  (section: 'processlist', sql: mysqlShowErrors),
  (section: 'replica', sql: 'SHOW REPLICA STATUS'),
  (section: 'replica', sql: mysqlShowErrors),
  (section: 'slave', sql: 'SHOW SLAVE STATUS'),
  (section: 'slave', sql: mysqlShowErrors),
  // The fallback ran to its end: without this row an empty SLAVE answer
  // (a cut stream) never reads as "not a replica".
  (section: 'slave', sql: "SELECT 'kelola:slave:done' $mysqlMarkerFrom"),
  (
    section: 'sizes',
    sql:
        'SELECT TABLE_SCHEMA AS name,SUM(DATA_LENGTH+INDEX_LENGTH) AS bytes '
        'FROM information_schema.TABLES '
        "WHERE TABLE_SCHEMA NOT IN ('information_schema','performance_schema') "
        'GROUP BY TABLE_SCHEMA ORDER BY bytes DESC LIMIT 10',
  ),
  (section: 'sizes', sql: mysqlShowErrors),
];

/// PostgreSQL, run as `-c` flags of the `psql -X -A -t -q` calls of
/// [postgresLensCalls], without `ON_ERROR_STOP`: a statement an older
/// server lacks becomes a section error, not a dead lens. Columns are
/// positional (`-t`).
const List<({String section, String sql})> postgresLensStatements = [
  (section: 'version', sql: 'SHOW server_version'),
  (
    section: 'start',
    sql: "SELECT date_part('epoch',now()-pg_postmaster_start_time())::bigint",
  ),
  (
    section: 'conns',
    sql:
        "SELECT count(1),current_setting('max_connections') "
        "FROM pg_stat_activity WHERE backend_type='client backend'",
  ),
  (
    section: 'activity',
    sql:
        'SELECT pid,translate(usename,$_pgFlat),translate(datname,$_pgFlat),'
        "state,date_part('epoch',now()-query_start)::bigint,"
        "translate(left(query,120),chr(10)||chr(13)||chr(9),repeat(' ',3)) "
        'FROM pg_stat_activity '
        "WHERE state<>'idle' AND backend_type='client backend' "
        'AND pid<>pg_backend_pid() ORDER BY query_start LIMIT 20',
  ),
  (
    section: 'replication',
    sql:
        "SELECT count(1),max(date_part('epoch',replay_lag))::bigint "
        'FROM pg_stat_replication',
  ),
  (
    section: 'recovery',
    sql:
        'SELECT pg_is_in_recovery(),'
        'CASE WHEN pg_last_wal_receive_lsn()=pg_last_wal_replay_lsn() THEN 0 '
        "ELSE date_part('epoch',now()-pg_last_xact_replay_timestamp())::bigint "
        'END,(SELECT count(1) FROM pg_stat_wal_receiver)',
  ),
  (
    section: 'sizes',
    sql:
        'SELECT translate(datname,$_pgFlat),pg_database_size(datname) '
        'FROM pg_stat_database WHERE datname IS NOT NULL '
        "AND has_database_privilege(datname,'CONNECT') "
        'ORDER BY 2 DESC LIMIT 10',
  ),
  (
    section: 'dbstat',
    sql:
        'SELECT sum(blks_hit),sum(blks_read),sum(deadlocks) '
        'FROM pg_stat_database',
  ),
];

/// The client calls the MySQL lens makes, as the sections each one reads,
/// in order. Each call is one exact-argv sudoers line, and a sudoers line
/// must stay short (`sudoersArgsMax`), so the statements are split. The
/// first call holds `version`: it alone decides the leg. A section's
/// statements (its [mysqlShowErrors] included) stay in one call.
const List<List<String>> mysqlLensCalls = [
  ['version', 'status', 'vars'],
  ['processlist', 'replica', 'slave'],
  ['sizes'],
];

/// The client calls the PostgreSQL lens makes, as for [mysqlLensCalls].
const List<List<String>> postgresLensCalls = [
  ['version', 'start', 'conns'],
  ['activity', 'replication'],
  ['recovery', 'sizes', 'dbstat'],
];
