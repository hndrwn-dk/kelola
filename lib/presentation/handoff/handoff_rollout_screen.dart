import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/handoff/handoff_share.dart';
import 'package:kelola/data/handoff/rollout_runner.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/old_phone_handoff.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// M60.2 old phone, steps 10 to 12: add the key to each host (at most four
/// at a time), then seal the file and hand it to the share sheet. The old
/// phone can only say the line is in the file: nothing here is "verified".
class HandoffRolloutScreen extends ConsumerStatefulWidget {
  const HandoffRolloutScreen({
    super.key,
    required this.run,
    required this.hosts,
    required this.ownBlob,
    required this.oldLabel,
  });

  final OldPhoneHandoff run;
  final List<Host> hosts;
  final Uint8List ownBlob;
  final String oldLabel;

  @override
  ConsumerState<HandoffRolloutScreen> createState() =>
      _HandoffRolloutScreenState();
}

class _HandoffRolloutScreenState extends ConsumerState<HandoffRolloutScreen> {
  RolloutRunner? _runner;
  StreamSubscription<RolloutProgress>? _sub;
  final Map<String, RolloutProgress> _progress = {};
  bool _running = true;
  bool _cancelling = false;
  String? _keyLine;
  String? _error;
  bool _sending = false;
  String? _sendNote;
  bool _sendFailed = false;

  /// Code of the last sealed file; the new phone shows it before importing.
  String? _fileCode;

