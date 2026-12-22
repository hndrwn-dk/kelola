import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/data/db/host_repository.dart';
import 'package:kelola/domain/files/sftp_port.dart';
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/handoff/rollout_runner.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/host_facts.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/probes/probe.dart';
import 'package:kelola/domain/probes/probe_scope.dart';
import 'package:kelola/domain/risk/risk_level.dart';

import 'support/fakes.dart';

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

Host _host(String id, {bool readOnly = false}) => Host(
      id: id,
      alias: id,
      address: '10.0.0.1',
      port: 22,
      username: 'ops',
      keyAlias: 'kelola-user',
      readOnly: readOnly,
    );

class _Call {
  _Call(this.host, this.probe, this.stdinBytes, this.scope);

  final Host host;
  final Probe<dynamic> probe;
  final List<int>? stdinBytes;
  final ProbeScope scope;
}

typedef _Behaviour = Future<RolloutResult> Function(
  Host host,
  HandoffRolloutProbe probe,
);

/// Records every execute call and the most hosts in flight at once.
class _FakePool extends SshSessionPool {
  _FakePool(HostRepository repo, this.behaviour)
      : super(
          repository: repo,
          signer: NoSshSigner(),
          hostKeys: HostKeyPolicy(repo),
          publicBlob: () => Uint8List(8),
        );

  final _Behaviour behaviour;
  final calls = <_Call>[];
  int inFlight = 0;
  int maxInFlight = 0;

  @override
  Future<T> execute<T>(
    Host host,
    Probe<T> probe, {
    HostFacts? facts,
    UnknownHostKeyHandler? onUnknownHostKey,
    void Function(int done, int? total)? onProgress,
    TransferCancel? cancel,
    ProbeScope scope = ProbeScope.host,
    List<int>? stdinBytes,
  }) async {
    calls.add(_Call(host, probe, stdinBytes, scope));
    if (host.readOnly && probe.risk != RiskLevel.read) {
      throw ReadOnlyViolation(probe);
    }
    inFlight++;
    if (inFlight > maxInFlight) {
      maxInFlight = inFlight;
    }
    try {
      return await behaviour(host, probe as HandoffRolloutProbe) as T;
    } finally {
      inFlight--;
    }
  }
}

/// Keeps rows in memory, so fakeAsync tests need no database I/O.
class _MemoryLog extends HandoffEventLog {
  _MemoryLog() : super(KelolaDatabase.memory());

  final rows = <Map<String, String?>>[];

  @override
  Future<void> record({
    required String role,
    required String peerLabel,
    required String peerKeyFp,
    String? hostId,
    required String action,
    required String result,
    String? errorExcerpt,
  }) async {
    rows.add({
      'role': role,
      'hostId': hostId,
      'action': action,
      'result': result,
      'errorExcerpt': errorExcerpt,
    });
  }
}

/// A log whose insert always fails, with a message that must not be printed.
class _BrokenLog extends HandoffEventLog {
  _BrokenLog() : super(KelolaDatabase.memory());

  @override
  Future<void> record({
    required String role,
    required String peerLabel,
    required String peerKeyFp,
    String? hostId,
    required String action,
    required String result,
    String? errorExcerpt,
  }) async {
    throw StateError('secret detail web-1');
  }
}

/// What the script reports for an `added` run, through the real parser.
RolloutResult _added(HandoffRolloutProbe probe) =>
    probe.parse('KELOLA_RESULT=added\n', '', 0);

