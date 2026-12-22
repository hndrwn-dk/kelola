import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/data/handoff/handoff_session_store.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';
import 'package:qr_flutter/qr_flutter.dart';

/// M60.2 new phone: shows the setup QR and the verification code while it
/// waits for the old phone. The session (ephemeral key and nonce) lives in
/// secure storage for 60 minutes, so leaving and reopening this screen shows
/// the same code; the QR's timestamp is redrawn every 10 minutes.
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
  Timer? _ticker;

  DateTime _now() => ref.read(handoffClockProvider)();

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    unawaited(_load(fresh: false));
  }

  @override
  void dispose() {
    _ticker?.cancel();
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
      final store = ref.read(handoffSessionStoreProvider);
      HandoffSession? session = fresh ? null : await store.current();
      if (session == null) {
        final label = fresh && _qr != null
            ? _qr!.session.label
            : await ref.read(deviceLabelSourceProvider).load();
        session = await store.start(label);
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _qr = buildNewPhoneQr(publicBlob: blob, session: session!, now: _now());
        _expired = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Could not set up this phone for the move. $e');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _tick() {
    final qr = _qr;
    if (!mounted || qr == null || _expired) {
      return;
    }
    final now = _now();
    if (!now.isBefore(qr.session.expiresAt)) {
      setState(() => _expired = true);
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
      const SnackBar(content: Text('Copied. Paste it on your old phone.')),
    );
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
    final showQr = qr != null && !_expired;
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
            const SizedBox(height: 18),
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
            OutlinedButton(
              onPressed: _busy ? null : _copy,
              child: const Text('Copy as text'),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: _busy ? null : () => _load(fresh: true),
                child: const Text('Start again'),
              ),
            ),
          ],
          if (qr != null && _expired) ...[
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
