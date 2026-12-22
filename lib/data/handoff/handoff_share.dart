import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// How the share sheet closed.
enum HandoffShareOutcome { shared, dismissed }

typedef HandoffShareFile = Future<ShareResultStatus> Function(XFile file);

Future<ShareResultStatus> _shareWithSheet(XFile file) async {
  final result = await Share.shareXFiles([file]);
  return result.status;
}

/// M60.2 old phone: hands the sealed handoff file to the Android share sheet
/// (Quick Share, Bluetooth, any app the user picks). The file is written to
/// a fresh folder in the app's temp dir and that folder is deleted as soon
/// as the share call returns, whatever happened. No other transport exists.
///
/// share_plus copies the file into its own cache before the sheet opens and
/// clears that cache on the next share, so deleting ours does not break a
/// slow target.
class HandoffFileSharer {
  HandoffFileSharer({
    Future<Directory> Function()? tempDir,
    HandoffShareFile? share,
  }) : _tempDir = tempDir ?? getTemporaryDirectory,
       _share = share ?? _shareWithSheet;

  final Future<Directory> Function() _tempDir;
  final HandoffShareFile _share;

  /// [fileName] must be a bare file name (no separators).
  Future<HandoffShareOutcome> share({
    required String fileName,
    required String contents,
  }) async {
    if (fileName.isEmpty ||
        fileName != p.basename(fileName) ||
        fileName.contains(r'\')) {
      throw ArgumentError.value(fileName, 'fileName');
    }
    final dir = await (await _tempDir()).createTemp('kelola-handoff-');
    try {
      final file = File(p.join(dir.path, fileName));
      await file.writeAsString(contents, flush: true);
      final status = await _share(
        XFile(file.path, name: fileName, mimeType: 'application/octet-stream'),
      );
      return status == ShareResultStatus.success
          ? HandoffShareOutcome.shared
          : HandoffShareOutcome.dismissed;
    } finally {
      try {
        await dir.delete(recursive: true);
      } catch (_) {
        // The OS clears the temp dir; the file is sealed to the new phone.
      }
    }
  }
}
