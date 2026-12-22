import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';

const String kDeviceChannelName = 'com.tursinalabs.kelola/device';

bool _isAndroid() => defaultTargetPlatform == TargetPlatform.android;

/// Default device label for handoff: Android `Build.MODEL` over
/// [kDeviceChannelName] (method `model`), sanitized. Off Android, or on any
/// channel error, it is `phone`.
class DeviceLabelSource {
  const DeviceLabelSource({bool Function() isAndroid = _isAndroid})
    : _isAndroidFn = isAndroid;

  final bool Function() _isAndroidFn;

  static const MethodChannel _channel = MethodChannel(kDeviceChannelName);

  Future<String> load() async {
    if (!_isAndroidFn()) {
      return 'phone';
    }
    try {
      final Object? raw = await _channel.invokeMethod<Object?>('model');
      return sanitizeDeviceLabel(raw is String ? raw : '');
    } catch (_) {
      // PlatformException, MissingPluginException or anything else from the
      // platform side: the label is only a default, so fall back.
      return 'phone';
    }
  }
}
