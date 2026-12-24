import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart'
    show kHandoffMaxFileBytes;

/// M60.2 new phone: the `.kelola` file from the old phone, handed to Kelola
/// by the Android share sheet or "Open with" (VIEW/SEND intent), or picked
/// with Import file. The bytes are held in memory only and never written;
/// nothing is imported until the user confirms on the import screen.

/// Kotlin (MainActivity) → Dart. Methods:
/// - `ready` (Dart → Kotlin): Dart is listening; returns the file that
///   launched the app, if any, and later files arrive as `received`.
/// - `received` (Kotlin → Dart): a file opened while the app runs.
/// Each file is `{bytes: Uint8List}` or `{problem: tooLarge|unreadable|
/// notKelola}`.
const String kIncomingFileChannelName = 'com.tursinalabs.kelola/incoming_file';

/// Why an incoming file was not taken in.
enum IncomingFileProblem {
  /// More than [kHandoffMaxFileBytes].
  tooLarge,

  /// The URI could not be read (scheme, permission, provider error).
  unreadable,

  /// The name does not end in `.kelola`.
  notKelola,
}

/// One incoming file: its bytes, or why it was refused.
class IncomingHandoffFile {
  const IncomingHandoffFile.problem(IncomingFileProblem this.problem)
    : bytes = null;

  const IncomingHandoffFile._bytes(Uint8List this.bytes) : problem = null;

  /// Refuses anything over [kHandoffMaxFileBytes] (the Dart-side cap; the
  /// Kotlin reader stops at the same size).
  factory IncomingHandoffFile.fromBytes(List<int> data) {
    if (data.length > kHandoffMaxFileBytes) {
      return const IncomingHandoffFile.problem(IncomingFileProblem.tooLarge);
    }
    // Always a copy: bytes from a platform channel are read-only, and [wipe]
    // has to write to them.
    return IncomingHandoffFile._bytes(Uint8List.fromList(data));
  }

  final Uint8List? bytes;
  final IncomingFileProblem? problem;

  /// Zeroes the held bytes (they are ciphertext, but they need not linger).
  void wipe() {
    final b = bytes;
    if (b != null) {
      b.fillRange(0, b.length, 0);
    }
  }
}

/// Decodes one file message from [kIncomingFileChannelName]. Null means no
/// file; anything malformed is [IncomingFileProblem.unreadable].
IncomingHandoffFile? decodeIncomingFileMessage(Object? args) {
  if (args == null) {
    return null;
  }
  if (args is Map) {
    final bytes = args['bytes'];
    if (bytes is Uint8List) {
      return IncomingHandoffFile.fromBytes(bytes);
    }
    final problem = args['problem'];
    for (final p in IncomingFileProblem.values) {
      if (p.name == problem) {
        return IncomingHandoffFile.problem(p);
      }
    }
  }
  return const IncomingHandoffFile.problem(IncomingFileProblem.unreadable);
}

/// Listens on [kIncomingFileChannelName]. Off Android the channel has no
/// other end and [start] hands over nothing.
class IncomingHandoffFileChannel {
  IncomingHandoffFileChannel({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(kIncomingFileChannelName);

  final MethodChannel _channel;

  /// Sets the handler for later files, then asks for the file that launched
  /// the app. Never throws.
  Future<void> start(void Function(IncomingHandoffFile file) onFile) async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'received') {
        final file = decodeIncomingFileMessage(call.arguments);
        if (file != null) {
          onFile(file);
        }
      }
      return null;
    });
    try {
      final first = decodeIncomingFileMessage(
        await _channel.invokeMethod<Object?>('ready'),
      );
      if (first != null) {
        onFile(first);
      }
    } catch (_) {
      // No platform side (tests, non-Android) or a channel error: no file.
    }
  }

  void stop() => _channel.setMethodCallHandler(null);
}

/// Import file: the system picker. Tests swap it.
abstract interface class HandoffFilePicker {
  /// Null when the user cancelled.
  Future<IncomingHandoffFile?> pick();
}

class FilePickerHandoffFile implements HandoffFilePicker {
  const FilePickerHandoffFile({
    Future<FilePickerResult?> Function(bool withReadStream)? pickFiles,
    Future<void> Function()? clearTemporaryFiles,
  }) : _pickFiles = pickFiles,
       _clearTemporaryFiles = clearTemporaryFiles;

  final Future<FilePickerResult?> Function(bool withReadStream)? _pickFiles;
  final Future<void> Function()? _clearTemporaryFiles;

  static Future<FilePickerResult?> _systemPicker(bool withReadStream) {
    return FilePicker.platform.pickFiles(
      dialogTitle: 'Open the file from your old phone',
      withReadStream: withReadStream,
    );
  }

  static Future<void> _systemClear() async {
    await FilePicker.platform.clearTemporaryFiles();
  }

  /// Streams the picked file and stops one byte past
  /// [kHandoffMaxFileBytes], so a huge file is never read whole. The
  /// picker's cached copy is removed afterwards (best effort).
  @override
  Future<IncomingHandoffFile?> pick() async {
    try {
      final result = await (_pickFiles ?? _systemPicker)(true);
      final file = result?.files.singleOrNull;
      if (file == null) {
        return null;
      }
      if (file.size > kHandoffMaxFileBytes) {
        return const IncomingHandoffFile.problem(IncomingFileProblem.tooLarge);
      }
      final stream = file.readStream;
      if (stream == null) {
        return const IncomingHandoffFile.problem(
          IncomingFileProblem.unreadable,
        );
      }
      return await readCappedStream(stream);
    } finally {
      try {
        await (_clearTemporaryFiles ?? _systemClear)();
      } catch (_) {
        // Best effort: nothing to show the user.
      }
    }
  }
}

/// Reads [stream] into memory, stopping (and cancelling it) as soon as more
/// than [maxBytes] arrive. A read error is [IncomingFileProblem.unreadable].
Future<IncomingHandoffFile> readCappedStream(
  Stream<List<int>> stream, {
  int maxBytes = kHandoffMaxFileBytes,
}) async {
  final out = BytesBuilder(copy: false);
  try {
    await for (final chunk in stream) {
      if (out.length + chunk.length > maxBytes) {
        // Leaving the loop cancels the subscription: nothing more is read.
        return const IncomingHandoffFile.problem(IncomingFileProblem.tooLarge);
      }
      out.add(chunk);
    }
  } catch (_) {
    return const IncomingHandoffFile.problem(IncomingFileProblem.unreadable);
  }
  return IncomingHandoffFile.fromBytes(out.takeBytes());
}
