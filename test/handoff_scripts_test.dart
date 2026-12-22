import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/risk/risk_level.dart';

/// A real nistp256 key part (type + base64 blob), as parseSshPublicKey wants.
String _p256KeyPart(int fill) {
  List<int> sshString(List<int> b) => [
        (b.length >> 24) & 0xff,
        (b.length >> 16) & 0xff,
        (b.length >> 8) & 0xff,
        b.length & 0xff,
        ...b,
      ];
  final blob = [
    ...sshString(utf8.encode('ecdsa-sha2-nistp256')),
    ...sshString(utf8.encode('nistp256')),
    ...sshString([0x04, ...List<int>.filled(64, fill)]),
  ];
  return 'ecdsa-sha2-nistp256 ${base64.encode(blob)}';
}

String _golden(String name) =>
    utf8.decode(File('test/goldens/$name').readAsBytesSync());

void main() {
  final oldKey = _p256KeyPart(1);
  final newKey = _p256KeyPart(2);

  group('scripts', () {
    test('rollout script equals its golden byte for byte', () {
      expect(kHandoffRolloutScript, _golden('handoff_rollout.sh.golden'));
    });

    test('revoke script equals its golden byte for byte', () {
      expect(kHandoffRevokeScript, _golden('handoff_revoke.sh.golden'));
    });

    test('scripts carry no single quote and no carriage return', () {
      for (final s in [kHandoffRolloutScript, kHandoffRevokeScript]) {
        expect(s.contains("'"), isFalse);
        expect(s.contains('\r'), isFalse);
        expect(s.endsWith('\n'), isTrue);
      }
    });

    test('goldens carry no carriage return', () {
      for (final name in [
        'handoff_rollout.sh.golden',
        'handoff_revoke.sh.golden',
      ]) {
        expect(File('test/goldens/$name').readAsBytesSync(), isNot(contains(13)));
      }
    });

    test('revoke awk programs and trap reach sh with escaped dollars', () {
      expect(
        kHandoffRevokeScript,
        contains(
          r'awk -v o="$OLD" "(\$1 \" \" \$2) == o {n++; next} {print} '
          r'END {exit n ? 0 : 3}" "$AK" > "$TMP"',
        ),
      );
      expect(
        kHandoffRevokeScript,
        contains(
          r'awk -v k="$NEW" "index(\$0, k) && substr(\$1, 1, 1) != \"#\" '
          r'{f=1} END {exit f ? 0 : 1}" "$TMP"',
        ),
      );
    });

    test('revoke sets its traps before mktemp, with TMP empty', () {
      final lines = kHandoffRevokeScript.split('\n');
      final empty = lines.indexOf('TMP=');
      final onExit = lines.indexOf(r'trap "rm -f -- \"\$TMP\"" 0');
      final onSignal =
          lines.indexOf(r'trap "rm -f -- \"\$TMP\"; exit 15" 1 2 15');
      final make = lines.indexWhere((l) => l.startsWith(r'TMP=$(mktemp '));
      expect(empty, greaterThan(0));
      expect(onExit, empty + 1);
      expect(onSignal, empty + 2);
      expect(make, empty + 3);
      expect(
        RegExp('^trap ', multiLine: true).allMatches(kHandoffRevokeScript),
        hasLength(2),
      );
    });

    test('rollout refuses a read-only file before any chmod or write', () {
      final s = kHandoffRolloutScript;
      final writable = s.indexOf(
        r'[ -w "$AK" ] || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
      );
      expect(writable, greaterThan(0));
      expect(writable, lessThan(s.indexOf(r'chmod 600 "$AK"')));
      expect(writable, lessThan(s.indexOf(r'>> "$AK"')));
    });

    test('revoke refuses a read-only file before making the temp file', () {
      final s = kHandoffRevokeScript;
      final writable = s.indexOf(
        r'[ -w "$AK" ] || { echo "KELOLA_RESULT=not_writable"; exit 14; }',
      );
      expect(writable, greaterThan(0));
      expect(writable, lessThan(s.indexOf('mktemp')));
      expect(s, contains(r'mv -f "$TMP" "$AK"'));
      expect(s.contains('cmp'), isFalse);
    });

    test('every grep is fixed-string with an end-of-options marker', () {
      for (final s in [kHandoffRolloutScript, kHandoffRevokeScript]) {
        final greps = RegExp(r'grep [^|;&]*').allMatches(s).map((m) => m[0]!);
        expect(greps, isNotEmpty);
        for (final g in greps) {
          expect(g, startsWith('grep -qF -- "'), reason: g);
        }
      }
    });

    test('command is one line that decodes back to the exact script', () {
      final shape = RegExp(
        r'''^sh -c 'eval "\$\(printf %s ([A-Za-z0-9+/]+={0,2}) \| base64 -d\)"' kelola-handoff$''',
      );
      for (final name in [
        'handoff_rollout.sh.golden',
        'handoff_revoke.sh.golden',
      ]) {
        final script = _golden(name);
        final command = handoffShCommand(script);
        expect(command.contains('\n'), isFalse, reason: name);
        expect(command.contains('\r'), isFalse, reason: name);
        final m = shape.firstMatch(command);
        expect(m, isNotNull, reason: command);
        expect(utf8.decode(base64.decode(m!.group(1)!)), script, reason: name);
      }
      expect(
        handoffShCommand('true\n'),
        """sh -c 'eval "\$(printf %s dHJ1ZQo= | base64 -d)"' kelola-handoff""",
      );
    });

    test('command builder refuses a script with a single quote', () {
      expect(() => handoffShCommand("echo 'x'"), throwsArgumentError);
    });
  });

  group('key line', () {
    test('format, label sanitizing and date', () {
      expect(
        handoffKeyLine(newKey, 'Pixel 9 Pro', DateTime(2026, 3, 7, 23, 59)),
        '$newKey kelola:Pixel_9_Pro:2026-03-07',
      );
      expect(
        handoffKeyLine(newKey, "x\n'; rm -rf ~ #", DateTime(2026, 12, 21)),
        '$newKey kelola:x_rm_-rf:2026-12-21',
      );
      expect(
        handoffKeyLine(newKey, '', DateTime(2027, 1, 1)),
        '$newKey kelola:phone:2027-01-01',
      );
    });

    test('refuses a key part that is not a single allowed key', () {
      expect(
        () => handoffKeyLine('$newKey\nssh-ed25519 AAAA', 'p', DateTime(2026)),
        throwsArgumentError,
      );
      expect(
        () => handoffKeyLine('command="x" $newKey', 'p', DateTime(2026)),
        throwsArgumentError,
      );
    });

    test('stdin bytes', () {
      final line = handoffKeyLine(newKey, 'p', DateTime(2026, 1, 2));
      expect(utf8.decode(handoffRolloutStdin(line)), '$line\n');
      expect(utf8.decode(handoffRevokeStdin(oldKey, newKey)), '$oldKey\n$newKey\n');
    });

    test('stdin builders refuse bad keys and newlines', () {
      expect(() => handoffRolloutStdin('$newKey x\ny'), throwsArgumentError);
      expect(() => handoffRolloutStdin('garbage'), throwsArgumentError);
      expect(() => handoffRevokeStdin('$oldKey x', newKey), throwsArgumentError);
      expect(() => handoffRevokeStdin(oldKey, 'garbage'), throwsArgumentError);
      expect(() => handoffRevokeStdin(oldKey, oldKey), throwsArgumentError);
    });
  });

  group('parseRollout', () {
    test('success markers need exit 0', () {
      expect(parseRollout(0, 'KELOLA_RESULT=added\n'), RolloutResult.added);
      expect(
        parseRollout(0, 'motd line\nKELOLA_RESULT=already_present\r\n'),
        RolloutResult.alreadyPresent,
      );
      expect(parseRollout(15, 'KELOLA_RESULT=added\n'), RolloutResult.failed);
      expect(parseRollout(0, 'KELOLA_RESULT=addedX\n'), RolloutResult.failed);
      expect(parseRollout(0, 'xKELOLA_RESULT=added\n'), RolloutResult.failed);
      expect(parseRollout(0, ''), RolloutResult.failed);
    });

    test('exit codes', () {
      expect(parseRollout(11, 'KELOLA_RESULT=symlink\n'), RolloutResult.symlink);
      expect(parseRollout(11, ''), RolloutResult.symlink);
      expect(parseRollout(13, ''), RolloutResult.notWritable);
      expect(parseRollout(14, ''), RolloutResult.notWritable);
      for (final code in [1, 2, 10, 12, 15, 126, 127, 255, -1]) {
        expect(parseRollout(code, ''), RolloutResult.failed, reason: '$code');
      }
    });
  });

  group('parseRevoke', () {
    test('markers with their exit codes', () {
      expect(parseRevoke(0, 'KELOLA_RESULT=revoked\n'), RevokeResult.revoked);
      expect(
        parseRevoke(0, 'KELOLA_RESULT=not_present\n'),
        RevokeResult.notPresent,
      );
      expect(parseRevoke(11, 'KELOLA_RESULT=symlink\n'), RevokeResult.symlink);
      expect(
        parseRevoke(14, 'KELOLA_RESULT=not_writable\n'),
        RevokeResult.notWritable,
      );
      expect(
        parseRevoke(16, 'KELOLA_RESULT=refused_no_new_key\n'),
        RevokeResult.refusedNoNewKey,
      );
      expect(
        parseRevoke(17, 'KELOLA_RESULT=old_key_has_options\n'),
        RevokeResult.oldKeyHasOptions,
      );
    });

    test('anything else fails', () {
      expect(
        parseRevoke(0, 'KELOLA_RESULT=old_key_has_options\n'),
        RevokeResult.failed,
      );
      expect(parseRevoke(17, ''), RevokeResult.failed);
      expect(parseRevoke(17, 'KELOLA_RESULT=not_present\n'), RevokeResult.failed);
      expect(parseRevoke(0, 'KELOLA_RESULT=not_writable\n'), RevokeResult.failed);
      expect(parseRevoke(0, ''), RevokeResult.failed);
      expect(parseRevoke(10, ''), RevokeResult.failed);
      expect(parseRevoke(15, ''), RevokeResult.failed);
      expect(parseRevoke(1, 'KELOLA_RESULT=revoked\n'), RevokeResult.failed);
      expect(parseRevoke(0, 'KELOLA_RESULT=symlink\n'), RevokeResult.failed);
      expect(parseRevoke(0, 'KELOLA_RESULT=revokedX\n'), RevokeResult.failed);
    });
  });

  group('result enums', () {
    test('values are fixed', () {
      expect(RolloutResult.values.map((e) => e.name), [
        'added',
        'alreadyPresent',
        'symlink',
        'notWritable',
        'readOnlyHost',
        'failed',
        'skipped',
        'unreachable',
      ]);
      expect(VerifyResult.values.map((e) => e.name), [
        'verified',
        'authFailed',
        'unreachable',
        'hostKeyMismatch',
      ]);
      expect(RevokeResult.values.map((e) => e.name), [
        'revoked',
        'notPresent',
        'symlink',
        'notWritable',
        'refusedNoNewKey',
        'oldKeyHasOptions',
        'failed',
        'readOnlyHost',
        'unreachable',
        'hostKeyMismatch',
      ]);
    });
  });

  group('probes', () {
    const facts = HostFacts.undiscovered;
    final line = handoffKeyLine(newKey, 'Pixel', DateTime(2026, 1, 2));
    final rollout = HandoffRolloutProbe(line);
    final revoke = HandoffRevokeProbe(oldKey, newKey);
    const verify = HandoffVerifyProbe();

    test('rollout probe', () {
      expect(rollout.command(facts), handoffShCommand(kHandoffRolloutScript));
      expect(rollout.risk, RiskLevel.mutate);
      expect(rollout.needsSudo, isFalse);
      expect(rollout.timeout, const Duration(seconds: 20));
      expect(rollout.auditTitle, 'Add key for new phone');
      expect(rollout.stdinBytes, handoffRolloutStdin(line));
      expect(rollout.parse('KELOLA_RESULT=added\n', '', 0), RolloutResult.added);
    });

    test('revoke probe', () {
      expect(revoke.command(facts), handoffShCommand(kHandoffRevokeScript));
      expect(revoke.risk, RiskLevel.destructive);
      expect(revoke.needsSudo, isFalse);
      expect(revoke.timeout, const Duration(seconds: 20));
      expect(revoke.auditTitle, 'Remove old phone key');
      expect(revoke.stdinBytes, handoffRevokeStdin(oldKey, newKey));
      expect(
        revoke.parse('KELOLA_RESULT=revoked\n', '', 0),
        RevokeResult.revoked,
      );
    });

    test('verify probe', () {
      expect(verify.command(facts), 'true');
      expect(verify.risk, RiskLevel.read);
      expect(verify.needsSudo, isFalse);
      expect(verify.timeout, const Duration(seconds: 20));
      expect(verify.auditTitle, 'Check new phone key');
      expect(verify.parse('', '', 0), VerifyResult.verified);
      expect(verify.parse('', 'x', 1), VerifyResult.authFailed);
    });

    test('audit commands carry no key material', () {
      final blobs = [
        oldKey.split(' ')[1],
        newKey.split(' ')[1],
        'Pixel',
        'kelola:',
      ];
      for (final probe in <Probe<Object>>[rollout, revoke, verify]) {
        final audit = probe.auditCommand(facts);
        for (final b in blobs) {
          expect(audit.contains(b), isFalse, reason: '${probe.auditTitle}: $b');
        }
        expect(audit.length, lessThan(64));
      }
      expect(rollout.auditCommand(facts), 'sh -c <handoff rollout script>');
      expect(revoke.auditCommand(facts), 'sh -c <handoff revoke script>');
      expect(verify.auditCommand(facts), 'true');
    });

    test('commands carry no key material either (key goes on stdin)', () {
      for (final c in [rollout.command(facts), revoke.command(facts)]) {
        expect(c.contains(newKey.split(' ')[1]), isFalse);
        expect(c.contains(oldKey.split(' ')[1]), isFalse);
      }
    });

    test('probes refuse bad keys at construction', () {
      expect(() => HandoffRolloutProbe('garbage'), throwsArgumentError);
      expect(() => HandoffRevokeProbe(oldKey, 'garbage'), throwsArgumentError);
    });
  });
}
