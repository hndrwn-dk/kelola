import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

/// M60 §1: private keys never leave the device and no export carries
/// secrets. These checks fail when new code adds a way to read key material
/// out of the hardware signer or to serialize anything from the keystore.
void main() {
  final root = Directory.current.path;
  String read(List<String> parts) =>
      File(p.joinAll([root, ...parts])).readAsStringSync();

  const channelMethods = {
    'generateKey',
    'sign',
    'confirmPresence',
    'keyExists',
    'keyPresence',
    'deleteKey',
  };

  test('HardwareSigner API has no method that returns key material', () {
    final src = read(['lib', 'data', 'keystore', 'hardware_signer.dart']);
    expect(
      _methodsOf(src, 'HardwareSigner'),
      {'generateKey', 'sign', 'confirmPresence', 'keyExists', 'deleteKey'},
      reason: 'a new HardwareSigner method needs a key-material review',
    );
    expect(_methodsOf(src, 'KeyPresenceSource'), {'keyPresence'});
  });

  test('HardwareKey carries only the public half', () {
    final src = read(['lib', 'data', 'keystore', 'hardware_signer.dart']);
    final body = _classBody(src, 'HardwareKey');
    final fields = RegExp(r'final\s+[\w<>?]+\s+(\w+);')
        .allMatches(body)
        .map((m) => m.group(1))
        .toSet();
    expect(fields, {'alias', 'publicKeySpki', 'backend', 'authRequired'});
  });

  test('Android channel offers only the allowed methods', () {
    final src = read([
      'android', 'app', 'src', 'main', 'kotlin', 'com', 'tursinalabs',
      'kelola', 'HardwareSignerPlugin.kt',
    ]);
    final methods = RegExp(r'^\s*"(\w+)"\s*->', multiLine: true)
        .allMatches(src)
        .map((m) => m.group(1))
        .toSet();
    expect(methods, containsAll(['sign', 'keyExists', 'keyPresence']));
    expect(
      methods.difference(channelMethods),
      isEmpty,
      reason: 'a new channel method needs a key-material review',
    );
  });

  test('Android never encodes anything but the public key', () {
    final src = read([
      'android', 'app', 'src', 'main', 'kotlin', 'com', 'tursinalabs',
      'kelola', 'HardwareSignerPlugin.kt',
    ]);
    for (final m in RegExp(r'([\w.]+)\.(encoded|getEncoded\(\))').allMatches(src)) {
      expect(
        m.group(1),
        endsWith('publicKey'),
        reason: 'only a public key may be encoded: ${m.group(0)}',
      );
    }
    expect(src, isNot(contains('setIsExportable')));
  });

  test('iOS channel offers only the allowed methods', () {
    final src = read(['ios', 'Runner', 'HardwareSignerPlugin.swift']);
    final methods = RegExp(r'case\s+"(\w+)":')
        .allMatches(src)
        .map((m) => m.group(1))
        .toSet();
    expect(methods, containsAll(['sign', 'keyExists', 'keyPresence']));
    expect(
      methods.difference(channelMethods),
      isEmpty,
      reason: 'a new channel method needs a key-material review',
    );
  });

  test('Android and iOS handle every method Dart calls, and the same set', () {
    final kt = RegExp(r'^\s*"(\w+)"\s*->', multiLine: true)
        .allMatches(read([
          'android', 'app', 'src', 'main', 'kotlin', 'com', 'tursinalabs',
          'kelola', 'HardwareSignerPlugin.kt',
        ]))
        .map((m) => m.group(1))
        .toSet();
    final swift = RegExp(r'case\s+"(\w+)":')
        .allMatches(read(['ios', 'Runner', 'HardwareSignerPlugin.swift']))
        .map((m) => m.group(1))
        .toSet();
    final dart = RegExp(r"invoke\w*Method(?:<.*?>)?\(\s*'(\w+)'")
        .allMatches(read([
          'lib', 'data', 'keystore', 'method_channel_hardware_signer.dart',
        ]))
        .map((m) => m.group(1))
        .toSet();
    expect(dart, isNotEmpty);
    expect(swift, kt, reason: 'iOS and Android must expose the same methods');
    expect(dart.difference(kt), isEmpty, reason: 'Android misses a Dart call');
    expect(dart.difference(swift), isEmpty, reason: 'iOS misses a Dart call');
  });

  test('iOS exports only the public key and keeps keys on this device', () {
    final src = read(['ios', 'Runner', 'HardwareSignerPlugin.swift']);
    final exports = RegExp(r'SecKeyCopyExternalRepresentation\(\s*(\w+)')
        .allMatches(src)
        .map((m) => m.group(1))
        .toSet();
    expect(exports, {'publicKey'});
    expect(src, contains('kSecAttrAccessibleWhenUnlockedThisDeviceOnly'));
    expect(src, isNot(contains('kSecAttrSynchronizable')));
    expect(src, isNot(contains('kSecAttrIsExtractable')));
  });

  test('nothing that serializes imports the keystore', () {
    final hits = <String>[];
    final lib = Directory(p.join(root, 'lib'));
    for (final f in lib.listSync(recursive: true).whereType<File>()) {
      if (!f.path.endsWith('.dart') || f.path.endsWith('.g.dart')) {
        continue;
      }
      final src = f.readAsStringSync();
      final serializes = RegExp(r'jsonEncode|toJson|JsonEncoder').hasMatch(src);
      final keystore = RegExp(r'''import\s+['"][^'"]*data/keystore/''')
          .hasMatch(src);
      if (serializes && keystore) {
        hits.add(p.relative(f.path, from: root));
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('vault and export code never touch the signer', () {
    final dirs = [
      p.join(root, 'lib', 'data', 'vault'),
      p.join(root, 'lib', 'domain', 'vault'),
    ];
    final hits = <String>[];
    for (final dir in dirs) {
      for (final f in Directory(dir).listSync(recursive: true).whereType<File>()) {
        final src = f.readAsStringSync();
        if (RegExp(r'HardwareSigner|hardwareSignerProvider|keyPresence|'
                r'data/keystore/')
            .hasMatch(src)) {
          hits.add(p.relative(f.path, from: root));
        }
      }
    }
    expect(hits, isEmpty, reason: hits.join('\n'));
  });

  test('key presence is runtime only: no table or column stores it', () {
    final tables = read(['lib', 'data', 'db', 'tables.dart']);
    expect(tables.toLowerCase(), isNot(contains('presence')));
    expect(tables.toLowerCase(), isNot(contains('keymissing')));
    expect(tables.toLowerCase(), isNot(contains('orphan')));
  });
}

Set<String> _methodsOf(String src, String className) {
  final body = _classBody(src, className);
  return RegExp(r'Future<[^>]*(?:<[^>]*>)?[^>]*>\s+(\w+)\(')
      .allMatches(body)
      .map((m) => m.group(1)!)
      .toSet();
}

String _classBody(String src, String className) {
  final start = RegExp('class\\s+$className\\b[^{]*\\{').firstMatch(src);
  if (start == null) {
    fail('class $className not found');
  }
  var depth = 1;
  var i = start.end;
  while (i < src.length && depth > 0) {
    final ch = src[i];
    if (ch == '{') {
      depth++;
    } else if (ch == '}') {
      depth--;
    }
    i++;
  }
  return src.substring(start.end, i - 1);
}
