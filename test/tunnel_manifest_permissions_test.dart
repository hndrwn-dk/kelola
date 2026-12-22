import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late String manifest;

  setUpAll(() {
    manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
  });

  /// `<uses-permission>` names, split by whether the element carries
  /// `tools:node="remove"` (a library's permission the app strips).
  ({Set<String> kept, Set<String> removed}) usesPermissions() {
    final element = RegExp(r'<uses-permission\b[^>]*>');
    final name = RegExp(r'android:name="(android\.permission\.[A-Z0-9_]+)"');
    final kept = <String>{};
    final removed = <String>{};
    for (final m in element.allMatches(manifest)) {
      final n = name.firstMatch(m.group(0)!)?.group(1);
      if (n == null) {
        continue;
      }
      (m.group(0)!.contains('tools:node="remove"') ? removed : kept).add(n);
    }
    return (kept: kept, removed: removed);
  }

  test('manifest permissions are prior set plus FGS + POST_NOTIFICATIONS + '
      'CAMERA only', () {
    const prior = {
      'android.permission.INTERNET',
      'android.permission.USE_BIOMETRIC',
    };
    const added = {
      'android.permission.FOREGROUND_SERVICE',
      'android.permission.FOREGROUND_SERVICE_SPECIAL_USE',
      'android.permission.POST_NOTIFICATIONS',
      // M60.2 handoff QR scan (owner ruling D2), asked for on use only.
      'android.permission.CAMERA',
    };
    expect(usesPermissions().kept, prior.union(added));
  });

  test('permissions the camera plugin brings are stripped', () {
    expect(usesPermissions().removed, {
      'android.permission.RECORD_AUDIO',
      'android.permission.WRITE_EXTERNAL_STORAGE',
      'android.permission.READ_EXTERNAL_STORAGE',
    });
    // The camera stays optional, so phones without one can still install.
    // CAMERA alone would make Play require camera and camera.autofocus.
    for (final feature in [
      'android.hardware.camera.any',
      'android.hardware.camera',
      'android.hardware.camera.autofocus',
    ]) {
      final escaped = RegExp.escape(feature);
      expect(
        RegExp(
          '<uses-feature[^>]*android:name="$escaped"[^>]*'
          'android:required="false"',
        ).hasMatch(manifest),
        isTrue,
        reason: feature,
      );
    }
  });

  test(
    'manifest must not declare connected-device prerequisite permissions',
    () {
      expect(manifest.contains('CHANGE_NETWORK_STATE'), isFalse);
      expect(manifest.contains('CHANGE_WIFI_STATE'), isFalse);
      expect(manifest.contains('BLUETOOTH'), isFalse);
      expect(manifest.contains('android.hardware.usb'), isFalse);
      expect(manifest.contains('android.permission.NFC'), isFalse);
      expect(manifest.contains('android.hardware.nfc'), isFalse);
    },
  );

  test('application disables Android Auto Backup', () {
    expect(manifest, contains('android:allowBackup="false"'));
    expect(manifest, contains('android:dataExtractionRules='));
  });

  test('TunnelForegroundService is specialUse and not exported', () {
    expect(manifest, contains('android:name=".TunnelForegroundService"'));
    expect(manifest, contains('android:foregroundServiceType="specialUse"'));
    expect(manifest, contains('android:exported="false"'));
    expect(manifest, contains('android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE'));
    expect(
      manifest,
      contains('SSH local port forwarding to user-managed hosts'),
    );
  });
}