void main() {
  final keyPart = _p256KeyPart(2);
  final keyBlob = keyPart.split(' ')[1];
  final keyLine = handoffKeyLine(keyPart, 'Pixel 9', DateTime(2026, 12, 21));
  late KelolaDatabase db;
  late HostRepository repo;

  setUp(() {
    db = KelolaDatabase.memory();
    repo = HostRepository(db);
  });

  tearDown(() => db.close());

  Future<List<RolloutProgress>> runAll(
    RolloutRunner runner,
    List<Host> hosts,
  ) =>
      runner
          .run(
            hosts: hosts,
            keyLine: keyLine,
            peerLabel: 'Pixel 9',
            peerKeyFp: 'SHA256:new',
          )
          .toList();

  Map<String, RolloutProgress> finals(List<RolloutProgress> events) => {
        for (final e in events.where((e) => e.state == RolloutState.done))
          e.hostId: e,
      };

  test('a failed log write still reports the host and prints only its type',
      () async {
    final printed = <String>[];
    final saved = debugPrint;
    debugPrint = (String? m, {int? wrapWidth}) => printed.add(m ?? '');
    addTearDown(() => debugPrint = saved);
    final pool = _FakePool(repo, (host, probe) async => _added(probe));
    final runner = RolloutRunner(pool: pool, log: _BrokenLog());
    final events = await runAll(runner, [_host('h1')]);
    expect(finals(events)['h1']!.result, RolloutResult.added);
    expect(printed, hasLength(1));
    expect(printed.single, contains('StateError'));
    expect(printed.single, isNot(contains('secret detail')));
    expect(printed.single, isNot(contains('web-1')));
  });

  test('never more than 4 hosts at once, with 9 hosts', () async {
    final pool = _FakePool(repo, (host, probe) async {
      await Future<void>.delayed(const Duration(milliseconds: 15));
      return _added(probe);
    });
    final runner = RolloutRunner(pool: pool, log: _MemoryLog());
    final hosts = [for (var i = 0; i < 9; i++) _host('h$i')];
    final events = await runAll(runner, hosts);
    expect(pool.maxInFlight, 4);
    expect(pool.calls, hasLength(9));
    final done = finals(events);
    expect(done.keys, unorderedEquals(hosts.map((h) => h.id)));
    expect(done.values.map((e) => e.result), everyElement(RolloutResult.added));
    for (final h in hosts) {
      final states = events
          .where((e) => e.hostId == h.id)
          .map((e) => e.state)
          .toList();
      expect(states, [
        RolloutState.queued,
        RolloutState.running,
        RolloutState.done,
      ]);
    }
  });

  test('a hanging host does not block the others; the pool times it out',
      () {
    fakeAsync((async) {
      final pool = _FakePool(repo, (host, probe) async {
        if (host.id == 'hang') {
          // The pool's 20 s probe timeout, on the fake clock.
          await Future<void>.delayed(const Duration(seconds: 20));
          throw ProbeTimeoutException(
            title: probe.auditTitle,
            timeout: probe.timeout,
          );
        }
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return _added(probe);
      });
      final log = _MemoryLog();
      final runner = RolloutRunner(pool: pool, log: log);
      final hosts = [
        _host('hang'),
        for (var i = 0; i < 6; i++) _host('h$i'),
      ];
      final events = <RolloutProgress>[];
      var closed = false;
      runner
          .run(
            hosts: hosts,
            keyLine: keyLine,
            peerLabel: 'Pixel 9',
            peerKeyFp: 'SHA256:new',
          )
          .listen(events.add, onDone: () => closed = true);
      async.elapse(const Duration(seconds: 1));
      final early = finals(events);
      expect(early.keys, unorderedEquals([for (var i = 0; i < 6; i++) 'h$i']));
      expect(closed, isFalse);
      async.elapse(const Duration(seconds: 20));
      final done = finals(events);
      expect(done['hang']!.result, RolloutResult.unreachable);
      expect(done['hang']!.errorExcerpt, contains('Timed out after 20s'));
      expect(closed, isTrue);
      expect(log.rows, hasLength(7));
    });
  });

  test('cancel after 2 starts: in-flight hosts finish, the rest are skipped',
      () async {
    final gates = <String, Completer<void>>{};
    final pool = _FakePool(repo, (host, probe) async {
      final gate = gates[host.id] = Completer<void>();
      await gate.future;
      return _added(probe);
    });
    final log = _MemoryLog();
    final runner = RolloutRunner(pool: pool, log: log, maxParallel: 2);
    final hosts = [for (var i = 0; i < 5; i++) _host('h$i')];
    final events = <RolloutProgress>[];
    final finished = Completer<void>();
    runner
        .run(
          hosts: hosts,
          keyLine: keyLine,
          peerLabel: 'Pixel 9',
          peerKeyFp: 'SHA256:new',
        )
        .listen(events.add, onDone: finished.complete);
    await pumpEventQueue();
    expect(gates.keys, ['h0', 'h1']);
    runner.cancel();
    await pumpEventQueue();
    final skippedEarly = finals(events);
    expect(skippedEarly.keys, unorderedEquals(['h2', 'h3', 'h4']));
    expect(
      skippedEarly.values.map((e) => e.result),
      everyElement(RolloutResult.skipped),
    );
    for (final g in gates.values) {
      g.complete();
    }
    await finished.future;
    final done = finals(events);
    expect(done['h0']!.result, RolloutResult.added);
    expect(done['h1']!.result, RolloutResult.added);
    expect(pool.calls.map((c) => c.host.id), ['h0', 'h1']);
    expect(log.rows, hasLength(5));
  });

  test('a read-only host never reaches execute', () async {
    final pool = _FakePool(repo, (host, probe) async => _added(probe));
    final log = _MemoryLog();
    final runner = RolloutRunner(pool: pool, log: log);
    final events =
        await runAll(runner, [_host('ro', readOnly: true), _host('rw')]);
    expect(pool.calls.map((c) => c.host.id), ['rw']);
    final done = finals(events);
    expect(done['ro']!.result, RolloutResult.readOnlyHost);
    expect(
      events.where((e) => e.hostId == 'ro').map((e) => e.state),
      isNot(contains(RolloutState.running)),
    );
    expect(log.rows.firstWhere((r) => r['hostId'] == 'ro')['result'],
        'readOnlyHost');
  });

  test('key goes on stdin only; host scope; the production probe', () async {
    final pool = _FakePool(repo, (host, probe) async => _added(probe));
    final runner = RolloutRunner(pool: pool, log: _MemoryLog());
    await runAll(runner, [_host('h0')]);
    final call = pool.calls.single;
    expect(call.probe, isA<HandoffRolloutProbe>());
    expect(call.stdinBytes, handoffRolloutStdin(keyLine));
    expect(call.scope, ProbeScope.host);
    expect(call.probe.risk, RiskLevel.mutate);
    final command = call.probe.command(HostFacts.undiscovered);
    expect(command, handoffShCommand(kHandoffRolloutScript));
    expect(command.contains(keyBlob), isFalse);
    expect(command.contains('kelola:Pixel_9'), isFalse);
    expect(
      call.probe.auditCommand(HostFacts.undiscovered).contains(keyBlob),
      isFalse,
    );
  });

  test('errors map to results with their copy', () async {
    final pool = _FakePool(repo, (host, probe) async {
      switch (host.id) {
        case 'nokey':
          throw KeyMissingFailure('kelola-user', KeyMissingReason.missing);
        case 'mismatch':
          throw HostKeyMismatchException(
            hostId: host.id,
            pinnedFingerprint: 'SHA256:a',
            seenFingerprint: 'SHA256:b',
            algorithm: 'ssh-ed25519',
          );
        case 'down':
          throw SshUnavailableException('Connection refused');
        case 'odd':
          throw StateError('boom');
      }
      return _added(probe);
    });
    final runner = RolloutRunner(pool: pool, log: _MemoryLog());
    final done = finals(await runAll(runner, [
      _host('nokey'),
      _host('mismatch'),
      _host('down'),
      _host('odd'),
    ]));
    expect(done['nokey']!.result, RolloutResult.failed);
    expect(done['nokey']!.errorExcerpt, KeyMissingFailure.missingCopy);
    expect(done['mismatch']!.result, RolloutResult.failed);
    expect(done['mismatch']!.errorExcerpt, 'Host key changed');
    expect(done['down']!.result, RolloutResult.unreachable);
    expect(done['down']!.errorExcerpt, 'Connection refused');
    expect(done['odd']!.result, RolloutResult.failed);
    expect(done['odd']!.errorExcerpt, 'StateError');
  });

  test('event rows are written, with a sanitized stderr excerpt', () async {
    final noisy = 'grep: $keyLine\nPermission denied ${'x' * 300}';
    final pool = _FakePool(repo, (host, probe) async {
      if (host.id == 'ro-file') {
        return probe.parse('KELOLA_RESULT=not_writable\n', noisy, 14);
      }
      if (host.id == 'quiet') {
        return probe.parse('', '', 12);
      }
      return probe.parse('KELOLA_RESULT=already_present\n', '', 0);
    });
    final log = HandoffEventLog(db);
    final runner = RolloutRunner(pool: pool, log: log);
    final done = finals(await runAll(runner, [
      _host('ro-file'),
      _host('quiet'),
      _host('ok'),
      _host('ro', readOnly: true),
    ]));
    expect(done['ro-file']!.result, RolloutResult.notWritable);
    expect(done['quiet']!.result, RolloutResult.failed);
    expect(done['ok']!.result, RolloutResult.alreadyPresent);

    final rows = await log.list();
    expect(rows, hasLength(4));
    final byHost = {for (final r in rows) r.hostId: r};
    for (final r in rows) {
      expect(r.role, 'old');
      expect(r.action, 'rollout');
      expect(r.peerLabel, 'Pixel 9');
      expect(r.peerKeyFp, 'SHA256:new');
      // Drift hands DateTime back in local time; the instant is what counts.
      expect(DateTime.now().difference(r.timestampUtc).inMinutes, lessThan(5));
    }
    expect(byHost['ro-file']!.result, 'notWritable');
    final excerpt = byHost['ro-file']!.errorExcerpt!;
    expect(excerpt.length, lessThanOrEqualTo(kHandoffExcerptMax));
    expect(excerpt, startsWith('grep: <key> Permission denied'));
    expect(excerpt.contains(keyBlob), isFalse);
    expect(excerpt.contains('\n'), isFalse);
    expect(done['ro-file']!.errorExcerpt, excerpt);
    expect(byHost['quiet']!.errorExcerpt, 'exit 12');
    expect(byHost['ok']!.result, 'alreadyPresent');
    expect(byHost['ok']!.errorExcerpt, isNull);
    expect(byHost['ro']!.result, 'readOnlyHost');
  });

  test('a bad key line throws before anything runs; run is single use',
      () async {
    final pool = _FakePool(repo, (host, probe) async => _added(probe));
    final runner = RolloutRunner(pool: pool, log: _MemoryLog());
    expect(
      () => runner.run(
        hosts: [_host('h0')],
        keyLine: '$keyPart\nssh-ed25519 AAAA evil',
        peerLabel: 'x',
        peerKeyFp: 'SHA256:x',
      ),
      throwsArgumentError,
    );
    expect(pool.calls, isEmpty);
    await runAll(runner, [_host('h0')]);
    expect(() => runAll(runner, [_host('h1')]), throwsStateError);
    expect(() => RolloutRunner(pool: pool, log: _MemoryLog(), maxParallel: 0),
        throwsArgumentError);
  });

  group('handoffErrorExcerpt', () {
    test('masks known secrets and long base64, one line, capped', () {
      final s = handoffErrorExcerpt(
        'a\r\n\tb $keyPart c ${'Q' * 60} ${'y' * 400}',
        secrets: [keyPart],
      )!;
      expect(s, startsWith('a b <key> c <key> '));
      expect(s.runes.length, lessThanOrEqualTo(kHandoffExcerptMax));
      expect(s.contains(keyBlob), isFalse);
    });

    test('empty or blank is null', () {
      expect(handoffErrorExcerpt(null), isNull);
      expect(handoffErrorExcerpt(' \n\t '), isNull);
    });
  });

  test('event log refuses an unknown role or action', () async {
    final log = HandoffEventLog(db);
    expect(
      () => log.record(
        role: 'admin',
        peerLabel: 'x',
        peerKeyFp: 'SHA256:x',
        action: 'rollout',
        result: 'added',
      ),
      throwsArgumentError,
    );
    expect(
      () => log.record(
        role: 'old',
        peerLabel: 'x',
        peerKeyFp: 'SHA256:x',
        action: 'wipe',
        result: 'added',
      ),
      throwsArgumentError,
    );
    expect(await log.list(), isEmpty);
  });
}