  @override
  void initState() {
    super.initState();
    try {
      _keyLine = widget.run.keyLine();
      final runner = ref.read(handoffRolloutRunnerProvider)();
      _runner = runner;
      _sub = widget.run
          .startRollout(runner, widget.hosts)
          .listen(
            (p) => setState(() => _progress[p.hostId] = p),
            onError: (Object _) => setState(
              () => _error =
                  'The rollout stopped. Hosts not listed as done '
                  'were not changed.',
            ),
            onDone: () => setState(() => _running = false),
          );
    } on StateError {
      _running = false;
      _error = 'Check the code with the new phone first.';
    }
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  void _cancel() {
    _runner?.cancel();
    setState(() => _cancelling = true);
  }

  Map<String, RolloutResult> get _results => {
    for (final e in _progress.entries)
      if (e.value.result != null) e.key: e.value.result!,
  };

  Future<void> _send() async {
    setState(() {
      _sending = true;
      _sendNote = null;
      _sendFailed = false;
      _fileCode = null;
    });
    final s = widget.run.requireConfirmed();
    final log = ref.read(handoffEventLogProvider);
    final now = ref.read(handoffClockProvider)();
    var result = OldPhoneEventResult.failed;
    String? excerpt;
    try {
      final vault = ref.read(vaultStoreProvider);
      final sealed = await sealBundleForNewPhone(
        run: widget.run,
        records: await vault.localRecords(),
        deviceId: await vault.deviceId(),
        ownBlob: widget.ownBlob,
        oldLabel: widget.oldLabel,
        rollout: _results,
        appVersion: ref.read(appVersionProvider),
        now: now,
      );
      if (mounted) {
        setState(() => _fileCode = sealed.fileCode);
      }
      final outcome = await ref
          .read(handoffFileSharerProvider)
          .share(
            fileName: handoffFileName(widget.oldLabel, now.toLocal()),
            contents: sealed.file,
          );
      result = outcome == HandoffShareOutcome.shared
          ? OldPhoneEventResult.shared
          : OldPhoneEventResult.dismissed;
    } catch (e) {
      excerpt = e.runtimeType.toString();
    }
    try {
      await log.record(
        role: 'old',
        peerLabel: s.label,
        peerKeyFp: s.fingerprint,
        action: 'bundle',
        result: result.name,
        errorExcerpt: excerpt,
      );
    } catch (e) {
      // The share already happened or failed; the log is a local record.
      // Only the type is printed.
      debugPrint('handoff event log write failed: ${e.runtimeType}');
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _sending = false;
      _sendFailed = result == OldPhoneEventResult.failed;
      _sendNote = switch (result) {
        OldPhoneEventResult.shared =>
          'Sent. On the new phone, open the file with Kelola.',
        OldPhoneEventResult.dismissed =>
          'Not sent. Tap Send to new phone to try again.',
        _ => 'Could not make the file. Try again.',
      };
    });
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Key line copied')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final results = _results;
    final counts = <RolloutResult, int>{};
    for (final r in results.values) {
      counts[r] = (counts[r] ?? 0) + 1;
    }
    final added =
        (counts[RolloutResult.added] ?? 0) +
        (counts[RolloutResult.alreadyPresent] ?? 0);
    final manual = results.values.where(rolloutNeedsManualSetup).length;
    final skipped = counts[RolloutResult.skipped] ?? 0;
    return PopScope(
      canPop: !_running,
      child: KelolaPage(
        title: 'Adding the new key',
        busy: _running || _sending,
        body: ListView(
          padding: kelolaScrollPadding(context, left: 16, top: 12, right: 16),
          children: [
            if (_error != null) ...[
              KelolaError(message: _error!),
              const SizedBox(height: 12),
            ],
            Text(
              _running
                  ? 'Adding the key for ${widget.run.scanned?.label ?? ''}'
                  : 'Done',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 4),
            Text(
              'The new phone checks each host with a real login when it '
              'opens the file.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            if (!_running && _error == null) ...[
              const SizedBox(height: 12),
              Text(
                [
                  'Key added: $added',
                  'Needs manual setup: $manual',
                  if (skipped > 0) 'Skipped: $skipped',
                ].join(' · '),
                style: KelolaType.body(color: c.text, size: 13),
              ),
            ],
            const SizedBox(height: 12),
            for (final h in widget.hosts) ...[
              _RolloutRow(
                host: h,
                progress: _progress[h.id],
                keyLine: _keyLine,
                onCopy: _copy,
              ),
              const SizedBox(height: 6),
            ],
            const SizedBox(height: 12),
            if (_running)
              OutlinedButton(
                onPressed: _cancelling ? null : _cancel,
                child: Text(_cancelling ? 'Cancelling' : 'Cancel'),
              )
            else if (_error == null) ...[
              KelolaPrimaryButton(
                label: 'Send to new phone',
                onTap: _sending ? null : _send,
              ),
              const SizedBox(height: 6),
              Text(
                'Sends your host list, sealed so only the new phone can open '
                'it. No private keys or passwords are in it.',
                style: KelolaType.body(color: c.dim, size: 12),
              ),
              if (_fileCode != null) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'File code',
                      style: KelolaType.body(color: c.muted, size: 13),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        _fileCode!,
                        style: KelolaType.mono(
                          color: c.text,
                          size: 16,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Your new phone will show this code before it imports. '
                  'Only import if they match.',
                  style: KelolaType.body(color: c.muted, size: 12),
                ),
              ],
              if (_sendNote != null) ...[
                const SizedBox(height: 10),
                if (_sendFailed)
                  KelolaError(message: _sendNote!)
                else
                  Text(
                    _sendNote!,
                    style: KelolaType.body(color: c.muted, size: 13),
                  ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _RolloutRow extends StatelessWidget {
  const _RolloutRow({
    required this.host,
    required this.progress,
    required this.keyLine,
    required this.onCopy,
  });

  final Host host;
  final RolloutProgress? progress;
  final String? keyLine;
  final ValueChanged<String> onCopy;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final p = progress;
    final result = p?.result;
    final manual = result != null && rolloutNeedsManualSetup(result);
    final HealthStatus status;
    final String pill;
    if (result == null) {
      status = HealthStatus.unknown;
      pill = p?.state == RolloutState.running ? 'Working' : 'Waiting';
    } else {
      status = switch (result) {
        RolloutResult.added ||
        RolloutResult.alreadyPresent => HealthStatus.healthy,
        RolloutResult.skipped => HealthStatus.unknown,
        _ => HealthStatus.warning,
      };
      pill = rolloutResultCopy(result);
    }
    final line = keyLine;
    return ServiceRow(
      key: ValueKey('handoff-rollout-${host.id}'),
      risk: RiskLevel.mutate,
      status: status,
      name: host.alias,
      meta: '${host.username}@${host.address}:${host.port}',
      detail: manual ? p?.errorExcerpt : null,
      pillText: pill,
      pillStatus: status,
      footer: manual && line != null
          ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add this line to ~/.ssh/authorized_keys on the host:',
                    style: KelolaType.body(color: c.muted, size: 12),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    line,
                    style: KelolaType.mono(color: c.text, size: 10.5),
                  ),
                  KelolaTextAction(
                    label: 'Copy key line',
                    accent: true,
                    onPressed: () => onCopy(line),
                  ),
                ],
              ),
            )
          : null,
    );
  }
}
