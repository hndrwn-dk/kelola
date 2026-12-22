import 'package:flutter/material.dart';
import 'package:flutter_zxing/scanner.dart';

/// Where the old phone gets the new phone's QR text from. The app uses the
/// camera ([ZxingHandoffQrSource]); widget tests inject text.
abstract class HandoffQrSource {
  const HandoffQrSource();

  /// The scanner view. It calls [onText] with each decoded QR string and
  /// [onUnavailable] once when there is no camera or the camera permission
  /// is refused, so the screen can fall back to pasting the text. Building
  /// it is what asks for the camera permission, so build it only after the
  /// user chose to scan.
  Widget build(
    BuildContext context, {
    required ValueChanged<String> onText,
    required VoidCallback onUnavailable,
  });
}

/// zxing-cpp over the camera plugin (owner ruling D2: no ML Kit, nothing
/// that talks to a network). QR codes only, back camera, one code at a time.
class ZxingHandoffQrSource extends HandoffQrSource {
  const ZxingHandoffQrSource();

  @override
  Widget build(
    BuildContext context, {
    required ValueChanged<String> onText,
    required VoidCallback onUnavailable,
  }) {
    return _ZxingScanner(onText: onText, onUnavailable: onUnavailable);
  }
}

class _ZxingScanner extends StatefulWidget {
  const _ZxingScanner({required this.onText, required this.onUnavailable});

  final ValueChanged<String> onText;
  final VoidCallback onUnavailable;

  @override
  State<_ZxingScanner> createState() => _ZxingScannerState();
}

class _ZxingScannerState extends State<_ZxingScanner> {
  late final ScannerController _controller = ScannerController(
    formats: const {BarcodeFormat.qrCode},
  );
  bool _reportedUnavailable = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _unavailable() {
    if (_reportedUnavailable) {
      return;
    }
    _reportedUnavailable = true;
    // Not during build: the parent swaps this view for the paste field.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onUnavailable();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BarcodeScanner(
      controller: _controller,
      template: const ScannerTemplate.minimal(),
      onDetect: (capture) => widget.onText(capture.barcode.text),
      errorBuilder: (context, error) {
        _unavailable();
        return const SizedBox.shrink();
      },
    );
  }
}
