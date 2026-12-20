import 'dart:convert';

import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/ssh_public_key.dart';

// M60.2 rollout (§3.7) and revoke (§3.11) scripts.
//
// Both run through [handoffShCommand] as the one line
// `sh -c 'eval "$(printf %s <base64 of script> | base64 -d)"' kelola-handoff`
// (plan deviation D6, then base64 so a csh/tcsh login shell takes it too).
// The script is a constant with no single quote, and key material only ever
// travels on stdin: never in argv, never in the script. The scripts are built from lists of lines joined with '\n' so a
// CRLF checkout of this file cannot put '\r' into what a host runs.
// test/goldens/handoff_*.sh.golden pin them byte for byte.

const List<String> _rolloutLines = [
  r'IFS= read -r KEYLINE || exit 10',
  r'[ -n "$KEYLINE" ] || exit 10',
  r'umask 077',
  r'AK="$HOME/.ssh/authorized_keys"',
  r'[ -L "$HOME/.ssh" ] && { echo "KELOLA_RESULT=symlink"; exit 11; }',
  r'[ -L "$AK" ] && { echo "KELOLA_RESULT=symlink"; exit 11; }',
  r'mkdir -p "$HOME/.ssh" || exit 12',
  r'chmod 700 "$HOME/.ssh" 2>/dev/null',
  r'[ -f "$AK" ] || : > "$AK" || exit 13',
  // A file the user made read-only stays that way: the chmod below must not
  // quietly make it writable again.
  r'[ -w "$AK" ] || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
  r'if [ -s "$AK" ] && [ "$(tail -c 1 "$AK" | wc -l)" -eq 0 ]; then printf "\n" >> "$AK" || exit 14; fi',
  r'chmod 600 "$AK" 2>/dev/null',
  r'KEYPART=$(printf "%s\n" "$KEYLINE" | cut -d " " -f 1-2)',
  r'if grep -qF -- "$KEYPART" "$AK"; then',
  r'  echo "KELOLA_RESULT=already_present"; exit 0',
  r'fi',
  r'printf "%s\n" "$KEYLINE" >> "$AK" || exit 14',
  r'command -v restorecon >/dev/null 2>&1 && restorecon -R "$HOME/.ssh" 2>/dev/null',
  r'grep -qF -- "$KEYPART" "$AK" && echo "KELOLA_RESULT=added" || exit 15',
];

const List<String> _revokeLines = [
  r'IFS= read -r OLD || exit 10',
  r'IFS= read -r NEW || exit 10',
  r'[ -n "$OLD" ] && [ -n "$NEW" ] || exit 10',
  r'umask 077',
  r'AK="$HOME/.ssh/authorized_keys"',
  r'[ -L "$HOME/.ssh" ] && { echo "KELOLA_RESULT=symlink"; exit 11; }',
  r'[ -L "$AK" ] && { echo "KELOLA_RESULT=symlink"; exit 11; }',
  r'[ -f "$AK" ] || { echo "KELOLA_RESULT=not_present"; exit 0; }',
  r'grep -qF -- "$OLD" "$AK"',
  r'RC=$?',
  r'[ "$RC" -eq 1 ] && { echo "KELOLA_RESULT=not_present"; exit 0; }',
  r'[ "$RC" -eq 0 ] || exit 15',
  r'[ -w "$AK" ] || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
  // The traps are set before mktemp, with TMP empty, so a signal at any
  // point ends as exit 15 (failed) and leaves no temp file. Exit 0 removes
  // TMP on every exit path; after a successful mv TMP no longer exists, so
  // that rm -f is a harmless no-op and never touches $AK.
  r'TMP=',
  r'trap "rm -f -- \"\$TMP\"" 0',
  r'trap "rm -f -- \"\$TMP\"; exit 15" 1 2 15',
  r'TMP=$(mktemp "$HOME/.ssh/.kelola-revoke.XXXXXX") || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
  // Drops lines whose first two fields are exactly OLD and counts them; awk
  // sees: ($1 " " $2) == o {n++; next} {print} END {exit n ? 0 : 3}
  r'awk -v o="$OLD" "(\$1 \" \" \$2) == o {n++; next} {print} END {exit n ? 0 : 3}" "$AK" > "$TMP"',
  r'RC=$?',
  // grep found OLD, yet no line is exactly OLD: it sits behind options.
  r'[ "$RC" -eq 3 ] && { echo "KELOLA_RESULT=old_key_has_options"; exit 17; }',
  r'[ "$RC" -eq 0 ] || exit 15',
  // Lockout guard (plan D7): NEW must remain on a line that is not a comment.
  r'awk -v k="$NEW" "index(\$0, k) && substr(\$1, 1, 1) != \"#\" {f=1} END {exit f ? 0 : 1}" "$TMP" || { echo "KELOLA_RESULT=refused_no_new_key"; exit 16; }',
  r'chmod 600 "$TMP" && mv -f "$TMP" "$AK" || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
  r'command -v restorecon >/dev/null 2>&1 && restorecon -R "$HOME/.ssh" 2>/dev/null',
  r'echo "KELOLA_RESULT=revoked"',
];

