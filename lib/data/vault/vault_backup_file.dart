import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

/// M60.3: the backup file goes only where the user puts it, through the
/// system file picker ("Save as" / open). Nothing is uploaded by Kelola.
abstract class BackupFileIo {
  /// Shows the system save dialog. False when the user cancelled.
  Future<bool> save({required String fileName, required List<int> bytes});

  /// Shows the system open dialog. Null when the user cancelled.
  Future<List<int>?> open();
}

/// Largest file the open dialog accepts; a real backup is a few hundred KB.
const kBackupFileMaxBytes = 16 * 1024 * 1024;

class FilePickerBackupFileIo implements BackupFileIo {
  const FilePickerBackupFileIo();

  @override
  Future<bool> save({
    required String fileName,
    required List<int> bytes,
  }) async {
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'Save Kelola backup',
      fileName: fileName,
      bytes: Uint8List.fromList(bytes),
    );
    return path != null;
  }

  @override
  Future<List<int>?> open() async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: 'Open Kelola backup',
      withData: true,
    );
    final file = result?.files.singleOrNull;
    if (file == null) {
      return null;
    }
    if (file.size > kBackupFileMaxBytes) {
      throw const BackupFileTooLarge();
    }
    final data = file.bytes;
    if (data != null) {
      return data;
    }
    final path = file.path;
    return path == null ? null : File(path).readAsBytes();
  }
}

class BackupFileTooLarge implements Exception {
  const BackupFileTooLarge();
}

/// `kelola-backup-20261219.kelola`
String backupFileName(DateTime now) {
  final d = now.toLocal();
  String two(int v) => v.toString().padLeft(2, '0');
  return 'kelola-backup-${d.year}${two(d.month)}${two(d.day)}.kelola';
}
