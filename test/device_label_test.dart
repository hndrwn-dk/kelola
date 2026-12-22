import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kelola/data/device/device_label.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(kDeviceChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  void answer(Object? Function(MethodCall call) handler) {
    messenger.setMockMethodCallHandler(channel, (call) async => handler(call));
  }

  test('channel name and method are the agreed ones', () async {
    expect(kDeviceChannelName, 'com.tursinalabs.kelola/device');
    final calls = <String>[];
    answer((call) {
      calls.add(call.method);
      return 'Pixel 9';
    });
    expect(await const DeviceLabelSource(isAndroid: _yes).load(), 'Pixel 9');
    expect(calls, ['model']);
  });

  test('Build.MODEL is sanitized', () async {
    answer(
      (_) => '  SM-S918B/DS <Galaxy> S23 Ultra™ with a very long model name',
    );
    final label = await const DeviceLabelSource(isAndroid: _yes).load();
    expect(label, matches(RegExp(r'^[A-Za-z0-9 ._-]{1,32}$')));
    expect(label, startsWith('SM-S918BDS Galaxy S23'));
  });

  test('a channel error falls back to phone', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      throw PlatformException(code: 'boom');
    });
    expect(await const DeviceLabelSource(isAndroid: _yes).load(), 'phone');
  });

  test('no handler (MissingPluginException) falls back to phone', () async {
    expect(await const DeviceLabelSource(isAndroid: _yes).load(), 'phone');
  });

  test('null, empty or non-string output falls back to phone', () async {
    for (final out in <Object?>[null, '', '<<>>', 42]) {
      answer((_) => out);
      expect(
        await const DeviceLabelSource(isAndroid: _yes).load(),
        'phone',
        reason: '$out',
      );
    }
  });

  test('off Android the channel is not called', () async {
    var called = false;
    answer((_) {
      called = true;
      return 'Pixel 9';
    });
    expect(await const DeviceLabelSource(isAndroid: _no).load(), 'phone');
    expect(called, isFalse);
  });
}

bool _yes() => true;
bool _no() => false;
