import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/data/handoff/revoke_runner.dart';
import 'package:kelola/data/handoff/verify_runner.dart';
import 'package:kelola/data/ssh/openssh_ecdsa.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/handoff/handoff_import.dart';
import 'package:kelola/domain/handoff/handoff_results.dart';
import 'package:kelola/domain/handoff/handoff_scripts.dart';
import 'package:kelola/domain/hosts/host.dart';
import 'package:kelola/domain/vault/vault.dart';
import 'package:kelola/domain/vault/vault_backup.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/new_phone_import.dart';
import 'package:kelola/presentation/handoff/old_phone_handoff.dart'
    show ownKeyPartOf, rolloutResultCopy;
import 'package:kelola/presentation/handoff_routes.dart';
import 'package:kelola/presentation/screens/host_key_mismatch_screen.dart';
import 'package:kelola/presentation/ssh_host_key_flow.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// M60.2 new phone, steps 13 to 15: the file from the old phone. It opens
/// with the live setup session, shows the file code to compare, then a
/// preview; Import merges it and every host gets a real login with this
/// phone's key. Opened by the share sheet / Open with (the bytes are already
/// in memory) or by Import file on the QR screen. Nothing is imported
/// without the user, and leaving the screen drops the decrypted file.
class HandoffImportScreen extends ConsumerStatefulWidget {
  const HandoffImportScreen({super.key, required this.file});

  final IncomingHandoffFile file;

  static Route<void> route(IncomingHandoffFile file) =>
      MaterialPageRoute<void>(builder: (_) => HandoffImportScreen(file: file));

  @override
  ConsumerState<HandoffImportScreen> createState() =>
      _HandoffImportScreenState();
}

class _HandoffImportScreenState extends ConsumerState<HandoffImportScreen> {
  late final NewPhoneImport _import;
  bool _busy = true;
  HandoffOpenError? _error;
  bool _rejected = false;
  VaultImportPlan? _plan;
  String? _importError;
  String? _ownKeyPart;
  final Map<String, VerifyProgress> _progress = {};
  final List<StreamSubscription<Object?>> _subs = [];

  /// Revoke: verified hosts start selected; the user can leave some out.
  final Set<String> _revokeUnpicked = {};
  final Map<String, RevokeProgress> _revokeProgress = {};

  /// Writing the import failed after the session was used up: this file
  /// can't be imported again.
  bool _importDead = false;

