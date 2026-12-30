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
  late String entry;
  late String reader;

  setUpAll(() {
    manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    const kt = 'android/app/src/main/kotlin/com/tursinalabs/kelola';
    activity = File('$kt/MainActivity.kt').readAsStringSync();
    entry = File('$kt/IncomingFileActivity.kt').readAsStringSync();
    reader = File('$kt/IncomingFileReader.kt').readAsStringSync();
  });

  /// One `<activity>` element, comments dropped.
  String activityElement(String name) {
    final clean = manifest.replaceAll(RegExp(r'<!--[\s\S]*?-->'), '');
    final at = clean.indexOf('android:name=".$name"');
    expect(at, greaterThan(0), reason: name);
    return clean.substring(
      clean.lastIndexOf('<activity', at),
      clean.indexOf('</activity>', at),
    );
  }

  /// The `<intent-filter>` blocks of an activity.
  List<String> filtersOf(String name) {
    return RegExp(r'<intent-filter>[\s\S]*?</intent-filter>')
        .allMatches(activityElement(name))
        .map((m) => m[0]!.replaceAll(RegExp(r'\s+'), ' '))
        .toList();
  }

  bool has(String filter, String fragment) => filter.contains(fragment);

  test('VIEW of application/octet-stream', () {
    final f = filtersOf('IncomingFileActivity').where(
      (f) =>
          has(f, 'android.intent.action.VIEW') &&
          has(f, 'android:mimeType="application/octet-stream"'),
    );
    expect(f, hasLength(1));
    expect(has(f.single, 'android.intent.category.DEFAULT'), isTrue);
  });

  test('VIEW of content/file URIs ending in .kelola', () {
    final f = filtersOf('IncomingFileActivity').where(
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
    final f = filtersOf('IncomingFileActivity').where(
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
    final filters = filtersOf('MainActivity');
    for (final f in [
      ...filters,
      ...filtersOf('IncomingFileActivity'),
    ].where(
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
    // Launcher and link.
    expect(filters, hasLength(2));
    expect(filtersOf('IncomingFileActivity'), hasLength(3));
  });

  test('files go to the Kelola already open, never to a second copy', () {
    final element = activityElement('IncomingFileActivity');
    expect(element, contains('android:exported="true"'));
    expect(element, contains('@android:style/Theme.NoDisplay'));
    expect(element, contains('android:excludeFromRecents="true"'));
    expect(element, contains('android:taskAffinity=""'));
    // Only MainActivity is ever started, with nothing but the file.
    expect(entry, contains('Intent(this, MainActivity::class.java)'));
    expect(entry, contains('FLAG_ACTIVITY_NEW_TASK'));
    expect(entry, contains('FLAG_ACTIVITY_CLEAR_TOP'));
    expect(entry, contains('FLAG_ACTIVITY_SINGLE_TOP'));
    expect(entry, contains('FLAG_GRANT_READ_URI_PERMISSION'));
    // A sender without read access must not crash Kelola.
    expect(entry, contains('catch (e: SecurityException)'));
    expect(entry, isNot(contains('putExtras')));
    // Play Billing: singleTask/singleInstance can cancel a purchase when the
    // user leaves the app and comes back.
    expect(
      activityElement('MainActivity'),
      contains('android:launchMode="singleTop"'),
    );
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

  test('the provider check uses the authority Android resolves', () {
    // ContentResolver drops a leading `user@` before it looks a provider up.
    expect(reader, contains("uri.authority?.substringAfterLast('@')"));
    expect('uri.authority'.allMatches(reader), hasLength(1));
  });

  test('own directories are matched by device and inode, not only by path', () {
    // /data/data is bind mounted on /data/user/0, so one directory has two
    // canonical paths.
    expect(reader, contains('if (isOwnFile(context, file))'));
    final own = reader.substring(
      reader.indexOf('private fun isOwnFile('),
      reader.indexOf('private fun ownDirs('),
    );
    expect(own, contains('generateSequence(file) { it.parentFile }'));
    expect(own, contains('it.st_dev to it.st_ino'));
  });

  test('a SEND extra that cannot be read counts as no file', () {
    final stream = reader.substring(
      reader.indexOf('fun streamOf('),
      reader.indexOf('private fun problem('),
    );
    expect(stream, contains('catch (e: RuntimeException)'));
  });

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
