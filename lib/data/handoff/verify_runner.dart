import 'dart:async';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:kelola/data/handoff/handoff_event_log.dart';
import 'package:kelola/data/ssh/host_key_policy.dart';
import 'package:kelola/data/ssh/session_pool.dart';
import 'package:kelola/data/ssh/ssh_error_text.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_import.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/probes/handoff_probes.dart';

/// Where one host is in a verify run.
enum VerifyState { queued, running, done }

/// One update for one host. [result], [errorExcerpt] and [mismatch] are set
/// only when [state] is [VerifyState.done].
class VerifyProgress {
  const VerifyProgress({
    required this.hostId,
    required this.state,
    this.result,
    this.errorExcerpt,
    this.mismatch,
  });

  final String hostId;
  final VerifyState state;
  final VerifyResult? result;
  final String? errorExcerpt;

  /// For [VerifyResult.hostKeyMismatch]: the pinned and seen keys, for the
  /// existing Host key changed screen. Never accepted automatically.
  final HostKeyMismatchException? mismatch;

  @override
  String toString() =>
      'VerifyProgress($hostId, ${state.name}, ${result?.name}, $errorExcerpt)';
}

/// New phone (M60.2 §3.10): a real login with this phone's key to each host,
/// at most [kHandoffVerifyParallel] at a time. Every host goes through
/// [SshSessionPool.verifyFreshKeyAuth], which drops any pooled client first,
/// so an older session can never count as proof. The probe runs `true`
/// (read risk), so read-only hosts are checked too. Each finished host
/// writes one `verify` row to `handoff_events`. "Needs manual setup"
/// ([VerifyResult.authFailed]) is only an auth failure or a missing key.
class VerifyRunner {
  VerifyRunner({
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

  /// [peerLabel] and [peerKeyFp] name the old phone in the event rows.
  /// [onUnknownHostKey] handles a host with no pin on this phone (the TOFU
  /// screen); a pinned key that changed is never offered there.
  Stream<VerifyProgress> check({
    required List<Host> hosts,
    required String peerLabel,
    required String peerKeyFp,
    UnknownHostKeyHandler? onUnknownHostKey,
  }) {
    // Cancelling the subscription (the screen closed) stops new logins; a
    // login already running may finish.
    var cancelled = false;
    final out = StreamController<VerifyProgress>(
      onCancel: () => cancelled = true,
    );

    Future<void> finish(
      Host host,
      VerifyResult result,
      String? excerpt,
      HostKeyMismatchException? mismatch,
    ) async {
      final safe = handoffErrorExcerpt(excerpt);
      try {
        await _log.record(
          role: 'new',
          peerLabel: peerLabel,
          peerKeyFp: peerKeyFp,
          hostId: host.id,
          action: 'verify',
          result: result.name,
          errorExcerpt: safe,
        );
      } catch (e) {
        // A failed local insert must not hide the host's result.
        debugPrint('handoff event log write failed: ${e.runtimeType}');
      }
      out.add(
        VerifyProgress(
          hostId: host.id,
          state: VerifyState.done,
          result: result,
          errorExcerpt: safe,
          mismatch: mismatch,
        ),
      );
    }

    Future<void> drive() async {
      for (final h in hosts) {
        out.add(VerifyProgress(hostId: h.id, state: VerifyState.queued));
      }
      var next = 0;
      Future<void> worker() async {
        while (!cancelled && next < hosts.length) {
          final host = hosts[next++];
          out.add(VerifyProgress(hostId: host.id, state: VerifyState.running));
          final (result, excerpt, mismatch) = await _verifyOne(
            host,
            onUnknownHostKey,
          );
          await finish(host, result, excerpt, mismatch);
        }
      }

      await Future.wait([
        for (var i = 0; i < _maxParallel && i < hosts.length; i++) worker(),
      ]);
    }

    drive()
        .catchError((Object e, StackTrace st) => out.addError(e, st))
        .whenComplete(out.close);
    return out.stream;
  }

  Future<(VerifyResult, String?, HostKeyMismatchException?)> _verifyOne(
    Host host,
    UnknownHostKeyHandler? onUnknownHostKey,
  ) async {
    try {
      final result = await _pool.verifyFreshKeyAuth(
        host,
        const HandoffVerifyProbe(),
        onUnknownHostKey: onUnknownHostKey,
      );
      if (result == VerifyResult.verified) {
        return (VerifyResult.verified, null, null);
      }
      // The login worked but `true` exited non-zero (forced command,
      // restricted shell): not an auth problem, so Retry, not manual setup.
      return (
        VerifyResult.unreachable,
        'Logged in, but the check command did not succeed',
        null,
      );
    } on HostKeyMismatchException catch (e) {
      return (VerifyResult.hostKeyMismatch, 'Host key changed', e);
    } on SSHAuthFailError catch (e) {
      return (VerifyResult.authFailed, e.message, null);
    } on KeyMissingFailure catch (e) {
      return (VerifyResult.authFailed, e.message, null);
    } on ProbeTimeoutException catch (e) {
      return (VerifyResult.unreachable, e.message, null);
    } on SshUnavailableException catch (e) {
      return (VerifyResult.unreachable, e.message, null);
    } on SocketException catch (e) {
      return (VerifyResult.unreachable, e.message, null);
    } on TimeoutException {
      return (VerifyResult.unreachable, 'Timed out', null);
    } catch (e) {
      // Anything else (a declined host key, a dropped connection): no
      // verdict on the key, so retry later rather than a made-up status.
      return (VerifyResult.unreachable, auditErrorLabel(e), null);
    }
  }
}
