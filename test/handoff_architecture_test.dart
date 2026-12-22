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

  test('providers.dart wires handoff only through handoff-named providers',
      () {
    // fleet -> providers.dart -> handoff is a real import path; the fleet
    // test above stops at providers.dart and relies on its wiring regex
    // (`ref.read(handoff…` / `ref.watch(handoff…`). That only holds while
    // providers.dart imports the files below and every provider built
    // from their types is named `handoff…`.
    const allowed = {
      'lib/data/handoff/handoff_event_log.dart',
      'lib/data/handoff/rollout_runner.dart',
      // Task 10: the new phone's verify runner gets the pool here too.
      'lib/data/handoff/verify_runner.dart',
      // Task 11: the new phone's revoke runner, the same way.
      'lib/data/handoff/revoke_runner.dart',
    };
    final src = File(p.join(lib, 'providers.dart')).readAsStringSync();
    String typesOf(String path) => File(p.join(root, path)).readAsStringSync();
    final hits = providersHandoffHits(src, allowed: allowed, typesOf: typesOf);
    expect(hits, isEmpty, reason: hits.join('\n'));
    // The check itself catches a stray import and a misnamed provider.
    expect(
      providersHandoffHits(
        "import 'package:kelola/data/handoff/handoff_share.dart';\n$src",
        allowed: allowed,
        typesOf: typesOf,
      ),
      isNotEmpty,
    );
    expect(
      providersHandoffHits(
        "import 'data/handoff/handoff_session_store.dart';\n$src",
        allowed: allowed,
        typesOf: typesOf,
      ),
      isNotEmpty,
    );
    expect(
      providersHandoffHits(
        '$src\nfinal eventLogProvider =\n    Provider<HandoffEventLog>((ref) => x);\n',
        allowed: allowed,
        typesOf: typesOf,
      ),
      isNotEmpty,
    );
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
    // For handoff files only, SshSessionPool is the one sanctioned way to a
    // host (it signs through the hardware identity internally), so their walk
    // stops there; the allowlist test below limits what they may call on it.
    // Vault files get no such stop.
    const gateway = 'lib/data/ssh/session_pool.dart';
    final hits = <String>[];
    for (final f in files) {
      final path = rel(f.path);
      final stop = isHandoffPath(path) ? {...forbidden, gateway} : forbidden;
      final closure = importClosure(path, stopAt: stop);
      for (final c in closure.intersection(forbidden)) {
        hits.add('$path -> $c');
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('handoff calls nothing on SshSessionPool but execute and '
      'verifyFreshKeyAuth', () {
    final hits = <String>[];
    for (final f in allLibFiles().where(
      (f) => RegExp(r'^lib/[^/]+/handoff/').hasMatch(rel(f.path)),
    )) {
      hits.addAll(poolAllowlistHits(rel(f.path), f.readAsStringSync()));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
    final runner = File(p.join(lib, 'data', 'handoff', 'rollout_runner.dart'));
    expect(runner.readAsStringSync(), contains('_pool.execute('));
    // The new phone's verify (Task 10) is the one verifyFreshKeyAuth caller.
    final verify = File(p.join(lib, 'data', 'handoff', 'verify_runner.dart'));
    expect(verify.readAsStringSync(), contains('_pool.verifyFreshKeyAuth('));
    // The revoke (Task 11) reaches hosts only through execute.
    final revoke = File(p.join(lib, 'data', 'handoff', 'revoke_runner.dart'));
    final revokeSrc = revoke.readAsStringSync();
    expect(revokeSrc, contains('_pool.execute('));
    expect(revokeSrc, isNot(contains('verifyFreshKeyAuth')));
  });

  test('the pool allowlist check catches other members and aliases', () {
    const ok = '''
import 'package:kelola/data/ssh/session_pool.dart';
/// Calls [SshSessionPool.execute] only; pool.disconnect( in a comment is fine.
class R {
  R({required SshSessionPool pool}) : _pool = pool;
  final SshSessionPool _pool;
  Future<void> go() => _pool.execute(h, probe);
  Future<void> check() => _pool.verifyFreshKeyAuth(h, probe);
}
''';
    expect(poolAllowlistHits('ok.dart', ok), isEmpty);
    for (final bad in [
      'void f() => _pool..verifyFreshKeyAuth(a, b)..disconnect(id);',
      'void f() => ref.read(sessionPoolProvider).verifyFreshKeyAuth(h, p);',
      'void f() => _pool.openSession(h);',
      'void f() => _pool.runPasswordBootstrap(host: h);',
      'void f(SshSessionPool pool) => pool.disconnect(id);',
      'void f() => _pool?.closeAll();',
      'void f() => _pool..execute(a, b)..dropExecClients(id);',
      'void f() { final p = _pool; p.disconnect(id); }',
      'void f(SshSessionPool other) => other.disconnect(id);',
      'void f(Object o) => (o as SshSessionPool).disconnect(id);',
      'void f() => ref.read(sessionPoolProvider).disconnect(id);',
    ]) {
      expect(poolAllowlistHits('bad.dart', bad), isNotEmpty, reason: bad);
    }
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

  test('no lib code passes the test-only sealHandoff overrides', () {
    final hits = <String>[];
    for (final f in allLibFiles()) {
      final path = rel(f.path);
      hits.addAll(sealOverrideHits(path, f.readAsStringSync()));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
    expect(
      sealOverrideHits('x.dart', 'f() => sealHandoff(bundle: b, iv: v);'),
      isNotEmpty,
    );
    expect(
      sealOverrideHits(
        'x.dart',
        'f() => sealHandoff(\n  bundle: b,\n  oldEph: k,\n);',
      ),
      isNotEmpty,
    );
    expect(
      sealOverrideHits('x.dart', 'f() => sealHandoff(bundle: g(a, b), n: n);'),
      isEmpty,
    );
  });

  test('only old_phone_handoff.dart starts a rollout', () {
    // The code gate lives in OldPhoneHandoff.startRollout; a second caller of
    // RolloutRunner.run would skip it.
    final hits = <String>[];
    for (final f in allLibFiles()) {
      final path = rel(f.path);
      if (path == 'lib/presentation/handoff/old_phone_handoff.dart') {
        continue;
      }
      hits.addAll(rolloutRunHits(path, f.readAsStringSync()));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
    final owner = File(
      p.join(lib, 'presentation', 'handoff', 'old_phone_handoff.dart'),
    ).readAsStringSync();
    expect(rolloutRunHits('o.dart', owner), hasLength(1));
    expect(
      rolloutRunHits('x.dart', 'f(RolloutRunner r) => r.run(hosts: h);'),
      isNotEmpty,
    );
    expect(
      rolloutRunHits('x.dart', 'f(r) => r\n    .run(\n  keyLine: k,\n);'),
      isNotEmpty,
    );
    expect(rolloutRunHits('x.dart', 'f(p) => p.run(sftp);'), isEmpty);
  });

  test('only new_phone_import.dart starts a revoke', () {
    // The verified-host check, the typed label and the presence prompt live
    // in NewPhoneImport.revoke; a second caller of RevokeRunner.revoke would
    // skip them.
    const owner = 'lib/presentation/handoff/new_phone_import.dart';
    final hits = <String>[];
    for (final f in allLibFiles()) {
      final path = rel(f.path);
      if (path == owner) {
        continue;
      }
      hits.addAll(revokeRunHits(path, f.readAsStringSync()));
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
    expect(
      revokeRunHits('o.dart', File(p.join(root, owner)).readAsStringSync()),
      hasLength(1),
    );
    // Negative fixtures: the check catches a direct call in any shape.
    expect(
      revokeRunHits('x.dart', 'f(r) => r.revoke(hosts: h, oldKeyPart: o);'),
      isNotEmpty,
    );
    expect(
      revokeRunHits('x.dart', 'f(r) => r\n    .revoke(\n  newKeyPart: k,\n);'),
      isNotEmpty,
    );
    expect(
      revokeRunHits('x.dart', 'f(RevokeRunner r) => r.revoke(a);'),
      isNotEmpty,
    );
    expect(revokeRunHits('x.dart', 'f(t) => t.revoke(token);'), isEmpty);
    // The screen passes a runner from the provider to the controller.
    expect(
      revokeRunHits(
        'x.dart',
        'f() => _import.revoke(ref.read(handoffRevokeRunnerProvider)(), ids, '
            'confirmedToken: t);',
      ),
      isEmpty,
    );
  });

  test('handoff is free: no ProFeature or isUnlocked in handoff code', () {
    final files = allLibFiles().where((f) => isHandoffPath(rel(f.path)));
    expect(files, isNotEmpty);
    final gate = RegExp(r'\bProFeature\b|\bisUnlocked\b|\bentitlementProvider\b');
    for (final f in files) {
      expect(
        gate.hasMatch(f.readAsStringSync()),
        isFalse,
        reason: '${rel(f.path)} must not gate handoff',
      );
    }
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

/// Problems with how [providersSource] (lib/providers.dart) reaches handoff:
/// - it may import or export only the files in [allowed] from a
///   `lib/*/handoff/` folder;
/// - every top-level `final x = …` declaration that names a public type
///   declared in those files must be called `handoff…`, so fleet code that
///   reads it trips the `ref.(read|watch)(handoff` check.
/// [typesOf] returns the source of a repo-relative path.
List<String> providersHandoffHits(
  String providersSource, {
  required Set<String> allowed,
  required String Function(String path) typesOf,
}) {
  final hits = <String>[];
  final directive = RegExp(
    r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
    multiLine: true,
  );
  final imported = <String>{};
  for (final m in directive.allMatches(providersSource)) {
    final uri = m[1]!;
    final String path;
    if (uri.startsWith('package:kelola/')) {
      path = 'lib/${uri.substring('package:kelola/'.length)}';
    } else if (!uri.contains(':')) {
      path = p.posix.normalize('lib/$uri');
    } else {
      continue;
    }
    if (RegExp(r'^lib/[^/]+/handoff/').hasMatch(path) ||
        path == 'lib/domain/probes/handoff_probes.dart') {
      imported.add(path);
      if (!allowed.contains(path)) {
        hits.add('providers.dart imports $path');
      }
    }
  }
  final types = <String>{};
  final decl = RegExp(
    r'^(?:(?:abstract|sealed|final|base|interface)\s+)*'
    r'(?:class|enum|typedef|mixin)\s+([A-Z]\w*)',
    multiLine: true,
  );
  for (final path in imported.intersection(allowed)) {
    types.addAll(decl.allMatches(typesOf(path)).map((m) => m[1]!));
  }
  if (types.isEmpty) {
    return hits;
  }
  final typeRe = RegExp('\\b(?:${types.join('|')})\\b');
  // Split into top-level chunks: each starts at a line with no indent that is
  // not a closing bracket, so a multi-line provider stays in one chunk.
  final code = providersSource
      .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ')
      .replaceAll(RegExp(r'//[^\n]*'), ' ');
  final starts = RegExp(r'^(?=[^\s})\]])', multiLine: true)
      .allMatches(code)
      .map((m) => m.start)
      .toList()
    ..add(code.length);
  for (var i = 0; i < starts.length - 1; i++) {
    final chunk = code.substring(starts[i], starts[i + 1]);
    final name = RegExp(r'^final\s+(\w+)\s*=').firstMatch(chunk)?[1];
    if (name == null || !typeRe.hasMatch(chunk)) {
      continue;
    }
    if (!name.startsWith('handoff')) {
      hits.add('providers.dart: $name uses a handoff type but is not handoff…');
    }
  }
  return hits;
}

/// SHA-256 of the whitespace-normalised `assertFleetReadOnly` function on main.
const _assertFleetReadOnlyHash =
    '3afb8e38315e5ca27c35696e492def16ec32325a673e1bfe3348b4bb2735ffbf';

/// Pool members handoff code may call.
/// - `execute`: every probe (rollout, revoke).
/// - `verifyFreshKeyAuth` (Task 10, admitted on purpose): the new phone's
///   real-login check. It is `disconnect(host.id)` then `execute`, so the
///   pooled client of an earlier session can never count as proof (§1.7).
///   `disconnect` itself stays refused.
const _poolAllowedMembers = {'execute', 'verifyFreshKeyAuth'};

/// Textual allowlist for handoff code's use of SshSessionPool (M60.2: hosts
/// are reached only through [_poolAllowedMembers]). Comments and import
/// lines are dropped, then:
/// - every member access on `pool` / `_pool` (`.`, `?.`) must be in
///   [_poolAllowedMembers], and a cascade (`..`) on it is refused;
/// - every other `pool` / `_pool` token must be a declaration
///   (`SshSessionPool pool`) or the `_pool = pool` initializer, so the pool
///   cannot be copied to another name or passed on;
/// - `SshSessionPool` may only appear as the type of `pool` / `_pool`;
/// - a provider read must be followed by `.execute` (the verify runner gets
///   the pool from providers.dart, never from a provider read in handoff).
/// Limits: it reads text, not resolved types, so a pool reached under a name
/// it never sees (a getter in another file, a dynamic call, a
/// `noSuchMethod` trick) would pass. Comment stripping is textual too, so
/// `//` inside a string literal also strips the rest of the line. It keeps
/// honest code honest; review still covers deliberate evasion.
List<String> poolAllowlistHits(String path, String source) {
  final src = source
      .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), ' ')
      .replaceAll(RegExp(r'//[^\n]*'), ' ')
      .replaceAll(
        RegExp(
          r'''^\s*(?:import|export)\s+['"][^'"]*['"][^;]*;''',
          multiLine: true,
        ),
        ' ',
      );
  final hits = <String>[];
  // A cascade (`_pool..execute(…)..other(…)`) hides later members from this
  // match, so cascades on the pool are refused outright.
  for (final m in RegExp(
    r'\b_?pool\s*(\?\.|\.\.?)\s*([A-Za-z_]\w*)',
  ).allMatches(src)) {
    if (m[1] == '..' || !_poolAllowedMembers.contains(m[2])) {
      hits.add('$path: ${m[0]}');
    }
  }
  for (final m in RegExp(r'\b_?pool\b').allMatches(src)) {
    final before = src.substring(0, m.start);
    final after = src.substring(m.end);
    final declared = RegExp(r'\bSshSessionPool\??\s+$').hasMatch(before);
    final access = RegExp(r'^\s*(?:\?\.|\.\.?)').hasMatch(after);
    final initLeft =
        m[0] == '_pool' && RegExp(r'^\s*=\s*pool\b').hasMatch(after);
    final initRight =
        m[0] == 'pool' && RegExp(r'\b_pool\s*=\s*$').hasMatch(before);
    if (!declared && !access && !initLeft && !initRight) {
      final end = (m.end + 20).clamp(0, src.length);
      hits.add('$path: pool used as a value: ${src.substring(m.start, end)}');
    }
  }
  for (final m in RegExp(r'\bSshSessionPool\b').allMatches(src)) {
    if (!RegExp(r'^\??\s+_?pool\b').hasMatch(src.substring(m.end))) {
      final end = (m.end + 20).clamp(0, src.length);
      hits.add(
        '$path: SshSessionPool outside a pool field or parameter: '
        '${src.substring(m.start, end)}',
      );
    }
  }
  for (final m in RegExp(
    r'sessionPoolProvider\s*\)\s*(?:\?\.|\.\.?)?\s*(\w*)',
  ).allMatches(src)) {
    if (m[1] != 'execute') {
      hits.add('$path: ${m[0]}');
    }
  }
  return hits;
}

/// Calls to `sealHandoff(` in [source] whose argument list names `oldEph:`
/// or `iv:`, the two parameters kept for tests. The declaration in
/// handoff_envelope.dart (`Future<SealedHandoff> sealHandoff({`) is not a
/// call.
List<String> sealOverrideHits(String path, String source) {
  final hits = <String>[];
  for (final m in RegExp(r'\bsealHandoff\s*\(').allMatches(source)) {
    final before = source.substring(0, m.start);
    if (RegExp(r'Future<SealedHandoff>\s*$').hasMatch(before)) {
      continue;
    }
    var depth = 1;
    var i = m.end;
    while (i < source.length && depth > 0) {
      final ch = source[i];
      if (ch == '(') {
        depth++;
      } else if (ch == ')') {
        depth--;
      }
      i++;
    }
    final args = source.substring(m.end, i);
    if (RegExp(r'\b(oldEph|iv)\s*:').hasMatch(args)) {
      hits.add('$path: sealHandoff with a test-only override');
    }
  }
  return hits;
}

/// Calls to `.revoke(` in [source] that look like RevokeRunner.revoke: they
/// pass one of its named arguments, or the file names RevokeRunner at all.
/// The declaration (`Stream<RevokeProgress> revoke({`) is not a call.
List<String> revokeRunHits(String path, String source) {
  final hits = <String>[];
  // Whole word: `handoffRevokeRunnerProvider` (how the screen hands a
  // runner to the controller) does not count.
  final namesRunner = RegExp(r'\bRevokeRunner\b').hasMatch(source);
  for (final m in RegExp(r'\.\s*revoke\s*\(').allMatches(source)) {
    var depth = 1;
    var i = m.end;
    while (i < source.length && depth > 0) {
      final ch = source[i];
      if (ch == '(') {
        depth++;
      } else if (ch == ')') {
        depth--;
      }
      i++;
    }
    final args = source.substring(m.end, i);
    final runnerArgs = RegExp(
      r'\b(hosts|oldKeyPart|newKeyPart|peerLabel|peerKeyFp)\s*:',
    ).hasMatch(args);
    if (runnerArgs || namesRunner) {
      hits.add('$path: calls revoke( on a RevokeRunner');
    }
  }
  return hits;
}

/// Calls to `.run(` in [source] that look like RolloutRunner.run: they pass
/// one of its named arguments, or the file names RolloutRunner at all. The
/// declaration (`Stream<RolloutProgress> run({`) is not a call.
List<String> rolloutRunHits(String path, String source) {
  final hits = <String>[];
  final namesRunner = source.contains('RolloutRunner');
  for (final m in RegExp(r'\.\s*run\s*\(').allMatches(source)) {
    var depth = 1;
    var i = m.end;
    while (i < source.length && depth > 0) {
      final ch = source[i];
      if (ch == '(') {
        depth++;
      } else if (ch == ')') {
        depth--;
      }
      i++;
    }
    final args = source.substring(m.end, i);
    final rolloutArgs = RegExp(r'\b(hosts|keyLine|peerLabel|peerKeyFp)\s*:')
        .hasMatch(args);
    if (rolloutArgs || namesRunner) {
      hits.add('$path: calls run( on a RolloutRunner');
    }
  }
  return hits;
}
