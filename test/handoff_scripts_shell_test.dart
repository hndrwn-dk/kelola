import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:path/path.dart' as p;

/// Runs the M60.2 rollout and revoke scripts under `dash` and `busybox sh`
/// against stub home directories (plan deviation 16: CI has no lab VMs).
///
/// Each run uses the exact production command line from [handoffShCommand]
/// with only its leading `sh` swapped for the shell under test, so that shell
/// is the one that evals the decoded script. The key material goes on stdin,
/// built by the production stdin builders where they apply.
///
/// CI installs both shells (.github/workflows/app.yml). Windows skips the
/// whole file: Git Bash cannot make a read-only file and its symlinks are
/// unreliable.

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

/// The `-c` argument of the production command, checked against its shape.
String _innerCommand(String script) {
  final full = handoffShCommand(script);
  final m = RegExp(r"^sh -c '(.*)' kelola-handoff$").firstMatch(full);
  if (m == null) {
    throw StateError('unexpected command shape: $full');
  }
  return m.group(1)!;
}

class _Shell {
  const _Shell(this.name, this.exe, this.prefix);

  final String name;
  final String exe;
  final List<String> prefix;
}

class _Run {
  const _Run(this.exitCode, this.stdout, this.stderr);

  final int exitCode;
  final String stdout;
  final String stderr;
}

/// Every tool the scripts, the production wrapper (`printf`, `base64`) and
/// the TERM shim (`sleep`) call, as busybox applets. `restorecon` is only
/// probed with `command -v`, so its absence is expected.
const _busyboxApplets = [
  'sh', 'awk', 'grep', 'mktemp', 'tail', 'wc', 'cut', 'chmod', 'mv', 'rm',
  'mkdir', 'base64', 'printf', 'cat', 'sleep', 'echo', 'test', '[', 'true',
];

String? _which(String binary) {
  final r = Process.runSync('sh', ['-c', 'command -v $binary']);
  final out = (r.stdout as String).trim();
  return r.exitCode == 0 && out.isNotEmpty ? out : null;
}

int _mode(String path) => File(path).statSync().mode & 0x1ff;

void _chmod(String mode, String path) {
  final r = Process.runSync('chmod', [mode, path]);
  if (r.exitCode != 0) {
    throw StateError('chmod $mode $path: ${r.stderr}');
  }
}

