import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrint;
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_import.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';
import 'package:kelola/domain/probes/probe.dart';

/// Where one host is in a revoke run.
enum RevokeState { queued, running, done }

/// One update for one host. [result] and [errorExcerpt] are set only when
/// [state] is [RevokeState.done].
class RevokeProgress {
  const RevokeProgress({
    required this.hostId,
    required this.state,
    this.result,
    this.errorExcerpt,
    this.mismatch,
  });

  final String hostId;
  final RevokeState state;
  final RevokeResult? result;
  final String? errorExcerpt;

  /// For [RevokeResult.hostKeyMismatch]: the pinned and seen keys, for the
  /// existing Host key changed screen. Never accepted automatically.
  final HostKeyMismatchException? mismatch;

  @override
  String toString() =>
      'RevokeProgress($hostId, ${state.name}, ${result?.name}, $errorExcerpt)';
}

/// The revoke probe, keeping what the pool hands to [parse] so the runner
/// can log a stderr excerpt. Command and stdin stay the production ones.
class _RevokeProbe extends HandoffRevokeProbe {
  _RevokeProbe(super.oldKeyPart, super.newKeyPart);

  String? stderr;
  int? exitCode;

  @override
  RevokeResult parse(String stdout, String stderr, int exitCode) {
    this.stderr = stderr;
    this.exitCode = exitCode;
    return super.parse(stdout, stderr, exitCode);
  }
}

/// New phone (M60.2 §3.11): removes the old phone's key from each given
/// host, at most [kHandoffVerifyParallel] at a time, through
/// [SshSessionPool.execute] (host scope) with both key parts on stdin.
/// Read-only hosts are never sent. Each finished host writes one `revoke`
/// row to `handoff_events`.
///
/// The runner does not decide who may be revoked: the verified-host check,
/// the typed label and the presence prompt live in `NewPhoneImport.revoke`,
/// the only caller.
class RevokeRunner {
  RevokeRunner({
    required SshSessionPool pool,
    required HandoffEventLog log,
    int maxParallel = kHandoffVerifyParallel,
  }) : _pool = pool,
       _log = log,
       _maxParallel = maxParallel {
    if (maxParallel < 1 || maxParallel > kHandoffVerifyParallel) {
      throw ArgumentError.value(maxParallel, 'maxParallel');
    }
  }

  final SshSessionPool _pool;
  final HandoffEventLog _log;
  final int _maxParallel;

  /// Throws [ArgumentError] at once unless both are allowed key parts that
  /// differ. [peerLabel] and [peerKeyFp] name the old phone in the event
  /// rows. The stream ends after every host is done.
  Stream<RevokeProgress> revoke({
    required List<Host> hosts,
    required String oldKeyPart,
    required String newKeyPart,
    required String peerLabel,
    required String peerKeyFp,
  }) {
    handoffRevokeStdin(oldKeyPart, newKeyPart);
    final secrets = [
      oldKeyPart,
      newKeyPart,
      ...oldKeyPart.split(' ').skip(1),
      ...newKeyPart.split(' ').skip(1),
    ];
    // Cancelling the subscription (the screen closed) stops new starts; a
    // host already running finishes.
    var cancelled = false;
    final out = StreamController<RevokeProgress>(
      onCancel: () => cancelled = true,
    );

    Future<void> finish(
      Host host,
      RevokeResult result,
      String? excerpt, [
      HostKeyMismatchException? mismatch,
    ]) async {
      final safe = handoffErrorExcerpt(excerpt, secrets: secrets);
      try {
        await _log.record(
          role: 'new',
          peerLabel: peerLabel,
          peerKeyFp: peerKeyFp,
          hostId: host.id,
          action: 'revoke',
          result: result.name,
          errorExcerpt: safe,
        );
      } catch (e) {
        // A failed local insert must not hide the host's result.
        debugPrint('handoff event log write failed: ${e.runtimeType}');
      }
      if (!out.isClosed) {
        out.add(
          RevokeProgress(
            hostId: host.id,
            state: RevokeState.done,
            result: result,
            errorExcerpt: safe,
            mismatch: mismatch,
          ),
        );
      }
    }

    Future<void> drive() async {
      final queue = <Host>[];
      final readOnly = <Future<void>>[];
      for (final h in hosts) {
        out.add(RevokeProgress(hostId: h.id, state: RevokeState.queued));
      }
      for (final h in hosts) {
        if (h.readOnly) {
          readOnly.add(finish(h, RevokeResult.readOnlyHost, 'Read-only host'));
        } else {
          queue.add(h);
        }
      }
      var next = 0;
      Future<void> worker() async {
        while (!cancelled && next < queue.length) {
          final host = queue[next++];
          out.add(RevokeProgress(hostId: host.id, state: RevokeState.running));
          final (result, excerpt, mismatch) = await _runOne(
            host,
            oldKeyPart,
            newKeyPart,
          );
          await finish(host, result, excerpt, mismatch);
        }
      }

      await Future.wait([
        for (var i = 0; i < _maxParallel && i < queue.length; i++) worker(),
        ...readOnly,
      ]);
    }

    drive()
        .catchError((Object e, StackTrace st) => out.addError(e, st))
        .whenComplete(out.close);
    return out.stream;
  }

  Future<(RevokeResult, String?, HostKeyMismatchException?)> _runOne(
    Host host,
    String oldKeyPart,
    String newKeyPart,
  ) async {
    final probe = _RevokeProbe(oldKeyPart, newKeyPart);
    try {
      final result = await _pool.execute(
        host,
        probe,
        stdinBytes: probe.stdinBytes,
      );
      if (result == RevokeResult.revoked || result == RevokeResult.notPresent) {
        return (result, null, null);
      }
      final err = probe.stderr?.trim() ?? '';
      return (result, err.isNotEmpty ? err : 'exit ${probe.exitCode}', null);
    } on ReadOnlyViolation {
      return (RevokeResult.readOnlyHost, 'Read-only host', null);
    } on ProbeTimeoutException catch (e) {
      return (RevokeResult.unreachable, e.message, null);
    } on SshUnavailableException catch (e) {
      return (RevokeResult.unreachable, e.message, null);
    } on SocketException catch (e) {
      return (RevokeResult.unreachable, e.message, null);
    } on TimeoutException {
      return (RevokeResult.unreachable, 'Timed out', null);
    } on HostKeyMismatchException catch (e) {
      return (RevokeResult.hostKeyMismatch, 'Host key changed', e);
    } on KelolaException catch (e) {
      return (RevokeResult.failed, e.message, null);
    } catch (e) {
      return (RevokeResult.failed, auditErrorLabel(e), null);
    }
  }
}
