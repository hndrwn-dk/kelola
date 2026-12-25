import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/domain/containers/container_engine.dart';

const _sudoPassword = '''
sudo() { echo "sudo: a password is required" >&2; return 1; }
''';

const _sudoWorks = '''
sudo() { shift; as_root=1 "\$@"; }
''';

/// Runs the real script in a real shell. Shell functions stand in for the
/// engine and sudo, so nothing on this machine is touched.
ProcessResult _run(String fakes, String script) {
  return Process.runSync('sh', ['-c', '$fakes\n$script']);
}

bool _hasShell() {
  try {
    return Process.runSync('sh', ['-c', 'exit 0']).exitCode == 0;
  } on ProcessException {
    return false;
  }
}

void main() {
  final skip = _hasShell() ? null : 'needs a POSIX shell';

  String remove(String engine) =>
      containerEngineCommand(engine: engine, args: "rm 'web'");

  group('docker', () {
    test('a refused remove reports docker\'s own words, not sudo', () {
      final r = _run('''
docker() { echo "cannot remove container web: container is running" >&2; return 1; }
$_sudoPassword''', remove('docker'));
      expect(r.exitCode, 1);
      expect(r.stderr, contains('container is running'));
      expect(r.stderr, isNot(contains('password')));
    });

    test('a refused remove is not repeated as root', () {
      final r = _run('''
docker() { echo "ran root=\$as_root"; echo "container is running" >&2; return 1; }
$_sudoWorks''', remove('docker'));
      expect('ran'.allMatches(r.stdout as String), hasLength(1));
    });

    test('no access to the socket still asks for the sudo rule', () {
      for (final denied in [
        'permission denied while trying to connect to the Docker daemon socket at unix:///var/run/docker.sock',
        'Got permission denied while trying to connect to the Docker daemon socket',
        'permission denied while trying to connect to the docker API at unix:///var/run/docker.sock',
      ]) {
        final r = _run('''
docker() { echo "$denied" >&2; return 1; }
$_sudoPassword''', remove('docker'));
        expect(r.exitCode, isNot(0));
        expect(r.stderr, contains('a password is required'));
      }
    });

    test('no access to the socket falls back to passwordless sudo', () {
      final r = _run('''
docker() {
  if [ "\$as_root" = 1 ]; then echo "\$2"; return 0; fi
  echo "permission denied while trying to connect to the docker API" >&2
  return 1
}
$_sudoWorks''', remove('docker'));
      expect(r.exitCode, 0);
      expect((r.stdout as String).trim(), 'web');
    });

    test('a real error behind passwordless sudo is shown', () {
      final r = _run('''
docker() {
  if [ "\$as_root" = 1 ]; then echo "container is running" >&2; return 1; fi
  echo "permission denied while trying to connect to the docker API" >&2
  return 1
}
$_sudoWorks''', remove('docker'));
      expect(r.exitCode, 1);
      expect(r.stderr, contains('container is running'));
    });

    test('a stopped daemon is named, not hidden behind sudo', () {
      final r = _run('''
docker() { echo "Cannot connect to the Docker daemon at unix:///var/run/docker.sock. Is the docker daemon running?" >&2; return 1; }
$_sudoPassword''', remove('docker'));
      expect(r.stderr, contains('Is the docker daemon running'));
      expect(r.stderr, isNot(contains('password')));
    });

    test('scripts with several reads keep output and the real error', () {
      final r = _run('''
docker() {
  if [ "\$1" = logs ]; then echo "logs are gone" >&2; return 1; fi
  echo "out-\$1"
}
$_sudoPassword''', containerEngineScript(engine: 'docker', body: '''
run inspect x | head -n 5
run logs x
'''));
      expect(r.stdout, contains('out-inspect'));
      expect(r.stderr, contains('logs are gone'));
      expect(r.stderr, isNot(contains('password')));
    });
  }, skip: skip);

  group('podman', () {
    test('a refused remove reports podman\'s own words', () {
      final r = _run('''
podman() { echo "Error: cannot remove container web as it is running" >&2; return 2; }
$_sudoPassword''', remove('podman'));
      expect(r.exitCode, isNot(0));
      expect(r.stderr, contains('as it is running'));
      expect(r.stderr, isNot(contains('password')));
    });

    test('a container outside the user store still asks for the sudo rule', () {
      final r = _run('''
podman() { echo 'Error: no container with name or ID "web" found: no such container' >&2; return 1; }
$_sudoPassword''', remove('podman'));
      expect(r.stderr, contains('a password is required'));
    });

    test('a container in the root store is reached through sudo', () {
      final r = _run('''
podman() {
  if [ "\$as_root" = 1 ]; then echo removed; return 0; fi
  echo "Error: no such container" >&2
  return 1
}
$_sudoWorks''', remove('podman'));
      expect(r.exitCode, 0);
      expect((r.stdout as String).trim(), 'removed');
    });
  }, skip: skip);
}