  /// Host-key prompts for hosts with no pin run one at a time.
  Future<void> _tofuQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    _import = NewPhoneImport(
      sessions: ref.read(handoffSessionStoreProvider),
      vault: ref.read(vaultStoreProvider),
      hosts: ref.read(hostRepositoryProvider),
      log: ref.read(handoffEventLogProvider),
      now: ref.read(handoffClockProvider),
    );
    unawaited(_open());
  }

  @override
  void dispose() {
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    _import.discard();
    widget.file.wipe();
    super.dispose();
  }

  Future<void> _open() async {
    HandoffOpenError? error;
    try {
      final device = await ref.read(hostRepositoryProvider).loadDeviceKey();
      String? fp;
      if (device != null) {
        final blob = base64Decode(device.blobB64);
        fp = OpensshEcdsaP256.fingerprintSha256(blob);
        _ownKeyPart = ownKeyPartOf(blob);
      }
      error = await _import.open(widget.file, ownKeyFp: fp);
    } catch (_) {
      // Storage or platform errors can carry details: plain copy only.
      error = HandoffOpenError.unreadable;
    }
    // The decrypted records are held by the controller; the raw file is not
    // needed again.
    widget.file.wipe();
    if (!mounted) {
      return;
    }
    setState(() {
      _error = error;
      _busy = false;
    });
  }

  /// [code] is the code the button's screen showed, so a stale screen
  /// cannot confirm another file.
  Future<void> _codesMatch(String code) async {
    setState(() => _busy = true);
    try {
      _import.confirmCodesMatch(code);
      final plan = await _import.preview();
      if (mounted) {
        setState(() => _plan = plan);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _importError = 'Could not read this file. Try again.');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _codesDiffer() async {
    setState(() => _busy = true);
    await _import.rejectCodes();
    if (mounted) {
      setState(() {
        _rejected = true;
        _plan = null;
        _busy = false;
      });
    }
  }

  Future<void> _doImport() async {
    setState(() {
      _busy = true;
      _importError = null;
    });
    final List<HandoffImportedHost> hosts;
    try {
      hosts = await _import.importNow();
    } on HandoffSessionGone {
      if (mounted) {
        setState(() {
          _busy = false;
          _plan = null;
          _error = HandoffOpenError.notForSession;
        });
      }
      return;
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          // applyPlan runs in one transaction; only reading the host list
          // back can fail after it.
          if (_import.imported) {
            _importError =
                'Imported, but the host list could not be read. Reopen Kelola.';
          } else if (_import.sessionUsedUpWithoutImport) {
            _importDead = true;
            _importError = 'Could not import. Start a new setup on this phone.';
          } else {
            _importError = 'Could not import. Nothing was changed.';
          }
        });
      }
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() => _busy = false);
    await _check([
      for (final h in hosts)
        if (h.shouldVerify) h.host,
    ]);
  }

  /// Real key logins (at most four at once) through the verify runner.
  Future<void> _check(List<Host> hosts) async {
    if (hosts.isEmpty) {
      return;
    }
    setState(() {
      for (final h in hosts) {
        _progress[h.id] = VerifyProgress(
          hostId: h.id,
          state: VerifyState.queued,
        );
      }
    });
    // A file opened from another app can start Kelola on this screen, before
    // anything else has loaded the phone's key for the logins.
    try {
      await ref.read(enrollmentProvider.notifier).ensureKey();
    } catch (_) {
      // Each login below then fails and shows its own row.
    }
    if (!mounted) {
      return;
    }
    final runner = ref.read(handoffVerifyRunnerProvider)();
    final Stream<VerifyProgress> stream;
    try {
      stream = _import.verify(runner, hosts, onUnknownHostKey: _promptHostKey);
    } on HandoffVerifyBusy {
      // One run at a time keeps the four-login cap; the buttons come back
      // when it ends.
      setState(() {
        for (final h in hosts) {
          _progress.remove(h.id);
        }
      });
      return;
    }
    final sub = stream.listen(
      (p) {
        if (mounted) {
          setState(() => _progress[p.hostId] = p);
        }
      },
      onError: (Object _) {},
      onDone: () {
        if (mounted) {
          setState(() {});
        }
      },
    );
    _subs.add(sub);
  }

  /// A host this phone has no pin for: the usual first-connect screen, one
  /// at a time. Never throws (the SSH handshake waits on it).
  Future<bool> _promptHostKey(String hostId, String algorithm, String fp) {
    final done = Completer<bool>();
    final previous = _tofuQueue;
    _tofuQueue = done.future.then((_) {});
    () async {
      var ok = false;
      try {
        await previous;
        if (mounted) {
          ok = await promptUnknownHostKey(
            context,
            hostId: hostId,
            algorithm: algorithm,
            fingerprint: fp,
          );
        }
      } catch (_) {
        ok = false;
      }
      done.complete(ok);
    }();
    return done.future;
  }

  void _showMismatch(Host host, VerifyProgress p) =>
      _openMismatch(host, p.mismatch);

  void _openMismatch(Host host, HostKeyMismatchException? m) {
    if (m == null) {
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HostKeyMismatchScreen(
          hostAlias: host.alias,
          pinned: m.pinnedFingerprint,
          seen: m.seenFingerprint,
        ),
      ),
    );
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Key line copied')));
  }

  void _newSetup() {
    Navigator.of(context).pushReplacementNamed(newPhoneHandoffRoute);
  }

  String? _keyLine() {
    final part = _ownKeyPart;
    if (part == null) {
      return null;
    }
    try {
      return handoffKeyLine(
        part,
        _import.sessionLabel ?? 'phone',
        ref.read(handoffClockProvider)().toLocal(),
      );
    } on ArgumentError {
      return null;
    }
  }

  bool get _revoking =>
      _revokeProgress.values.any((p) => p.state != RevokeState.done);

  /// Verified hosts the revoke section lists, in import order.
  List<HandoffImportedHost> _revokeCandidates() => [
    for (final h in _import.importedHosts)
      if (_import.isVerified(h.host.id)) h,
  ];

  /// Not sent again once the old key is known to be gone.
  bool _revokeDone(String hostId) {
    final r = _import.revokeResults[hostId];
    return r == RevokeResult.revoked || r == RevokeResult.notPresent;
  }

  List<HandoffImportedHost> _revokePicked() => [
    for (final h in _revokeCandidates())
      if (!h.host.readOnly &&
          !_revokeUnpicked.contains(h.host.id) &&
          !_revokeDone(h.host.id) &&
          _import.revokeResults[h.host.id] != RevokeResult.hostKeyMismatch)
        h,
  ];

  /// Typed old label, then a fresh presence prompt (in the controller),
  /// then at most four hosts at once. Read-only hosts are never offered.
  Future<void> _confirmRevoke(List<Host> hosts) async {
    final info = _import.info;
    final own = _ownKeyPart;
    if (info == null || own == null || hosts.isEmpty || _revoking) {
      return;
    }
    final label = info.oldLabel;
    final names = hosts.map((h) => h.alias).join(', ');
    var confirmed = false;
    await showModalBottomSheet<void>(
      context: context,
      isDismissible: false,
      enableDrag: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => KelolaSheet(
        child: DestructiveConfirmSheet(
          title: hosts.length == 1
              ? "Remove the old phone's key from ${hosts.single.alias}?"
              : "Remove the old phone's key from ${hosts.length} hosts?",
          consequence:
              '$label will no longer log in to these hosts. This phone\'s '
              'key stays. A host is left as it is if this phone\'s key is '
              'not in its key file.',
          warning: '${info.oldKeyFp}\n$names',
          confirmToken: label,
          onConfirmed: () => confirmed = true,
        ),
      ),
    );
    if (!confirmed || !mounted) {
      return;
    }
    final Stream<RevokeProgress> stream;
    try {
      stream = await _import.revoke(
        ref.read(handoffRevokeRunnerProvider)(),
        [for (final h in hosts) h.id],
        confirmedToken: label,
        ownKeyPart: own,
        signer: ref.read(hardwareSignerProvider),
      );
    } on HandoffRevokeNotVerified {
      _snack('Only hosts checked in this session can be changed.');
      return;
    } on HandoffRevokeHostChanged {
      _snack(kHandoffHostChangedCopy);
      return;
    } on HandoffRevokeBusy {
      // A revoke is already running; its rows show the progress.
      return;
    } catch (_) {
      _snack('Not confirmed. Nothing was sent.');
      return;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      for (final h in hosts) {
        _revokeProgress[h.id] = RevokeProgress(
          hostId: h.id,
          state: RevokeState.queued,
        );
      }
    });
    final sub = stream.listen((p) {
      if (mounted) {
        setState(() => _revokeProgress[p.hostId] = p);
      }
    }, onError: (Object _) {});
    _subs.add(sub);
  }

  void _snack(String text) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// Imported, and a verified host still has the old key. The old key and
  /// the checks live only on this screen (the session is used up), so
  /// leaving ends the chance to remove it here.
  bool get _oldKeyStillOut {
    if (!_import.imported) {
      return false;
    }
    return _revokeCandidates().any(
      (h) => !h.host.readOnly && !_revokeDone(h.host.id),
    );
  }

  Future<void> _confirmLeave() async {
    final c = context.kc;
    final leave = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: c.surface,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(KelolaRadii.lg),
        ),
        side: BorderSide(color: c.line),
      ),
      builder: (ctx) => KelolaSheet(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                "The old phone's key is still on some hosts",
                style: KelolaType.display(color: c.text, size: 17),
              ),
              const SizedBox(height: 8),
              Text(
                "If you leave now, you can't remove the old phone's key here "
                "later. You'd have to remove it from each host by hand.",
                style: KelolaType.body(color: c.muted, size: 13),
              ),
              const SizedBox(height: 16),
              KelolaPrimaryButton(
                label: 'Stay',
                onTap: () => Navigator.pop(ctx, false),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Leave anyway'),
              ),
            ],
          ),
        ),
      ),
    );
    if (leave == true && mounted) {
      _leaving = true;
      Navigator.of(context).pop();
    }
  }

  /// Set by Leave anyway, so the second pop goes through.
  bool _leaving = false;

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return PopScope(
      canPop: _leaving || !_oldKeyStillOut,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          unawaited(_confirmLeave());
        }
      },
      child: _page(context, error),
    );
  }

  Widget _page(BuildContext context, HandoffOpenError? error) {
    return KelolaPage(
      title: 'File from your old phone',
      busy: _busy,
      body: ListView(
        padding: kelolaScrollPadding(context, left: 16, top: 16, right: 16),
        children: [
          if (error != null)
            ..._errorBody(context, error)
          else if (_rejected)
            ..._rejectedBody(context)
          else if (_import.imported)
            ..._resultBody(context)
          else if (_plan != null)
            ..._previewBody(context, _plan!)
          else if (_import.isOpen)
            ..._codeBody(context),
          if (_importError != null) ...[
            const SizedBox(height: 12),
            KelolaError(message: _importError!),
          ],
          if (_importDead) ...[
            const SizedBox(height: 12),
            KelolaPrimaryButton(label: 'Start a new setup', onTap: _newSetup),
          ],
        ],
      ),
    );
  }

  List<Widget> _errorBody(BuildContext context, HandoffOpenError error) {
    final c = context.kc;
    return [
      Text(
        handoffOpenErrorCopy(error),
        style: KelolaType.display(color: c.text, size: 16),
      ),
      if (error == HandoffOpenError.notForSession) ...[
        const SizedBox(height: 6),
        Text(
          'It may be for another setup, changed on the way, or older than '
          'the 60 minutes a setup lasts. Start a new setup on this phone, '
          'then send the file again from your old phone.',
          style: KelolaType.body(color: c.muted, size: 13),
        ),
      ],
      const SizedBox(height: 18),
      KelolaPrimaryButton(label: 'Start a new setup', onTap: _newSetup),
    ];
  }

  List<Widget> _rejectedBody(BuildContext context) {
    final c = context.kc;
    return [
      Text(
        'Nothing was imported',
        style: KelolaType.display(color: c.text, size: 16),
      ),
      const SizedBox(height: 6),
      Text(
        'The codes did not match, so this file was set aside. Send the file '
        'again from your old phone, or start a new setup on both phones.',
        style: KelolaType.body(color: c.muted, size: 13),
      ),
      const SizedBox(height: 18),
      KelolaPrimaryButton(label: 'Start a new setup', onTap: _newSetup),
    ];
  }

  List<Widget> _codeBody(BuildContext context) {
    final c = context.kc;
    final code = _import.fileCode ?? '';
    final from = _import.info?.oldLabel ?? _import.header?.fromLabel ?? '';
    return [
      const SectionSlab('File code'),
      const SizedBox(height: 4),
      Center(
        child: Text(
          code,
          style: KelolaType.mono(
            color: c.text,
            size: 26,
            weight: FontWeight.w500,
            letterSpacing: 1.5,
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(
        'Check this matches the file code on your old phone.',
        style: KelolaType.display(color: c.text, size: 16),
      ),
      const SizedBox(height: 6),
      Text(
        'Your old phone ($from) showed the code after it sealed the file. '
        'If they differ, someone else may have sent this file.',
        style: KelolaType.body(color: c.muted, size: 13),
      ),
      const SizedBox(height: 18),
      KelolaPrimaryButton(
        label: 'Codes match',
        onTap: _busy || code.isEmpty ? null : () => _codesMatch(code),
      ),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _busy ? null : _codesDiffer,
        child: const Text("They don't match"),
      ),
    ];
  }

  List<Widget> _previewBody(BuildContext context, VaultImportPlan plan) {
    final c = context.kc;
    final info = _import.info;
    String counts(String noun, VaultRecordKind kind) {
      final added = plan.addedOf(kind);
      final updated = plan.updatedOf(kind);
      return '$noun: $added new, $updated updated';
    }

    return [
      Text(
        'From ${info?.oldLabel ?? ''}',
        style: KelolaType.display(color: c.text, size: 16),
      ),
      const SizedBox(height: 4),
      Text(
        info?.oldKeyFp ?? '',
        style: KelolaType.mono(color: c.muted, size: 11),
      ),
      const SizedBox(height: 14),
      const SectionSlab('What arrives'),
      const SizedBox(height: 6),
      for (final line in [
        counts('Hosts', VaultRecordKind.host),
        counts('Host keys', VaultRecordKind.hostKey),
        counts('Snippets', VaultRecordKind.snippet),
        counts('Tunnels', VaultRecordKind.tunnel),
        if (plan.matchedHosts > 0)
          'Already on this phone (same address): ${plan.matchedHosts}',
      ]) ...[
        Text(line, style: KelolaType.body(color: c.text, size: 13)),
        const SizedBox(height: 4),
      ],
      const SizedBox(height: 6),
      Text(
        'Hosts you already have keep their key, jump host and read-only '
        'setting. Nothing on this phone is removed.',
        style: KelolaType.body(color: c.dim, size: 12),
      ),
      if (plan.pinConflicts.isNotEmpty) ...[
        const SizedBox(height: 14),
        const SectionSlab('Host key differs'),
        const SizedBox(height: 6),
        Text(
          'The old phone pinned another host key for these hosts. This phone '
          'keeps its own pin.',
          style: KelolaType.body(color: c.muted, size: 13),
        ),
        const SizedBox(height: 4),
        for (final conflict in plan.pinConflicts)
          Text(conflict.alias, style: KelolaType.mono(color: c.text, size: 13)),
      ],
      const SizedBox(height: 18),
      KelolaPrimaryButton(
        label: 'Import',
        onTap: _busy || _importDead || !_import.codesMatched ? null : _doImport,
      ),
    ];
  }

  List<Widget> _resultBody(BuildContext context) {
    final c = context.kc;
    final hosts = _import.importedHosts;
    final line = _keyLine();
    final verified = _import.verifiedHostIds.length;
    return [
      Text('Imported', style: KelolaType.display(color: c.text, size: 16)),
      const SizedBox(height: 4),
      Text(
        'Each host is checked with a real login using this phone\'s key. '
        'Only hosts that pass show Verified.',
        style: KelolaType.body(color: c.muted, size: 13),
      ),
      if (_oldKeyStillOut) ...[
        const SizedBox(height: 4),
        Text(
          'Remove the old key before you leave this screen.',
          style: KelolaType.body(color: c.amber, size: 13),
        ),
      ],
      const SizedBox(height: 8),
      Text(
        'Verified: $verified of ${hosts.length}',
        style: KelolaType.body(color: c.text, size: 13),
      ),
      const SizedBox(height: 12),
      for (final h in hosts) ...[
        _VerifyRow(
          imported: h,
          progress: _progress[h.host.id],
          verified: _import.isVerified(h.host.id),
          keyLine: line,
          onCopy: _copy,
          onCheck: _import.verifying ? null : () => _check([h.host]),
          onMismatch: (p) => _showMismatch(h.host, p),
        ),
        const SizedBox(height: 6),
      ],
      ..._revokeSection(context),
    ];
  }

  /// Offered only once a host is verified in this session; lists only
  /// verified hosts. Never runs on its own.
  List<Widget> _revokeSection(BuildContext context) {
    final candidates = _revokeCandidates();
    final info = _import.info;
    if (candidates.isEmpty || info == null || _ownKeyPart == null) {
      return const [];
    }
    final c = context.kc;
    final picked = _revokePicked();
    final busy = _busy || _revoking;
    return [
      const SizedBox(height: 14),
      const SectionSlab("Remove the old phone's key"),
      const SizedBox(height: 6),
      Text(
        'Only hosts where this phone just logged in are listed. Removing '
        'the key from ${info.oldLabel} stops it logging in there.',
        style: KelolaType.body(color: c.muted, size: 13),
      ),
      const SizedBox(height: 8),
      for (final h in candidates) ...[
        _RevokeRow(
          host: h.host,
          progress: _revokeProgress[h.host.id],
          result: _import.revokeResults[h.host.id],
          picked: picked.contains(h),
          enabled: !busy,
          onToggle: () => setState(() {
            if (!_revokeUnpicked.remove(h.host.id)) {
              _revokeUnpicked.add(h.host.id);
            }
          }),
          onRevokeOne: () => _confirmRevoke([h.host]),
          onMismatch: () =>
              _openMismatch(h.host, _revokeProgress[h.host.id]?.mismatch),
          done: _revokeDone(h.host.id),
        ),
        const SizedBox(height: 6),
      ],
      const SizedBox(height: 8),
      KelolaPrimaryButton(
        label: picked.length == 1
            ? 'Remove old key from 1 host'
            : 'Remove old key from ${picked.length} hosts',
        onTap: busy || picked.isEmpty
            ? null
            : () => _confirmRevoke([for (final h in picked) h.host]),
      ),
    ];
  }
}

class _RevokeRow extends StatelessWidget {
  const _RevokeRow({
    required this.host,
    required this.progress,
    required this.result,
    required this.picked,
    required this.enabled,
    required this.onToggle,
    required this.onRevokeOne,
    required this.onMismatch,
    required this.done,
  });

  final Host host;
  final RevokeProgress? progress;

  /// From the controller: the last revoke result in this session.
  final RevokeResult? result;
  final bool picked;
  final bool enabled;
  final VoidCallback onToggle;
  final VoidCallback onRevokeOne;

  /// Opens the Host key changed screen for [RevokeResult.hostKeyMismatch].
  final VoidCallback onMismatch;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final running = p != null && p.state != RevokeState.done;
    final r = result;
    final HealthStatus status;
    final String pill;
    String? detail;
    if (running) {
      status = HealthStatus.unknown;
      pill = p.state == RevokeState.running ? 'Removing' : 'Waiting';
    } else if (r != null) {
      detail = revokeResultCopy(r);
      (status, pill) = switch (r) {
        RevokeResult.revoked => (HealthStatus.healthy, 'Removed'),
        RevokeResult.notPresent => (HealthStatus.unknown, 'Not there'),
        RevokeResult.refusedNoNewKey => (HealthStatus.warning, 'Kept'),
        RevokeResult.unreachable => (HealthStatus.warning, 'Unreachable'),
        RevokeResult.failed => (HealthStatus.failed, 'Failed'),
        RevokeResult.hostKeyMismatch => (
          HealthStatus.failed,
          'Host key changed',
        ),
        RevokeResult.symlink ||
        RevokeResult.notWritable ||
        RevokeResult.oldKeyHasOptions ||
        RevokeResult.readOnlyHost => (HealthStatus.warning, 'Remove by hand'),
      };
    } else if (host.readOnly) {
      status = HealthStatus.warning;
      pill = 'Remove by hand';
      detail = revokeResultCopy(RevokeResult.readOnlyHost);
    } else {
      status = HealthStatus.unknown;
      pill = picked ? 'Selected' : 'Left out';
    }
    final mismatch = !running && r == RevokeResult.hostKeyMismatch;
    final canPick = enabled && !running && !host.readOnly && !done && !mismatch;
    return ServiceRow(
      key: ValueKey('handoff-revoke-${host.id}'),
      risk: RiskLevel.destructive,
      status: status,
      name: host.alias,
      meta: '${host.username}@${host.address}:${host.port}',
      detail: detail,
      pillText: pill,
      pillStatus: status,
      onTap: canPick ? onToggle : null,
      footer: mismatch
          ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: KelolaTextAction(label: 'Details', onPressed: onMismatch),
            )
          : canPick
          ? Padding(
              padding: const EdgeInsets.only(top: 6),
              child: KelolaTextAction(
                label: 'Remove from this host',
                onPressed: onRevokeOne,
              ),
            )
          : null,
    );
  }
}

