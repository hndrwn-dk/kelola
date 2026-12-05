import 'package:kelola/domain/services/service_catalog.dart';

/// M53: which database access leg worked for a service on a host.
enum DbAccess { plain, sudo, denied }

/// M53: small per-host facts kept beside the service detection cache.
/// Not a host fact and not vault-synced.
class LensMemo {
  const LensMemo({
    this.dbAccess = const {},
    this.apacheModPhp,
    this.modPhpReadAt,
  });

  /// The leg that worked (or `denied`) per database engine.
  final Map<ServiceId, DbAccess> dbAccess;

  /// Whether Apache loads mod_php; null when never read.
  final bool? apacheModPhp;
  final DateTime? modPhpReadAt;

  LensMemo copyWith({
    Map<ServiceId, DbAccess>? dbAccess,
    bool? apacheModPhp,
    DateTime? modPhpReadAt,
  }) => LensMemo(
    dbAccess: dbAccess ?? this.dbAccess,
    apacheModPhp: apacheModPhp ?? this.apacheModPhp,
    modPhpReadAt: modPhpReadAt ?? this.modPhpReadAt,
  );

  Map<String, Object?> toJson() => {
    'dbAccess': {for (final e in dbAccess.entries) e.key.name: e.value.name},
    if (apacheModPhp != null) 'apacheModPhp': apacheModPhp,
    if (modPhpReadAt != null)
      'modPhpReadAt': modPhpReadAt!.toUtc().toIso8601String(),
  };

  /// Junk reads as null; unknown ids or legs inside are skipped.
  static LensMemo? fromJson(Object? json) {
    if (json is! Map) {
      return null;
    }
    final access = <ServiceId, DbAccess>{};
    final raw = json['dbAccess'];
    if (raw is Map) {
      for (final e in raw.entries) {
        final id = _byName(ServiceId.values, e.key);
        final leg = _byName(DbAccess.values, e.value);
        if (id != null && leg != null) {
          access[id] = leg;
        }
      }
    }
    final mod = json['apacheModPhp'];
    final at = json['modPhpReadAt'];
    return LensMemo(
      dbAccess: access,
      apacheModPhp: mod is bool ? mod : null,
      modPhpReadAt: at is String ? DateTime.tryParse(at)?.toUtc() : null,
    );
  }

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) {
        return v;
      }
    }
    return null;
  }
}
