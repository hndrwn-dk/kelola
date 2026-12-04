import 'dart:convert';
import 'dart:io';

import 'package:kelola/domain/services/lens_memo.dart';
import 'package:kelola/domain/services/service_detection.dart';

/// M52: host id → last [ServiceDetection]. A JSON file (no schema change).
/// A cache only: not a host fact and not vault-synced.
///
/// M53: a second JSON file ([memoFile]) keeps a [LensMemo] per host.
class ServiceLensStore {
  ServiceLensStore(File file, {File? memoFile})
    : _file = file,
      _memoFile = memoFile;

  ServiceLensStore.memory() : _file = null, _memoFile = null;

  final File? _file;
  final File? _memoFile;
  final Map<String, ServiceDetection> _memory = {};
  final Map<String, LensMemo> _memoMemory = {};

  /// Read-modify-write cycles run one at a time so concurrent writers
  /// (dashboard and fleet) cannot drop each other's entries.
  Future<void> _tail = Future<void>.value();

  Future<ServiceDetection?> read(String hostId) async =>
      (await _load())[hostId];

  Future<Map<String, ServiceDetection>> readAll() => _load();

  Future<void> write(String hostId, ServiceDetection detection) =>
      _serial(() async {
        final all = await _load()
          ..[hostId] = detection;
        await _save(all);
      });

  Future<LensMemo?> readMemo(String hostId) async =>
      (await _loadMemos())[hostId];

  Future<Map<String, LensMemo>> readAllMemos() => _loadMemos();

  /// Read-modify-write one host's memo, serialised with every other write.
  Future<void> updateMemo(
    String hostId,
    LensMemo Function(LensMemo current) f,
  ) => _serial(() async {
    final all = await _loadMemos();
    all[hostId] = f(all[hostId] ?? const LensMemo());
    await _saveMemos(all);
  });

  /// Host removed: forget its entry and memo.
  Future<void> remove(String hostId) => _serial(() async {
    final all = await _load();
    if (all.remove(hostId) != null) {
      await _save(all);
    }
    final memos = await _loadMemos();
    if (memos.remove(hostId) != null) {
      await _saveMemos(memos);
    }
  });

  Future<void> _serial(Future<void> Function() action) {
    final run = _tail.then((_) => action());
    _tail = run.then((_) {}, onError: (_) {});
    return run;
  }

  Future<void> _save(Map<String, ServiceDetection> all) async {
    final file = _file;
    if (file == null) {
      _memory
        ..clear()
        ..addAll(all);
      return;
    }
    await file.parent.create(recursive: true);
    await file.writeAsString(
      jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
    );
  }

  Future<Map<String, ServiceDetection>> _load() async {
    final file = _file;
    if (file == null) {
      return Map.of(_memory);
    }
    try {
      if (!await file.exists()) {
        return {};
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        return {};
      }
      final out = <String, ServiceDetection>{};
      for (final e in decoded.entries) {
        final d = e.key is String ? ServiceDetection.fromJson(e.value) : null;
        if (d != null) {
          out[e.key as String] = d;
        }
      }
      return out;
    } on FormatException {
      return {};
    }
  }

  Future<void> _saveMemos(Map<String, LensMemo> all) async {
    final file = _memoFile;
    if (_file == null || file == null) {
      _memoMemory
        ..clear()
        ..addAll(all);
      return;
    }
    await file.parent.create(recursive: true);
    // Whole or not at all: a write cut short leaves the old memo in place.
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(
      jsonEncode({for (final e in all.entries) e.key: e.value.toJson()}),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  Future<Map<String, LensMemo>> _loadMemos() async {
    final file = _memoFile;
    if (_file == null || file == null) {
      return Map.of(_memoMemory);
    }
    try {
      if (!await file.exists()) {
        return {};
      }
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map) {
        return {};
      }
      final out = <String, LensMemo>{};
      for (final e in decoded.entries) {
        final m = e.key is String ? LensMemo.fromJson(e.value) : null;
        if (m != null) {
          out[e.key as String] = m;
        }
      }
      return out;
    } on FormatException {
      return {};
    }
  }
}