/// Reads one `authorized_keys` line on stdin and appends it unless its key
/// part is already present. Exit codes: 10 no input, 11 symlink, 12 mkdir,
/// 13 create, 14 not writable or write failed, 15 not found after writing.
final String kHandoffRolloutScript = '${_rolloutLines.join('\n')}\n';

/// Reads the old and the new key part (`type base64`) as two stdin lines and
/// removes lines whose first two fields equal the old one. Exit codes: 10 no
/// input, 11 symlink, 14 not writable, 15 failed or killed by a signal, 16
/// new key absent, 17 old key present only behind options.
final String kHandoffRevokeScript = '${_revokeLines.join('\n')}\n';

/// `sh -c 'eval "$(printf %s <base64> | base64 -d)"' kelola-handoff`: one
/// line, so a csh/tcsh login shell accepts it too. The base64 alphabet has
/// no quote and no newline. [script] must not contain `'` either.
String handoffShCommand(String script) {
  if (script.contains("'")) {
    throw ArgumentError('handoff script must not contain a single quote');
  }
  final b64 = base64.encode(utf8.encode(script));
  return 'sh -c \'eval "\$(printf %s $b64 | base64 -d)"\' kelola-handoff';
}

final RegExp _keyLinePattern = RegExp(
  r'^(\S+ \S+) kelola:[A-Za-z0-9._-]{1,32}:\d{4}-\d{2}-\d{2}$',
);

void _checkKeyPart(String keyPart, String name) {
  try {
    parseSshPublicKey(keyPart);
  } on FormatException catch (e) {
    throw ArgumentError('$name is not an allowed key part: ${e.message}');
  }
}

String _two(int n) => n.toString().padLeft(2, '0');

/// `<keyPart> kelola:<label>:<YYYY-MM-DD>`. The label is sanitized and its
/// spaces become `_`, so `cut -d " " -f 1-2` on the host yields [keyPart].
String handoffKeyLine(String keyPart, String label, DateTime day) {
  _checkKeyPart(keyPart, 'keyPart');
  final safe = sanitizeDeviceLabel(label).replaceAll(' ', '_');
  final date =
      '${day.year.toString().padLeft(4, '0')}-${_two(day.month)}-${_two(day.day)}';
  return '$keyPart kelola:$safe:$date';
}

/// Stdin for the rollout script: the key line and a newline. Throws
/// [ArgumentError] unless [keyLine] is exactly what [handoffKeyLine] makes.
List<int> handoffRolloutStdin(String keyLine) {
  final m = _keyLinePattern.firstMatch(keyLine);
  if (m == null) {
    throw ArgumentError('not a handoff key line');
  }
  _checkKeyPart(m.group(1)!, 'keyLine');
  return utf8.encode('$keyLine\n');
}

/// Stdin for the revoke script: the old and the new key part, one per line.
List<int> handoffRevokeStdin(String oldKeyPart, String newKeyPart) {
  _checkKeyPart(oldKeyPart, 'oldKeyPart');
  _checkKeyPart(newKeyPart, 'newKeyPart');
  if (oldKeyPart == newKeyPart) {
    throw ArgumentError('old and new key are the same');
  }
  return utf8.encode('$oldKeyPart\n$newKeyPart\n');
}

const String _markerPrefix = 'KELOLA_RESULT=';

/// The last `KELOLA_RESULT=<value>` line in [stdout], or null. Whole lines
/// only, so shell start-up noise cannot fake a result mid-line.
String? _marker(String stdout) {
  String? last;
  for (final raw in const LineSplitter().convert(stdout)) {
    final line = raw.trim();
    if (line.startsWith(_markerPrefix)) {
      last = line.substring(_markerPrefix.length);
    }
  }
  return last;
}

RolloutResult parseRollout(int exit, String stdout) {
  final marker = _marker(stdout);
  if (exit == 0 && marker == 'added') {
    return RolloutResult.added;
  }
  if (exit == 0 && marker == 'already_present') {
    return RolloutResult.alreadyPresent;
  }
  switch (exit) {
    case 11:
      return RolloutResult.symlink;
    case 13:
    case 14:
      return RolloutResult.notWritable;
    default:
      return RolloutResult.failed;
  }
}

/// Each marker counts only with the exit code the script pairs it with.
const Map<String, (RevokeResult, int)> _revokeMarkers = {
  'revoked': (RevokeResult.revoked, 0),
  'not_present': (RevokeResult.notPresent, 0),
  'symlink': (RevokeResult.symlink, 11),
  'not_writable': (RevokeResult.notWritable, 14),
  'refused_no_new_key': (RevokeResult.refusedNoNewKey, 16),
  'old_key_has_options': (RevokeResult.oldKeyHasOptions, 17),
};

RevokeResult parseRevoke(int exit, String stdout) {
  final hit = _revokeMarkers[_marker(stdout)];
  if (hit == null || hit.$2 != exit) {
    return RevokeResult.failed;
  }
  return hit.$1;
}
