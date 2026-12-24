import 'dart:async';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/handoff_import_screen.dart';
import 'package:kelola/presentation/theme/kelola_theme.dart'
    show keyBackendLabel;
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// M60.2 new phone: shows the setup QR and the verification code while it
/// waits for the old phone. The session (ephemeral key and nonce) lives in
/// secure storage for 60 minutes, so leaving and reopening this screen shows
/// the same code; the QR's timestamp is redrawn every 5 minutes.
class NewPhoneQrScreen extends ConsumerStatefulWidget {
  const NewPhoneQrScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const NewPhoneQrScreen());

  @override
  ConsumerState<NewPhoneQrScreen> createState() => _NewPhoneQrScreenState();
}

class _NewPhoneQrScreenState extends ConsumerState<NewPhoneQrScreen> {
  NewPhoneQr? _qr;
  String? _error;
  bool _busy = true;
  bool _expired = false;

  /// An import used the session up (even one that then failed to write):
  /// the QR and code no longer work, so they are not shown.
  bool _used = false;
  Timer? _ticker;
  StreamSubscription<Uint8List>? _takenSub;
  String? _backend;
  final TextEditingController _label = TextEditingController();
  Future<void> _labelWrite = Future<void>.value();

  DateTime _now() => ref.read(handoffClockProvider)();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _takenSub = ref
        .read(handoffSessionStoreProvider)
        .taken
        .listen(_sessionTaken);
    unawaited(_load(fresh: false));
  }

  void _sessionTaken(Uint8List n) {
    final qr = _qr;
    if (!mounted || qr == null || !listEquals(qr.session.n, n)) {
      return;
    }
    setState(() => _used = true);
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_takenSub?.cancel());
    _label.dispose();
    super.dispose();
  }

  Future<void> _load({required bool fresh}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(enrollmentProvider.notifier).ensureKey();
      final blob = ref.read(enrollmentProvider).publicBlob;
      if (blob == null) {
        throw StateError('no device key');
      }
      final deviceKey = await ref.read(hostRepositoryProvider).loadDeviceKey();
      _backend = deviceKey?.backend;
      final store = ref.read(handoffSessionStoreProvider);
      HandoffSession? session = fresh ? null : await store.current();
      if (session == null) {
        final label = fresh && _qr != null
            ? sanitizeDeviceLabel(_label.text)
            : await ref.read(deviceLabelSourceProvider).load();
        session = await store.start(label);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _qr = buildNewPhoneQr(publicBlob: blob, session: session!, now: _now());
        _expired = false;
        _used = false;
        _label.text = session.label;
      });
    } catch (_) {
      // Platform errors can carry keystore or storage details: show plain
      // copy only.
      if (mounted) {
        setState(
          () => _error = 'Could not set up this phone for the move. Try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _tick() {
    final qr = _qr;
    if (!mounted || qr == null || _expired || _used) {
      return;
    }
    final now = _now();
    if (!now.isBefore(qr.session.expiresAt)) {
      setState(() => _expired = true);
      // The ephemeral key must not outlive its 60 minutes in storage. Only
      // this session is deleted, after any queued label writes, so a newer
      // session made since stays.
      final store = ref.read(handoffSessionStoreProvider);
      final n = qr.session.n;
      unawaited(
        _labelWrite.then((_) => store.clearIf(n)).catchError((Object _) {}),
      );
      return;
    }
    if (now.difference(qr.builtAt) >= kHandoffQrRefresh) {
      final blob = ref.read(enrollmentProvider).publicBlob;
      if (blob != null) {
        setState(() {
          _qr = buildNewPhoneQr(
            publicBlob: blob,
            session: qr.session,
            now: now,
          );
        });
        return;
      }
    }
    // Countdown only.
    setState(() {});
  }

  /// The QR carries the sanitized label as `d`; the code does not hash `d`,
  /// so it stays the same.
  void _labelChanged(String text) {
    final qr = _qr;
    final blob = ref.read(enrollmentProvider).publicBlob;
    if (qr == null || blob == null) {
      return;
    }
    final label = sanitizeDeviceLabel(text);
    if (label == qr.session.label) {
      return;
    }
    setState(() {
      _qr = buildNewPhoneQr(
        publicBlob: blob,
        session: qr.session.withLabel(label),
        now: _now(),
      );
    });
    final store = ref.read(handoffSessionStoreProvider);
    // Writes run in order, so the last label typed is the one stored.
    _labelWrite = _labelWrite.then((_) async {
      try {
        await store.setLabel(label);
      } catch (_) {
        // The QR already shows the label; a failed write only means a
        // reopened screen shows the earlier name.
      }
    });
  }

  void _labelSubmitted(String text) {
    _labelChanged(text);
    final label = _qr?.session.label;
    if (label != null && _label.text != label) {
      _label.text = label;
    }
  }

  Future<void> _copy() async {
    final qr = _qr;
    if (qr == null) {
      return;
    }
    await Clipboard.setData(ClipboardData(text: qr.qr));
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Copied. Send it to your old phone with Nearby Share or Quick '
          'Share, then paste it there.',
        ),
      ),
    );
  }

  /// Import file: for when the share sheet did not offer Kelola. The file
  /// opens on the import screen; nothing is imported from here.
  Future<void> _importFile() async {
    final IncomingHandoffFile? file;
    try {
      file = await ref.read(handoffFilePickerProvider).pick();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open the file picker.')),
        );
      }
      return;
    }
    if (file == null || !mounted) {
      return;
    }
    await Navigator.of(context).push(HandoffImportScreen.route(file));
  }

  static String _countdown(Duration left) {
    final s = left.isNegative ? 0 : left.inSeconds;
    final mm = (s ~/ 60).toString().padLeft(2, '0');
    final ss = (s % 60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final qr = _qr;
    final showQr = qr != null && !_expired && !_used;
    return KelolaPage(
      title: 'Set up from my old phone',
      busy: _busy,
      body: ListView(
        padding: kelolaScrollPadding(context, left: 16, top: 16, right: 16),
        children: [
          if (showQr) ...[
            Center(
              child: QrImageView(
                data: qr.qr,
                version: QrVersions.auto,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
                size: 264,
                padding: const EdgeInsets.all(14),
                // Dark modules on a light field: scanners read that best.
                backgroundColor: c.text,
                eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.square, color: c.ink),
                dataModuleStyle: QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: c.ink,
                ),
                semanticsLabel: 'Setup QR for your old phone',
              ),
            ),
            const SizedBox(height: 18),
            const SectionSlab('Code'),
            const SizedBox(height: 4),
            Center(
              child: Text(
                qr.code,
                style: KelolaType.mono(
                  color: c.text,
                  size: 30,
                  weight: FontWeight.w500,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  'For pasted text',
                  style: KelolaType.body(color: c.dim, size: 12),
                ),
                Text(
                  qr.extendedCode,
                  style: KelolaType.mono(
                    color: c.muted,
                    size: 15,
                    letterSpacing: 1,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              'Waiting for your old phone',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'On your old phone, open Kelola and choose Move to a new phone. '
              'Scan this QR, then check that both phones show the same code.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            const SizedBox(height: 10),
            Text(
              'Expires in ${_countdown(qr.session.expiresAt.difference(_now()))}',
              style: KelolaType.mono(color: c.dim, size: 12),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _copy,
                    child: const Text('Copy as text'),
                  ),
                ),
                const SizedBox(width: 8),
                // For when the share sheet did not open the file in Kelola.
                Expanded(
                  child: OutlinedButton(
                    onPressed: _busy ? null : _importFile,
                    child: const Text('Import file'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busy ? null : () => _load(fresh: true),
                child: const Text('Start again'),
              ),
            ),
            const SizedBox(height: 18),
            KelolaInput(
              label: 'This phone\'s name',
              controller: _label,
              plain: true,
              textInputAction: TextInputAction.done,
              onChanged: _labelChanged,
              onSubmitted: _labelSubmitted,
            ),
            const SizedBox(height: 6),
            Text(
              'Your old phone shows this name and adds it to the key line on '
              'each host.',
              style: KelolaType.body(color: c.dim, size: 12),
            ),
            const SizedBox(height: 10),
            Text(
              'Key stored in ${keyBackendLabel(_backend)}',
              style: KelolaType.body(color: c.dim, size: 12),
            ),
          ],
          if (qr != null && _used) ...[
            Text(
              'This code was used',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'A file from your old phone already used this setup code, so it '
              'no longer works. Start again if you need a new one.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            const SizedBox(height: 18),
            KelolaPrimaryButton(
              label: 'Start again',
              onTap: _busy ? null : () => _load(fresh: true),
            ),
          ],
          if (qr != null && _expired && !_used) ...[
            Text(
              'This code expired',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'For safety the setup code lasts 60 minutes. '
              'Start again for a new one.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            const SizedBox(height: 18),
            KelolaPrimaryButton(
              label: 'Start again',
              onTap: _busy ? null : () => _load(fresh: true),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            KelolaError(message: _error!),
            if (qr == null) ...[
              const SizedBox(height: 12),
              KelolaPrimaryButton(
                label: 'Start again',
                onTap: _busy ? null : () => _load(fresh: true),
              ),
            ],
          ],
        ],
      ),
    );
  }
}