class _VerifyRow extends StatelessWidget {
  const _VerifyRow({
    required this.imported,
    required this.progress,
    required this.verified,
    required this.keyLine,
    required this.onCopy,
    required this.onCheck,
    required this.onMismatch,
  });

  final HandoffImportedHost imported;
  final VerifyProgress? progress;

  /// From the controller: true only after a real login in this session.
  final bool verified;
  final String? keyLine;
  final ValueChanged<String> onCopy;

  /// Null while a verify run is going (one run at a time).
  final VoidCallback? onCheck;
  final ValueChanged<VerifyProgress> onMismatch;

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final host = imported.host;
    final p = progress;
    final result = p?.state == VerifyState.done ? p?.result : null;
    final checking = p != null && p.state != VerifyState.done;

    final HealthStatus status;
    final String pill;
    var manual = false;
    String? action;
    VoidCallback? onAction = onCheck;
    if (verified) {
      status = HealthStatus.healthy;
      pill = 'Verified';
      onAction = null;
    } else if (checking) {
      status = HealthStatus.unknown;
      pill = p.state == VerifyState.running ? 'Checking' : 'Waiting';
      onAction = null;
    } else if (result == VerifyResult.authFailed) {
      status = HealthStatus.warning;
      pill = 'Needs manual setup';
      manual = true;
      action = 'Check again';
    } else if (result == VerifyResult.unreachable) {
      status = HealthStatus.warning;
      pill = 'Unreachable';
      action = 'Retry';
    } else if (result == VerifyResult.hostKeyMismatch) {
      status = HealthStatus.failed;
      pill = 'Host key changed';
      action = 'Details';
      onAction = () => onMismatch(p!);
    } else {
      // Not checked: the old phone did not add the key to this host.
      final rollout = imported.rollout;
      status = HealthStatus.warning;
      pill = rollout == null || rollout == RolloutResult.skipped
          ? 'Needs manual setup'
          : rolloutResultCopy(rollout);
      manual = true;
      action = 'Check now';
    }
    final line = keyLine;
    return ServiceRow(
      key: ValueKey('handoff-verify-${host.id}'),
      risk: RiskLevel.read,
      status: status,
      name: host.alias,
      meta: '${host.username}@${host.address}:${host.port}',
      detail: !verified && !checking && result != null ? p?.errorExcerpt : null,
      pillText: pill,
      pillStatus: status,
      footer: action == null && !manual
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (manual && line != null) ...[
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
                  if (action != null)
                    KelolaTextAction(label: action, onPressed: onAction),
                ],
              ),
            ),
    );
  }
}
