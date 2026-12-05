import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/probes/db_lens_probe.dart';
import 'package:kelola/domain/services/db_lens.dart';
import 'package:kelola/domain/services/db_lens_sql.dart';
import 'package:kelola/domain/services/service_catalog.dart';
import 'package:kelola/domain/sudo/sudoers_escape.dart';

void main() {
  test('escapes backslash, comma, colon and equals; joins with one space', () {
    expect(
      sudoersEscapeArgs(['/usr/bin/mysql', '--connect-timeout=5']),
      r'/usr/bin/mysql --connect-timeout\=5',
    );
    expect(
      sudoersEscapeArgs(['/usr/bin/mysql', '-e', 'SELECT a,b FROM t']),
      r'/usr/bin/mysql -e SELECT a\,b FROM t',
    );
    expect(
      sudoersEscapeArgs(['/usr/bin/psql', '-c', "SELECT x::bigint WHERE a='b'"]),
      r"/usr/bin/psql -c SELECT x\:\:bigint WHERE a\='b'",
    );
    expect(sudoersEscapeArgs(['/bin/x', r'a\b']), r'/bin/x a\\b');
  });

  test('refuses wildcards, anchors, negation, comments, quotes and controls', () {
    for (final bad in [
      'SELECT *',
      'a?',
      '[a]',
      'a]',
      '!a',
      'a#b',
      'a"b',
      '^a',
      r'a$',
      'a\nb',
      'a\rb',
      'a\tb',
      'a\x00b',
      'a\x7fb',
    ]) {
      expect(
        () => sudoersEscapeArgs(['/usr/bin/mysql', '-e', bad]),
        throwsArgumentError,
        reason: bad,
      );
    }
  });

  test('refuses whitespace sudoers would collapse, and empty elements', () {
    for (final bad in ['a  b', ' a', 'a ', '']) {
      expect(
        () => sudoersEscapeArgs(['/usr/bin/mysql', '-e', bad]),
        throwsArgumentError,
        reason: '"$bad"',
      );
    }
    expect(() => sudoersEscapeArgs(const []), throwsArgumentError);
  });

  test('refuses a long option other than the fixed client flags', () {
    for (final bad in [
      '--defaults-file=/tmp/x',
      '--init-command=x',
      '--connect-timeout=6',
      'SELECT 1 --x',
      '--',
    ]) {
      expect(
        () => sudoersEscapeArgs(['/usr/bin/mysql', bad]),
        throwsArgumentError,
        reason: bad,
      );
    }
    for (final ok in sudoersFixedLongFlags) {
      expect(sudoersEscapeArgs(['/usr/bin/mysql', ok]), isNotEmpty);
    }
  });

  test('refuses a word starting with - inside a multi-word argument', () {
    for (final bad in [
      'SELECT 1 -x',
      'SELECT 1 -e x',
      'x -1',
      'a --b c',
    ]) {
      expect(
        () => sudoersEscapeArgs(['/usr/bin/mysql', '-e', bad]),
        throwsArgumentError,
        reason: bad,
      );
    }
  });

  test('allows a bare - word, and a - inside a word', () {
    for (final ok in [
      'SELECT 2 - 1',
      'a -',
      'SELECT now()-query_start',
      'x-y z',
    ]) {
      expect(
        sudoersEscapeArgs(['/usr/bin/mysql', '-e', ok]),
        isNotEmpty,
        reason: ok,
      );
    }
    // A single-word argument may still be an option.
    expect(sudoersEscapeArgs(['/usr/bin/mysql', '-B', '-e', 'x']), isNotEmpty);
  });

  test('every pinned database argv passes, and unescapes back to the argv', () {
    for (final (engine, client) in [
      (DbEngine.mysqlFamily, '/usr/bin/mysql'),
      (DbEngine.mysqlFamily, '/usr/bin/mariadb'),
      (DbEngine.postgres, '/usr/bin/psql'),
    ]) {
      for (final argv in dbClientCalls(engine, client, sudo: true)) {
        final line = sudoersEscapeArgs(argv);
        expect(sudoersUnescapeArgs(line), argv.join(' '));
        expect(line, isNot(contains('  ')));
      }
    }
    // Oracle MySQL's sudo lines, through env.
    for (final argv in dbSudoCalls(ServiceId.mysql, '/usr/bin/mysql')) {
      final line = sudoersEscapeArgs(argv);
      expect(sudoersUnescapeArgs(line), argv.join(' '));
      expect(line, startsWith(r'/usr/bin/env HOME\=/root /usr/bin/mysql '));
      expect(sudoersEscapeArgs(argv.sublist(1)).length,
          lessThanOrEqualTo(sudoersArgsMax));
      expect(argv.join(' ').length, lessThan(1024));
    }
    // Each SQL constant on its own, too.
    for (final s in [...mysqlLensStatements, ...postgresLensStatements]) {
      expect(() => sudoersEscapeArgs(['/usr/bin/x', s.sql]), returnsNormally,
          reason: s.sql);
    }
  });

  test('unescape reads every backslash pair as its character', () {
    expect(sudoersUnescapeArgs(r'a\,b\:c\=d\\e'), r'a,b:c=d\e');
    expect(sudoersUnescapeArgs('plain'), 'plain');
  });
}
