import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/handoff/incoming_handoff_file.dart';
import 'package:kelola/domain/handoff/handoff_envelope.dart';

/// M60.2 PR B: pins the `.kelola` intent filters and the Kotlin reader's
/// guards. Kotlin can't run in `flutter test`, so these read source text; the
/// merged manifest is checked by hand with `flutter build apk --debug`.
void main() {
  late String manifest;
  late String activity;
  late String reader;

  setUpAll(() {
    manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    const kt = 'android/app/src/main/kotlin/com/tursinalabs/kelola';
    activity = File('$kt/MainActivity.kt').readAsStringSync();
    reader = File('$kt/IncomingFileReader.kt').readAsStringSync();
  });

  /// The `<intent-filter>` blocks of MainActivity, comments dropped.
  List<String> mainActivityFilters() {
    final clean = manifest.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    final start = clean.indexOf('android:name=".MainActivity"');
    final end = clean.indexOf('</activity>', start);
    expect(start, greaterThan(0));
    return RegExp(r'<intent-filter>[\s\S]*?</intent-filter>')
        .allMatches(clean.substring(start, end))
        .map((m) => m[0]!.replaceAll(RegExp(r'\s+'), ' '))
        .toList();
  }

  bool has(String filter, String fragment) => filter.contains(fragment);

  test('VIEW of application/octet-stream', () {
    final f = mainActivityFilters().where(
      (f) =>
          has(f, 'android.intent.action.VIEW') &&
          has(f, 'android:mimeType="application/octet-stream"'),
    );
    expect(f, hasLength(1));
    expect(has(f.single, 'android.intent.category.DEFAULT'), isTrue);
  });

  test('VIEW of content/file URIs ending in .kelola', () {
    final f = mainActivityFilters().where(
      (f) =>
          has(f, 'android.intent.action.VIEW') &&
          has(f, r'android:pathPattern=".*\\.kelola"'),
    );
    expect(f, hasLength(1));
    final filter = f.single;
    expect(has(filter, 'android:scheme="content"'), isTrue);
    expect(has(filter, 'android:scheme="file"'), isTrue);
    expect(has(filter, 'android:host="*"'), isTrue);
    expect(has(filter, 'android:mimeType="*/*"'), isTrue);
    // No other scheme (http, https, …) in this filter.
    final schemes = RegExp(r'android:scheme="([^"]+)"')
        .allMatches(filter)
        .map((m) => m[1])
        .toSet();
    expect(schemes, {'content', 'file'});
  });

  test('SEND of octet-stream only (the name is still checked in code)', () {
    final f = mainActivityFilters().where(
      (f) => has(f, 'android.intent.action.SEND'),
    );
    expect(f, hasLength(1));
    expect(has(f.single, 'android:mimeType="application/octet-stream"'), isTrue);
    expect(has(f.single, 'android:mimeType="*/*"'), isFalse);
    // The old phone shares with this type.
    expect(
      File('lib/data/handoff/handoff_share.dart').readAsStringSync(),
      contains("'application/octet-stream'"),
    );
    expect(has(f.single, 'android.intent.category.DEFAULT'), isTrue);
  });

  test('file filters are not BROWSABLE; the kelola:// link filter stays', () {
    final filters = mainActivityFilters();
    for (final f in filters.where(
      (f) =>
          has(f, 'android.intent.action.SEND') ||
          has(f, 'application/octet-stream') ||
          has(f, '.kelola'),
    )) {
      expect(has(f, 'BROWSABLE'), isFalse, reason: f);
    }
    expect(
      filters.where(
        (f) =>
            has(f, 'android:scheme="kelola"') &&
            has(f, 'android:host="host"') &&
            has(f, 'BROWSABLE'),
      ),
      hasLength(1),
    );
    // Launcher, link, and the three file filters.
    expect(filters, hasLength(5));
  });

  test('no storage permission is kept for the incoming file', () {
    for (final perm in [
      'READ_EXTERNAL_STORAGE',
      'WRITE_EXTERNAL_STORAGE',
      'MANAGE_EXTERNAL_STORAGE',
      'READ_MEDIA_',
    ]) {
      final kept = RegExp('<uses-permission[^>]*$perm[^>]*>')
          .allMatches(manifest)
          .where((m) => !m[0]!.contains('tools:node="remove"'));
      expect(kept, isEmpty, reason: perm);
    }
  });

  test(
    'the Kotlin reader caps at the Dart cap and reads only content/file',
    () {
      expect(kHandoffMaxFileBytes, 16 * 1024 * 1024);
      expect(reader, contains('const val MAX_BYTES = 16 * 1024 * 1024'));
      expect(reader, contains('MAX_BYTES + 1 - total'));
      expect(reader, contains('if (total > MAX_BYTES) return null'));
      expect(
        reader,
        contains(
          'setOf(ContentResolver.SCHEME_CONTENT, ContentResolver.SCHEME_FILE)',
        ),
      );
      expect(reader, contains('else -> return problem("unreadable")'));
      // Its own files and providers are refused.
      expect(reader, contains('authority.startsWith("\$own.")'));
      expect(reader, contains('ownDirs(context)'));
      // The .kelola name check for SEND and VIEW.
      expect(reader, contains('endsWith(EXTENSION)'));
      expect(reader, contains('private const val EXTENSION = ".kelola"'));
      expect(reader, isNot(contains('openFileOutput')));
      expect(reader, isNot(contains('FileOutputStream')));
      // A file: URI opens the canonical file that passed the own-directory
      // check, not the path from the intent.
      expect(reader, contains('checkedFile = file'));
      expect(reader, contains('checkedFile?.inputStream()'));
    },
  );

  test('MainActivity hands bytes to Dart on the incoming_file channel', () {
    expect(activity, contains('"com.tursinalabs.kelola/incoming_file"'));
    expect(kIncomingFileChannelName, 'com.tursinalabs.kelola/incoming_file');
    expect(activity, contains('call.method == "ready"'));
    expect(activity, contains('invokeMethod("received", message)'));
    // Read off the main thread; never written anywhere.
    expect(activity, contains('Thread {'));
    expect(activity, isNot(contains('FileOutputStream')));
  });
}
