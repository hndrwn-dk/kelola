/// M53 Decision 2: an exact argv as the command part of one sudoers line.
library;

/// The only `--` tokens an argv may hold: the database lens's fixed client
/// flags (`dbClientCalls`). Anything else starting with `--` could be an
/// option smuggled in through a SQL constant.
const sudoersFixedLongFlags = {
  '--no-defaults',
  '--local-infile=0',
  '--force',
  '--skip-raw',
  '--column-names',
  '--skip-vertical',
  '--connect-timeout=5',
};

/// Longest argument text, as [sudoersEscapeArgs] writes it (escapes
/// counted), that one database lens line may hold. sudo-rs (the default on
/// newer Ubuntu) refuses a command token over 1,024 bytes, client path
/// included, with "token exceeds maximum length"; classic sudo 1.9.15p5
/// takes lines several times longer. 900 leaves room for the client path.
const sudoersArgsMax = 900;

/// Sudoers wildcards and regex anchors (`* ? [ ]`, `^ $`), the negation and
/// comment characters (`! #`), the quote that `""` and older listings use,
/// and every control character (a tab or line break would end or split the
/// rule).
final _refused = RegExp(r'[*?\[\]!#"^$\x00-\x1f\x7f]');

/// [argv] joined with single spaces, with `\` `,` `:` `=` escaped with a
/// backslash, for the command part of a sudoers line. Sudo matches the
/// space-joined argv of the call against this text exactly (no wildcard is
/// ever written).
///
/// Throws [ArgumentError] when an element is empty, holds any of
/// `* ? [ ] ^ $ ! # "` or a control character, starts or ends with a space,
/// or holds two spaces in a row (sudoers collapses unescaped whitespace runs,
/// so the rule would never match), when a token starts with `--` and is
/// not one of [sudoersFixedLongFlags], or when an element of several
/// space-separated words holds a word starting with `-` other than a bare
/// `-`.
String sudoersEscapeArgs(List<String> argv) {
  if (argv.isEmpty) throw ArgumentError.value(argv, 'argv', 'empty');
  for (final a in argv) {
    if (a.isEmpty) throw ArgumentError.value(a, 'argv', 'empty element');
    if (_refused.hasMatch(a)) {
      throw ArgumentError.value(a, 'argv', 'sudoers special character');
    }
    if (a.startsWith(' ') || a.endsWith(' ') || a.contains('  ')) {
      throw ArgumentError.value(a, 'argv', 'whitespace sudoers would collapse');
    }
    final words = a.split(' ');
    for (final t in words) {
      if (t.startsWith('--') && !sudoersFixedLongFlags.contains(t)) {
        throw ArgumentError.value(a, 'argv', 'unexpected long option');
      }
      // Inside a multi-word argument (SQL text) no word may look like an
      // option; a bare `-` (subtraction) may.
      if (words.length > 1 && t.startsWith('-') && t != '-') {
        throw ArgumentError.value(a, 'argv', 'option-like word');
      }
    }
  }
  return argv
      .join(' ')
      .replaceAllMapped(RegExp(r'[\\,:=]'), (m) => '\\${m[0]}');
}

/// [sudoersEscapeArgs] undone: `\x` read as `x` for every character, as
/// sudoers and its listings read a command. Text without a backslash is
/// returned as is.
String sudoersUnescapeArgs(String text) {
  if (!text.contains(r'\')) return text;
  final b = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    final c = text[i];
    if (c == r'\' && i + 1 < text.length) {
      b.write(text[++i]);
    } else {
      b.write(c);
    }
  }
  return b.toString();
}
