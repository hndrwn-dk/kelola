import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:kelola/data/secrets/secret_store.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';

/// Secure-storage key of the new phone's handoff session.
const String kHandoffSessionStorageKey = 'kelola.handoff.session.v1';

/// How long a session (its ephemeral key and nonce) stays usable (§3.9).
const Duration kHandoffSessionTtl = Duration(minutes: 60);

/// A session dated further ahead than this is treated as broken (the clock
/// moved back), so its TTL cannot stretch past 60 minutes.
const Duration _maxFutureSkew = Duration(minutes: 2);

/// The new phone's half of one handoff: an ephemeral X25519 key pair (not
/// the SSH key; it never leaves secure storage) and the 16-byte nonce `n`
/// shown in the QR.
class HandoffSession {
  const HandoffSession({
    required this.eph,
    required this.ephPublic,
    required this.n,
    required this.createdAt,
    required this.label,
  });

  final SimpleKeyPair eph;
  final Uint8List ephPublic;
  final Uint8List n;
  final DateTime createdAt;
  final String label;

  DateTime get expiresAt => createdAt.add(kHandoffSessionTtl);

  /// The same session (key, nonce, expiry) under another label.
  HandoffSession withLabel(String label) => HandoffSession(
    eph: eph,
    ephPublic: ephPublic,
    n: n,
    createdAt: createdAt,
    label: sanitizeDeviceLabel(label),
  );
}

/// Keeps one [HandoffSession] in a [SecretStore] (flutter_secure_storage in
/// the app, a memory store in tests), so the session survives the app being
/// backgrounded or killed until it expires.
class HandoffSessionStore {
  HandoffSessionStore(this._store, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final SecretStore _store;
  final DateTime Function() _now;

  final StreamController<Uint8List> _taken =
      StreamController<Uint8List>.broadcast();

  /// The nonce of each session that [takeIf] used up, so a screen still
  /// showing that session's QR can stop offering it.
  Stream<Uint8List> get taken => _taken.stream;

  /// Every operation runs after the one before it finished, so a slow
  /// [setLabel] (read, then write) can never put an old session back over a
  /// later [start] or [clear]. With nothing pending an operation starts at
  /// once, in the caller's zone (no chaining on a future made elsewhere).
  Future<void>? _pending;

  Future<T> _serial<T>(Future<T> Function() op) async {
    while (_pending != null) {
      await _pending;
    }
    final done = Completer<void>();
    _pending = done.future;
    try {
      return await op();
    } finally {
      _pending = null;
      done.complete();
    }
  }

  /// Always makes a fresh key pair and nonce, overwriting any old session.
  Future<HandoffSession> start(String label) => _serial(() => _start(label));

  Future<HandoffSession> _start(String label) async {
    final kp = await X25519().newKeyPair();
    final data = await kp.extract();
    final priv = Uint8List.fromList(data.bytes);
    final pub = Uint8List.fromList(data.publicKey.bytes);
    final rng = Random.secure();
    final n = Uint8List.fromList(List.generate(16, (_) => rng.nextInt(256)));
    final createdAt = _now().toUtc();
    final cleanLabel = sanitizeDeviceLabel(label);
    await _write(priv, pub, n, createdAt, cleanLabel);
    return HandoffSession(
      eph: data,
      ephPublic: pub,
      n: n,
      createdAt: createdAt,
      label: cleanLabel,
    );
  }

  /// The stored session, or null. An expired, future-dated or unreadable
  /// session is deleted and gives null; this never throws on bad storage.
  Future<HandoffSession?> current() => _serial(_current);

  Future<HandoffSession?> _current() async {
    final raw = await _store.read(kHandoffSessionStorageKey);
    if (raw == null) {
      return null;
    }
    final session = await _decode(raw);
    final now = _now().toUtc();
    if (session == null ||
        !now.isBefore(session.expiresAt) ||
        session.createdAt.isAfter(now.add(_maxFutureSkew))) {
      await _store.delete(kHandoffSessionStorageKey);
      return null;
    }
    return session;
  }

  /// Deletes the stored session only when its nonce is [n], so a screen
  /// whose session expired cannot delete a newer one made since.
  Future<void> clearIf(Uint8List n) => _serial(() async {
    final raw = await _store.read(kHandoffSessionStorageKey);
    if (raw == null) {
      return;
    }
    final stored = await _decode(raw);
    if (stored != null && _bytesEqual(stored.n, n)) {
      await _store.delete(kHandoffSessionStorageKey);
    }
  });

  /// Uses up the live session: deletes it and returns true only when it has
  /// not expired and its nonce is [n]. One step under the store's lock, so
  /// two imports of files for one session cannot both get true.
  Future<bool> takeIf(Uint8List n) => _serial(() async {
    final live = await _current();
    if (live == null || !_bytesEqual(live.n, n)) {
      return false;
    }
    await _store.delete(kHandoffSessionStorageKey);
    _taken.add(live.n);
    return true;
  });

  Future<void> clear() =>
      _serial(() => _store.delete(kHandoffSessionStorageKey));

  /// Changes the live session's label (sanitized), keeping its key, nonce
  /// and expiry. Null when there is no live session.
  Future<HandoffSession?> setLabel(String label) =>
      _serial(() => _setLabel(label));

  Future<HandoffSession?> _setLabel(String label) async {
    final s = await _current();
    if (s == null) {
      return null;
    }
    final updated = s.withLabel(label);
    final priv = await s.eph.extractPrivateKeyBytes();
    await _write(priv, s.ephPublic, s.n, s.createdAt, updated.label);
    return updated;
  }

  Future<void> _write(
    List<int> priv,
    List<int> pub,
    List<int> n,
    DateTime createdAt,
    String label,
  ) {
    return _store.write(
      kHandoffSessionStorageKey,
      jsonEncode(<String, Object>{
        'ephPrivate': base64Encode(priv),
        'ephPublic': base64Encode(pub),
        'n': base64Encode(n),
        'createdAt': createdAt.toIso8601String(),
        'label': label,
      }),
    );
  }

  Future<HandoffSession?> _decode(String raw) async {
    try {
      final m = jsonDecode(raw);
      if (m is! Map<String, dynamic>) {
        return null;
      }
      final privB64 = m['ephPrivate'];
      final pubB64 = m['ephPublic'];
      final nB64 = m['n'];
      final created = m['createdAt'];
      final label = m['label'];
      if (privB64 is! String ||
          pubB64 is! String ||
          nB64 is! String ||
          created is! String ||
          label is! String) {
        return null;
      }
      final priv = base64Decode(privB64);
      final pub = base64Decode(pubB64);
      final n = base64Decode(nB64);
      if (priv.length != 32 || pub.length != 32 || n.length != 16) {
        return null;
      }
      final createdAt = DateTime.parse(created).toUtc();
      // Rebuild from the seed and check the stored public half matches.
      final kp = await X25519().newKeyPairFromSeed(priv);
      final data = await kp.extract();
      if (!_bytesEqual(data.publicKey.bytes, pub)) {
        return null;
      }
      return HandoffSession(
        eph: data,
        ephPublic: Uint8List.fromList(pub),
        n: Uint8List.fromList(n),
        createdAt: createdAt,
        label: sanitizeDeviceLabel(label),
      );
    } on FormatException {
      return null;
    } on ArgumentError {
      return null;
    }
  }
}

bool _bytesEqual(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
