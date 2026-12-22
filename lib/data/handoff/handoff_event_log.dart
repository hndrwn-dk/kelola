import 'package:drift/drift.dart';
import 'package:kelola/data/db/database.dart';
import 'package:kelola/domain/handoff/handoff_payload.dart';
import 'package:uuid/uuid.dart';

/// Longest `handoff_events.error_excerpt` kept, in characters.
const int kHandoffExcerptMax = 200;

final RegExp _controlChars = RegExp(r'[\x00-\x1f\x7f]');
final RegExp _spaces = RegExp(r'\s+');

/// A long base64 run: an SSH key blob looks like this, so it is masked even
/// when it is not one of the known [secrets].
final RegExp _base64Run = RegExp(r'[A-Za-z0-9+/]{40,}={0,2}');

/// One line of at most [kHandoffExcerptMax] characters from [raw] (stderr or
/// an error message), or null when nothing is left. Each of [secrets] (key
/// lines, key parts and their base64 blobs) is masked first, then any long
/// base64 run, so key material never reaches `handoff_events`.
String? handoffErrorExcerpt(String? raw, {Iterable<String> secrets = const []}) {
  if (raw == null) {
    return null;
  }
  var s = raw;
  final known = secrets.where((k) => k.isNotEmpty).toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  for (final k in known) {
    s = s.replaceAll(k, '<key>');
  }
  s = s
      .replaceAll(_base64Run, '<key>')
      .replaceAll(_controlChars, ' ')
      .replaceAll(_spaces, ' ')
      .trim();
  if (s.isEmpty) {
    return null;
  }
  final runes = s.runes.toList();
  if (runes.length > kHandoffExcerptMax) {
    s = String.fromCharCodes(runes.take(kHandoffExcerptMax)).trimRight();
  }
  return s;
}

/// Writes and reads the local `handoff_events` log (M60.2 §3.12). Local
/// only: never exported, never in a vault snapshot or a handoff bundle.
class HandoffEventLog {
  HandoffEventLog(this._db, {DateTime Function()? clock})
      : _clock = clock ?? DateTime.now;

  final KelolaDatabase _db;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  static const roles = {'old', 'new'};
  static const actions = {'rollout', 'verify', 'revoke', 'bundle'};

  /// Adds one row. [peerLabel] is sanitized and [errorExcerpt] is passed
  /// through [handoffErrorExcerpt] again, so a caller cannot store a longer
  /// or multi-line excerpt.
  Future<void> record({
    required String role,
    required String peerLabel,
    required String peerKeyFp,
    String? hostId,
    required String action,
    required String result,
    String? errorExcerpt,
  }) async {
    if (!roles.contains(role)) {
      throw ArgumentError.value(role, 'role');
    }
    if (!actions.contains(action)) {
      throw ArgumentError.value(action, 'action');
    }
    await _db.into(_db.handoffEvents).insert(
          HandoffEventsCompanion.insert(
            id: _uuid.v7(),
            timestampUtc: _clock().toUtc(),
            role: role,
            peerLabel: sanitizeDeviceLabel(peerLabel),
            peerKeyFp: peerKeyFp,
            hostId: Value(hostId),
            action: action,
            result: result,
            errorExcerpt: Value(handoffErrorExcerpt(errorExcerpt)),
          ),
        );
  }

  /// All rows, newest first.
  Future<List<HandoffEventRow>> list() {
    return (_db.select(_db.handoffEvents)
          ..orderBy([
            (t) => OrderingTerm.desc(t.timestampUtc),
            (t) => OrderingTerm.desc(t.id),
          ]))
        .get();
  }
}
