import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// M60.2 §1: the handoff module is write-only and kept apart from fleet, and
/// it (like the vault) never reaches private-key internals. These checks read
/// source text and import graphs, so a new import that crosses a boundary
/// fails here.
void main() {
  final root = Directory.current.path;
  final lib = p.join(root, 'lib');

  /// Path relative to the repo root, with '/' separators on every OS.
  String rel(String path) => p.relative(path, from: root).replaceAll(r'\', '/');

  List<File> dartFiles(String underLib) {
    final dir = Directory(p.join(lib, underLib));
    if (!dir.existsSync()) {
      return const [];
    }
    return dir
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))
        .toList();
  }

  List<File> allLibFiles() => dartFiles('');

  /// Transitive closure of project imports and exports (repo-relative paths
  /// with '/'), starting at [start] (included). `dart:` and other packages are
  /// ignored. A file listed in [stopAt] is added to the set but not entered.
  Set<String> importClosure(String start, {Set<String> stopAt = const {}}) {
    final seen = <String>{};
    final queue = <String>[rel(p.join(root, start))];
    final directive = RegExp(
      r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]([^;]*);''',
      multiLine: true,
    );
    final conditional = RegExp(r'''if\s*\([^)]*\)\s*['"]([^'"]+)['"]''');
    while (queue.isNotEmpty) {
      final cur = queue.removeLast();
      if (!seen.add(cur) || stopAt.contains(cur)) {
        continue;
      }
      final file = File(p.join(root, cur));
      if (!file.existsSync()) {
        continue;
      }
      final src = file.readAsStringSync();
      for (final m in directive.allMatches(src)) {
        final targets = [m.group(1)!];
        targets.addAll(
          conditional.allMatches(m.group(2) ?? '').map((c) => c.group(1)!),
        );
        for (final uri in targets) {
          String? resolved;
          if (uri.startsWith('package:kelola/')) {
            resolved = 'lib/${uri.substring('package:kelola/'.length)}';
          } else if (!uri.contains(':')) {
            resolved = rel(p.join(p.dirname(file.path), uri));
          }
          if (resolved != null) {
            queue.add(p.posix.normalize(resolved));
          }
        }
      }
    }
    return seen;
  }

  bool isHandoffPath(String path) =>
      RegExp(r'^lib/[^/]+/handoff/').hasMatch(path) ||
      path == 'lib/domain/probes/handoff_probes.dart';

  test('closure helper follows relative and package imports', () {
    final closure = importClosure('lib/presentation/screens/fleet_screen.dart');
    expect(closure, contains('lib/domain/fleet/fleet_gate.dart'));
    expect(closure, contains('lib/providers.dart'));
    expect(closure.every((e) => !e.contains(r'\')), isTrue);
  });

  test('fleet code has no import path to handoff', () {
    final fleetFiles = allLibFiles()
        .map((f) => rel(f.path))
        .where(
          (path) =>
              path.contains('/fleet/') ||
              p.posix.basename(path).startsWith('fleet_'),
        )
        .toList();
    expect(fleetFiles, isNotEmpty);
    final hits = <String>[];
    final wiring = RegExp(r'ref\s*\.\s*(?:read|watch)\s*\(\s*handoff');
    for (final f in fleetFiles) {
      // providers.dart wires everything, so the closure stops there; the
      // wiring regex below covers the one hop that crosses it.
      final closure = importClosure(f, stopAt: {'lib/providers.dart'});
      for (final c in closure.where(isHandoffPath)) {
        hits.add('$f -> $c');
      }
      if (wiring.hasMatch(File(p.join(root, f)).readAsStringSync())) {
        hits.add('$f reads a handoff provider');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('handoff and vault domain/data never reach private-key internals', () {
    const forbidden = {
      'lib/data/keystore/method_channel_hardware_signer.dart',
      'lib/data/ssh/hardware_agent.dart',
      'lib/data/ssh/hardware_identity.dart',
      'lib/data/ssh/der_ecdsa.dart',
      'lib/providers.dart',
    };
    final files = [
      ...dartFiles('domain/handoff'),
      ...dartFiles('data/handoff'),
      ...dartFiles('domain/vault'),
      ...dartFiles('data/vault'),
    ];
    expect(files, isNotEmpty);
    // SshSessionPool is the one sanctioned way to a host (it signs through
    // the hardware identity internally), so the walk stops there; the test
    // below limits what handoff may call on it.
    const gateway = 'lib/data/ssh/session_pool.dart';
    final hits = <String>[];
    for (final f in files) {
      final path = rel(f.path);
      final closure = importClosure(path, stopAt: {...forbidden, gateway});
      for (final c in closure.intersection(forbidden)) {
        hits.add('$path -> $c');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('handoff reaches hosts only through SshSessionPool.execute', () {
    final other = RegExp(
      r'\.(openSession|createAndAuthenticateClient|openPty|'
      r'acquireTunnelClient|appendAuthorizedKeysLine|runPasswordBootstrap|'
      r'openPasswordBootstrap|startJournalFollow|connectSocket)\(',
    );
    final hits = <String>[];
    for (final f in allLibFiles()
        .where((f) => RegExp(r'^lib/[^/]+/handoff/').hasMatch(rel(f.path)))) {
      final src = f.readAsStringSync();
      for (final m in other.allMatches(src)) {
        hits.add('${rel(f.path)}: ${m[0]}');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
    final runner = File(p.join(lib, 'data', 'handoff', 'rollout_runner.dart'));
    expect(runner.readAsStringSync(), contains('_pool.execute('));
  });

  test('handoff presentation calls no signing', () {
    final hits = <String>[];
    for (final f in dartFiles('presentation/handoff')) {
      final src = f.readAsStringSync();
      if (RegExp(r'\.sign\(|generateKey\(').hasMatch(src)) {
        hits.add(rel(f.path));
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('handoff never builds fleet-scope probes', () {
    final files = allLibFiles()
        .where((f) => RegExp(r'^lib/[^/]+/handoff/').hasMatch(rel(f.path)))
        .toList();
    final hits = <String>[];
    for (final f in files) {
      if (f.readAsStringSync().contains('ProbeScope.fleet')) {
        hits.add(rel(f.path));
      }
    }
    final probes = File(p.join(lib, 'domain', 'probes', 'handoff_probes.dart'));
    if (probes.existsSync() &&
        probes.readAsStringSync().contains('ProbeScope.fleet')) {
      hits.add(rel(probes.path));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('assertFleetReadOnly is untouched', () {
    final src = File(p.join(lib, 'domain', 'fleet', 'fleet_gate.dart'))
        .readAsStringSync();
    final start = RegExp(r'void\s+assertFleetReadOnly\s*\(').firstMatch(src);
    expect(start, isNotNull);
    // Skip the parameter list (it holds the named-parameter braces) by
    // paren depth, so the body brace is the first '{' after its closing ')'.
    var parens = 1;
    var i0 = start!.end;
    while (i0 < src.length && parens > 0) {
      if (src[i0] == '(') {
        parens++;
      } else if (src[i0] == ')') {
        parens--;
      }
      i0++;
    }
    final open = src.indexOf('{', i0);
    expect(open, greaterThan(0));
    var depth = 0;
    var end = open;
    for (var i = open; i < src.length; i++) {
      if (src[i] == '{') {
        depth++;
      } else if (src[i] == '}') {
        depth--;
        if (depth == 0) {
          end = i + 1;
          break;
        }
      }
    }
    final body = src
        .substring(start.start, end)
        .replaceAll(RegExp(r'\s+'), ' ');
    expect(
      body,
      allOf(contains('FleetReadOnlyViolation'), contains('RiskLevel.read')),
      reason: 'the slice must cover the body, not only the signature',
    );
    expect(
      sha256.convert(utf8.encode(body)).toString(),
      _assertFleetReadOnlyHash,
      reason: 'assertFleetReadOnly changed: fleet must stay read-only',
    );
  });
}

/// SHA-256 of the whitespace-normalised `assertFleetReadOnly` function on main.
const _assertFleetReadOnlyHash =
    '3afb8e38315e5ca27c35696e492def16ec32325a673e1bfe3348b4bb2735ffbf';
