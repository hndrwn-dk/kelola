import 'package:flutter/services.dart';
import 'package:kelola/data/keystore/hardware_signer.dart';
import 'package:kelola/domain/exceptions.dart';
import 'package:kelola/domain/facts/enums.dart';

/// Native error codes for a key that cannot sign on this phone. Both
/// platforms send these instead of a raw KeyStore / Secure Enclave error.
const _missingCodes = {'key_missing', 'missing_key'};
const _invalidatedCode = 'key_invalidated';

/// The typed failure for a native key error, or null for any other error.
KeyMissingFailure? keyFailureFromPlatform(String alias, PlatformException e) {
  if (_missingCodes.contains(e.code)) {
    return KeyMissingFailure(alias, KeyMissingReason.missing);
  }
  if (e.code == _invalidatedCode) {
    return KeyMissingFailure(alias, KeyMissingReason.invalidated);
  }
  return null;
}

class MethodChannelHardwareSigner implements HardwareSigner, KeyPresenceSource {
  MethodChannelHardwareSigner({
    MethodChannel channel = const MethodChannel(
      'com.tursinalabs.kelola/hardware_signer',
    ),
  }) : _channel = channel;

  final MethodChannel _channel;

  @override
  Future<HardwareKey> generateKey(String alias) async {
    final raw = await _channel.invokeMapMethod<String, dynamic>(
      'generateKey',
      {'alias': alias},
    );
    if (raw == null) {
      throw HardwareSignerException('generateKey returned nothing');
    }
    final key = HardwareKey(
      alias: alias,
      publicKeySpki: _bytes(raw['publicKeySpki']),
      backend: _backend(raw['backend'] as String?),
      authRequired: raw['authRequired'] as bool? ?? false,
    );
    if (!key.authRequired) {
      await deleteKey(alias);
      throw HardwareSignerException(
        'auth-backed key required; refusing unauthenticated enrollment',
      );
    }
    return key;
  }

  @override
  Future<Uint8List> sign(String alias, Uint8List data) async {
    final List<dynamic>? raw;
    try {
      raw = await _channel.invokeMethod<List<dynamic>>('sign', {
        'alias': alias,
        'data': data,
      });
    } on PlatformException catch (e) {
      throw keyFailureFromPlatform(alias, e) ?? e;
    }
    if (raw == null) {
      throw HardwareSignerException('sign returned nothing');
    }
    await HapticFeedback.lightImpact();
    return _bytes(raw);
  }

  @override
  Future<void> confirmPresence({
    String reason = 'Confirm destructive action',
  }) async {
    await _channel.invokeMethod<void>('confirmPresence', {'reason': reason});
    await HapticFeedback.lightImpact();
  }

  static Uint8List _bytes(dynamic raw) {
    if (raw is Uint8List) {
      return raw;
    }
    if (raw is List) {
      return Uint8List.fromList(raw.cast<int>());
    }
    throw HardwareSignerException('expected bytes, got ${raw.runtimeType}');
  }

  @override
  Future<bool> keyExists(String alias) async {
    return await _channel.invokeMethod<bool>('keyExists', {'alias': alias}) ??
        false;
  }

  @override
  Future<KeyPresence> keyPresence(String alias) async {
    final String? raw;
    try {
      raw = await _channel.invokeMethod<String>('keyPresence', {
        'alias': alias,
      });
    } on MissingPluginException {
      return await keyExists(alias) ? KeyPresence.present : KeyPresence.missing;
    }
    return switch (raw) {
      'missing' => KeyPresence.missing,
      'invalidated' => KeyPresence.invalidated,
      _ => KeyPresence.present,
    };
  }

  @override
  Future<void> deleteKey(String alias) {
    return _channel.invokeMethod<void>('deleteKey', {'alias': alias});
  }

  static KeyBackend _backend(String? name) {
    switch (name) {
      case 'strongbox':
        return KeyBackend.strongbox;
      case 'secureEnclave':
        return KeyBackend.secureEnclave;
      case 'tee':
        return KeyBackend.tee;
      case 'software':
        return KeyBackend.software;
      default:
        return KeyBackend.unknown;
    }
  }
}