void main() {
  final oldKey = _p256KeyPart(1);
  final newKey = _p256KeyPart(2);
  final newLine = handoffKeyLine(newKey, 'Pixel 9', DateTime(2026, 12, 21));
  final oldLine = handoffKeyLine(oldKey, 'Old phone', DateTime(2026, 1, 1));
  final rolloutIn = handoffRolloutStdin(newLine);
  final revokeIn = handoffRevokeStdin(oldKey, newKey);
  final rolloutCmd = _innerCommand(kHandoffRolloutScript);
  final revokeCmd = _innerCommand(kHandoffRevokeScript);

  final shells = <(String, String?, _Shell?)>[];
  if (Platform.isWindows) {
    const why = 'Windows: Git Bash cannot make a read-only file and its '
        'symlinks are unreliable; CI runs these on Linux';
    shells.add(('dash', why, null));
    shells.add(('busybox sh', why, null));
  } else {
    final dash = _which('dash');
    shells.add((
      'dash',
      dash == null ? 'dash is not on PATH (CI installs it)' : null,
      dash == null ? null : _Shell('dash', dash, const []),
    ));
    final busybox = _which('busybox');
    shells.add((
      'busybox sh',
      busybox == null ? 'busybox is not on PATH (CI installs it)' : null,
      busybox == null ? null : _Shell('busybox sh', busybox, const ['sh']),
    ));
  }

  for (final (name, skipReason, shell) in shells) {
    if (skipReason != null) {
      // Printed so a skipped run says why in the log.
      // ignore: avoid_print
      print('handoff_scripts_shell_test: skipping $name: $skipReason');
    }
    group(name, skip: skipReason, () {
      late Directory root;
      late String home;
      late String ssh;
      late String ak;
      // busybox only: a dir of applet symlinks that is the whole PATH, so
      // every tool the scripts call is a busybox applet, never GNU.
      String? bbBin;
      final isBusybox = name == 'busybox sh';

      setUp(() {
        root = Directory.systemTemp.createTempSync('kelola-handoff-shell');
        home = p.join(root.path, 'home');
        Directory(home).createSync();
        ssh = p.join(home, '.ssh');
        ak = p.join(ssh, 'authorized_keys');
        if (isBusybox) {
          final listed = (Process.runSync(shell!.exe, ['--list']).stdout
                  as String)
              .split('\n')
              .map((l) => l.trim())
              .toSet();
          final missing =
              _busyboxApplets.where((a) => !listed.contains(a)).toList();
          if (missing.isNotEmpty) {
            throw StateError('busybox lacks applets: ${missing.join(' ')}');
          }
          bbBin = p.join(root.path, 'bb-bin');
          Directory(bbBin!).createSync();
          for (final a in _busyboxApplets) {
            Link(p.join(bbBin!, a)).createSync(shell.exe);
          }
        }
      });

      tearDown(() {
        Process.runSync('chmod', ['-R', 'u+rwx', root.path]);
        root.deleteSync(recursive: true);
      });

      Future<_Run> run(
        String command,
        List<int> stdin, {
        String? pathPrefix,
        Future<void> Function(Process process)? during,
      }) async {
        // busybox: bb-bin ONLY, no parent PATH, so a GNU tool can't sneak in.
        final path =
            bbBin ?? Platform.environment['PATH'] ?? '/usr/bin:/bin';
        final process = await Process.start(
          shell!.exe,
          [...shell.prefix, '-c', command, 'kelola-handoff'],
          workingDirectory: home,
          environment: {
            'HOME': home,
            'PATH': pathPrefix == null ? path : '$pathPrefix:$path',
            'LC_ALL': 'C',
          },
          includeParentEnvironment: false,
        );
        final out = process.stdout.transform(utf8.decoder).join();
        final err = process.stderr.transform(utf8.decoder).join();
        // A script that exits early (symlink, no input) may close its stdin
        // before we finish writing: that broken pipe is expected, not a
        // failure; the exit code and the files say what happened.
        try {
          process.stdin.add(stdin);
          await process.stdin.close();
        } on SocketException {
          // stdin already closed by the script.
        }
        if (during != null) {
          await during(process);
        }
        final code = await process.exitCode;
        return _Run(code, await out, await err);
      }

      Future<_Run> rollout(List<int> stdin) => run(rolloutCmd, stdin);
      Future<_Run> revoke(List<int> stdin, {String? pathPrefix,
              Future<void> Function(Process process)? during}) =>
          run(revokeCmd, stdin, pathPrefix: pathPrefix, during: during);

      void writeAk(String content, {String mode = '600'}) {
        Directory(ssh).createSync();
        _chmod('700', ssh);
        File(ak).writeAsStringSync(content);
        _chmod(mode, ak);
      }

      List<String> tempFiles() => Directory(ssh).existsSync()
          ? Directory(ssh)
              .listSync()
              .map((e) => p.basename(e.path))
              .where((n) => n.startsWith('.kelola-revoke.'))
              .toList()
          : const [];

      if (isBusybox) {
        test('sanity: awk and the other tools resolve into bb-bin', () async {
          final r = await run(
            'for t in awk grep mktemp base64 cut tail wc; do command -v \$t; '
            'done; awk "BEGIN { print 1 + 1 }"',
            const [],
          );
          expect(r.exitCode, 0, reason: r.stderr);
          final lines = const LineSplitter().convert(r.stdout);
          expect(lines.take(7), everyElement(startsWith('$bbBin/')),
              reason: r.stdout);
          expect(lines.first, p.join(bbBin!, 'awk'));
          expect(lines.last, '2');
        });
      }

      group('rollout', () {
        test('no ~/.ssh: added, dir 700, file 600', () async {
          final r = await rollout(rolloutIn);
          expect(r.exitCode, 0, reason: r.stderr);
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.added);
          expect(r.stderr, isEmpty);
          expect(File(ak).readAsStringSync(), '$newLine\n');
          expect(_mode(ssh), 0x1c0); // 700
          expect(_mode(ak), 0x180); // 600
        });

        test('no trailing newline: two lines, the first intact', () async {
          writeAk('ssh-ed25519 AAAAold x');
          final r = await rollout(rolloutIn);
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.added);
          expect(
            File(ak).readAsStringSync(),
            'ssh-ed25519 AAAAold x\n$newLine\n',
          );
        });

        test('run twice: one line, then already_present', () async {
          final first = await rollout(rolloutIn);
          expect(parseRollout(first.exitCode, first.stdout),
              RolloutResult.added);
          final second = await rollout(rolloutIn);
          expect(second.exitCode, 0);
          expect(parseRollout(second.exitCode, second.stdout),
              RolloutResult.alreadyPresent);
          expect(File(ak).readAsStringSync(), '$newLine\n');
        });

        test('symlinked authorized_keys: symlink, target unchanged', () async {
          Directory(ssh).createSync();
          final target = p.join(root.path, 'target');
          File(target).writeAsStringSync('target\n');
          Link(ak).createSync(target);
          final r = await rollout(rolloutIn);
          expect(r.exitCode, 11);
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.symlink);
          expect(File(target).readAsStringSync(), 'target\n');
        });

        test('symlinked ~/.ssh: symlink, nothing written', () async {
          final real = Directory(p.join(root.path, 'real'))..createSync();
          Link(ssh).createSync(real.path);
          final r = await rollout(rolloutIn);
          expect(r.exitCode, 11);
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.symlink);
          expect(real.listSync(), isEmpty);
        });

        test('read-only file: notWritable, file and mode unchanged', () async {
          writeAk('ssh-ed25519 AAAAold x\n', mode: '400');
          final r = await rollout(rolloutIn);
          expect(r.exitCode, 14);
          expect(parseRollout(r.exitCode, r.stdout),
              RolloutResult.notWritable);
          expect(File(ak).readAsStringSync(), 'ssh-ed25519 AAAAold x\n');
          expect(_mode(ak), 0x100); // 400
        });

        test('empty stdin: failed (exit 10), nothing created', () async {
          final r = await rollout(const []);
          expect(r.exitCode, 10);
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.failed);
          expect(Directory(ssh).existsSync(), isFalse);
        });

        test('a hostile comment on stdin runs nothing', () async {
          final pwned = p.join(root.path, 'pwned');
          final line = 'ssh-ed25519 AAAAx \$(touch $pwned)`touch $pwned`;'
              'touch $pwned';
          final r = await rollout(utf8.encode('$line\n'));
          expect(parseRollout(r.exitCode, r.stdout), RolloutResult.added);
          expect(File(pwned).existsSync(), isFalse);
          expect(File(ak).readAsStringSync(), '$line\n');
        });
      });

      group('revoke', () {
        test('normal: revoked, NEW kept, OLD gone, mode 600, no temp',
            () async {
          writeAk('ssh-ed25519 AAAAother o\n$oldLine\n$newLine\n');
          final r = await revoke(revokeIn);
          expect(r.exitCode, 0, reason: r.stderr);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.revoked);
          expect(r.stderr, isEmpty);
          expect(
            File(ak).readAsStringSync(),
            'ssh-ed25519 AAAAother o\n$newLine\n',
          );
          expect(_mode(ak), 0x180);
          expect(tempFiles(), isEmpty);
        });

        test('OLD absent: not_present, byte-identical', () async {
          writeAk('$newLine\n');
          final before = File(ak).readAsBytesSync();
          final r = await revoke(revokeIn);
          expect(r.exitCode, 0);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.notPresent);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });

        test('no authorized_keys: not_present', () async {
          final r = await revoke(revokeIn);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.notPresent);
          expect(File(ak).existsSync(), isFalse);
        });

        test('NEW absent: refused_no_new_key, byte-identical, no temp',
            () async {
          writeAk('$oldLine\n');
          final before = File(ak).readAsBytesSync();
          final r = await revoke(revokeIn);
          expect(r.exitCode, 16);
          expect(parseRevoke(r.exitCode, r.stdout),
              RevokeResult.refusedNoNewKey);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });

        test('NEW only in a comment line: 16, byte-identical', () async {
          writeAk('$oldLine\n# $newLine\n');
          final before = File(ak).readAsBytesSync();
          final r = await revoke(revokeIn);
          expect(r.exitCode, 16);
          expect(parseRevoke(r.exitCode, r.stdout),
              RevokeResult.refusedNoNewKey);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });

        test('options-prefixed OLD: 17, byte-identical, no temp', () async {
          writeAk('from="10.0.0.1" $oldLine\n$newLine\n');
          final before = File(ak).readAsBytesSync();
          final r = await revoke(revokeIn);
          expect(r.exitCode, 17);
          expect(parseRevoke(r.exitCode, r.stdout),
              RevokeResult.oldKeyHasOptions);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });

        test('symlinked authorized_keys: symlink, target unchanged', () async {
          Directory(ssh).createSync();
          final target = p.join(root.path, 'target');
          File(target).writeAsStringSync('$oldLine\n$newLine\n');
          Link(ak).createSync(target);
          final r = await revoke(revokeIn);
          expect(r.exitCode, 11);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.symlink);
          expect(File(target).readAsStringSync(), '$oldLine\n$newLine\n');
        });

        test('symlinked ~/.ssh: symlink, target unchanged', () async {
          final real = Directory(p.join(root.path, 'real'))..createSync();
          final file = File(p.join(real.path, 'authorized_keys'))
            ..writeAsStringSync('$oldLine\n$newLine\n');
          Link(ssh).createSync(real.path);
          final r = await revoke(revokeIn);
          expect(r.exitCode, 11);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.symlink);
          expect(file.readAsStringSync(), '$oldLine\n$newLine\n');
        });

        test('read-only ~/.ssh (500): not_writable, original intact',
            () async {
          writeAk('$oldLine\n$newLine\n');
          final before = File(ak).readAsBytesSync();
          _chmod('500', ssh);
          final r = await revoke(revokeIn);
          expect(r.exitCode, 14);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.notWritable);
          _chmod('700', ssh);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });

        test('read-only file (400): not_writable, intact, no temp', () async {
          writeAk('$oldLine\n$newLine\n', mode: '400');
          final before = File(ak).readAsBytesSync();
          final r = await revoke(revokeIn);
          expect(r.exitCode, 14);
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.notWritable);
          expect(File(ak).readAsBytesSync(), before);
          expect(_mode(ak), 0x100);
          expect(tempFiles(), isEmpty);
        });

        test('hostile key lines on stdin run nothing', () async {
          writeAk('$newLine\n');
          final pwned = p.join(root.path, 'pwned');
          final r1 = await revoke(utf8.encode(
            'ssh-ed25519 \$(touch $pwned)\n$newKey\n',
          ));
          expect(parseRevoke(r1.exitCode, r1.stdout), RevokeResult.notPresent);
          final r2 = await revoke(utf8.encode(
            '$oldKey kelola:\$(touch $pwned)\n$newKey `touch $pwned`\n',
          ));
          expect(parseRevoke(r2.exitCode, r2.stdout), RevokeResult.notPresent);
          expect(File(pwned).existsSync(), isFalse);
        });

        test('empty or one-line stdin: failed (exit 10)', () async {
          for (final input in [const <int>[], utf8.encode('$oldKey\n')]) {
            final r = await revoke(input);
            expect(r.exitCode, 10);
            expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.failed);
          }
        });

        test('TERM after the traps: failed (15), file intact, no temp',
            () async {
          writeAk('$oldLine\n$newLine\n');
          final before = File(ak).readAsBytesSync();
          // A shim awk sleeps, so the shell is mid-run (temp file made) when
          // TERM lands; the trap must then exit 15, not carry on.
          final bin = Directory(p.join(root.path, 'bin'))..createSync();
          final realAwk =
              isBusybox ? p.join(bbBin!, 'awk') : _which('awk')!;
          final shebang = isBusybox ? '#!${shell!.exe} sh' : '#!/bin/sh';
          final shim = File(p.join(bin.path, 'awk'))
            ..writeAsStringSync('$shebang\nsleep 2\nexec $realAwk "\$@"\n');
          _chmod('755', shim.path);
          final r = await revoke(
            revokeIn,
            pathPrefix: bin.path,
            during: (process) async {
              final deadline = DateTime.now().add(const Duration(seconds: 10));
              while (tempFiles().isEmpty && DateTime.now().isBefore(deadline)) {
                await Future<void>.delayed(const Duration(milliseconds: 20));
              }
              expect(tempFiles(), isNotEmpty, reason: 'temp file never made');
              process.kill(ProcessSignal.sigterm);
            },
          );
          expect(r.exitCode, 15, reason: '${r.stdout}\n${r.stderr}');
          expect(parseRevoke(r.exitCode, r.stdout), RevokeResult.failed);
          expect(File(ak).readAsBytesSync(), before);
          expect(tempFiles(), isEmpty);
        });
      });
    });
  }
}
