import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/probes/probe.dart';

/// Where one host is in a rollout.
enum RolloutState { queued, running, done }

/// One update for one host. [result] and [errorExcerpt] are set only when
/// [state] is [RolloutState.done].
class RolloutProgress {
  const RolloutProgress({
    required this.hostId,
    required this.state,
    this.result,
    this.errorExcerpt,
  });

  final String hostId;
  final RolloutState state;
  final RolloutResult? result;
  final String? errorExcerpt;

  @override
  String toString() =>
      'RolloutProgress($hostId, ${state.name}, ${result?.name}, $errorExcerpt)';
}

/// Copy for a pinned host key that no longer matches.
const String kRolloutHostKeyChanged = 'Host key changed';

/// The rollout probe, keeping what the pool hands to [parse] so the runner
/// can log a stderr excerpt. The command and the stdin stay the production
/// ones from [HandoffRolloutProbe].
class _RolloutProbe extends HandoffRolloutProbe {
  _RolloutProbe(super.keyLine);

  String? stderr;
  int? exitCode;

  @override
  RolloutResult parse(String stdout, String stderr, int exitCode) {
    this.stderr = stderr;
    this.exitCode = exitCode;
    return super.parse(stdout, stderr, exitCode);
  }
}

/// Old phone (M60.2 §3.7): adds the new phone's key line to each selected
/// host, at most [maxParallel] at a time. Every host goes through
/// [SshSessionPool.execute] with the key on stdin; read-only hosts are never
/// sent. [cancel] stops new starts: queued hosts end as
/// [RolloutResult.skipped] and hosts already running finish (the probe's
/// 20 s timeout is the pool's job). Each finished host writes one
/// `handoff_events` row. Single use: call [run] once.
class RolloutRunner {
  RolloutRunner({
    required SshSessionPool pool,
    required HandoffEventLog log,
    int maxParallel = 4,
  })  : _pool = pool,
        _log = log,
        _maxParallel = maxParallel {
    if (maxParallel < 1) {
      throw ArgumentError.value(maxParallel, 'maxParallel');
    }
  }

  final SshSessionPool _pool;
  final HandoffEventLog _log;
  final int _maxParallel;

  bool _started = false;
  bool _cancelled = false;
  void Function()? _skipQueued;

  bool get isCancelled => _cancelled;

  /// Throws [ArgumentError] at once unless [keyLine] comes from
  /// [handoffKeyLine]. The stream ends after every host is done.
  Stream<RolloutProgress> run({
    required List<Host> hosts,
    required String keyLine,
    required String peerLabel,
    required String peerKeyFp,
  }) {
    if (_started) {
      throw StateError('RolloutRunner.run is single use');
    }
    handoffRolloutStdin(keyLine);
    _started = true;
    final out = StreamController<RolloutProgress>();
    final keyPart = keyLine.split(' ').take(2).join(' ');
    final secrets = [keyLine, keyPart, keyLine.split(' ')[1]];

    Future<void> finish(Host host, RolloutResult result, String? excerpt) async {
      final safe = handoffErrorExcerpt(excerpt, secrets: secrets);
      try {
        await _log.record(
          role: 'old',
          peerLabel: peerLabel,
          peerKeyFp: peerKeyFp,
          hostId: host.id,
          action: 'rollout',
          result: result.name,
          errorExcerpt: safe,
        );
      } catch (e) {
        // The log is a local record; a failed insert must not hide the
        // host's result from the progress screen. Only the type is printed.
        debugPrint('handoff event log write failed: ${e.runtimeType}');
      }
      out.add(RolloutProgress(
        hostId: host.id,
        state: RolloutState.done,
        result: result,
        errorExcerpt: safe,
      ));
    }

    Future<void> drive() async {
      final pending = <Future<void>>[];
      final queue = <Host>[];
      for (final h in hosts) {
        out.add(RolloutProgress(hostId: h.id, state: RolloutState.queued));
      }
      for (final h in hosts) {
        if (h.readOnly) {
          pending.add(finish(
            h,
            RolloutResult.readOnlyHost,
            'Read-only host: add the key by hand',
          ));
        } else {
          queue.add(h);
        }
      }
      var next = 0;
      _skipQueued = () {
        while (next < queue.length) {
          pending.add(finish(queue[next++], RolloutResult.skipped, null));
        }
      };
      if (_cancelled) {
        _skipQueued!();
      }

      Future<void> worker() async {
        while (!_cancelled && next < queue.length) {
          final host = queue[next++];
          out.add(RolloutProgress(hostId: host.id, state: RolloutState.running));
          final (result, excerpt) = await _runOne(host, keyLine);
          await finish(host, result, excerpt);
        }
      }

      final workers = [
        for (var i = 0; i < _maxParallel && i < queue.length; i++) worker(),
      ];
      await Future.wait(workers);
      await Future.wait(pending);
    }

    drive().catchError((Object e, StackTrace st) {
      out.addError(e, st);
    }).whenComplete(out.close);
    return out.stream;
  }

  /// Stops new starts. Queued hosts end as skipped; running ones finish.
  void cancel() {
    if (_cancelled) {
      return;
    }
    _cancelled = true;
    _skipQueued?.call();
  }

  Future<(RolloutResult, String?)> _runOne(Host host, String keyLine) async {
    final probe = _RolloutProbe(keyLine);
    try {
      final result = await _pool.execute(
        host,
        probe,
        stdinBytes: probe.stdinBytes,
      );
      if (result == RolloutResult.added ||
          result == RolloutResult.alreadyPresent) {
        return (result, null);
      }
      final err = probe.stderr?.trim() ?? '';
      return (result, err.isNotEmpty ? err : 'exit ${probe.exitCode}');
    } on ReadOnlyViolation {
      return (RolloutResult.readOnlyHost, 'Read-only host: add the key by hand');
    } on ProbeTimeoutException catch (e) {
      return (RolloutResult.unreachable, e.message);
    } on SshUnavailableException catch (e) {
      return (RolloutResult.unreachable, e.message);
    } on SocketException catch (e) {
      return (RolloutResult.unreachable, e.message);
    } on TimeoutException {
      return (RolloutResult.unreachable, 'Timed out');
    } on KeyMissingFailure catch (e) {
      return (RolloutResult.failed, e.message);
    } on HostKeyMismatchException {
      return (RolloutResult.failed, kRolloutHostKeyChanged);
    } on KelolaException catch (e) {
      return (RolloutResult.failed, e.message);
    } catch (e) {
      return (RolloutResult.failed, auditErrorLabel(e));
    }
  }
}
