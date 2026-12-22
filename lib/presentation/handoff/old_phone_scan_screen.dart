import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kelola/design/kelola_components.dart';
import 'package:kelola/design/kelola_theme.dart';
import 'package:kelola/presentation/handoff/handoff_controller.dart';
import 'package:kelola/presentation/handoff/handoff_host_select_screen.dart';
import 'package:kelola/presentation/handoff/old_phone_handoff.dart';
import 'package:kelola/presentation/widgets/kelola_chrome.dart';
import 'package:kelola/providers.dart';

/// M60.2 old phone, steps 5 to 7: scan (or paste) the new phone's QR, then
/// compare the code. Host selection opens only after Codes match.
class OldPhoneScanScreen extends ConsumerStatefulWidget {
  const OldPhoneScanScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const OldPhoneScanScreen());

  @override
  ConsumerState<OldPhoneScanScreen> createState() => _OldPhoneScanScreenState();
}

enum _Mode { choose, camera, paste }

class _OldPhoneScanScreenState extends ConsumerState<OldPhoneScanScreen> {
  OldPhoneHandoff? _run;
  Uint8List? _ownBlob;
  _Mode _mode = _Mode.choose;
  String? _error;
  String? _note;
  bool _busy = true;
  bool _pushing = false;
  final TextEditingController _paste = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  @override
  void dispose() {
    _paste.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      await ref.read(enrollmentProvider.notifier).ensureKey();
      final blob = ref.read(enrollmentProvider).publicBlob;
      if (blob == null) {
        throw StateError('no device key');
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _ownBlob = blob;
        _run = OldPhoneHandoff(
          ownKeyPart: ownKeyPartOf(blob),
          now: ref.read(handoffClockProvider),
          log: ref.read(handoffEventLogProvider),
        );
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'This phone has no key to move. Set up Kelola first.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  void _onScan(String raw) => _onText(raw, HandoffQrInput.camera);

  void _onPaste(String raw) => _onText(raw, HandoffQrInput.paste);

  void _onText(String raw, HandoffQrInput via) {
    final run = _run;
    if (run == null || run.scanned != null) {
      return;
    }
    final error = run.accept(raw, via: via);
    setState(() {
      _error = error;
      _note = null;
      if (error == null) {
        _mode = _Mode.choose;
      }
    });
  }

  void _cameraUnavailable() {
    if (!mounted) {
      return;
    }
    setState(() {
      _mode = _Mode.paste;
      _note =
          'The camera is not available. Paste the QR text instead: '
          'on the new phone, tap Copy as text and send it straight to this '
          'phone with Nearby Share or Quick Share.';
    });
  }

  Future<void> _codesMatch() async {
    final run = _run;
    final blob = _ownBlob;
    final scanned = run?.scanned;
    // A second tap while the route is opening must not push it again.
    if (run == null || blob == null || scanned == null || _pushing) {
      return;
    }
    _pushing = true;
    try {
      run.confirmCodesMatch(scanned.compareCode);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => HandoffHostSelectScreen(run: run, ownBlob: blob),
        ),
      );
    } finally {
      _pushing = false;
    }
  }

  Future<void> _noMatch() async {
    await _run?.rejectCodes();
    if (!mounted) {
      return;
    }
    setState(() {
      _paste.clear();
      _mode = _Mode.choose;
      _error = null;
      _note =
          'Stopped. Nothing was sent to your hosts. If someone else '
          'could have shown this QR, start again on the new phone.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.kc;
    final scanned = _run?.scanned;
    return KelolaPage(
      title: 'Move to a new phone',
      busy: _busy,
      body: ListView(
        padding: kelolaScrollPadding(context, left: 16, top: 16, right: 16),
        children: [
          if (scanned != null)
            ..._compare(c, scanned)
          else if (_run != null) ...[
            Text(
              'Scan the new phone\'s QR',
              style: KelolaType.display(color: c.text, size: 16),
            ),
            const SizedBox(height: 6),
            Text(
              'On the new phone, open Kelola and choose Set up from my old '
              'phone. It shows a QR and a code.',
              style: KelolaType.body(color: c.muted, size: 13),
            ),
            const SizedBox(height: 16),
            if (_mode == _Mode.camera) ...[
              SizedBox(
                height: 320,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(KelolaRadii.lg),
                  child: ref
                      .read(handoffQrSourceProvider)
                      .build(
                        context,
                        onText: _onScan,
                        onUnavailable: _cameraUnavailable,
                      ),
                ),
              ),
              const SizedBox(height: 12),
            ] else if (_mode == _Mode.choose) ...[
              KelolaPrimaryButton(
                label: 'Scan the QR',
                onTap: () => setState(() {
                  _mode = _Mode.camera;
                  _note = null;
                }),
              ),
              const SizedBox(height: 8),
            ],
            if (_mode != _Mode.paste)
              OutlinedButton(
                onPressed: () => setState(() => _mode = _Mode.paste),
                child: const Text('Paste the QR text'),
              ),
            if (_mode == _Mode.paste) ...[
              KelolaInput(
                label: 'QR text',
                controller: _paste,
                mono: true,
                hint: 'kelola-handoff:…',
                textInputAction: TextInputAction.done,
                onSubmitted: _onPaste,
              ),
              const SizedBox(height: 10),
              KelolaPrimaryButton(
                label: 'Check',
                onTap: () => _onPaste(_paste.text),
              ),
            ],
          ],
          if (_note != null) ...[
            const SizedBox(height: 12),
            Text(_note!, style: KelolaType.body(color: c.muted, size: 13)),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            KelolaError(message: _error!),
          ],
        ],
      ),
    );
  }

  List<Widget> _compare(KelolaColors c, ScannedHandoff s) {
    return [
      Text(
        'Check the code',
        style: KelolaType.display(color: c.text, size: 16),
      ),
      const SizedBox(height: 6),
      Text(
        s.pasted
            ? 'You pasted the QR text, so check the long code. The new phone '
                  'shows it under its QR, labelled For pasted text. All 16 '
                  'characters must be the same as these.'
            : 'The new phone shows a code under its QR. It must be the same '
                  'as this one.',
        style: KelolaType.body(color: c.muted, size: 13),
      ),
      const SizedBox(height: 14),
      SectionSlab(s.pasted ? 'Code for pasted text' : 'Code'),
      const SizedBox(height: 4),
      Center(
        child: Text(
          s.compareCode,
          style: KelolaType.mono(
            color: c.text,
            size: s.pasted ? 22 : 30,
            weight: FontWeight.w500,
            letterSpacing: 2,
          ),
        ),
      ),
      const SizedBox(height: 14),
      const SectionSlab('New phone'),
      const SizedBox(height: 4),
      Text(s.label, style: KelolaType.mono(color: c.text, size: 13)),
      const SizedBox(height: 4),
      SelectableText(
        s.fingerprint,
        style: KelolaType.mono(color: c.muted, size: 11),
      ),
      const SizedBox(height: 20),
      KelolaPrimaryButton(label: 'Codes match', onTap: _codesMatch),
      const SizedBox(height: 8),
      OutlinedButton(
        onPressed: _noMatch,
        child: const Text('They don\'t match'),
      ),
    ];
  }
}
