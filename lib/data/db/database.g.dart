// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $HostsTable extends Hosts with TableInfo<$HostsTable, HostRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HostsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addressMeta = const VerificationMeta(
    'address',
  );
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
    'address',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _portMeta = const VerificationMeta('port');
  @override
  late final GeneratedColumn<int> port = GeneratedColumn<int>(
    'port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(22),
  );
  static const VerificationMeta _usernameMeta = const VerificationMeta(
    'username',
  );
  @override
  late final GeneratedColumn<String> username = GeneratedColumn<String>(
    'username',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _keyAliasMeta = const VerificationMeta(
    'keyAlias',
  );
  @override
  late final GeneratedColumn<String> keyAlias = GeneratedColumn<String>(
    'key_alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _jumpHostIdMeta = const VerificationMeta(
    'jumpHostId',
  );
  @override
  late final GeneratedColumn<String> jumpHostId = GeneratedColumn<String>(
    'jump_host_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readOnlyMeta = const VerificationMeta(
    'readOnly',
  );
  @override
  late final GeneratedColumn<bool> readOnly = GeneratedColumn<bool>(
    'read_only',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("read_only" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastRttMsMeta = const VerificationMeta(
    'lastRttMs',
  );
  @override
  late final GeneratedColumn<int> lastRttMs = GeneratedColumn<int>(
    'last_rtt_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attentionMeta = const VerificationMeta(
    'attention',
  );
  @override
  late final GeneratedColumn<String> attention = GeneratedColumn<String>(
    'attention',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _failedUnitCountMeta = const VerificationMeta(
    'failedUnitCount',
  );
  @override
  late final GeneratedColumn<int> failedUnitCount = GeneratedColumn<int>(
    'failed_unit_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _diskRootPercentMeta = const VerificationMeta(
    'diskRootPercent',
  );
  @override
  late final GeneratedColumn<int> diskRootPercent = GeneratedColumn<int>(
    'disk_root_percent',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attentionAtMeta = const VerificationMeta(
    'attentionAt',
  );
  @override
  late final GeneratedColumn<DateTime> attentionAt = GeneratedColumn<DateTime>(
    'attention_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSeenAtMeta = const VerificationMeta(
    'lastSeenAt',
  );
  @override
  late final GeneratedColumn<DateTime> lastSeenAt = GeneratedColumn<DateTime>(
    'last_seen_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sudoNeedsPasswordMeta = const VerificationMeta(
    'sudoNeedsPassword',
  );
  @override
  late final GeneratedColumn<bool> sudoNeedsPassword = GeneratedColumn<bool>(
    'sudo_needs_password',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("sudo_needs_password" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _agentForwardMeta = const VerificationMeta(
    'agentForward',
  );
  @override
  late final GeneratedColumn<bool> agentForward = GeneratedColumn<bool>(
    'agent_forward',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("agent_forward" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sshCertificateMeta = const VerificationMeta(
    'sshCertificate',
  );
  @override
  late final GeneratedColumn<String> sshCertificate = GeneratedColumn<String>(
    'ssh_certificate',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _trustedKeyFpMeta = const VerificationMeta(
    'trustedKeyFp',
  );
  @override
  late final GeneratedColumn<String> trustedKeyFp = GeneratedColumn<String>(
    'trusted_key_fp',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    alias,
    address,
    port,
    username,
    keyAlias,
    jumpHostId,
    readOnly,
    sortOrder,
    note,
    lastRttMs,
    attention,
    failedUnitCount,
    diskRootPercent,
    attentionAt,
    lastSeenAt,
    createdAt,
    updatedAt,
    sudoNeedsPassword,
    agentForward,
    sshCertificate,
    trustedKeyFp,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hosts';
  @override
  VerificationContext validateIntegrity(
    Insertable<HostRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('alias')) {
      context.handle(
        _aliasMeta,
        alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta),
      );
    } else if (isInserting) {
      context.missing(_aliasMeta);
    }
    if (data.containsKey('address')) {
      context.handle(
        _addressMeta,
        address.isAcceptableOrUnknown(data['address']!, _addressMeta),
      );
    } else if (isInserting) {
      context.missing(_addressMeta);
    }
    if (data.containsKey('port')) {
      context.handle(
        _portMeta,
        port.isAcceptableOrUnknown(data['port']!, _portMeta),
      );
    }
    if (data.containsKey('username')) {
      context.handle(
        _usernameMeta,
        username.isAcceptableOrUnknown(data['username']!, _usernameMeta),
      );
    } else if (isInserting) {
      context.missing(_usernameMeta);
    }
    if (data.containsKey('key_alias')) {
      context.handle(
        _keyAliasMeta,
        keyAlias.isAcceptableOrUnknown(data['key_alias']!, _keyAliasMeta),
      );
    } else if (isInserting) {
      context.missing(_keyAliasMeta);
    }
    if (data.containsKey('jump_host_id')) {
      context.handle(
        _jumpHostIdMeta,
        jumpHostId.isAcceptableOrUnknown(
          data['jump_host_id']!,
          _jumpHostIdMeta,
        ),
      );
    }
    if (data.containsKey('read_only')) {
      context.handle(
        _readOnlyMeta,
        readOnly.isAcceptableOrUnknown(data['read_only']!, _readOnlyMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('last_rtt_ms')) {
      context.handle(
        _lastRttMsMeta,
        lastRttMs.isAcceptableOrUnknown(data['last_rtt_ms']!, _lastRttMsMeta),
      );
    }
    if (data.containsKey('attention')) {
      context.handle(
        _attentionMeta,
        attention.isAcceptableOrUnknown(data['attention']!, _attentionMeta),
      );
    }
    if (data.containsKey('failed_unit_count')) {
      context.handle(
        _failedUnitCountMeta,
        failedUnitCount.isAcceptableOrUnknown(
          data['failed_unit_count']!,
          _failedUnitCountMeta,
        ),
      );
    }
    if (data.containsKey('disk_root_percent')) {
      context.handle(
        _diskRootPercentMeta,
        diskRootPercent.isAcceptableOrUnknown(
          data['disk_root_percent']!,
          _diskRootPercentMeta,
        ),
      );
    }
    if (data.containsKey('attention_at')) {
      context.handle(
        _attentionAtMeta,
        attentionAt.isAcceptableOrUnknown(
          data['attention_at']!,
          _attentionAtMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_at')) {
      context.handle(
        _lastSeenAtMeta,
        lastSeenAt.isAcceptableOrUnknown(
          data['last_seen_at']!,
          _lastSeenAtMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('sudo_needs_password')) {
      context.handle(
        _sudoNeedsPasswordMeta,
        sudoNeedsPassword.isAcceptableOrUnknown(
          data['sudo_needs_password']!,
          _sudoNeedsPasswordMeta,
        ),
      );
    }
    if (data.containsKey('agent_forward')) {
      context.handle(
        _agentForwardMeta,
        agentForward.isAcceptableOrUnknown(
          data['agent_forward']!,
          _agentForwardMeta,
        ),
      );
    }
    if (data.containsKey('ssh_certificate')) {
      context.handle(
        _sshCertificateMeta,
        sshCertificate.isAcceptableOrUnknown(
          data['ssh_certificate']!,
          _sshCertificateMeta,
        ),
      );
    }
    if (data.containsKey('trusted_key_fp')) {
      context.handle(
        _trustedKeyFpMeta,
        trustedKeyFp.isAcceptableOrUnknown(
          data['trusted_key_fp']!,
          _trustedKeyFpMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HostRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HostRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      )!,
      address: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}address'],
      )!,
      port: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}port'],
      )!,
      username: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}username'],
      )!,
      keyAlias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_alias'],
      )!,
      jumpHostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}jump_host_id'],
      ),
      readOnly: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}read_only'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      lastRttMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_rtt_ms'],
      ),
      attention: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attention'],
      )!,
      failedUnitCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_unit_count'],
      ),
      diskRootPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}disk_root_percent'],
      ),
      attentionAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}attention_at'],
      ),
      lastSeenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}last_seen_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      ),
      sudoNeedsPassword: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}sudo_needs_password'],
      )!,
      agentForward: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}agent_forward'],
      )!,
      sshCertificate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}ssh_certificate'],
      ),
      trustedKeyFp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}trusted_key_fp'],
      ),
    );
  }

  @override
  $HostsTable createAlias(String alias) {
    return $HostsTable(attachedDatabase, alias);
  }
}

class HostRow extends DataClass implements Insertable<HostRow> {
  final String id;
  final String alias;
  final String address;
  final int port;
  final String username;
  final String keyAlias;
  final String? jumpHostId;
  final bool readOnly;
  final int sortOrder;
  final String? note;
  final int? lastRttMs;
  final String attention;
  final int? failedUnitCount;
  final int? diskRootPercent;
  final DateTime? attentionAt;
  final DateTime? lastSeenAt;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool sudoNeedsPassword;
  final bool agentForward;
  final String? sshCertificate;

  /// 'SHA256:…' of the device key this host last accepted. Null means unknown.
  /// Per phone: never put in a vault record, a backup or a handoff bundle.
  final String? trustedKeyFp;
  const HostRow({
    required this.id,
    required this.alias,
    required this.address,
    required this.port,
    required this.username,
    required this.keyAlias,
    this.jumpHostId,
    required this.readOnly,
    required this.sortOrder,
    this.note,
    this.lastRttMs,
    required this.attention,
    this.failedUnitCount,
    this.diskRootPercent,
    this.attentionAt,
    this.lastSeenAt,
    required this.createdAt,
    this.updatedAt,
    required this.sudoNeedsPassword,
    required this.agentForward,
    this.sshCertificate,
    this.trustedKeyFp,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['alias'] = Variable<String>(alias);
    map['address'] = Variable<String>(address);
    map['port'] = Variable<int>(port);
    map['username'] = Variable<String>(username);
    map['key_alias'] = Variable<String>(keyAlias);
    if (!nullToAbsent || jumpHostId != null) {
      map['jump_host_id'] = Variable<String>(jumpHostId);
    }
    map['read_only'] = Variable<bool>(readOnly);
    map['sort_order'] = Variable<int>(sortOrder);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || lastRttMs != null) {
      map['last_rtt_ms'] = Variable<int>(lastRttMs);
    }
    map['attention'] = Variable<String>(attention);
    if (!nullToAbsent || failedUnitCount != null) {
      map['failed_unit_count'] = Variable<int>(failedUnitCount);
    }
    if (!nullToAbsent || diskRootPercent != null) {
      map['disk_root_percent'] = Variable<int>(diskRootPercent);
    }
    if (!nullToAbsent || attentionAt != null) {
      map['attention_at'] = Variable<DateTime>(attentionAt);
    }
    if (!nullToAbsent || lastSeenAt != null) {
      map['last_seen_at'] = Variable<DateTime>(lastSeenAt);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<DateTime>(updatedAt);
    }
    map['sudo_needs_password'] = Variable<bool>(sudoNeedsPassword);
    map['agent_forward'] = Variable<bool>(agentForward);
    if (!nullToAbsent || sshCertificate != null) {
      map['ssh_certificate'] = Variable<String>(sshCertificate);
    }
    if (!nullToAbsent || trustedKeyFp != null) {
      map['trusted_key_fp'] = Variable<String>(trustedKeyFp);
    }
    return map;
  }

  HostsCompanion toCompanion(bool nullToAbsent) {
    return HostsCompanion(
      id: Value(id),
      alias: Value(alias),
      address: Value(address),
      port: Value(port),
      username: Value(username),
      keyAlias: Value(keyAlias),
      jumpHostId: jumpHostId == null && nullToAbsent
          ? const Value.absent()
          : Value(jumpHostId),
      readOnly: Value(readOnly),
      sortOrder: Value(sortOrder),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      lastRttMs: lastRttMs == null && nullToAbsent
          ? const Value.absent()
          : Value(lastRttMs),
      attention: Value(attention),
      failedUnitCount: failedUnitCount == null && nullToAbsent
          ? const Value.absent()
          : Value(failedUnitCount),
      diskRootPercent: diskRootPercent == null && nullToAbsent
          ? const Value.absent()
          : Value(diskRootPercent),
      attentionAt: attentionAt == null && nullToAbsent
          ? const Value.absent()
          : Value(attentionAt),
      lastSeenAt: lastSeenAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastSeenAt),
      createdAt: Value(createdAt),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      sudoNeedsPassword: Value(sudoNeedsPassword),
      agentForward: Value(agentForward),
      sshCertificate: sshCertificate == null && nullToAbsent
          ? const Value.absent()
          : Value(sshCertificate),
      trustedKeyFp: trustedKeyFp == null && nullToAbsent
          ? const Value.absent()
          : Value(trustedKeyFp),
    );
  }

  factory HostRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HostRow(
      id: serializer.fromJson<String>(json['id']),
      alias: serializer.fromJson<String>(json['alias']),
      address: serializer.fromJson<String>(json['address']),
      port: serializer.fromJson<int>(json['port']),
      username: serializer.fromJson<String>(json['username']),
      keyAlias: serializer.fromJson<String>(json['keyAlias']),
      jumpHostId: serializer.fromJson<String?>(json['jumpHostId']),
      readOnly: serializer.fromJson<bool>(json['readOnly']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
      note: serializer.fromJson<String?>(json['note']),
      lastRttMs: serializer.fromJson<int?>(json['lastRttMs']),
      attention: serializer.fromJson<String>(json['attention']),
      failedUnitCount: serializer.fromJson<int?>(json['failedUnitCount']),
      diskRootPercent: serializer.fromJson<int?>(json['diskRootPercent']),
      attentionAt: serializer.fromJson<DateTime?>(json['attentionAt']),
      lastSeenAt: serializer.fromJson<DateTime?>(json['lastSeenAt']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime?>(json['updatedAt']),
      sudoNeedsPassword: serializer.fromJson<bool>(json['sudoNeedsPassword']),
      agentForward: serializer.fromJson<bool>(json['agentForward']),
      sshCertificate: serializer.fromJson<String?>(json['sshCertificate']),
      trustedKeyFp: serializer.fromJson<String?>(json['trustedKeyFp']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'alias': serializer.toJson<String>(alias),
      'address': serializer.toJson<String>(address),
      'port': serializer.toJson<int>(port),
      'username': serializer.toJson<String>(username),
      'keyAlias': serializer.toJson<String>(keyAlias),
      'jumpHostId': serializer.toJson<String?>(jumpHostId),
      'readOnly': serializer.toJson<bool>(readOnly),
      'sortOrder': serializer.toJson<int>(sortOrder),
      'note': serializer.toJson<String?>(note),
      'lastRttMs': serializer.toJson<int?>(lastRttMs),
      'attention': serializer.toJson<String>(attention),
      'failedUnitCount': serializer.toJson<int?>(failedUnitCount),
      'diskRootPercent': serializer.toJson<int?>(diskRootPercent),
      'attentionAt': serializer.toJson<DateTime?>(attentionAt),
      'lastSeenAt': serializer.toJson<DateTime?>(lastSeenAt),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime?>(updatedAt),
      'sudoNeedsPassword': serializer.toJson<bool>(sudoNeedsPassword),
      'agentForward': serializer.toJson<bool>(agentForward),
      'sshCertificate': serializer.toJson<String?>(sshCertificate),
      'trustedKeyFp': serializer.toJson<String?>(trustedKeyFp),
    };
  }

  HostRow copyWith({
    String? id,
    String? alias,
    String? address,
    int? port,
    String? username,
    String? keyAlias,
    Value<String?> jumpHostId = const Value.absent(),
    bool? readOnly,
    int? sortOrder,
    Value<String?> note = const Value.absent(),
    Value<int?> lastRttMs = const Value.absent(),
    String? attention,
    Value<int?> failedUnitCount = const Value.absent(),
    Value<int?> diskRootPercent = const Value.absent(),
    Value<DateTime?> attentionAt = const Value.absent(),
    Value<DateTime?> lastSeenAt = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> updatedAt = const Value.absent(),
    bool? sudoNeedsPassword,
    bool? agentForward,
    Value<String?> sshCertificate = const Value.absent(),
    Value<String?> trustedKeyFp = const Value.absent(),
  }) => HostRow(
    id: id ?? this.id,
    alias: alias ?? this.alias,
    address: address ?? this.address,
    port: port ?? this.port,
    username: username ?? this.username,
    keyAlias: keyAlias ?? this.keyAlias,
    jumpHostId: jumpHostId.present ? jumpHostId.value : this.jumpHostId,
    readOnly: readOnly ?? this.readOnly,
    sortOrder: sortOrder ?? this.sortOrder,
    note: note.present ? note.value : this.note,
    lastRttMs: lastRttMs.present ? lastRttMs.value : this.lastRttMs,
    attention: attention ?? this.attention,
    failedUnitCount: failedUnitCount.present
        ? failedUnitCount.value
        : this.failedUnitCount,
    diskRootPercent: diskRootPercent.present
        ? diskRootPercent.value
        : this.diskRootPercent,
    attentionAt: attentionAt.present ? attentionAt.value : this.attentionAt,
    lastSeenAt: lastSeenAt.present ? lastSeenAt.value : this.lastSeenAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    sudoNeedsPassword: sudoNeedsPassword ?? this.sudoNeedsPassword,
    agentForward: agentForward ?? this.agentForward,
    sshCertificate: sshCertificate.present
        ? sshCertificate.value
        : this.sshCertificate,
    trustedKeyFp: trustedKeyFp.present ? trustedKeyFp.value : this.trustedKeyFp,
  );
  HostRow copyWithCompanion(HostsCompanion data) {
    return HostRow(
      id: data.id.present ? data.id.value : this.id,
      alias: data.alias.present ? data.alias.value : this.alias,
      address: data.address.present ? data.address.value : this.address,
      port: data.port.present ? data.port.value : this.port,
      username: data.username.present ? data.username.value : this.username,
      keyAlias: data.keyAlias.present ? data.keyAlias.value : this.keyAlias,
      jumpHostId: data.jumpHostId.present
          ? data.jumpHostId.value
          : this.jumpHostId,
      readOnly: data.readOnly.present ? data.readOnly.value : this.readOnly,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
      note: data.note.present ? data.note.value : this.note,
      lastRttMs: data.lastRttMs.present ? data.lastRttMs.value : this.lastRttMs,
      attention: data.attention.present ? data.attention.value : this.attention,
      failedUnitCount: data.failedUnitCount.present
          ? data.failedUnitCount.value
          : this.failedUnitCount,
      diskRootPercent: data.diskRootPercent.present
          ? data.diskRootPercent.value
          : this.diskRootPercent,
      attentionAt: data.attentionAt.present
          ? data.attentionAt.value
          : this.attentionAt,
      lastSeenAt: data.lastSeenAt.present
          ? data.lastSeenAt.value
          : this.lastSeenAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      sudoNeedsPassword: data.sudoNeedsPassword.present
          ? data.sudoNeedsPassword.value
          : this.sudoNeedsPassword,
      agentForward: data.agentForward.present
          ? data.agentForward.value
          : this.agentForward,
      sshCertificate: data.sshCertificate.present
          ? data.sshCertificate.value
          : this.sshCertificate,
      trustedKeyFp: data.trustedKeyFp.present
          ? data.trustedKeyFp.value
          : this.trustedKeyFp,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HostRow(')
          ..write('id: $id, ')
          ..write('alias: $alias, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('username: $username, ')
          ..write('keyAlias: $keyAlias, ')
          ..write('jumpHostId: $jumpHostId, ')
          ..write('readOnly: $readOnly, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('note: $note, ')
          ..write('lastRttMs: $lastRttMs, ')
          ..write('attention: $attention, ')
          ..write('failedUnitCount: $failedUnitCount, ')
          ..write('diskRootPercent: $diskRootPercent, ')
          ..write('attentionAt: $attentionAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sudoNeedsPassword: $sudoNeedsPassword, ')
          ..write('agentForward: $agentForward, ')
          ..write('sshCertificate: $sshCertificate, ')
          ..write('trustedKeyFp: $trustedKeyFp')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    alias,
    address,
    port,
    username,
    keyAlias,
    jumpHostId,
    readOnly,
    sortOrder,
    note,
    lastRttMs,
    attention,
    failedUnitCount,
    diskRootPercent,
    attentionAt,
    lastSeenAt,
    createdAt,
    updatedAt,
    sudoNeedsPassword,
    agentForward,
    sshCertificate,
    trustedKeyFp,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HostRow &&
          other.id == this.id &&
          other.alias == this.alias &&
          other.address == this.address &&
          other.port == this.port &&
          other.username == this.username &&
          other.keyAlias == this.keyAlias &&
          other.jumpHostId == this.jumpHostId &&
          other.readOnly == this.readOnly &&
          other.sortOrder == this.sortOrder &&
          other.note == this.note &&
          other.lastRttMs == this.lastRttMs &&
          other.attention == this.attention &&
          other.failedUnitCount == this.failedUnitCount &&
          other.diskRootPercent == this.diskRootPercent &&
          other.attentionAt == this.attentionAt &&
          other.lastSeenAt == this.lastSeenAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt &&
          other.sudoNeedsPassword == this.sudoNeedsPassword &&
          other.agentForward == this.agentForward &&
          other.sshCertificate == this.sshCertificate &&
          other.trustedKeyFp == this.trustedKeyFp);
}

class HostsCompanion extends UpdateCompanion<HostRow> {
  final Value<String> id;
  final Value<String> alias;
  final Value<String> address;
  final Value<int> port;
  final Value<String> username;
  final Value<String> keyAlias;
  final Value<String?> jumpHostId;
  final Value<bool> readOnly;
  final Value<int> sortOrder;
  final Value<String?> note;
  final Value<int?> lastRttMs;
  final Value<String> attention;
  final Value<int?> failedUnitCount;
  final Value<int?> diskRootPercent;
  final Value<DateTime?> attentionAt;
  final Value<DateTime?> lastSeenAt;
  final Value<DateTime> createdAt;
  final Value<DateTime?> updatedAt;
  final Value<bool> sudoNeedsPassword;
  final Value<bool> agentForward;
  final Value<String?> sshCertificate;
  final Value<String?> trustedKeyFp;
  final Value<int> rowid;
  const HostsCompanion({
    this.id = const Value.absent(),
    this.alias = const Value.absent(),
    this.address = const Value.absent(),
    this.port = const Value.absent(),
    this.username = const Value.absent(),
    this.keyAlias = const Value.absent(),
    this.jumpHostId = const Value.absent(),
    this.readOnly = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.note = const Value.absent(),
    this.lastRttMs = const Value.absent(),
    this.attention = const Value.absent(),
    this.failedUnitCount = const Value.absent(),
    this.diskRootPercent = const Value.absent(),
    this.attentionAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.sudoNeedsPassword = const Value.absent(),
    this.agentForward = const Value.absent(),
    this.sshCertificate = const Value.absent(),
    this.trustedKeyFp = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HostsCompanion.insert({
    required String id,
    required String alias,
    required String address,
    this.port = const Value.absent(),
    required String username,
    required String keyAlias,
    this.jumpHostId = const Value.absent(),
    this.readOnly = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.note = const Value.absent(),
    this.lastRttMs = const Value.absent(),
    this.attention = const Value.absent(),
    this.failedUnitCount = const Value.absent(),
    this.diskRootPercent = const Value.absent(),
    this.attentionAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    required DateTime createdAt,
    this.updatedAt = const Value.absent(),
    this.sudoNeedsPassword = const Value.absent(),
    this.agentForward = const Value.absent(),
    this.sshCertificate = const Value.absent(),
    this.trustedKeyFp = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       alias = Value(alias),
       address = Value(address),
       username = Value(username),
       keyAlias = Value(keyAlias),
       createdAt = Value(createdAt);
  static Insertable<HostRow> custom({
    Expression<String>? id,
    Expression<String>? alias,
    Expression<String>? address,
    Expression<int>? port,
    Expression<String>? username,
    Expression<String>? keyAlias,
    Expression<String>? jumpHostId,
    Expression<bool>? readOnly,
    Expression<int>? sortOrder,
    Expression<String>? note,
    Expression<int>? lastRttMs,
    Expression<String>? attention,
    Expression<int>? failedUnitCount,
    Expression<int>? diskRootPercent,
    Expression<DateTime>? attentionAt,
    Expression<DateTime>? lastSeenAt,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<bool>? sudoNeedsPassword,
    Expression<bool>? agentForward,
    Expression<String>? sshCertificate,
    Expression<String>? trustedKeyFp,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (alias != null) 'alias': alias,
      if (address != null) 'address': address,
      if (port != null) 'port': port,
      if (username != null) 'username': username,
      if (keyAlias != null) 'key_alias': keyAlias,
      if (jumpHostId != null) 'jump_host_id': jumpHostId,
      if (readOnly != null) 'read_only': readOnly,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (note != null) 'note': note,
      if (lastRttMs != null) 'last_rtt_ms': lastRttMs,
      if (attention != null) 'attention': attention,
      if (failedUnitCount != null) 'failed_unit_count': failedUnitCount,
      if (diskRootPercent != null) 'disk_root_percent': diskRootPercent,
      if (attentionAt != null) 'attention_at': attentionAt,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (sudoNeedsPassword != null) 'sudo_needs_password': sudoNeedsPassword,
      if (agentForward != null) 'agent_forward': agentForward,
      if (sshCertificate != null) 'ssh_certificate': sshCertificate,
      if (trustedKeyFp != null) 'trusted_key_fp': trustedKeyFp,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HostsCompanion copyWith({
    Value<String>? id,
    Value<String>? alias,
    Value<String>? address,
    Value<int>? port,
    Value<String>? username,
    Value<String>? keyAlias,
    Value<String?>? jumpHostId,
    Value<bool>? readOnly,
    Value<int>? sortOrder,
    Value<String?>? note,
    Value<int?>? lastRttMs,
    Value<String>? attention,
    Value<int?>? failedUnitCount,
    Value<int?>? diskRootPercent,
    Value<DateTime?>? attentionAt,
    Value<DateTime?>? lastSeenAt,
    Value<DateTime>? createdAt,
    Value<DateTime?>? updatedAt,
    Value<bool>? sudoNeedsPassword,
    Value<bool>? agentForward,
    Value<String?>? sshCertificate,
    Value<String?>? trustedKeyFp,
    Value<int>? rowid,
  }) {
    return HostsCompanion(
      id: id ?? this.id,
      alias: alias ?? this.alias,
      address: address ?? this.address,
      port: port ?? this.port,
      username: username ?? this.username,
      keyAlias: keyAlias ?? this.keyAlias,
      jumpHostId: jumpHostId ?? this.jumpHostId,
      readOnly: readOnly ?? this.readOnly,
      sortOrder: sortOrder ?? this.sortOrder,
      note: note ?? this.note,
      lastRttMs: lastRttMs ?? this.lastRttMs,
      attention: attention ?? this.attention,
      failedUnitCount: failedUnitCount ?? this.failedUnitCount,
      diskRootPercent: diskRootPercent ?? this.diskRootPercent,
      attentionAt: attentionAt ?? this.attentionAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      sudoNeedsPassword: sudoNeedsPassword ?? this.sudoNeedsPassword,
      agentForward: agentForward ?? this.agentForward,
      sshCertificate: sshCertificate ?? this.sshCertificate,
      trustedKeyFp: trustedKeyFp ?? this.trustedKeyFp,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (port.present) {
      map['port'] = Variable<int>(port.value);
    }
    if (username.present) {
      map['username'] = Variable<String>(username.value);
    }
    if (keyAlias.present) {
      map['key_alias'] = Variable<String>(keyAlias.value);
    }
    if (jumpHostId.present) {
      map['jump_host_id'] = Variable<String>(jumpHostId.value);
    }
    if (readOnly.present) {
      map['read_only'] = Variable<bool>(readOnly.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (lastRttMs.present) {
      map['last_rtt_ms'] = Variable<int>(lastRttMs.value);
    }
    if (attention.present) {
      map['attention'] = Variable<String>(attention.value);
    }
    if (failedUnitCount.present) {
      map['failed_unit_count'] = Variable<int>(failedUnitCount.value);
    }
    if (diskRootPercent.present) {
      map['disk_root_percent'] = Variable<int>(diskRootPercent.value);
    }
    if (attentionAt.present) {
      map['attention_at'] = Variable<DateTime>(attentionAt.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<DateTime>(lastSeenAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (sudoNeedsPassword.present) {
      map['sudo_needs_password'] = Variable<bool>(sudoNeedsPassword.value);
    }
    if (agentForward.present) {
      map['agent_forward'] = Variable<bool>(agentForward.value);
    }
    if (sshCertificate.present) {
      map['ssh_certificate'] = Variable<String>(sshCertificate.value);
    }
    if (trustedKeyFp.present) {
      map['trusted_key_fp'] = Variable<String>(trustedKeyFp.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HostsCompanion(')
          ..write('id: $id, ')
          ..write('alias: $alias, ')
          ..write('address: $address, ')
          ..write('port: $port, ')
          ..write('username: $username, ')
          ..write('keyAlias: $keyAlias, ')
          ..write('jumpHostId: $jumpHostId, ')
          ..write('readOnly: $readOnly, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('note: $note, ')
          ..write('lastRttMs: $lastRttMs, ')
          ..write('attention: $attention, ')
          ..write('failedUnitCount: $failedUnitCount, ')
          ..write('diskRootPercent: $diskRootPercent, ')
          ..write('attentionAt: $attentionAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('sudoNeedsPassword: $sudoNeedsPassword, ')
          ..write('agentForward: $agentForward, ')
          ..write('sshCertificate: $sshCertificate, ')
          ..write('trustedKeyFp: $trustedKeyFp, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HostKeysTable extends HostKeys
    with TableInfo<$HostKeysTable, HostKeyRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HostKeysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _algorithmMeta = const VerificationMeta(
    'algorithm',
  );
  @override
  late final GeneratedColumn<String> algorithm = GeneratedColumn<String>(
    'algorithm',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pinnedAtMeta = const VerificationMeta(
    'pinnedAt',
  );
  @override
  late final GeneratedColumn<DateTime> pinnedAt = GeneratedColumn<DateTime>(
    'pinned_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    hostId,
    algorithm,
    fingerprint,
    pinnedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'host_keys';
  @override
  VerificationContext validateIntegrity(
    Insertable<HostKeyRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('algorithm')) {
      context.handle(
        _algorithmMeta,
        algorithm.isAcceptableOrUnknown(data['algorithm']!, _algorithmMeta),
      );
    } else if (isInserting) {
      context.missing(_algorithmMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('pinned_at')) {
      context.handle(
        _pinnedAtMeta,
        pinnedAt.isAcceptableOrUnknown(data['pinned_at']!, _pinnedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_pinnedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId};
  @override
  HostKeyRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HostKeyRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      algorithm: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}algorithm'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      pinnedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}pinned_at'],
      )!,
    );
  }

  @override
  $HostKeysTable createAlias(String alias) {
    return $HostKeysTable(attachedDatabase, alias);
  }
}

class HostKeyRow extends DataClass implements Insertable<HostKeyRow> {
  final String hostId;
  final String algorithm;
  final String fingerprint;
  final DateTime pinnedAt;
  const HostKeyRow({
    required this.hostId,
    required this.algorithm,
    required this.fingerprint,
    required this.pinnedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['algorithm'] = Variable<String>(algorithm);
    map['fingerprint'] = Variable<String>(fingerprint);
    map['pinned_at'] = Variable<DateTime>(pinnedAt);
    return map;
  }

  HostKeysCompanion toCompanion(bool nullToAbsent) {
    return HostKeysCompanion(
      hostId: Value(hostId),
      algorithm: Value(algorithm),
      fingerprint: Value(fingerprint),
      pinnedAt: Value(pinnedAt),
    );
  }

  factory HostKeyRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HostKeyRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      algorithm: serializer.fromJson<String>(json['algorithm']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      pinnedAt: serializer.fromJson<DateTime>(json['pinnedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'algorithm': serializer.toJson<String>(algorithm),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'pinnedAt': serializer.toJson<DateTime>(pinnedAt),
    };
  }

  HostKeyRow copyWith({
    String? hostId,
    String? algorithm,
    String? fingerprint,
    DateTime? pinnedAt,
  }) => HostKeyRow(
    hostId: hostId ?? this.hostId,
    algorithm: algorithm ?? this.algorithm,
    fingerprint: fingerprint ?? this.fingerprint,
    pinnedAt: pinnedAt ?? this.pinnedAt,
  );
  HostKeyRow copyWithCompanion(HostKeysCompanion data) {
    return HostKeyRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      algorithm: data.algorithm.present ? data.algorithm.value : this.algorithm,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      pinnedAt: data.pinnedAt.present ? data.pinnedAt.value : this.pinnedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HostKeyRow(')
          ..write('hostId: $hostId, ')
          ..write('algorithm: $algorithm, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('pinnedAt: $pinnedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, algorithm, fingerprint, pinnedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HostKeyRow &&
          other.hostId == this.hostId &&
          other.algorithm == this.algorithm &&
          other.fingerprint == this.fingerprint &&
          other.pinnedAt == this.pinnedAt);
}

class HostKeysCompanion extends UpdateCompanion<HostKeyRow> {
  final Value<String> hostId;
  final Value<String> algorithm;
  final Value<String> fingerprint;
  final Value<DateTime> pinnedAt;
  final Value<int> rowid;
  const HostKeysCompanion({
    this.hostId = const Value.absent(),
    this.algorithm = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.pinnedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HostKeysCompanion.insert({
    required String hostId,
    required String algorithm,
    required String fingerprint,
    required DateTime pinnedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       algorithm = Value(algorithm),
       fingerprint = Value(fingerprint),
       pinnedAt = Value(pinnedAt);
  static Insertable<HostKeyRow> custom({
    Expression<String>? hostId,
    Expression<String>? algorithm,
    Expression<String>? fingerprint,
    Expression<DateTime>? pinnedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (algorithm != null) 'algorithm': algorithm,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (pinnedAt != null) 'pinned_at': pinnedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HostKeysCompanion copyWith({
    Value<String>? hostId,
    Value<String>? algorithm,
    Value<String>? fingerprint,
    Value<DateTime>? pinnedAt,
    Value<int>? rowid,
  }) {
    return HostKeysCompanion(
      hostId: hostId ?? this.hostId,
      algorithm: algorithm ?? this.algorithm,
      fingerprint: fingerprint ?? this.fingerprint,
      pinnedAt: pinnedAt ?? this.pinnedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (algorithm.present) {
      map['algorithm'] = Variable<String>(algorithm.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (pinnedAt.present) {
      map['pinned_at'] = Variable<DateTime>(pinnedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HostKeysCompanion(')
          ..write('hostId: $hostId, ')
          ..write('algorithm: $algorithm, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('pinnedAt: $pinnedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CachedFactsTable extends CachedFacts
    with TableInfo<$CachedFactsTable, CachedFactsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CachedFactsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _osIdMeta = const VerificationMeta('osId');
  @override
  late final GeneratedColumn<String> osId = GeneratedColumn<String>(
    'os_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _osVersionIdMeta = const VerificationMeta(
    'osVersionId',
  );
  @override
  late final GeneratedColumn<String> osVersionId = GeneratedColumn<String>(
    'os_version_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _prettyNameMeta = const VerificationMeta(
    'prettyName',
  );
  @override
  late final GeneratedColumn<String> prettyName = GeneratedColumn<String>(
    'pretty_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _initSystemMeta = const VerificationMeta(
    'initSystem',
  );
  @override
  late final GeneratedColumn<String> initSystem = GeneratedColumn<String>(
    'init_system',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _systemdVersionMeta = const VerificationMeta(
    'systemdVersion',
  );
  @override
  late final GeneratedColumn<int> systemdVersion = GeneratedColumn<int>(
    'systemd_version',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pkgMeta = const VerificationMeta('pkg');
  @override
  late final GeneratedColumn<String> pkg = GeneratedColumn<String>(
    'pkg',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fwMeta = const VerificationMeta('fw');
  @override
  late final GeneratedColumn<String> fw = GeneratedColumn<String>(
    'fw',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hasJournaldMeta = const VerificationMeta(
    'hasJournald',
  );
  @override
  late final GeneratedColumn<bool> hasJournald = GeneratedColumn<bool>(
    'has_journald',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("has_journald" IN (0, 1))',
    ),
  );
  static const VerificationMeta _journalReadableMeta = const VerificationMeta(
    'journalReadable',
  );
  @override
  late final GeneratedColumn<bool> journalReadable = GeneratedColumn<bool>(
    'journal_readable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("journal_readable" IN (0, 1))',
    ),
  );
  static const VerificationMeta _journalAccessMeta = const VerificationMeta(
    'journalAccess',
  );
  @override
  late final GeneratedColumn<String> journalAccess = GeneratedColumn<String>(
    'journal_access',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('unknown'),
  );
  static const VerificationMeta _archMeta = const VerificationMeta('arch');
  @override
  late final GeneratedColumn<String> arch = GeneratedColumn<String>(
    'arch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _discoveredAtMeta = const VerificationMeta(
    'discoveredAt',
  );
  @override
  late final GeneratedColumn<DateTime> discoveredAt = GeneratedColumn<DateTime>(
    'discovered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _runtimesMeta = const VerificationMeta(
    'runtimes',
  );
  @override
  late final GeneratedColumn<String> runtimes = GeneratedColumn<String>(
    'runtimes',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    hostId,
    osId,
    osVersionId,
    prettyName,
    initSystem,
    systemdVersion,
    pkg,
    fw,
    hasJournald,
    journalReadable,
    journalAccess,
    arch,
    discoveredAt,
    runtimes,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cached_facts';
  @override
  VerificationContext validateIntegrity(
    Insertable<CachedFactsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('os_id')) {
      context.handle(
        _osIdMeta,
        osId.isAcceptableOrUnknown(data['os_id']!, _osIdMeta),
      );
    } else if (isInserting) {
      context.missing(_osIdMeta);
    }
    if (data.containsKey('os_version_id')) {
      context.handle(
        _osVersionIdMeta,
        osVersionId.isAcceptableOrUnknown(
          data['os_version_id']!,
          _osVersionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_osVersionIdMeta);
    }
    if (data.containsKey('pretty_name')) {
      context.handle(
        _prettyNameMeta,
        prettyName.isAcceptableOrUnknown(data['pretty_name']!, _prettyNameMeta),
      );
    }
    if (data.containsKey('init_system')) {
      context.handle(
        _initSystemMeta,
        initSystem.isAcceptableOrUnknown(data['init_system']!, _initSystemMeta),
      );
    } else if (isInserting) {
      context.missing(_initSystemMeta);
    }
    if (data.containsKey('systemd_version')) {
      context.handle(
        _systemdVersionMeta,
        systemdVersion.isAcceptableOrUnknown(
          data['systemd_version']!,
          _systemdVersionMeta,
        ),
      );
    }
    if (data.containsKey('pkg')) {
      context.handle(
        _pkgMeta,
        pkg.isAcceptableOrUnknown(data['pkg']!, _pkgMeta),
      );
    } else if (isInserting) {
      context.missing(_pkgMeta);
    }
    if (data.containsKey('fw')) {
      context.handle(_fwMeta, fw.isAcceptableOrUnknown(data['fw']!, _fwMeta));
    } else if (isInserting) {
      context.missing(_fwMeta);
    }
    if (data.containsKey('has_journald')) {
      context.handle(
        _hasJournaldMeta,
        hasJournald.isAcceptableOrUnknown(
          data['has_journald']!,
          _hasJournaldMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_hasJournaldMeta);
    }
    if (data.containsKey('journal_readable')) {
      context.handle(
        _journalReadableMeta,
        journalReadable.isAcceptableOrUnknown(
          data['journal_readable']!,
          _journalReadableMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_journalReadableMeta);
    }
    if (data.containsKey('journal_access')) {
      context.handle(
        _journalAccessMeta,
        journalAccess.isAcceptableOrUnknown(
          data['journal_access']!,
          _journalAccessMeta,
        ),
      );
    }
    if (data.containsKey('arch')) {
      context.handle(
        _archMeta,
        arch.isAcceptableOrUnknown(data['arch']!, _archMeta),
      );
    } else if (isInserting) {
      context.missing(_archMeta);
    }
    if (data.containsKey('discovered_at')) {
      context.handle(
        _discoveredAtMeta,
        discoveredAt.isAcceptableOrUnknown(
          data['discovered_at']!,
          _discoveredAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_discoveredAtMeta);
    }
    if (data.containsKey('runtimes')) {
      context.handle(
        _runtimesMeta,
        runtimes.isAcceptableOrUnknown(data['runtimes']!, _runtimesMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId};
  @override
  CachedFactsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CachedFactsRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      osId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}os_id'],
      )!,
      osVersionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}os_version_id'],
      )!,
      prettyName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pretty_name'],
      ),
      initSystem: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}init_system'],
      )!,
      systemdVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}systemd_version'],
      ),
      pkg: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pkg'],
      )!,
      fw: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fw'],
      )!,
      hasJournald: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}has_journald'],
      )!,
      journalReadable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}journal_readable'],
      )!,
      journalAccess: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}journal_access'],
      )!,
      arch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}arch'],
      )!,
      discoveredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}discovered_at'],
      )!,
      runtimes: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}runtimes'],
      )!,
    );
  }

  @override
  $CachedFactsTable createAlias(String alias) {
    return $CachedFactsTable(attachedDatabase, alias);
  }
}

class CachedFactsRow extends DataClass implements Insertable<CachedFactsRow> {
  final String hostId;
  final String osId;
  final String osVersionId;
  final String? prettyName;
  final String initSystem;
  final int? systemdVersion;
  final String pkg;
  final String fw;
  final bool hasJournald;
  final bool journalReadable;
  final String journalAccess;
  final String arch;
  final DateTime discoveredAt;

  /// Comma-separated `HostFacts.runtimes` (docker, kubectl, k3s, …). Fleet
  /// reads cached facts only, so without this it never sees kubectl (M32).
  final String runtimes;
  const CachedFactsRow({
    required this.hostId,
    required this.osId,
    required this.osVersionId,
    this.prettyName,
    required this.initSystem,
    this.systemdVersion,
    required this.pkg,
    required this.fw,
    required this.hasJournald,
    required this.journalReadable,
    required this.journalAccess,
    required this.arch,
    required this.discoveredAt,
    required this.runtimes,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['os_id'] = Variable<String>(osId);
    map['os_version_id'] = Variable<String>(osVersionId);
    if (!nullToAbsent || prettyName != null) {
      map['pretty_name'] = Variable<String>(prettyName);
    }
    map['init_system'] = Variable<String>(initSystem);
    if (!nullToAbsent || systemdVersion != null) {
      map['systemd_version'] = Variable<int>(systemdVersion);
    }
    map['pkg'] = Variable<String>(pkg);
    map['fw'] = Variable<String>(fw);
    map['has_journald'] = Variable<bool>(hasJournald);
    map['journal_readable'] = Variable<bool>(journalReadable);
    map['journal_access'] = Variable<String>(journalAccess);
    map['arch'] = Variable<String>(arch);
    map['discovered_at'] = Variable<DateTime>(discoveredAt);
    map['runtimes'] = Variable<String>(runtimes);
    return map;
  }

  CachedFactsCompanion toCompanion(bool nullToAbsent) {
    return CachedFactsCompanion(
      hostId: Value(hostId),
      osId: Value(osId),
      osVersionId: Value(osVersionId),
      prettyName: prettyName == null && nullToAbsent
          ? const Value.absent()
          : Value(prettyName),
      initSystem: Value(initSystem),
      systemdVersion: systemdVersion == null && nullToAbsent
          ? const Value.absent()
          : Value(systemdVersion),
      pkg: Value(pkg),
      fw: Value(fw),
      hasJournald: Value(hasJournald),
      journalReadable: Value(journalReadable),
      journalAccess: Value(journalAccess),
      arch: Value(arch),
      discoveredAt: Value(discoveredAt),
      runtimes: Value(runtimes),
    );
  }

  factory CachedFactsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CachedFactsRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      osId: serializer.fromJson<String>(json['osId']),
      osVersionId: serializer.fromJson<String>(json['osVersionId']),
      prettyName: serializer.fromJson<String?>(json['prettyName']),
      initSystem: serializer.fromJson<String>(json['initSystem']),
      systemdVersion: serializer.fromJson<int?>(json['systemdVersion']),
      pkg: serializer.fromJson<String>(json['pkg']),
      fw: serializer.fromJson<String>(json['fw']),
      hasJournald: serializer.fromJson<bool>(json['hasJournald']),
      journalReadable: serializer.fromJson<bool>(json['journalReadable']),
      journalAccess: serializer.fromJson<String>(json['journalAccess']),
      arch: serializer.fromJson<String>(json['arch']),
      discoveredAt: serializer.fromJson<DateTime>(json['discoveredAt']),
      runtimes: serializer.fromJson<String>(json['runtimes']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'osId': serializer.toJson<String>(osId),
      'osVersionId': serializer.toJson<String>(osVersionId),
      'prettyName': serializer.toJson<String?>(prettyName),
      'initSystem': serializer.toJson<String>(initSystem),
      'systemdVersion': serializer.toJson<int?>(systemdVersion),
      'pkg': serializer.toJson<String>(pkg),
      'fw': serializer.toJson<String>(fw),
      'hasJournald': serializer.toJson<bool>(hasJournald),
      'journalReadable': serializer.toJson<bool>(journalReadable),
      'journalAccess': serializer.toJson<String>(journalAccess),
      'arch': serializer.toJson<String>(arch),
      'discoveredAt': serializer.toJson<DateTime>(discoveredAt),
      'runtimes': serializer.toJson<String>(runtimes),
    };
  }

  CachedFactsRow copyWith({
    String? hostId,
    String? osId,
    String? osVersionId,
    Value<String?> prettyName = const Value.absent(),
    String? initSystem,
    Value<int?> systemdVersion = const Value.absent(),
    String? pkg,
    String? fw,
    bool? hasJournald,
    bool? journalReadable,
    String? journalAccess,
    String? arch,
    DateTime? discoveredAt,
    String? runtimes,
  }) => CachedFactsRow(
    hostId: hostId ?? this.hostId,
    osId: osId ?? this.osId,
    osVersionId: osVersionId ?? this.osVersionId,
    prettyName: prettyName.present ? prettyName.value : this.prettyName,
    initSystem: initSystem ?? this.initSystem,
    systemdVersion: systemdVersion.present
        ? systemdVersion.value
        : this.systemdVersion,
    pkg: pkg ?? this.pkg,
    fw: fw ?? this.fw,
    hasJournald: hasJournald ?? this.hasJournald,
    journalReadable: journalReadable ?? this.journalReadable,
    journalAccess: journalAccess ?? this.journalAccess,
    arch: arch ?? this.arch,
    discoveredAt: discoveredAt ?? this.discoveredAt,
    runtimes: runtimes ?? this.runtimes,
  );
  CachedFactsRow copyWithCompanion(CachedFactsCompanion data) {
    return CachedFactsRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      osId: data.osId.present ? data.osId.value : this.osId,
      osVersionId: data.osVersionId.present
          ? data.osVersionId.value
          : this.osVersionId,
      prettyName: data.prettyName.present
          ? data.prettyName.value
          : this.prettyName,
      initSystem: data.initSystem.present
          ? data.initSystem.value
          : this.initSystem,
      systemdVersion: data.systemdVersion.present
          ? data.systemdVersion.value
          : this.systemdVersion,
      pkg: data.pkg.present ? data.pkg.value : this.pkg,
      fw: data.fw.present ? data.fw.value : this.fw,
      hasJournald: data.hasJournald.present
          ? data.hasJournald.value
          : this.hasJournald,
      journalReadable: data.journalReadable.present
          ? data.journalReadable.value
          : this.journalReadable,
      journalAccess: data.journalAccess.present
          ? data.journalAccess.value
          : this.journalAccess,
      arch: data.arch.present ? data.arch.value : this.arch,
      discoveredAt: data.discoveredAt.present
          ? data.discoveredAt.value
          : this.discoveredAt,
      runtimes: data.runtimes.present ? data.runtimes.value : this.runtimes,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CachedFactsRow(')
          ..write('hostId: $hostId, ')
          ..write('osId: $osId, ')
          ..write('osVersionId: $osVersionId, ')
          ..write('prettyName: $prettyName, ')
          ..write('initSystem: $initSystem, ')
          ..write('systemdVersion: $systemdVersion, ')
          ..write('pkg: $pkg, ')
          ..write('fw: $fw, ')
          ..write('hasJournald: $hasJournald, ')
          ..write('journalReadable: $journalReadable, ')
          ..write('journalAccess: $journalAccess, ')
          ..write('arch: $arch, ')
          ..write('discoveredAt: $discoveredAt, ')
          ..write('runtimes: $runtimes')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    hostId,
    osId,
    osVersionId,
    prettyName,
    initSystem,
    systemdVersion,
    pkg,
    fw,
    hasJournald,
    journalReadable,
    journalAccess,
    arch,
    discoveredAt,
    runtimes,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CachedFactsRow &&
          other.hostId == this.hostId &&
          other.osId == this.osId &&
          other.osVersionId == this.osVersionId &&
          other.prettyName == this.prettyName &&
          other.initSystem == this.initSystem &&
          other.systemdVersion == this.systemdVersion &&
          other.pkg == this.pkg &&
          other.fw == this.fw &&
          other.hasJournald == this.hasJournald &&
          other.journalReadable == this.journalReadable &&
          other.journalAccess == this.journalAccess &&
          other.arch == this.arch &&
          other.discoveredAt == this.discoveredAt &&
          other.runtimes == this.runtimes);
}

class CachedFactsCompanion extends UpdateCompanion<CachedFactsRow> {
  final Value<String> hostId;
  final Value<String> osId;
  final Value<String> osVersionId;
  final Value<String?> prettyName;
  final Value<String> initSystem;
  final Value<int?> systemdVersion;
  final Value<String> pkg;
  final Value<String> fw;
  final Value<bool> hasJournald;
  final Value<bool> journalReadable;
  final Value<String> journalAccess;
  final Value<String> arch;
  final Value<DateTime> discoveredAt;
  final Value<String> runtimes;
  final Value<int> rowid;
  const CachedFactsCompanion({
    this.hostId = const Value.absent(),
    this.osId = const Value.absent(),
    this.osVersionId = const Value.absent(),
    this.prettyName = const Value.absent(),
    this.initSystem = const Value.absent(),
    this.systemdVersion = const Value.absent(),
    this.pkg = const Value.absent(),
    this.fw = const Value.absent(),
    this.hasJournald = const Value.absent(),
    this.journalReadable = const Value.absent(),
    this.journalAccess = const Value.absent(),
    this.arch = const Value.absent(),
    this.discoveredAt = const Value.absent(),
    this.runtimes = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CachedFactsCompanion.insert({
    required String hostId,
    required String osId,
    required String osVersionId,
    this.prettyName = const Value.absent(),
    required String initSystem,
    this.systemdVersion = const Value.absent(),
    required String pkg,
    required String fw,
    required bool hasJournald,
    required bool journalReadable,
    this.journalAccess = const Value.absent(),
    required String arch,
    required DateTime discoveredAt,
    this.runtimes = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       osId = Value(osId),
       osVersionId = Value(osVersionId),
       initSystem = Value(initSystem),
       pkg = Value(pkg),
       fw = Value(fw),
       hasJournald = Value(hasJournald),
       journalReadable = Value(journalReadable),
       arch = Value(arch),
       discoveredAt = Value(discoveredAt);
  static Insertable<CachedFactsRow> custom({
    Expression<String>? hostId,
    Expression<String>? osId,
    Expression<String>? osVersionId,
    Expression<String>? prettyName,
    Expression<String>? initSystem,
    Expression<int>? systemdVersion,
    Expression<String>? pkg,
    Expression<String>? fw,
    Expression<bool>? hasJournald,
    Expression<bool>? journalReadable,
    Expression<String>? journalAccess,
    Expression<String>? arch,
    Expression<DateTime>? discoveredAt,
    Expression<String>? runtimes,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (osId != null) 'os_id': osId,
      if (osVersionId != null) 'os_version_id': osVersionId,
      if (prettyName != null) 'pretty_name': prettyName,
      if (initSystem != null) 'init_system': initSystem,
      if (systemdVersion != null) 'systemd_version': systemdVersion,
      if (pkg != null) 'pkg': pkg,
      if (fw != null) 'fw': fw,
      if (hasJournald != null) 'has_journald': hasJournald,
      if (journalReadable != null) 'journal_readable': journalReadable,
      if (journalAccess != null) 'journal_access': journalAccess,
      if (arch != null) 'arch': arch,
      if (discoveredAt != null) 'discovered_at': discoveredAt,
      if (runtimes != null) 'runtimes': runtimes,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CachedFactsCompanion copyWith({
    Value<String>? hostId,
    Value<String>? osId,
    Value<String>? osVersionId,
    Value<String?>? prettyName,
    Value<String>? initSystem,
    Value<int?>? systemdVersion,
    Value<String>? pkg,
    Value<String>? fw,
    Value<bool>? hasJournald,
    Value<bool>? journalReadable,
    Value<String>? journalAccess,
    Value<String>? arch,
    Value<DateTime>? discoveredAt,
    Value<String>? runtimes,
    Value<int>? rowid,
  }) {
    return CachedFactsCompanion(
      hostId: hostId ?? this.hostId,
      osId: osId ?? this.osId,
      osVersionId: osVersionId ?? this.osVersionId,
      prettyName: prettyName ?? this.prettyName,
      initSystem: initSystem ?? this.initSystem,
      systemdVersion: systemdVersion ?? this.systemdVersion,
      pkg: pkg ?? this.pkg,
      fw: fw ?? this.fw,
      hasJournald: hasJournald ?? this.hasJournald,
      journalReadable: journalReadable ?? this.journalReadable,
      journalAccess: journalAccess ?? this.journalAccess,
      arch: arch ?? this.arch,
      discoveredAt: discoveredAt ?? this.discoveredAt,
      runtimes: runtimes ?? this.runtimes,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (osId.present) {
      map['os_id'] = Variable<String>(osId.value);
    }
    if (osVersionId.present) {
      map['os_version_id'] = Variable<String>(osVersionId.value);
    }
    if (prettyName.present) {
      map['pretty_name'] = Variable<String>(prettyName.value);
    }
    if (initSystem.present) {
      map['init_system'] = Variable<String>(initSystem.value);
    }
    if (systemdVersion.present) {
      map['systemd_version'] = Variable<int>(systemdVersion.value);
    }
    if (pkg.present) {
      map['pkg'] = Variable<String>(pkg.value);
    }
    if (fw.present) {
      map['fw'] = Variable<String>(fw.value);
    }
    if (hasJournald.present) {
      map['has_journald'] = Variable<bool>(hasJournald.value);
    }
    if (journalReadable.present) {
      map['journal_readable'] = Variable<bool>(journalReadable.value);
    }
    if (journalAccess.present) {
      map['journal_access'] = Variable<String>(journalAccess.value);
    }
    if (arch.present) {
      map['arch'] = Variable<String>(arch.value);
    }
    if (discoveredAt.present) {
      map['discovered_at'] = Variable<DateTime>(discoveredAt.value);
    }
    if (runtimes.present) {
      map['runtimes'] = Variable<String>(runtimes.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CachedFactsCompanion(')
          ..write('hostId: $hostId, ')
          ..write('osId: $osId, ')
          ..write('osVersionId: $osVersionId, ')
          ..write('prettyName: $prettyName, ')
          ..write('initSystem: $initSystem, ')
          ..write('systemdVersion: $systemdVersion, ')
          ..write('pkg: $pkg, ')
          ..write('fw: $fw, ')
          ..write('hasJournald: $hasJournald, ')
          ..write('journalReadable: $journalReadable, ')
          ..write('journalAccess: $journalAccess, ')
          ..write('arch: $arch, ')
          ..write('discoveredAt: $discoveredAt, ')
          ..write('runtimes: $runtimes, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RecentsTable extends Recents with TableInfo<$RecentsTable, RecentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RecentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _viewedAtMeta = const VerificationMeta(
    'viewedAt',
  );
  @override
  late final GeneratedColumn<DateTime> viewedAt = GeneratedColumn<DateTime>(
    'viewed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, hostId, label, viewedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'recents';
  @override
  VerificationContext validateIntegrity(
    Insertable<RecentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('viewed_at')) {
      context.handle(
        _viewedAtMeta,
        viewedAt.isAcceptableOrUnknown(data['viewed_at']!, _viewedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_viewedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  RecentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RecentRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      viewedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}viewed_at'],
      )!,
    );
  }

  @override
  $RecentsTable createAlias(String alias) {
    return $RecentsTable(attachedDatabase, alias);
  }
}

class RecentRow extends DataClass implements Insertable<RecentRow> {
  final int id;
  final String kind;
  final String hostId;
  final String label;
  final DateTime viewedAt;
  const RecentRow({
    required this.id,
    required this.kind,
    required this.hostId,
    required this.label,
    required this.viewedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    map['host_id'] = Variable<String>(hostId);
    map['label'] = Variable<String>(label);
    map['viewed_at'] = Variable<DateTime>(viewedAt);
    return map;
  }

  RecentsCompanion toCompanion(bool nullToAbsent) {
    return RecentsCompanion(
      id: Value(id),
      kind: Value(kind),
      hostId: Value(hostId),
      label: Value(label),
      viewedAt: Value(viewedAt),
    );
  }

  factory RecentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RecentRow(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      hostId: serializer.fromJson<String>(json['hostId']),
      label: serializer.fromJson<String>(json['label']),
      viewedAt: serializer.fromJson<DateTime>(json['viewedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'hostId': serializer.toJson<String>(hostId),
      'label': serializer.toJson<String>(label),
      'viewedAt': serializer.toJson<DateTime>(viewedAt),
    };
  }

  RecentRow copyWith({
    int? id,
    String? kind,
    String? hostId,
    String? label,
    DateTime? viewedAt,
  }) => RecentRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    hostId: hostId ?? this.hostId,
    label: label ?? this.label,
    viewedAt: viewedAt ?? this.viewedAt,
  );
  RecentRow copyWithCompanion(RecentsCompanion data) {
    return RecentRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      label: data.label.present ? data.label.value : this.label,
      viewedAt: data.viewedAt.present ? data.viewedAt.value : this.viewedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RecentRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('viewedAt: $viewedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, hostId, label, viewedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RecentRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.hostId == this.hostId &&
          other.label == this.label &&
          other.viewedAt == this.viewedAt);
}

class RecentsCompanion extends UpdateCompanion<RecentRow> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String> hostId;
  final Value<String> label;
  final Value<DateTime> viewedAt;
  const RecentsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.hostId = const Value.absent(),
    this.label = const Value.absent(),
    this.viewedAt = const Value.absent(),
  });
  RecentsCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    required String hostId,
    required String label,
    required DateTime viewedAt,
  }) : kind = Value(kind),
       hostId = Value(hostId),
       label = Value(label),
       viewedAt = Value(viewedAt);
  static Insertable<RecentRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? hostId,
    Expression<String>? label,
    Expression<DateTime>? viewedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (hostId != null) 'host_id': hostId,
      if (label != null) 'label': label,
      if (viewedAt != null) 'viewed_at': viewedAt,
    });
  }

  RecentsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String>? hostId,
    Value<String>? label,
    Value<DateTime>? viewedAt,
  }) {
    return RecentsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      hostId: hostId ?? this.hostId,
      label: label ?? this.label,
      viewedAt: viewedAt ?? this.viewedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (viewedAt.present) {
      map['viewed_at'] = Variable<DateTime>(viewedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RecentsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('viewedAt: $viewedAt')
          ..write(')'))
        .toString();
  }
}

class $PinsTable extends Pins with TableInfo<$PinsTable, PinRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PinsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'PRIMARY KEY AUTOINCREMENT',
    ),
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _routeMeta = const VerificationMeta('route');
  @override
  late final GeneratedColumn<String> route = GeneratedColumn<String>(
    'route',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sortOrderMeta = const VerificationMeta(
    'sortOrder',
  );
  @override
  late final GeneratedColumn<int> sortOrder = GeneratedColumn<int>(
    'sort_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    kind,
    label,
    route,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pins';
  @override
  VerificationContext validateIntegrity(
    Insertable<PinRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('route')) {
      context.handle(
        _routeMeta,
        route.isAcceptableOrUnknown(data['route']!, _routeMeta),
      );
    } else if (isInserting) {
      context.missing(_routeMeta);
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    } else if (isInserting) {
      context.missing(_sortOrderMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PinRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PinRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      route: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}route'],
      )!,
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $PinsTable createAlias(String alias) {
    return $PinsTable(attachedDatabase, alias);
  }
}

class PinRow extends DataClass implements Insertable<PinRow> {
  final int id;
  final String hostId;
  final String kind;
  final String label;
  final String route;
  final int sortOrder;
  const PinRow({
    required this.id,
    required this.hostId,
    required this.kind,
    required this.label,
    required this.route,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['host_id'] = Variable<String>(hostId);
    map['kind'] = Variable<String>(kind);
    map['label'] = Variable<String>(label);
    map['route'] = Variable<String>(route);
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  PinsCompanion toCompanion(bool nullToAbsent) {
    return PinsCompanion(
      id: Value(id),
      hostId: Value(hostId),
      kind: Value(kind),
      label: Value(label),
      route: Value(route),
      sortOrder: Value(sortOrder),
    );
  }

  factory PinRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PinRow(
      id: serializer.fromJson<int>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: serializer.fromJson<String>(json['kind']),
      label: serializer.fromJson<String>(json['label']),
      route: serializer.fromJson<String>(json['route']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>(kind),
      'label': serializer.toJson<String>(label),
      'route': serializer.toJson<String>(route),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  PinRow copyWith({
    int? id,
    String? hostId,
    String? kind,
    String? label,
    String? route,
    int? sortOrder,
  }) => PinRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    kind: kind ?? this.kind,
    label: label ?? this.label,
    route: route ?? this.route,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  PinRow copyWithCompanion(PinsCompanion data) {
    return PinRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      label: data.label.present ? data.label.value : this.label,
      route: data.route.present ? data.route.value : this.route,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PinRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('route: $route, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, hostId, kind, label, route, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PinRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.label == this.label &&
          other.route == this.route &&
          other.sortOrder == this.sortOrder);
}

class PinsCompanion extends UpdateCompanion<PinRow> {
  final Value<int> id;
  final Value<String> hostId;
  final Value<String> kind;
  final Value<String> label;
  final Value<String> route;
  final Value<int> sortOrder;
  const PinsCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.label = const Value.absent(),
    this.route = const Value.absent(),
    this.sortOrder = const Value.absent(),
  });
  PinsCompanion.insert({
    this.id = const Value.absent(),
    required String hostId,
    required String kind,
    required String label,
    required String route,
    required int sortOrder,
  }) : hostId = Value(hostId),
       kind = Value(kind),
       label = Value(label),
       route = Value(route),
       sortOrder = Value(sortOrder);
  static Insertable<PinRow> custom({
    Expression<int>? id,
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? label,
    Expression<String>? route,
    Expression<int>? sortOrder,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (label != null) 'label': label,
      if (route != null) 'route': route,
      if (sortOrder != null) 'sort_order': sortOrder,
    });
  }

  PinsCompanion copyWith({
    Value<int>? id,
    Value<String>? hostId,
    Value<String>? kind,
    Value<String>? label,
    Value<String>? route,
    Value<int>? sortOrder,
  }) {
    return PinsCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      label: label ?? this.label,
      route: route ?? this.route,
      sortOrder: sortOrder ?? this.sortOrder,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (route.present) {
      map['route'] = Variable<String>(route.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PinsCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('label: $label, ')
          ..write('route: $route, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }
}

class $AuditRecordsTable extends AuditRecords
    with TableInfo<$AuditRecordsTable, AuditRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AuditRecordsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampUtcMeta = const VerificationMeta(
    'timestampUtc',
  );
  @override
  late final GeneratedColumn<DateTime> timestampUtc = GeneratedColumn<DateTime>(
    'timestamp_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostAliasMeta = const VerificationMeta(
    'hostAlias',
  );
  @override
  late final GeneratedColumn<String> hostAlias = GeneratedColumn<String>(
    'host_alias',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteUserMeta = const VerificationMeta(
    'remoteUser',
  );
  @override
  late final GeneratedColumn<String> remoteUser = GeneratedColumn<String>(
    'remote_user',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _commandMeta = const VerificationMeta(
    'command',
  );
  @override
  late final GeneratedColumn<String> command = GeneratedColumn<String>(
    'command',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _riskMeta = const VerificationMeta('risk');
  @override
  late final GeneratedColumn<String> risk = GeneratedColumn<String>(
    'risk',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usedSudoMeta = const VerificationMeta(
    'usedSudo',
  );
  @override
  late final GeneratedColumn<bool> usedSudo = GeneratedColumn<bool>(
    'used_sudo',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("used_sudo" IN (0, 1))',
    ),
  );
  static const VerificationMeta _exitCodeMeta = const VerificationMeta(
    'exitCode',
  );
  @override
  late final GeneratedColumn<int> exitCode = GeneratedColumn<int>(
    'exit_code',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _durationMsMeta = const VerificationMeta(
    'durationMs',
  );
  @override
  late final GeneratedColumn<int> durationMs = GeneratedColumn<int>(
    'duration_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _errorSummaryMeta = const VerificationMeta(
    'errorSummary',
  );
  @override
  late final GeneratedColumn<String> errorSummary = GeneratedColumn<String>(
    'error_summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _appVersionMeta = const VerificationMeta(
    'appVersion',
  );
  @override
  late final GeneratedColumn<String> appVersion = GeneratedColumn<String>(
    'app_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _closeReasonMeta = const VerificationMeta(
    'closeReason',
  );
  @override
  late final GeneratedColumn<String> closeReason = GeneratedColumn<String>(
    'close_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestampUtc,
    hostId,
    hostAlias,
    remoteUser,
    title,
    command,
    risk,
    usedSudo,
    exitCode,
    durationMs,
    errorSummary,
    appVersion,
    closeReason,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'audit_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<AuditRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('timestamp_utc')) {
      context.handle(
        _timestampUtcMeta,
        timestampUtc.isAcceptableOrUnknown(
          data['timestamp_utc']!,
          _timestampUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timestampUtcMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('host_alias')) {
      context.handle(
        _hostAliasMeta,
        hostAlias.isAcceptableOrUnknown(data['host_alias']!, _hostAliasMeta),
      );
    } else if (isInserting) {
      context.missing(_hostAliasMeta);
    }
    if (data.containsKey('remote_user')) {
      context.handle(
        _remoteUserMeta,
        remoteUser.isAcceptableOrUnknown(data['remote_user']!, _remoteUserMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteUserMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('command')) {
      context.handle(
        _commandMeta,
        command.isAcceptableOrUnknown(data['command']!, _commandMeta),
      );
    } else if (isInserting) {
      context.missing(_commandMeta);
    }
    if (data.containsKey('risk')) {
      context.handle(
        _riskMeta,
        risk.isAcceptableOrUnknown(data['risk']!, _riskMeta),
      );
    } else if (isInserting) {
      context.missing(_riskMeta);
    }
    if (data.containsKey('used_sudo')) {
      context.handle(
        _usedSudoMeta,
        usedSudo.isAcceptableOrUnknown(data['used_sudo']!, _usedSudoMeta),
      );
    } else if (isInserting) {
      context.missing(_usedSudoMeta);
    }
    if (data.containsKey('exit_code')) {
      context.handle(
        _exitCodeMeta,
        exitCode.isAcceptableOrUnknown(data['exit_code']!, _exitCodeMeta),
      );
    }
    if (data.containsKey('duration_ms')) {
      context.handle(
        _durationMsMeta,
        durationMs.isAcceptableOrUnknown(data['duration_ms']!, _durationMsMeta),
      );
    }
    if (data.containsKey('error_summary')) {
      context.handle(
        _errorSummaryMeta,
        errorSummary.isAcceptableOrUnknown(
          data['error_summary']!,
          _errorSummaryMeta,
        ),
      );
    }
    if (data.containsKey('app_version')) {
      context.handle(
        _appVersionMeta,
        appVersion.isAcceptableOrUnknown(data['app_version']!, _appVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_appVersionMeta);
    }
    if (data.containsKey('close_reason')) {
      context.handle(
        _closeReasonMeta,
        closeReason.isAcceptableOrUnknown(
          data['close_reason']!,
          _closeReasonMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AuditRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AuditRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      timestampUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp_utc'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      hostAlias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_alias'],
      )!,
      remoteUser: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_user'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      command: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command'],
      )!,
      risk: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}risk'],
      )!,
      usedSudo: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}used_sudo'],
      )!,
      exitCode: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}exit_code'],
      ),
      durationMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_ms'],
      )!,
      errorSummary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_summary'],
      ),
      appVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}app_version'],
      )!,
      closeReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}close_reason'],
      ),
    );
  }

  @override
  $AuditRecordsTable createAlias(String alias) {
    return $AuditRecordsTable(attachedDatabase, alias);
  }
}

class AuditRow extends DataClass implements Insertable<AuditRow> {
  final String id;
  final DateTime timestampUtc;
  final String hostId;
  final String hostAlias;
  final String remoteUser;
  final String title;
  final String command;
  final String risk;
  final bool usedSudo;
  final int? exitCode;
  final int durationMs;
  final String? errorSummary;
  final String appVersion;
  final String? closeReason;
  const AuditRow({
    required this.id,
    required this.timestampUtc,
    required this.hostId,
    required this.hostAlias,
    required this.remoteUser,
    required this.title,
    required this.command,
    required this.risk,
    required this.usedSudo,
    this.exitCode,
    required this.durationMs,
    this.errorSummary,
    required this.appVersion,
    this.closeReason,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['timestamp_utc'] = Variable<DateTime>(timestampUtc);
    map['host_id'] = Variable<String>(hostId);
    map['host_alias'] = Variable<String>(hostAlias);
    map['remote_user'] = Variable<String>(remoteUser);
    map['title'] = Variable<String>(title);
    map['command'] = Variable<String>(command);
    map['risk'] = Variable<String>(risk);
    map['used_sudo'] = Variable<bool>(usedSudo);
    if (!nullToAbsent || exitCode != null) {
      map['exit_code'] = Variable<int>(exitCode);
    }
    map['duration_ms'] = Variable<int>(durationMs);
    if (!nullToAbsent || errorSummary != null) {
      map['error_summary'] = Variable<String>(errorSummary);
    }
    map['app_version'] = Variable<String>(appVersion);
    if (!nullToAbsent || closeReason != null) {
      map['close_reason'] = Variable<String>(closeReason);
    }
    return map;
  }

  AuditRecordsCompanion toCompanion(bool nullToAbsent) {
    return AuditRecordsCompanion(
      id: Value(id),
      timestampUtc: Value(timestampUtc),
      hostId: Value(hostId),
      hostAlias: Value(hostAlias),
      remoteUser: Value(remoteUser),
      title: Value(title),
      command: Value(command),
      risk: Value(risk),
      usedSudo: Value(usedSudo),
      exitCode: exitCode == null && nullToAbsent
          ? const Value.absent()
          : Value(exitCode),
      durationMs: Value(durationMs),
      errorSummary: errorSummary == null && nullToAbsent
          ? const Value.absent()
          : Value(errorSummary),
      appVersion: Value(appVersion),
      closeReason: closeReason == null && nullToAbsent
          ? const Value.absent()
          : Value(closeReason),
    );
  }

  factory AuditRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AuditRow(
      id: serializer.fromJson<String>(json['id']),
      timestampUtc: serializer.fromJson<DateTime>(json['timestampUtc']),
      hostId: serializer.fromJson<String>(json['hostId']),
      hostAlias: serializer.fromJson<String>(json['hostAlias']),
      remoteUser: serializer.fromJson<String>(json['remoteUser']),
      title: serializer.fromJson<String>(json['title']),
      command: serializer.fromJson<String>(json['command']),
      risk: serializer.fromJson<String>(json['risk']),
      usedSudo: serializer.fromJson<bool>(json['usedSudo']),
      exitCode: serializer.fromJson<int?>(json['exitCode']),
      durationMs: serializer.fromJson<int>(json['durationMs']),
      errorSummary: serializer.fromJson<String?>(json['errorSummary']),
      appVersion: serializer.fromJson<String>(json['appVersion']),
      closeReason: serializer.fromJson<String?>(json['closeReason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'timestampUtc': serializer.toJson<DateTime>(timestampUtc),
      'hostId': serializer.toJson<String>(hostId),
      'hostAlias': serializer.toJson<String>(hostAlias),
      'remoteUser': serializer.toJson<String>(remoteUser),
      'title': serializer.toJson<String>(title),
      'command': serializer.toJson<String>(command),
      'risk': serializer.toJson<String>(risk),
      'usedSudo': serializer.toJson<bool>(usedSudo),
      'exitCode': serializer.toJson<int?>(exitCode),
      'durationMs': serializer.toJson<int>(durationMs),
      'errorSummary': serializer.toJson<String?>(errorSummary),
      'appVersion': serializer.toJson<String>(appVersion),
      'closeReason': serializer.toJson<String?>(closeReason),
    };
  }

  AuditRow copyWith({
    String? id,
    DateTime? timestampUtc,
    String? hostId,
    String? hostAlias,
    String? remoteUser,
    String? title,
    String? command,
    String? risk,
    bool? usedSudo,
    Value<int?> exitCode = const Value.absent(),
    int? durationMs,
    Value<String?> errorSummary = const Value.absent(),
    String? appVersion,
    Value<String?> closeReason = const Value.absent(),
  }) => AuditRow(
    id: id ?? this.id,
    timestampUtc: timestampUtc ?? this.timestampUtc,
    hostId: hostId ?? this.hostId,
    hostAlias: hostAlias ?? this.hostAlias,
    remoteUser: remoteUser ?? this.remoteUser,
    title: title ?? this.title,
    command: command ?? this.command,
    risk: risk ?? this.risk,
    usedSudo: usedSudo ?? this.usedSudo,
    exitCode: exitCode.present ? exitCode.value : this.exitCode,
    durationMs: durationMs ?? this.durationMs,
    errorSummary: errorSummary.present ? errorSummary.value : this.errorSummary,
    appVersion: appVersion ?? this.appVersion,
    closeReason: closeReason.present ? closeReason.value : this.closeReason,
  );
  AuditRow copyWithCompanion(AuditRecordsCompanion data) {
    return AuditRow(
      id: data.id.present ? data.id.value : this.id,
      timestampUtc: data.timestampUtc.present
          ? data.timestampUtc.value
          : this.timestampUtc,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      hostAlias: data.hostAlias.present ? data.hostAlias.value : this.hostAlias,
      remoteUser: data.remoteUser.present
          ? data.remoteUser.value
          : this.remoteUser,
      title: data.title.present ? data.title.value : this.title,
      command: data.command.present ? data.command.value : this.command,
      risk: data.risk.present ? data.risk.value : this.risk,
      usedSudo: data.usedSudo.present ? data.usedSudo.value : this.usedSudo,
      exitCode: data.exitCode.present ? data.exitCode.value : this.exitCode,
      durationMs: data.durationMs.present
          ? data.durationMs.value
          : this.durationMs,
      errorSummary: data.errorSummary.present
          ? data.errorSummary.value
          : this.errorSummary,
      appVersion: data.appVersion.present
          ? data.appVersion.value
          : this.appVersion,
      closeReason: data.closeReason.present
          ? data.closeReason.value
          : this.closeReason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AuditRow(')
          ..write('id: $id, ')
          ..write('timestampUtc: $timestampUtc, ')
          ..write('hostId: $hostId, ')
          ..write('hostAlias: $hostAlias, ')
          ..write('remoteUser: $remoteUser, ')
          ..write('title: $title, ')
          ..write('command: $command, ')
          ..write('risk: $risk, ')
          ..write('usedSudo: $usedSudo, ')
          ..write('exitCode: $exitCode, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorSummary: $errorSummary, ')
          ..write('appVersion: $appVersion, ')
          ..write('closeReason: $closeReason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    timestampUtc,
    hostId,
    hostAlias,
    remoteUser,
    title,
    command,
    risk,
    usedSudo,
    exitCode,
    durationMs,
    errorSummary,
    appVersion,
    closeReason,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AuditRow &&
          other.id == this.id &&
          other.timestampUtc == this.timestampUtc &&
          other.hostId == this.hostId &&
          other.hostAlias == this.hostAlias &&
          other.remoteUser == this.remoteUser &&
          other.title == this.title &&
          other.command == this.command &&
          other.risk == this.risk &&
          other.usedSudo == this.usedSudo &&
          other.exitCode == this.exitCode &&
          other.durationMs == this.durationMs &&
          other.errorSummary == this.errorSummary &&
          other.appVersion == this.appVersion &&
          other.closeReason == this.closeReason);
}

class AuditRecordsCompanion extends UpdateCompanion<AuditRow> {
  final Value<String> id;
  final Value<DateTime> timestampUtc;
  final Value<String> hostId;
  final Value<String> hostAlias;
  final Value<String> remoteUser;
  final Value<String> title;
  final Value<String> command;
  final Value<String> risk;
  final Value<bool> usedSudo;
  final Value<int?> exitCode;
  final Value<int> durationMs;
  final Value<String?> errorSummary;
  final Value<String> appVersion;
  final Value<String?> closeReason;
  final Value<int> rowid;
  const AuditRecordsCompanion({
    this.id = const Value.absent(),
    this.timestampUtc = const Value.absent(),
    this.hostId = const Value.absent(),
    this.hostAlias = const Value.absent(),
    this.remoteUser = const Value.absent(),
    this.title = const Value.absent(),
    this.command = const Value.absent(),
    this.risk = const Value.absent(),
    this.usedSudo = const Value.absent(),
    this.exitCode = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorSummary = const Value.absent(),
    this.appVersion = const Value.absent(),
    this.closeReason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AuditRecordsCompanion.insert({
    required String id,
    required DateTime timestampUtc,
    required String hostId,
    required String hostAlias,
    required String remoteUser,
    this.title = const Value.absent(),
    required String command,
    required String risk,
    required bool usedSudo,
    this.exitCode = const Value.absent(),
    this.durationMs = const Value.absent(),
    this.errorSummary = const Value.absent(),
    required String appVersion,
    this.closeReason = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       timestampUtc = Value(timestampUtc),
       hostId = Value(hostId),
       hostAlias = Value(hostAlias),
       remoteUser = Value(remoteUser),
       command = Value(command),
       risk = Value(risk),
       usedSudo = Value(usedSudo),
       appVersion = Value(appVersion);
  static Insertable<AuditRow> custom({
    Expression<String>? id,
    Expression<DateTime>? timestampUtc,
    Expression<String>? hostId,
    Expression<String>? hostAlias,
    Expression<String>? remoteUser,
    Expression<String>? title,
    Expression<String>? command,
    Expression<String>? risk,
    Expression<bool>? usedSudo,
    Expression<int>? exitCode,
    Expression<int>? durationMs,
    Expression<String>? errorSummary,
    Expression<String>? appVersion,
    Expression<String>? closeReason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestampUtc != null) 'timestamp_utc': timestampUtc,
      if (hostId != null) 'host_id': hostId,
      if (hostAlias != null) 'host_alias': hostAlias,
      if (remoteUser != null) 'remote_user': remoteUser,
      if (title != null) 'title': title,
      if (command != null) 'command': command,
      if (risk != null) 'risk': risk,
      if (usedSudo != null) 'used_sudo': usedSudo,
      if (exitCode != null) 'exit_code': exitCode,
      if (durationMs != null) 'duration_ms': durationMs,
      if (errorSummary != null) 'error_summary': errorSummary,
      if (appVersion != null) 'app_version': appVersion,
      if (closeReason != null) 'close_reason': closeReason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AuditRecordsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? timestampUtc,
    Value<String>? hostId,
    Value<String>? hostAlias,
    Value<String>? remoteUser,
    Value<String>? title,
    Value<String>? command,
    Value<String>? risk,
    Value<bool>? usedSudo,
    Value<int?>? exitCode,
    Value<int>? durationMs,
    Value<String?>? errorSummary,
    Value<String>? appVersion,
    Value<String?>? closeReason,
    Value<int>? rowid,
  }) {
    return AuditRecordsCompanion(
      id: id ?? this.id,
      timestampUtc: timestampUtc ?? this.timestampUtc,
      hostId: hostId ?? this.hostId,
      hostAlias: hostAlias ?? this.hostAlias,
      remoteUser: remoteUser ?? this.remoteUser,
      title: title ?? this.title,
      command: command ?? this.command,
      risk: risk ?? this.risk,
      usedSudo: usedSudo ?? this.usedSudo,
      exitCode: exitCode ?? this.exitCode,
      durationMs: durationMs ?? this.durationMs,
      errorSummary: errorSummary ?? this.errorSummary,
      appVersion: appVersion ?? this.appVersion,
      closeReason: closeReason ?? this.closeReason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (timestampUtc.present) {
      map['timestamp_utc'] = Variable<DateTime>(timestampUtc.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (hostAlias.present) {
      map['host_alias'] = Variable<String>(hostAlias.value);
    }
    if (remoteUser.present) {
      map['remote_user'] = Variable<String>(remoteUser.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (command.present) {
      map['command'] = Variable<String>(command.value);
    }
    if (risk.present) {
      map['risk'] = Variable<String>(risk.value);
    }
    if (usedSudo.present) {
      map['used_sudo'] = Variable<bool>(usedSudo.value);
    }
    if (exitCode.present) {
      map['exit_code'] = Variable<int>(exitCode.value);
    }
    if (durationMs.present) {
      map['duration_ms'] = Variable<int>(durationMs.value);
    }
    if (errorSummary.present) {
      map['error_summary'] = Variable<String>(errorSummary.value);
    }
    if (appVersion.present) {
      map['app_version'] = Variable<String>(appVersion.value);
    }
    if (closeReason.present) {
      map['close_reason'] = Variable<String>(closeReason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AuditRecordsCompanion(')
          ..write('id: $id, ')
          ..write('timestampUtc: $timestampUtc, ')
          ..write('hostId: $hostId, ')
          ..write('hostAlias: $hostAlias, ')
          ..write('remoteUser: $remoteUser, ')
          ..write('title: $title, ')
          ..write('command: $command, ')
          ..write('risk: $risk, ')
          ..write('usedSudo: $usedSudo, ')
          ..write('exitCode: $exitCode, ')
          ..write('durationMs: $durationMs, ')
          ..write('errorSummary: $errorSummary, ')
          ..write('appVersion: $appVersion, ')
          ..write('closeReason: $closeReason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AppSettingsTable extends AppSettings
    with TableInfo<$AppSettingsTable, AppSettingsRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AppSettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastHostIdMeta = const VerificationMeta(
    'lastHostId',
  );
  @override
  late final GeneratedColumn<String> lastHostId = GeneratedColumn<String>(
    'last_host_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _publicKeySpkiB64Meta = const VerificationMeta(
    'publicKeySpkiB64',
  );
  @override
  late final GeneratedColumn<String> publicKeySpkiB64 = GeneratedColumn<String>(
    'public_key_spki_b64',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _keyBackendMeta = const VerificationMeta(
    'keyBackend',
  );
  @override
  late final GeneratedColumn<String> keyBackend = GeneratedColumn<String>(
    'key_backend',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _widgetEnabledMeta = const VerificationMeta(
    'widgetEnabled',
  );
  @override
  late final GeneratedColumn<bool> widgetEnabled = GeneratedColumn<bool>(
    'widget_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("widget_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _llmProviderMeta = const VerificationMeta(
    'llmProvider',
  );
  @override
  late final GeneratedColumn<String> llmProvider = GeneratedColumn<String>(
    'llm_provider',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('none'),
  );
  static const VerificationMeta _llmBaseUrlMeta = const VerificationMeta(
    'llmBaseUrl',
  );
  @override
  late final GeneratedColumn<String> llmBaseUrl = GeneratedColumn<String>(
    'llm_base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmApiKeyMeta = const VerificationMeta(
    'llmApiKey',
  );
  @override
  late final GeneratedColumn<String> llmApiKey = GeneratedColumn<String>(
    'llm_api_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmModelMeta = const VerificationMeta(
    'llmModel',
  );
  @override
  late final GeneratedColumn<String> llmModel = GeneratedColumn<String>(
    'llm_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmOllamaBaseUrlMeta = const VerificationMeta(
    'llmOllamaBaseUrl',
  );
  @override
  late final GeneratedColumn<String> llmOllamaBaseUrl = GeneratedColumn<String>(
    'llm_ollama_base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmOllamaModelMeta = const VerificationMeta(
    'llmOllamaModel',
  );
  @override
  late final GeneratedColumn<String> llmOllamaModel = GeneratedColumn<String>(
    'llm_ollama_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmOpenaiBaseUrlMeta = const VerificationMeta(
    'llmOpenaiBaseUrl',
  );
  @override
  late final GeneratedColumn<String> llmOpenaiBaseUrl = GeneratedColumn<String>(
    'llm_openai_base_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmOpenaiApiKeyMeta = const VerificationMeta(
    'llmOpenaiApiKey',
  );
  @override
  late final GeneratedColumn<String> llmOpenaiApiKey = GeneratedColumn<String>(
    'llm_openai_api_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _llmOpenaiModelMeta = const VerificationMeta(
    'llmOpenaiModel',
  );
  @override
  late final GeneratedColumn<String> llmOpenaiModel = GeneratedColumn<String>(
    'llm_openai_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tunnelIdleMinutesMeta = const VerificationMeta(
    'tunnelIdleMinutes',
  );
  @override
  late final GeneratedColumn<int> tunnelIdleMinutes = GeneratedColumn<int>(
    'tunnel_idle_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(10),
  );
  static const VerificationMeta _snippetLibraryReadyMeta =
      const VerificationMeta('snippetLibraryReady');
  @override
  late final GeneratedColumn<bool> snippetLibraryReady = GeneratedColumn<bool>(
    'snippet_library_ready',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("snippet_library_ready" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _appLockTimeoutSecMeta = const VerificationMeta(
    'appLockTimeoutSec',
  );
  @override
  late final GeneratedColumn<int> appLockTimeoutSec = GeneratedColumn<int>(
    'app_lock_timeout_sec',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _allowScreenshotsMeta = const VerificationMeta(
    'allowScreenshots',
  );
  @override
  late final GeneratedColumn<bool> allowScreenshots = GeneratedColumn<bool>(
    'allow_screenshots',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("allow_screenshots" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _sessionLogRetentionDaysMeta =
      const VerificationMeta('sessionLogRetentionDays');
  @override
  late final GeneratedColumn<int> sessionLogRetentionDays =
      GeneratedColumn<int>(
        'session_log_retention_days',
        aliasedName,
        false,
        type: DriftSqlType.int,
        requiredDuringInsert: false,
        defaultValue: const Constant(14),
      );
  static const VerificationMeta _fleetWatchEnabledMeta = const VerificationMeta(
    'fleetWatchEnabled',
  );
  @override
  late final GeneratedColumn<bool> fleetWatchEnabled = GeneratedColumn<bool>(
    'fleet_watch_enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fleet_watch_enabled" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _fleetWatchDiskPercentMeta =
      const VerificationMeta('fleetWatchDiskPercent');
  @override
  late final GeneratedColumn<int> fleetWatchDiskPercent = GeneratedColumn<int>(
    'fleet_watch_disk_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(90),
  );
  static const VerificationMeta _fleetWatchMemPercentMeta =
      const VerificationMeta('fleetWatchMemPercent');
  @override
  late final GeneratedColumn<int> fleetWatchMemPercent = GeneratedColumn<int>(
    'fleet_watch_mem_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(90),
  );
  static const VerificationMeta _fleetWatchFailedUnitsMeta =
      const VerificationMeta('fleetWatchFailedUnits');
  @override
  late final GeneratedColumn<int> fleetWatchFailedUnits = GeneratedColumn<int>(
    'fleet_watch_failed_units',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _fleetWatchContainersMeta =
      const VerificationMeta('fleetWatchContainers');
  @override
  late final GeneratedColumn<int> fleetWatchContainers = GeneratedColumn<int>(
    'fleet_watch_containers',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _fleetWatchRebootMeta = const VerificationMeta(
    'fleetWatchReboot',
  );
  @override
  late final GeneratedColumn<bool> fleetWatchReboot = GeneratedColumn<bool>(
    'fleet_watch_reboot',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fleet_watch_reboot" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _fleetWatchLastTickAtMeta =
      const VerificationMeta('fleetWatchLastTickAt');
  @override
  late final GeneratedColumn<DateTime> fleetWatchLastTickAt =
      GeneratedColumn<DateTime>(
        'fleet_watch_last_tick_at',
        aliasedName,
        true,
        type: DriftSqlType.dateTime,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _vaultIncludeSecretsMeta =
      const VerificationMeta('vaultIncludeSecrets');
  @override
  late final GeneratedColumn<bool> vaultIncludeSecrets = GeneratedColumn<bool>(
    'vault_include_secrets',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("vault_include_secrets" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _seenVersionMeta = const VerificationMeta(
    'seenVersion',
  );
  @override
  late final GeneratedColumn<String> seenVersion = GeneratedColumn<String>(
    'seen_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    lastHostId,
    publicKeySpkiB64,
    keyBackend,
    widgetEnabled,
    llmProvider,
    llmBaseUrl,
    llmApiKey,
    llmModel,
    llmOllamaBaseUrl,
    llmOllamaModel,
    llmOpenaiBaseUrl,
    llmOpenaiApiKey,
    llmOpenaiModel,
    tunnelIdleMinutes,
    snippetLibraryReady,
    appLockTimeoutSec,
    allowScreenshots,
    sessionLogRetentionDays,
    fleetWatchEnabled,
    fleetWatchDiskPercent,
    fleetWatchMemPercent,
    fleetWatchFailedUnits,
    fleetWatchContainers,
    fleetWatchReboot,
    fleetWatchLastTickAt,
    deviceId,
    vaultIncludeSecrets,
    seenVersion,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'app_settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<AppSettingsRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('last_host_id')) {
      context.handle(
        _lastHostIdMeta,
        lastHostId.isAcceptableOrUnknown(
          data['last_host_id']!,
          _lastHostIdMeta,
        ),
      );
    }
    if (data.containsKey('public_key_spki_b64')) {
      context.handle(
        _publicKeySpkiB64Meta,
        publicKeySpkiB64.isAcceptableOrUnknown(
          data['public_key_spki_b64']!,
          _publicKeySpkiB64Meta,
        ),
      );
    }
    if (data.containsKey('key_backend')) {
      context.handle(
        _keyBackendMeta,
        keyBackend.isAcceptableOrUnknown(data['key_backend']!, _keyBackendMeta),
      );
    }
    if (data.containsKey('widget_enabled')) {
      context.handle(
        _widgetEnabledMeta,
        widgetEnabled.isAcceptableOrUnknown(
          data['widget_enabled']!,
          _widgetEnabledMeta,
        ),
      );
    }
    if (data.containsKey('llm_provider')) {
      context.handle(
        _llmProviderMeta,
        llmProvider.isAcceptableOrUnknown(
          data['llm_provider']!,
          _llmProviderMeta,
        ),
      );
    }
    if (data.containsKey('llm_base_url')) {
      context.handle(
        _llmBaseUrlMeta,
        llmBaseUrl.isAcceptableOrUnknown(
          data['llm_base_url']!,
          _llmBaseUrlMeta,
        ),
      );
    }
    if (data.containsKey('llm_api_key')) {
      context.handle(
        _llmApiKeyMeta,
        llmApiKey.isAcceptableOrUnknown(data['llm_api_key']!, _llmApiKeyMeta),
      );
    }
    if (data.containsKey('llm_model')) {
      context.handle(
        _llmModelMeta,
        llmModel.isAcceptableOrUnknown(data['llm_model']!, _llmModelMeta),
      );
    }
    if (data.containsKey('llm_ollama_base_url')) {
      context.handle(
        _llmOllamaBaseUrlMeta,
        llmOllamaBaseUrl.isAcceptableOrUnknown(
          data['llm_ollama_base_url']!,
          _llmOllamaBaseUrlMeta,
        ),
      );
    }
    if (data.containsKey('llm_ollama_model')) {
      context.handle(
        _llmOllamaModelMeta,
        llmOllamaModel.isAcceptableOrUnknown(
          data['llm_ollama_model']!,
          _llmOllamaModelMeta,
        ),
      );
    }
    if (data.containsKey('llm_openai_base_url')) {
      context.handle(
        _llmOpenaiBaseUrlMeta,
        llmOpenaiBaseUrl.isAcceptableOrUnknown(
          data['llm_openai_base_url']!,
          _llmOpenaiBaseUrlMeta,
        ),
      );
    }
    if (data.containsKey('llm_openai_api_key')) {
      context.handle(
        _llmOpenaiApiKeyMeta,
        llmOpenaiApiKey.isAcceptableOrUnknown(
          data['llm_openai_api_key']!,
          _llmOpenaiApiKeyMeta,
        ),
      );
    }
    if (data.containsKey('llm_openai_model')) {
      context.handle(
        _llmOpenaiModelMeta,
        llmOpenaiModel.isAcceptableOrUnknown(
          data['llm_openai_model']!,
          _llmOpenaiModelMeta,
        ),
      );
    }
    if (data.containsKey('tunnel_idle_minutes')) {
      context.handle(
        _tunnelIdleMinutesMeta,
        tunnelIdleMinutes.isAcceptableOrUnknown(
          data['tunnel_idle_minutes']!,
          _tunnelIdleMinutesMeta,
        ),
      );
    }
    if (data.containsKey('snippet_library_ready')) {
      context.handle(
        _snippetLibraryReadyMeta,
        snippetLibraryReady.isAcceptableOrUnknown(
          data['snippet_library_ready']!,
          _snippetLibraryReadyMeta,
        ),
      );
    }
    if (data.containsKey('app_lock_timeout_sec')) {
      context.handle(
        _appLockTimeoutSecMeta,
        appLockTimeoutSec.isAcceptableOrUnknown(
          data['app_lock_timeout_sec']!,
          _appLockTimeoutSecMeta,
        ),
      );
    }
    if (data.containsKey('allow_screenshots')) {
      context.handle(
        _allowScreenshotsMeta,
        allowScreenshots.isAcceptableOrUnknown(
          data['allow_screenshots']!,
          _allowScreenshotsMeta,
        ),
      );
    }
    if (data.containsKey('session_log_retention_days')) {
      context.handle(
        _sessionLogRetentionDaysMeta,
        sessionLogRetentionDays.isAcceptableOrUnknown(
          data['session_log_retention_days']!,
          _sessionLogRetentionDaysMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_enabled')) {
      context.handle(
        _fleetWatchEnabledMeta,
        fleetWatchEnabled.isAcceptableOrUnknown(
          data['fleet_watch_enabled']!,
          _fleetWatchEnabledMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_disk_percent')) {
      context.handle(
        _fleetWatchDiskPercentMeta,
        fleetWatchDiskPercent.isAcceptableOrUnknown(
          data['fleet_watch_disk_percent']!,
          _fleetWatchDiskPercentMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_mem_percent')) {
      context.handle(
        _fleetWatchMemPercentMeta,
        fleetWatchMemPercent.isAcceptableOrUnknown(
          data['fleet_watch_mem_percent']!,
          _fleetWatchMemPercentMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_failed_units')) {
      context.handle(
        _fleetWatchFailedUnitsMeta,
        fleetWatchFailedUnits.isAcceptableOrUnknown(
          data['fleet_watch_failed_units']!,
          _fleetWatchFailedUnitsMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_containers')) {
      context.handle(
        _fleetWatchContainersMeta,
        fleetWatchContainers.isAcceptableOrUnknown(
          data['fleet_watch_containers']!,
          _fleetWatchContainersMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_reboot')) {
      context.handle(
        _fleetWatchRebootMeta,
        fleetWatchReboot.isAcceptableOrUnknown(
          data['fleet_watch_reboot']!,
          _fleetWatchRebootMeta,
        ),
      );
    }
    if (data.containsKey('fleet_watch_last_tick_at')) {
      context.handle(
        _fleetWatchLastTickAtMeta,
        fleetWatchLastTickAt.isAcceptableOrUnknown(
          data['fleet_watch_last_tick_at']!,
          _fleetWatchLastTickAtMeta,
        ),
      );
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    }
    if (data.containsKey('vault_include_secrets')) {
      context.handle(
        _vaultIncludeSecretsMeta,
        vaultIncludeSecrets.isAcceptableOrUnknown(
          data['vault_include_secrets']!,
          _vaultIncludeSecretsMeta,
        ),
      );
    }
    if (data.containsKey('seen_version')) {
      context.handle(
        _seenVersionMeta,
        seenVersion.isAcceptableOrUnknown(
          data['seen_version']!,
          _seenVersionMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AppSettingsRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AppSettingsRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}id'],
      )!,
      lastHostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_host_id'],
      ),
      publicKeySpkiB64: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_key_spki_b64'],
      ),
      keyBackend: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}key_backend'],
      ),
      widgetEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}widget_enabled'],
      )!,
      llmProvider: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_provider'],
      )!,
      llmBaseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_base_url'],
      ),
      llmApiKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_api_key'],
      ),
      llmModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_model'],
      ),
      llmOllamaBaseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_ollama_base_url'],
      ),
      llmOllamaModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_ollama_model'],
      ),
      llmOpenaiBaseUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_openai_base_url'],
      ),
      llmOpenaiApiKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_openai_api_key'],
      ),
      llmOpenaiModel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}llm_openai_model'],
      ),
      tunnelIdleMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}tunnel_idle_minutes'],
      )!,
      snippetLibraryReady: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}snippet_library_ready'],
      )!,
      appLockTimeoutSec: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}app_lock_timeout_sec'],
      )!,
      allowScreenshots: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}allow_screenshots'],
      )!,
      sessionLogRetentionDays: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_log_retention_days'],
      )!,
      fleetWatchEnabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fleet_watch_enabled'],
      )!,
      fleetWatchDiskPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fleet_watch_disk_percent'],
      )!,
      fleetWatchMemPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fleet_watch_mem_percent'],
      )!,
      fleetWatchFailedUnits: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fleet_watch_failed_units'],
      )!,
      fleetWatchContainers: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fleet_watch_containers'],
      )!,
      fleetWatchReboot: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fleet_watch_reboot'],
      )!,
      fleetWatchLastTickAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fleet_watch_last_tick_at'],
      ),
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      ),
      vaultIncludeSecrets: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}vault_include_secrets'],
      )!,
      seenVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}seen_version'],
      )!,
    );
  }

  @override
  $AppSettingsTable createAlias(String alias) {
    return $AppSettingsTable(attachedDatabase, alias);
  }
}

class AppSettingsRow extends DataClass implements Insertable<AppSettingsRow> {
  final int id;
  final String? lastHostId;
  final String? publicKeySpkiB64;
  final String? keyBackend;
  final bool widgetEnabled;
  final String llmProvider;

  /// Legacy shared fields — no longer written; kept for migration from < 11.
  final String? llmBaseUrl;
  final String? llmApiKey;
  final String? llmModel;
  final String? llmOllamaBaseUrl;
  final String? llmOllamaModel;
  final String? llmOpenaiBaseUrl;
  final String? llmOpenaiApiKey;
  final String? llmOpenaiModel;
  final int tunnelIdleMinutes;

  /// True after the snippet library has been seeded once. Stops an empty
  /// table from resurrecting starters the user deleted.
  final bool snippetLibraryReady;

  /// Seconds of background before the inventory re-locks.
  /// `0` off, `-1` immediately, `60` / `300` / `900` otherwise.
  final int appLockTimeoutSec;

  /// Lets screenshots through while App lock is on. Stays on this phone;
  /// never in a vault blob.
  final bool allowScreenshots;

  /// Days to keep non-bookmarked session logs. 7 / 14 / 30 / 90.
  final int sessionLogRetentionDays;
  final bool fleetWatchEnabled;
  final int fleetWatchDiskPercent;
  final int fleetWatchMemPercent;
  final int fleetWatchFailedUnits;
  final int fleetWatchContainers;
  final bool fleetWatchReboot;
  final DateTime? fleetWatchLastTickAt;
  final String? deviceId;
  final bool vaultIncludeSecrets;

  /// Last versionName whose What's new card was closed (or skipped on first
  /// run). Empty for builds that predate the card, so upgraders still see it.
  final String seenVersion;
  const AppSettingsRow({
    required this.id,
    this.lastHostId,
    this.publicKeySpkiB64,
    this.keyBackend,
    required this.widgetEnabled,
    required this.llmProvider,
    this.llmBaseUrl,
    this.llmApiKey,
    this.llmModel,
    this.llmOllamaBaseUrl,
    this.llmOllamaModel,
    this.llmOpenaiBaseUrl,
    this.llmOpenaiApiKey,
    this.llmOpenaiModel,
    required this.tunnelIdleMinutes,
    required this.snippetLibraryReady,
    required this.appLockTimeoutSec,
    required this.allowScreenshots,
    required this.sessionLogRetentionDays,
    required this.fleetWatchEnabled,
    required this.fleetWatchDiskPercent,
    required this.fleetWatchMemPercent,
    required this.fleetWatchFailedUnits,
    required this.fleetWatchContainers,
    required this.fleetWatchReboot,
    this.fleetWatchLastTickAt,
    this.deviceId,
    required this.vaultIncludeSecrets,
    required this.seenVersion,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    if (!nullToAbsent || lastHostId != null) {
      map['last_host_id'] = Variable<String>(lastHostId);
    }
    if (!nullToAbsent || publicKeySpkiB64 != null) {
      map['public_key_spki_b64'] = Variable<String>(publicKeySpkiB64);
    }
    if (!nullToAbsent || keyBackend != null) {
      map['key_backend'] = Variable<String>(keyBackend);
    }
    map['widget_enabled'] = Variable<bool>(widgetEnabled);
    map['llm_provider'] = Variable<String>(llmProvider);
    if (!nullToAbsent || llmBaseUrl != null) {
      map['llm_base_url'] = Variable<String>(llmBaseUrl);
    }
    if (!nullToAbsent || llmApiKey != null) {
      map['llm_api_key'] = Variable<String>(llmApiKey);
    }
    if (!nullToAbsent || llmModel != null) {
      map['llm_model'] = Variable<String>(llmModel);
    }
    if (!nullToAbsent || llmOllamaBaseUrl != null) {
      map['llm_ollama_base_url'] = Variable<String>(llmOllamaBaseUrl);
    }
    if (!nullToAbsent || llmOllamaModel != null) {
      map['llm_ollama_model'] = Variable<String>(llmOllamaModel);
    }
    if (!nullToAbsent || llmOpenaiBaseUrl != null) {
      map['llm_openai_base_url'] = Variable<String>(llmOpenaiBaseUrl);
    }
    if (!nullToAbsent || llmOpenaiApiKey != null) {
      map['llm_openai_api_key'] = Variable<String>(llmOpenaiApiKey);
    }
    if (!nullToAbsent || llmOpenaiModel != null) {
      map['llm_openai_model'] = Variable<String>(llmOpenaiModel);
    }
    map['tunnel_idle_minutes'] = Variable<int>(tunnelIdleMinutes);
    map['snippet_library_ready'] = Variable<bool>(snippetLibraryReady);
    map['app_lock_timeout_sec'] = Variable<int>(appLockTimeoutSec);
    map['allow_screenshots'] = Variable<bool>(allowScreenshots);
    map['session_log_retention_days'] = Variable<int>(sessionLogRetentionDays);
    map['fleet_watch_enabled'] = Variable<bool>(fleetWatchEnabled);
    map['fleet_watch_disk_percent'] = Variable<int>(fleetWatchDiskPercent);
    map['fleet_watch_mem_percent'] = Variable<int>(fleetWatchMemPercent);
    map['fleet_watch_failed_units'] = Variable<int>(fleetWatchFailedUnits);
    map['fleet_watch_containers'] = Variable<int>(fleetWatchContainers);
    map['fleet_watch_reboot'] = Variable<bool>(fleetWatchReboot);
    if (!nullToAbsent || fleetWatchLastTickAt != null) {
      map['fleet_watch_last_tick_at'] = Variable<DateTime>(
        fleetWatchLastTickAt,
      );
    }
    if (!nullToAbsent || deviceId != null) {
      map['device_id'] = Variable<String>(deviceId);
    }
    map['vault_include_secrets'] = Variable<bool>(vaultIncludeSecrets);
    map['seen_version'] = Variable<String>(seenVersion);
    return map;
  }

  AppSettingsCompanion toCompanion(bool nullToAbsent) {
    return AppSettingsCompanion(
      id: Value(id),
      lastHostId: lastHostId == null && nullToAbsent
          ? const Value.absent()
          : Value(lastHostId),
      publicKeySpkiB64: publicKeySpkiB64 == null && nullToAbsent
          ? const Value.absent()
          : Value(publicKeySpkiB64),
      keyBackend: keyBackend == null && nullToAbsent
          ? const Value.absent()
          : Value(keyBackend),
      widgetEnabled: Value(widgetEnabled),
      llmProvider: Value(llmProvider),
      llmBaseUrl: llmBaseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(llmBaseUrl),
      llmApiKey: llmApiKey == null && nullToAbsent
          ? const Value.absent()
          : Value(llmApiKey),
      llmModel: llmModel == null && nullToAbsent
          ? const Value.absent()
          : Value(llmModel),
      llmOllamaBaseUrl: llmOllamaBaseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(llmOllamaBaseUrl),
      llmOllamaModel: llmOllamaModel == null && nullToAbsent
          ? const Value.absent()
          : Value(llmOllamaModel),
      llmOpenaiBaseUrl: llmOpenaiBaseUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(llmOpenaiBaseUrl),
      llmOpenaiApiKey: llmOpenaiApiKey == null && nullToAbsent
          ? const Value.absent()
          : Value(llmOpenaiApiKey),
      llmOpenaiModel: llmOpenaiModel == null && nullToAbsent
          ? const Value.absent()
          : Value(llmOpenaiModel),
      tunnelIdleMinutes: Value(tunnelIdleMinutes),
      snippetLibraryReady: Value(snippetLibraryReady),
      appLockTimeoutSec: Value(appLockTimeoutSec),
      allowScreenshots: Value(allowScreenshots),
      sessionLogRetentionDays: Value(sessionLogRetentionDays),
      fleetWatchEnabled: Value(fleetWatchEnabled),
      fleetWatchDiskPercent: Value(fleetWatchDiskPercent),
      fleetWatchMemPercent: Value(fleetWatchMemPercent),
      fleetWatchFailedUnits: Value(fleetWatchFailedUnits),
      fleetWatchContainers: Value(fleetWatchContainers),
      fleetWatchReboot: Value(fleetWatchReboot),
      fleetWatchLastTickAt: fleetWatchLastTickAt == null && nullToAbsent
          ? const Value.absent()
          : Value(fleetWatchLastTickAt),
      deviceId: deviceId == null && nullToAbsent
          ? const Value.absent()
          : Value(deviceId),
      vaultIncludeSecrets: Value(vaultIncludeSecrets),
      seenVersion: Value(seenVersion),
    );
  }

  factory AppSettingsRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AppSettingsRow(
      id: serializer.fromJson<int>(json['id']),
      lastHostId: serializer.fromJson<String?>(json['lastHostId']),
      publicKeySpkiB64: serializer.fromJson<String?>(json['publicKeySpkiB64']),
      keyBackend: serializer.fromJson<String?>(json['keyBackend']),
      widgetEnabled: serializer.fromJson<bool>(json['widgetEnabled']),
      llmProvider: serializer.fromJson<String>(json['llmProvider']),
      llmBaseUrl: serializer.fromJson<String?>(json['llmBaseUrl']),
      llmApiKey: serializer.fromJson<String?>(json['llmApiKey']),
      llmModel: serializer.fromJson<String?>(json['llmModel']),
      llmOllamaBaseUrl: serializer.fromJson<String?>(json['llmOllamaBaseUrl']),
      llmOllamaModel: serializer.fromJson<String?>(json['llmOllamaModel']),
      llmOpenaiBaseUrl: serializer.fromJson<String?>(json['llmOpenaiBaseUrl']),
      llmOpenaiApiKey: serializer.fromJson<String?>(json['llmOpenaiApiKey']),
      llmOpenaiModel: serializer.fromJson<String?>(json['llmOpenaiModel']),
      tunnelIdleMinutes: serializer.fromJson<int>(json['tunnelIdleMinutes']),
      snippetLibraryReady: serializer.fromJson<bool>(
        json['snippetLibraryReady'],
      ),
      appLockTimeoutSec: serializer.fromJson<int>(json['appLockTimeoutSec']),
      allowScreenshots: serializer.fromJson<bool>(json['allowScreenshots']),
      sessionLogRetentionDays: serializer.fromJson<int>(
        json['sessionLogRetentionDays'],
      ),
      fleetWatchEnabled: serializer.fromJson<bool>(json['fleetWatchEnabled']),
      fleetWatchDiskPercent: serializer.fromJson<int>(
        json['fleetWatchDiskPercent'],
      ),
      fleetWatchMemPercent: serializer.fromJson<int>(
        json['fleetWatchMemPercent'],
      ),
      fleetWatchFailedUnits: serializer.fromJson<int>(
        json['fleetWatchFailedUnits'],
      ),
      fleetWatchContainers: serializer.fromJson<int>(
        json['fleetWatchContainers'],
      ),
      fleetWatchReboot: serializer.fromJson<bool>(json['fleetWatchReboot']),
      fleetWatchLastTickAt: serializer.fromJson<DateTime?>(
        json['fleetWatchLastTickAt'],
      ),
      deviceId: serializer.fromJson<String?>(json['deviceId']),
      vaultIncludeSecrets: serializer.fromJson<bool>(
        json['vaultIncludeSecrets'],
      ),
      seenVersion: serializer.fromJson<String>(json['seenVersion']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'lastHostId': serializer.toJson<String?>(lastHostId),
      'publicKeySpkiB64': serializer.toJson<String?>(publicKeySpkiB64),
      'keyBackend': serializer.toJson<String?>(keyBackend),
      'widgetEnabled': serializer.toJson<bool>(widgetEnabled),
      'llmProvider': serializer.toJson<String>(llmProvider),
      'llmBaseUrl': serializer.toJson<String?>(llmBaseUrl),
      'llmApiKey': serializer.toJson<String?>(llmApiKey),
      'llmModel': serializer.toJson<String?>(llmModel),
      'llmOllamaBaseUrl': serializer.toJson<String?>(llmOllamaBaseUrl),
      'llmOllamaModel': serializer.toJson<String?>(llmOllamaModel),
      'llmOpenaiBaseUrl': serializer.toJson<String?>(llmOpenaiBaseUrl),
      'llmOpenaiApiKey': serializer.toJson<String?>(llmOpenaiApiKey),
      'llmOpenaiModel': serializer.toJson<String?>(llmOpenaiModel),
      'tunnelIdleMinutes': serializer.toJson<int>(tunnelIdleMinutes),
      'snippetLibraryReady': serializer.toJson<bool>(snippetLibraryReady),
      'appLockTimeoutSec': serializer.toJson<int>(appLockTimeoutSec),
      'allowScreenshots': serializer.toJson<bool>(allowScreenshots),
      'sessionLogRetentionDays': serializer.toJson<int>(
        sessionLogRetentionDays,
      ),
      'fleetWatchEnabled': serializer.toJson<bool>(fleetWatchEnabled),
      'fleetWatchDiskPercent': serializer.toJson<int>(fleetWatchDiskPercent),
      'fleetWatchMemPercent': serializer.toJson<int>(fleetWatchMemPercent),
      'fleetWatchFailedUnits': serializer.toJson<int>(fleetWatchFailedUnits),
      'fleetWatchContainers': serializer.toJson<int>(fleetWatchContainers),
      'fleetWatchReboot': serializer.toJson<bool>(fleetWatchReboot),
      'fleetWatchLastTickAt': serializer.toJson<DateTime?>(
        fleetWatchLastTickAt,
      ),
      'deviceId': serializer.toJson<String?>(deviceId),
      'vaultIncludeSecrets': serializer.toJson<bool>(vaultIncludeSecrets),
      'seenVersion': serializer.toJson<String>(seenVersion),
    };
  }

  AppSettingsRow copyWith({
    int? id,
    Value<String?> lastHostId = const Value.absent(),
    Value<String?> publicKeySpkiB64 = const Value.absent(),
    Value<String?> keyBackend = const Value.absent(),
    bool? widgetEnabled,
    String? llmProvider,
    Value<String?> llmBaseUrl = const Value.absent(),
    Value<String?> llmApiKey = const Value.absent(),
    Value<String?> llmModel = const Value.absent(),
    Value<String?> llmOllamaBaseUrl = const Value.absent(),
    Value<String?> llmOllamaModel = const Value.absent(),
    Value<String?> llmOpenaiBaseUrl = const Value.absent(),
    Value<String?> llmOpenaiApiKey = const Value.absent(),
    Value<String?> llmOpenaiModel = const Value.absent(),
    int? tunnelIdleMinutes,
    bool? snippetLibraryReady,
    int? appLockTimeoutSec,
    bool? allowScreenshots,
    int? sessionLogRetentionDays,
    bool? fleetWatchEnabled,
    int? fleetWatchDiskPercent,
    int? fleetWatchMemPercent,
    int? fleetWatchFailedUnits,
    int? fleetWatchContainers,
    bool? fleetWatchReboot,
    Value<DateTime?> fleetWatchLastTickAt = const Value.absent(),
    Value<String?> deviceId = const Value.absent(),
    bool? vaultIncludeSecrets,
    String? seenVersion,
  }) => AppSettingsRow(
    id: id ?? this.id,
    lastHostId: lastHostId.present ? lastHostId.value : this.lastHostId,
    publicKeySpkiB64: publicKeySpkiB64.present
        ? publicKeySpkiB64.value
        : this.publicKeySpkiB64,
    keyBackend: keyBackend.present ? keyBackend.value : this.keyBackend,
    widgetEnabled: widgetEnabled ?? this.widgetEnabled,
    llmProvider: llmProvider ?? this.llmProvider,
    llmBaseUrl: llmBaseUrl.present ? llmBaseUrl.value : this.llmBaseUrl,
    llmApiKey: llmApiKey.present ? llmApiKey.value : this.llmApiKey,
    llmModel: llmModel.present ? llmModel.value : this.llmModel,
    llmOllamaBaseUrl: llmOllamaBaseUrl.present
        ? llmOllamaBaseUrl.value
        : this.llmOllamaBaseUrl,
    llmOllamaModel: llmOllamaModel.present
        ? llmOllamaModel.value
        : this.llmOllamaModel,
    llmOpenaiBaseUrl: llmOpenaiBaseUrl.present
        ? llmOpenaiBaseUrl.value
        : this.llmOpenaiBaseUrl,
    llmOpenaiApiKey: llmOpenaiApiKey.present
        ? llmOpenaiApiKey.value
        : this.llmOpenaiApiKey,
    llmOpenaiModel: llmOpenaiModel.present
        ? llmOpenaiModel.value
        : this.llmOpenaiModel,
    tunnelIdleMinutes: tunnelIdleMinutes ?? this.tunnelIdleMinutes,
    snippetLibraryReady: snippetLibraryReady ?? this.snippetLibraryReady,
    appLockTimeoutSec: appLockTimeoutSec ?? this.appLockTimeoutSec,
    allowScreenshots: allowScreenshots ?? this.allowScreenshots,
    sessionLogRetentionDays:
        sessionLogRetentionDays ?? this.sessionLogRetentionDays,
    fleetWatchEnabled: fleetWatchEnabled ?? this.fleetWatchEnabled,
    fleetWatchDiskPercent: fleetWatchDiskPercent ?? this.fleetWatchDiskPercent,
    fleetWatchMemPercent: fleetWatchMemPercent ?? this.fleetWatchMemPercent,
    fleetWatchFailedUnits: fleetWatchFailedUnits ?? this.fleetWatchFailedUnits,
    fleetWatchContainers: fleetWatchContainers ?? this.fleetWatchContainers,
    fleetWatchReboot: fleetWatchReboot ?? this.fleetWatchReboot,
    fleetWatchLastTickAt: fleetWatchLastTickAt.present
        ? fleetWatchLastTickAt.value
        : this.fleetWatchLastTickAt,
    deviceId: deviceId.present ? deviceId.value : this.deviceId,
    vaultIncludeSecrets: vaultIncludeSecrets ?? this.vaultIncludeSecrets,
    seenVersion: seenVersion ?? this.seenVersion,
  );
  AppSettingsRow copyWithCompanion(AppSettingsCompanion data) {
    return AppSettingsRow(
      id: data.id.present ? data.id.value : this.id,
      lastHostId: data.lastHostId.present
          ? data.lastHostId.value
          : this.lastHostId,
      publicKeySpkiB64: data.publicKeySpkiB64.present
          ? data.publicKeySpkiB64.value
          : this.publicKeySpkiB64,
      keyBackend: data.keyBackend.present
          ? data.keyBackend.value
          : this.keyBackend,
      widgetEnabled: data.widgetEnabled.present
          ? data.widgetEnabled.value
          : this.widgetEnabled,
      llmProvider: data.llmProvider.present
          ? data.llmProvider.value
          : this.llmProvider,
      llmBaseUrl: data.llmBaseUrl.present
          ? data.llmBaseUrl.value
          : this.llmBaseUrl,
      llmApiKey: data.llmApiKey.present ? data.llmApiKey.value : this.llmApiKey,
      llmModel: data.llmModel.present ? data.llmModel.value : this.llmModel,
      llmOllamaBaseUrl: data.llmOllamaBaseUrl.present
          ? data.llmOllamaBaseUrl.value
          : this.llmOllamaBaseUrl,
      llmOllamaModel: data.llmOllamaModel.present
          ? data.llmOllamaModel.value
          : this.llmOllamaModel,
      llmOpenaiBaseUrl: data.llmOpenaiBaseUrl.present
          ? data.llmOpenaiBaseUrl.value
          : this.llmOpenaiBaseUrl,
      llmOpenaiApiKey: data.llmOpenaiApiKey.present
          ? data.llmOpenaiApiKey.value
          : this.llmOpenaiApiKey,
      llmOpenaiModel: data.llmOpenaiModel.present
          ? data.llmOpenaiModel.value
          : this.llmOpenaiModel,
      tunnelIdleMinutes: data.tunnelIdleMinutes.present
          ? data.tunnelIdleMinutes.value
          : this.tunnelIdleMinutes,
      snippetLibraryReady: data.snippetLibraryReady.present
          ? data.snippetLibraryReady.value
          : this.snippetLibraryReady,
      appLockTimeoutSec: data.appLockTimeoutSec.present
          ? data.appLockTimeoutSec.value
          : this.appLockTimeoutSec,
      allowScreenshots: data.allowScreenshots.present
          ? data.allowScreenshots.value
          : this.allowScreenshots,
      sessionLogRetentionDays: data.sessionLogRetentionDays.present
          ? data.sessionLogRetentionDays.value
          : this.sessionLogRetentionDays,
      fleetWatchEnabled: data.fleetWatchEnabled.present
          ? data.fleetWatchEnabled.value
          : this.fleetWatchEnabled,
      fleetWatchDiskPercent: data.fleetWatchDiskPercent.present
          ? data.fleetWatchDiskPercent.value
          : this.fleetWatchDiskPercent,
      fleetWatchMemPercent: data.fleetWatchMemPercent.present
          ? data.fleetWatchMemPercent.value
          : this.fleetWatchMemPercent,
      fleetWatchFailedUnits: data.fleetWatchFailedUnits.present
          ? data.fleetWatchFailedUnits.value
          : this.fleetWatchFailedUnits,
      fleetWatchContainers: data.fleetWatchContainers.present
          ? data.fleetWatchContainers.value
          : this.fleetWatchContainers,
      fleetWatchReboot: data.fleetWatchReboot.present
          ? data.fleetWatchReboot.value
          : this.fleetWatchReboot,
      fleetWatchLastTickAt: data.fleetWatchLastTickAt.present
          ? data.fleetWatchLastTickAt.value
          : this.fleetWatchLastTickAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
      vaultIncludeSecrets: data.vaultIncludeSecrets.present
          ? data.vaultIncludeSecrets.value
          : this.vaultIncludeSecrets,
      seenVersion: data.seenVersion.present
          ? data.seenVersion.value
          : this.seenVersion,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsRow(')
          ..write('id: $id, ')
          ..write('lastHostId: $lastHostId, ')
          ..write('publicKeySpkiB64: $publicKeySpkiB64, ')
          ..write('keyBackend: $keyBackend, ')
          ..write('widgetEnabled: $widgetEnabled, ')
          ..write('llmProvider: $llmProvider, ')
          ..write('llmBaseUrl: $llmBaseUrl, ')
          ..write('llmApiKey: $llmApiKey, ')
          ..write('llmModel: $llmModel, ')
          ..write('llmOllamaBaseUrl: $llmOllamaBaseUrl, ')
          ..write('llmOllamaModel: $llmOllamaModel, ')
          ..write('llmOpenaiBaseUrl: $llmOpenaiBaseUrl, ')
          ..write('llmOpenaiApiKey: $llmOpenaiApiKey, ')
          ..write('llmOpenaiModel: $llmOpenaiModel, ')
          ..write('tunnelIdleMinutes: $tunnelIdleMinutes, ')
          ..write('snippetLibraryReady: $snippetLibraryReady, ')
          ..write('appLockTimeoutSec: $appLockTimeoutSec, ')
          ..write('allowScreenshots: $allowScreenshots, ')
          ..write('sessionLogRetentionDays: $sessionLogRetentionDays, ')
          ..write('fleetWatchEnabled: $fleetWatchEnabled, ')
          ..write('fleetWatchDiskPercent: $fleetWatchDiskPercent, ')
          ..write('fleetWatchMemPercent: $fleetWatchMemPercent, ')
          ..write('fleetWatchFailedUnits: $fleetWatchFailedUnits, ')
          ..write('fleetWatchContainers: $fleetWatchContainers, ')
          ..write('fleetWatchReboot: $fleetWatchReboot, ')
          ..write('fleetWatchLastTickAt: $fleetWatchLastTickAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('vaultIncludeSecrets: $vaultIncludeSecrets, ')
          ..write('seenVersion: $seenVersion')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    lastHostId,
    publicKeySpkiB64,
    keyBackend,
    widgetEnabled,
    llmProvider,
    llmBaseUrl,
    llmApiKey,
    llmModel,
    llmOllamaBaseUrl,
    llmOllamaModel,
    llmOpenaiBaseUrl,
    llmOpenaiApiKey,
    llmOpenaiModel,
    tunnelIdleMinutes,
    snippetLibraryReady,
    appLockTimeoutSec,
    allowScreenshots,
    sessionLogRetentionDays,
    fleetWatchEnabled,
    fleetWatchDiskPercent,
    fleetWatchMemPercent,
    fleetWatchFailedUnits,
    fleetWatchContainers,
    fleetWatchReboot,
    fleetWatchLastTickAt,
    deviceId,
    vaultIncludeSecrets,
    seenVersion,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AppSettingsRow &&
          other.id == this.id &&
          other.lastHostId == this.lastHostId &&
          other.publicKeySpkiB64 == this.publicKeySpkiB64 &&
          other.keyBackend == this.keyBackend &&
          other.widgetEnabled == this.widgetEnabled &&
          other.llmProvider == this.llmProvider &&
          other.llmBaseUrl == this.llmBaseUrl &&
          other.llmApiKey == this.llmApiKey &&
          other.llmModel == this.llmModel &&
          other.llmOllamaBaseUrl == this.llmOllamaBaseUrl &&
          other.llmOllamaModel == this.llmOllamaModel &&
          other.llmOpenaiBaseUrl == this.llmOpenaiBaseUrl &&
          other.llmOpenaiApiKey == this.llmOpenaiApiKey &&
          other.llmOpenaiModel == this.llmOpenaiModel &&
          other.tunnelIdleMinutes == this.tunnelIdleMinutes &&
          other.snippetLibraryReady == this.snippetLibraryReady &&
          other.appLockTimeoutSec == this.appLockTimeoutSec &&
          other.allowScreenshots == this.allowScreenshots &&
          other.sessionLogRetentionDays == this.sessionLogRetentionDays &&
          other.fleetWatchEnabled == this.fleetWatchEnabled &&
          other.fleetWatchDiskPercent == this.fleetWatchDiskPercent &&
          other.fleetWatchMemPercent == this.fleetWatchMemPercent &&
          other.fleetWatchFailedUnits == this.fleetWatchFailedUnits &&
          other.fleetWatchContainers == this.fleetWatchContainers &&
          other.fleetWatchReboot == this.fleetWatchReboot &&
          other.fleetWatchLastTickAt == this.fleetWatchLastTickAt &&
          other.deviceId == this.deviceId &&
          other.vaultIncludeSecrets == this.vaultIncludeSecrets &&
          other.seenVersion == this.seenVersion);
}

class AppSettingsCompanion extends UpdateCompanion<AppSettingsRow> {
  final Value<int> id;
  final Value<String?> lastHostId;
  final Value<String?> publicKeySpkiB64;
  final Value<String?> keyBackend;
  final Value<bool> widgetEnabled;
  final Value<String> llmProvider;
  final Value<String?> llmBaseUrl;
  final Value<String?> llmApiKey;
  final Value<String?> llmModel;
  final Value<String?> llmOllamaBaseUrl;
  final Value<String?> llmOllamaModel;
  final Value<String?> llmOpenaiBaseUrl;
  final Value<String?> llmOpenaiApiKey;
  final Value<String?> llmOpenaiModel;
  final Value<int> tunnelIdleMinutes;
  final Value<bool> snippetLibraryReady;
  final Value<int> appLockTimeoutSec;
  final Value<bool> allowScreenshots;
  final Value<int> sessionLogRetentionDays;
  final Value<bool> fleetWatchEnabled;
  final Value<int> fleetWatchDiskPercent;
  final Value<int> fleetWatchMemPercent;
  final Value<int> fleetWatchFailedUnits;
  final Value<int> fleetWatchContainers;
  final Value<bool> fleetWatchReboot;
  final Value<DateTime?> fleetWatchLastTickAt;
  final Value<String?> deviceId;
  final Value<bool> vaultIncludeSecrets;
  final Value<String> seenVersion;
  const AppSettingsCompanion({
    this.id = const Value.absent(),
    this.lastHostId = const Value.absent(),
    this.publicKeySpkiB64 = const Value.absent(),
    this.keyBackend = const Value.absent(),
    this.widgetEnabled = const Value.absent(),
    this.llmProvider = const Value.absent(),
    this.llmBaseUrl = const Value.absent(),
    this.llmApiKey = const Value.absent(),
    this.llmModel = const Value.absent(),
    this.llmOllamaBaseUrl = const Value.absent(),
    this.llmOllamaModel = const Value.absent(),
    this.llmOpenaiBaseUrl = const Value.absent(),
    this.llmOpenaiApiKey = const Value.absent(),
    this.llmOpenaiModel = const Value.absent(),
    this.tunnelIdleMinutes = const Value.absent(),
    this.snippetLibraryReady = const Value.absent(),
    this.appLockTimeoutSec = const Value.absent(),
    this.allowScreenshots = const Value.absent(),
    this.sessionLogRetentionDays = const Value.absent(),
    this.fleetWatchEnabled = const Value.absent(),
    this.fleetWatchDiskPercent = const Value.absent(),
    this.fleetWatchMemPercent = const Value.absent(),
    this.fleetWatchFailedUnits = const Value.absent(),
    this.fleetWatchContainers = const Value.absent(),
    this.fleetWatchReboot = const Value.absent(),
    this.fleetWatchLastTickAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.vaultIncludeSecrets = const Value.absent(),
    this.seenVersion = const Value.absent(),
  });
  AppSettingsCompanion.insert({
    this.id = const Value.absent(),
    this.lastHostId = const Value.absent(),
    this.publicKeySpkiB64 = const Value.absent(),
    this.keyBackend = const Value.absent(),
    this.widgetEnabled = const Value.absent(),
    this.llmProvider = const Value.absent(),
    this.llmBaseUrl = const Value.absent(),
    this.llmApiKey = const Value.absent(),
    this.llmModel = const Value.absent(),
    this.llmOllamaBaseUrl = const Value.absent(),
    this.llmOllamaModel = const Value.absent(),
    this.llmOpenaiBaseUrl = const Value.absent(),
    this.llmOpenaiApiKey = const Value.absent(),
    this.llmOpenaiModel = const Value.absent(),
    this.tunnelIdleMinutes = const Value.absent(),
    this.snippetLibraryReady = const Value.absent(),
    this.appLockTimeoutSec = const Value.absent(),
    this.allowScreenshots = const Value.absent(),
    this.sessionLogRetentionDays = const Value.absent(),
    this.fleetWatchEnabled = const Value.absent(),
    this.fleetWatchDiskPercent = const Value.absent(),
    this.fleetWatchMemPercent = const Value.absent(),
    this.fleetWatchFailedUnits = const Value.absent(),
    this.fleetWatchContainers = const Value.absent(),
    this.fleetWatchReboot = const Value.absent(),
    this.fleetWatchLastTickAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.vaultIncludeSecrets = const Value.absent(),
    this.seenVersion = const Value.absent(),
  });
  static Insertable<AppSettingsRow> custom({
    Expression<int>? id,
    Expression<String>? lastHostId,
    Expression<String>? publicKeySpkiB64,
    Expression<String>? keyBackend,
    Expression<bool>? widgetEnabled,
    Expression<String>? llmProvider,
    Expression<String>? llmBaseUrl,
    Expression<String>? llmApiKey,
    Expression<String>? llmModel,
    Expression<String>? llmOllamaBaseUrl,
    Expression<String>? llmOllamaModel,
    Expression<String>? llmOpenaiBaseUrl,
    Expression<String>? llmOpenaiApiKey,
    Expression<String>? llmOpenaiModel,
    Expression<int>? tunnelIdleMinutes,
    Expression<bool>? snippetLibraryReady,
    Expression<int>? appLockTimeoutSec,
    Expression<bool>? allowScreenshots,
    Expression<int>? sessionLogRetentionDays,
    Expression<bool>? fleetWatchEnabled,
    Expression<int>? fleetWatchDiskPercent,
    Expression<int>? fleetWatchMemPercent,
    Expression<int>? fleetWatchFailedUnits,
    Expression<int>? fleetWatchContainers,
    Expression<bool>? fleetWatchReboot,
    Expression<DateTime>? fleetWatchLastTickAt,
    Expression<String>? deviceId,
    Expression<bool>? vaultIncludeSecrets,
    Expression<String>? seenVersion,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (lastHostId != null) 'last_host_id': lastHostId,
      if (publicKeySpkiB64 != null) 'public_key_spki_b64': publicKeySpkiB64,
      if (keyBackend != null) 'key_backend': keyBackend,
      if (widgetEnabled != null) 'widget_enabled': widgetEnabled,
      if (llmProvider != null) 'llm_provider': llmProvider,
      if (llmBaseUrl != null) 'llm_base_url': llmBaseUrl,
      if (llmApiKey != null) 'llm_api_key': llmApiKey,
      if (llmModel != null) 'llm_model': llmModel,
      if (llmOllamaBaseUrl != null) 'llm_ollama_base_url': llmOllamaBaseUrl,
      if (llmOllamaModel != null) 'llm_ollama_model': llmOllamaModel,
      if (llmOpenaiBaseUrl != null) 'llm_openai_base_url': llmOpenaiBaseUrl,
      if (llmOpenaiApiKey != null) 'llm_openai_api_key': llmOpenaiApiKey,
      if (llmOpenaiModel != null) 'llm_openai_model': llmOpenaiModel,
      if (tunnelIdleMinutes != null) 'tunnel_idle_minutes': tunnelIdleMinutes,
      if (snippetLibraryReady != null)
        'snippet_library_ready': snippetLibraryReady,
      if (appLockTimeoutSec != null) 'app_lock_timeout_sec': appLockTimeoutSec,
      if (allowScreenshots != null) 'allow_screenshots': allowScreenshots,
      if (sessionLogRetentionDays != null)
        'session_log_retention_days': sessionLogRetentionDays,
      if (fleetWatchEnabled != null) 'fleet_watch_enabled': fleetWatchEnabled,
      if (fleetWatchDiskPercent != null)
        'fleet_watch_disk_percent': fleetWatchDiskPercent,
      if (fleetWatchMemPercent != null)
        'fleet_watch_mem_percent': fleetWatchMemPercent,
      if (fleetWatchFailedUnits != null)
        'fleet_watch_failed_units': fleetWatchFailedUnits,
      if (fleetWatchContainers != null)
        'fleet_watch_containers': fleetWatchContainers,
      if (fleetWatchReboot != null) 'fleet_watch_reboot': fleetWatchReboot,
      if (fleetWatchLastTickAt != null)
        'fleet_watch_last_tick_at': fleetWatchLastTickAt,
      if (deviceId != null) 'device_id': deviceId,
      if (vaultIncludeSecrets != null)
        'vault_include_secrets': vaultIncludeSecrets,
      if (seenVersion != null) 'seen_version': seenVersion,
    });
  }

  AppSettingsCompanion copyWith({
    Value<int>? id,
    Value<String?>? lastHostId,
    Value<String?>? publicKeySpkiB64,
    Value<String?>? keyBackend,
    Value<bool>? widgetEnabled,
    Value<String>? llmProvider,
    Value<String?>? llmBaseUrl,
    Value<String?>? llmApiKey,
    Value<String?>? llmModel,
    Value<String?>? llmOllamaBaseUrl,
    Value<String?>? llmOllamaModel,
    Value<String?>? llmOpenaiBaseUrl,
    Value<String?>? llmOpenaiApiKey,
    Value<String?>? llmOpenaiModel,
    Value<int>? tunnelIdleMinutes,
    Value<bool>? snippetLibraryReady,
    Value<int>? appLockTimeoutSec,
    Value<bool>? allowScreenshots,
    Value<int>? sessionLogRetentionDays,
    Value<bool>? fleetWatchEnabled,
    Value<int>? fleetWatchDiskPercent,
    Value<int>? fleetWatchMemPercent,
    Value<int>? fleetWatchFailedUnits,
    Value<int>? fleetWatchContainers,
    Value<bool>? fleetWatchReboot,
    Value<DateTime?>? fleetWatchLastTickAt,
    Value<String?>? deviceId,
    Value<bool>? vaultIncludeSecrets,
    Value<String>? seenVersion,
  }) {
    return AppSettingsCompanion(
      id: id ?? this.id,
      lastHostId: lastHostId ?? this.lastHostId,
      publicKeySpkiB64: publicKeySpkiB64 ?? this.publicKeySpkiB64,
      keyBackend: keyBackend ?? this.keyBackend,
      widgetEnabled: widgetEnabled ?? this.widgetEnabled,
      llmProvider: llmProvider ?? this.llmProvider,
      llmBaseUrl: llmBaseUrl ?? this.llmBaseUrl,
      llmApiKey: llmApiKey ?? this.llmApiKey,
      llmModel: llmModel ?? this.llmModel,
      llmOllamaBaseUrl: llmOllamaBaseUrl ?? this.llmOllamaBaseUrl,
      llmOllamaModel: llmOllamaModel ?? this.llmOllamaModel,
      llmOpenaiBaseUrl: llmOpenaiBaseUrl ?? this.llmOpenaiBaseUrl,
      llmOpenaiApiKey: llmOpenaiApiKey ?? this.llmOpenaiApiKey,
      llmOpenaiModel: llmOpenaiModel ?? this.llmOpenaiModel,
      tunnelIdleMinutes: tunnelIdleMinutes ?? this.tunnelIdleMinutes,
      snippetLibraryReady: snippetLibraryReady ?? this.snippetLibraryReady,
      appLockTimeoutSec: appLockTimeoutSec ?? this.appLockTimeoutSec,
      allowScreenshots: allowScreenshots ?? this.allowScreenshots,
      sessionLogRetentionDays:
          sessionLogRetentionDays ?? this.sessionLogRetentionDays,
      fleetWatchEnabled: fleetWatchEnabled ?? this.fleetWatchEnabled,
      fleetWatchDiskPercent:
          fleetWatchDiskPercent ?? this.fleetWatchDiskPercent,
      fleetWatchMemPercent: fleetWatchMemPercent ?? this.fleetWatchMemPercent,
      fleetWatchFailedUnits:
          fleetWatchFailedUnits ?? this.fleetWatchFailedUnits,
      fleetWatchContainers: fleetWatchContainers ?? this.fleetWatchContainers,
      fleetWatchReboot: fleetWatchReboot ?? this.fleetWatchReboot,
      fleetWatchLastTickAt: fleetWatchLastTickAt ?? this.fleetWatchLastTickAt,
      deviceId: deviceId ?? this.deviceId,
      vaultIncludeSecrets: vaultIncludeSecrets ?? this.vaultIncludeSecrets,
      seenVersion: seenVersion ?? this.seenVersion,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (lastHostId.present) {
      map['last_host_id'] = Variable<String>(lastHostId.value);
    }
    if (publicKeySpkiB64.present) {
      map['public_key_spki_b64'] = Variable<String>(publicKeySpkiB64.value);
    }
    if (keyBackend.present) {
      map['key_backend'] = Variable<String>(keyBackend.value);
    }
    if (widgetEnabled.present) {
      map['widget_enabled'] = Variable<bool>(widgetEnabled.value);
    }
    if (llmProvider.present) {
      map['llm_provider'] = Variable<String>(llmProvider.value);
    }
    if (llmBaseUrl.present) {
      map['llm_base_url'] = Variable<String>(llmBaseUrl.value);
    }
    if (llmApiKey.present) {
      map['llm_api_key'] = Variable<String>(llmApiKey.value);
    }
    if (llmModel.present) {
      map['llm_model'] = Variable<String>(llmModel.value);
    }
    if (llmOllamaBaseUrl.present) {
      map['llm_ollama_base_url'] = Variable<String>(llmOllamaBaseUrl.value);
    }
    if (llmOllamaModel.present) {
      map['llm_ollama_model'] = Variable<String>(llmOllamaModel.value);
    }
    if (llmOpenaiBaseUrl.present) {
      map['llm_openai_base_url'] = Variable<String>(llmOpenaiBaseUrl.value);
    }
    if (llmOpenaiApiKey.present) {
      map['llm_openai_api_key'] = Variable<String>(llmOpenaiApiKey.value);
    }
    if (llmOpenaiModel.present) {
      map['llm_openai_model'] = Variable<String>(llmOpenaiModel.value);
    }
    if (tunnelIdleMinutes.present) {
      map['tunnel_idle_minutes'] = Variable<int>(tunnelIdleMinutes.value);
    }
    if (snippetLibraryReady.present) {
      map['snippet_library_ready'] = Variable<bool>(snippetLibraryReady.value);
    }
    if (appLockTimeoutSec.present) {
      map['app_lock_timeout_sec'] = Variable<int>(appLockTimeoutSec.value);
    }
    if (allowScreenshots.present) {
      map['allow_screenshots'] = Variable<bool>(allowScreenshots.value);
    }
    if (sessionLogRetentionDays.present) {
      map['session_log_retention_days'] = Variable<int>(
        sessionLogRetentionDays.value,
      );
    }
    if (fleetWatchEnabled.present) {
      map['fleet_watch_enabled'] = Variable<bool>(fleetWatchEnabled.value);
    }
    if (fleetWatchDiskPercent.present) {
      map['fleet_watch_disk_percent'] = Variable<int>(
        fleetWatchDiskPercent.value,
      );
    }
    if (fleetWatchMemPercent.present) {
      map['fleet_watch_mem_percent'] = Variable<int>(
        fleetWatchMemPercent.value,
      );
    }
    if (fleetWatchFailedUnits.present) {
      map['fleet_watch_failed_units'] = Variable<int>(
        fleetWatchFailedUnits.value,
      );
    }
    if (fleetWatchContainers.present) {
      map['fleet_watch_containers'] = Variable<int>(fleetWatchContainers.value);
    }
    if (fleetWatchReboot.present) {
      map['fleet_watch_reboot'] = Variable<bool>(fleetWatchReboot.value);
    }
    if (fleetWatchLastTickAt.present) {
      map['fleet_watch_last_tick_at'] = Variable<DateTime>(
        fleetWatchLastTickAt.value,
      );
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (vaultIncludeSecrets.present) {
      map['vault_include_secrets'] = Variable<bool>(vaultIncludeSecrets.value);
    }
    if (seenVersion.present) {
      map['seen_version'] = Variable<String>(seenVersion.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AppSettingsCompanion(')
          ..write('id: $id, ')
          ..write('lastHostId: $lastHostId, ')
          ..write('publicKeySpkiB64: $publicKeySpkiB64, ')
          ..write('keyBackend: $keyBackend, ')
          ..write('widgetEnabled: $widgetEnabled, ')
          ..write('llmProvider: $llmProvider, ')
          ..write('llmBaseUrl: $llmBaseUrl, ')
          ..write('llmApiKey: $llmApiKey, ')
          ..write('llmModel: $llmModel, ')
          ..write('llmOllamaBaseUrl: $llmOllamaBaseUrl, ')
          ..write('llmOllamaModel: $llmOllamaModel, ')
          ..write('llmOpenaiBaseUrl: $llmOpenaiBaseUrl, ')
          ..write('llmOpenaiApiKey: $llmOpenaiApiKey, ')
          ..write('llmOpenaiModel: $llmOpenaiModel, ')
          ..write('tunnelIdleMinutes: $tunnelIdleMinutes, ')
          ..write('snippetLibraryReady: $snippetLibraryReady, ')
          ..write('appLockTimeoutSec: $appLockTimeoutSec, ')
          ..write('allowScreenshots: $allowScreenshots, ')
          ..write('sessionLogRetentionDays: $sessionLogRetentionDays, ')
          ..write('fleetWatchEnabled: $fleetWatchEnabled, ')
          ..write('fleetWatchDiskPercent: $fleetWatchDiskPercent, ')
          ..write('fleetWatchMemPercent: $fleetWatchMemPercent, ')
          ..write('fleetWatchFailedUnits: $fleetWatchFailedUnits, ')
          ..write('fleetWatchContainers: $fleetWatchContainers, ')
          ..write('fleetWatchReboot: $fleetWatchReboot, ')
          ..write('fleetWatchLastTickAt: $fleetWatchLastTickAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('vaultIncludeSecrets: $vaultIncludeSecrets, ')
          ..write('seenVersion: $seenVersion')
          ..write(')'))
        .toString();
  }
}

class $SearchIndexCacheTable extends SearchIndexCache
    with TableInfo<$SearchIndexCacheTable, SearchIndexRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SearchIndexCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _indexedAtMeta = const VerificationMeta(
    'indexedAt',
  );
  @override
  late final GeneratedColumn<DateTime> indexedAt = GeneratedColumn<DateTime>(
    'indexed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, kind, name, indexedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'search_index';
  @override
  VerificationContext validateIntegrity(
    Insertable<SearchIndexRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('indexed_at')) {
      context.handle(
        _indexedAtMeta,
        indexedAt.isAcceptableOrUnknown(data['indexed_at']!, _indexedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_indexedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, kind, name};
  @override
  SearchIndexRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SearchIndexRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      indexedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}indexed_at'],
      )!,
    );
  }

  @override
  $SearchIndexCacheTable createAlias(String alias) {
    return $SearchIndexCacheTable(attachedDatabase, alias);
  }
}

class SearchIndexRow extends DataClass implements Insertable<SearchIndexRow> {
  final String hostId;
  final String kind;
  final String name;
  final DateTime indexedAt;
  const SearchIndexRow({
    required this.hostId,
    required this.kind,
    required this.name,
    required this.indexedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['kind'] = Variable<String>(kind);
    map['name'] = Variable<String>(name);
    map['indexed_at'] = Variable<DateTime>(indexedAt);
    return map;
  }

  SearchIndexCacheCompanion toCompanion(bool nullToAbsent) {
    return SearchIndexCacheCompanion(
      hostId: Value(hostId),
      kind: Value(kind),
      name: Value(name),
      indexedAt: Value(indexedAt),
    );
  }

  factory SearchIndexRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SearchIndexRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: serializer.fromJson<String>(json['kind']),
      name: serializer.fromJson<String>(json['name']),
      indexedAt: serializer.fromJson<DateTime>(json['indexedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>(kind),
      'name': serializer.toJson<String>(name),
      'indexedAt': serializer.toJson<DateTime>(indexedAt),
    };
  }

  SearchIndexRow copyWith({
    String? hostId,
    String? kind,
    String? name,
    DateTime? indexedAt,
  }) => SearchIndexRow(
    hostId: hostId ?? this.hostId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    indexedAt: indexedAt ?? this.indexedAt,
  );
  SearchIndexRow copyWithCompanion(SearchIndexCacheCompanion data) {
    return SearchIndexRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      indexedAt: data.indexedAt.present ? data.indexedAt.value : this.indexedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SearchIndexRow(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('indexedAt: $indexedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, kind, name, indexedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SearchIndexRow &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.indexedAt == this.indexedAt);
}

class SearchIndexCacheCompanion extends UpdateCompanion<SearchIndexRow> {
  final Value<String> hostId;
  final Value<String> kind;
  final Value<String> name;
  final Value<DateTime> indexedAt;
  final Value<int> rowid;
  const SearchIndexCacheCompanion({
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.indexedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SearchIndexCacheCompanion.insert({
    required String hostId,
    required String kind,
    required String name,
    required DateTime indexedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       kind = Value(kind),
       name = Value(name),
       indexedAt = Value(indexedAt);
  static Insertable<SearchIndexRow> custom({
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<DateTime>? indexedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (indexedAt != null) 'indexed_at': indexedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SearchIndexCacheCompanion copyWith({
    Value<String>? hostId,
    Value<String>? kind,
    Value<String>? name,
    Value<DateTime>? indexedAt,
    Value<int>? rowid,
  }) {
    return SearchIndexCacheCompanion(
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      indexedAt: indexedAt ?? this.indexedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (indexedAt.present) {
      map['indexed_at'] = Variable<DateTime>(indexedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SearchIndexCacheCompanion(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('indexedAt: $indexedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SnippetsTable extends Snippets
    with TableInfo<$SnippetsTable, SnippetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SnippetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _templateMeta = const VerificationMeta(
    'template',
  );
  @override
  late final GeneratedColumn<String> template = GeneratedColumn<String>(
    'template',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _starterMeta = const VerificationMeta(
    'starter',
  );
  @override
  late final GeneratedColumn<bool> starter = GeneratedColumn<bool>(
    'starter',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("starter" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startupMeta = const VerificationMeta(
    'startup',
  );
  @override
  late final GeneratedColumn<bool> startup = GeneratedColumn<bool>(
    'startup',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("startup" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    template,
    starter,
    updatedAt,
    hostId,
    tag,
    startup,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'snippets';
  @override
  VerificationContext validateIntegrity(
    Insertable<SnippetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('template')) {
      context.handle(
        _templateMeta,
        template.isAcceptableOrUnknown(data['template']!, _templateMeta),
      );
    } else if (isInserting) {
      context.missing(_templateMeta);
    }
    if (data.containsKey('starter')) {
      context.handle(
        _starterMeta,
        starter.isAcceptableOrUnknown(data['starter']!, _starterMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    }
    if (data.containsKey('startup')) {
      context.handle(
        _startupMeta,
        startup.isAcceptableOrUnknown(data['startup']!, _startupMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SnippetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SnippetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      template: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}template'],
      )!,
      starter: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}starter'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      ),
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      ),
      startup: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}startup'],
      )!,
    );
  }

  @override
  $SnippetsTable createAlias(String alias) {
    return $SnippetsTable(attachedDatabase, alias);
  }
}

class SnippetRow extends DataClass implements Insertable<SnippetRow> {
  final String id;
  final String name;
  final String template;
  final bool starter;
  final DateTime updatedAt;
  final String? hostId;
  final String? tag;
  final bool startup;
  const SnippetRow({
    required this.id,
    required this.name,
    required this.template,
    required this.starter,
    required this.updatedAt,
    this.hostId,
    this.tag,
    required this.startup,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['template'] = Variable<String>(template);
    map['starter'] = Variable<bool>(starter);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    if (!nullToAbsent || hostId != null) {
      map['host_id'] = Variable<String>(hostId);
    }
    if (!nullToAbsent || tag != null) {
      map['tag'] = Variable<String>(tag);
    }
    map['startup'] = Variable<bool>(startup);
    return map;
  }

  SnippetsCompanion toCompanion(bool nullToAbsent) {
    return SnippetsCompanion(
      id: Value(id),
      name: Value(name),
      template: Value(template),
      starter: Value(starter),
      updatedAt: Value(updatedAt),
      hostId: hostId == null && nullToAbsent
          ? const Value.absent()
          : Value(hostId),
      tag: tag == null && nullToAbsent ? const Value.absent() : Value(tag),
      startup: Value(startup),
    );
  }

  factory SnippetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SnippetRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      template: serializer.fromJson<String>(json['template']),
      starter: serializer.fromJson<bool>(json['starter']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
      hostId: serializer.fromJson<String?>(json['hostId']),
      tag: serializer.fromJson<String?>(json['tag']),
      startup: serializer.fromJson<bool>(json['startup']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'template': serializer.toJson<String>(template),
      'starter': serializer.toJson<bool>(starter),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
      'hostId': serializer.toJson<String?>(hostId),
      'tag': serializer.toJson<String?>(tag),
      'startup': serializer.toJson<bool>(startup),
    };
  }

  SnippetRow copyWith({
    String? id,
    String? name,
    String? template,
    bool? starter,
    DateTime? updatedAt,
    Value<String?> hostId = const Value.absent(),
    Value<String?> tag = const Value.absent(),
    bool? startup,
  }) => SnippetRow(
    id: id ?? this.id,
    name: name ?? this.name,
    template: template ?? this.template,
    starter: starter ?? this.starter,
    updatedAt: updatedAt ?? this.updatedAt,
    hostId: hostId.present ? hostId.value : this.hostId,
    tag: tag.present ? tag.value : this.tag,
    startup: startup ?? this.startup,
  );
  SnippetRow copyWithCompanion(SnippetsCompanion data) {
    return SnippetRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      template: data.template.present ? data.template.value : this.template,
      starter: data.starter.present ? data.starter.value : this.starter,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      tag: data.tag.present ? data.tag.value : this.tag,
      startup: data.startup.present ? data.startup.value : this.startup,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SnippetRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('template: $template, ')
          ..write('starter: $starter, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('hostId: $hostId, ')
          ..write('tag: $tag, ')
          ..write('startup: $startup')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, name, template, starter, updatedAt, hostId, tag, startup);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SnippetRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.template == this.template &&
          other.starter == this.starter &&
          other.updatedAt == this.updatedAt &&
          other.hostId == this.hostId &&
          other.tag == this.tag &&
          other.startup == this.startup);
}

class SnippetsCompanion extends UpdateCompanion<SnippetRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> template;
  final Value<bool> starter;
  final Value<DateTime> updatedAt;
  final Value<String?> hostId;
  final Value<String?> tag;
  final Value<bool> startup;
  final Value<int> rowid;
  const SnippetsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.template = const Value.absent(),
    this.starter = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.hostId = const Value.absent(),
    this.tag = const Value.absent(),
    this.startup = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SnippetsCompanion.insert({
    required String id,
    required String name,
    required String template,
    this.starter = const Value.absent(),
    required DateTime updatedAt,
    this.hostId = const Value.absent(),
    this.tag = const Value.absent(),
    this.startup = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       template = Value(template),
       updatedAt = Value(updatedAt);
  static Insertable<SnippetRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? template,
    Expression<bool>? starter,
    Expression<DateTime>? updatedAt,
    Expression<String>? hostId,
    Expression<String>? tag,
    Expression<bool>? startup,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (template != null) 'template': template,
      if (starter != null) 'starter': starter,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (hostId != null) 'host_id': hostId,
      if (tag != null) 'tag': tag,
      if (startup != null) 'startup': startup,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SnippetsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? template,
    Value<bool>? starter,
    Value<DateTime>? updatedAt,
    Value<String?>? hostId,
    Value<String?>? tag,
    Value<bool>? startup,
    Value<int>? rowid,
  }) {
    return SnippetsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      template: template ?? this.template,
      starter: starter ?? this.starter,
      updatedAt: updatedAt ?? this.updatedAt,
      hostId: hostId ?? this.hostId,
      tag: tag ?? this.tag,
      startup: startup ?? this.startup,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (template.present) {
      map['template'] = Variable<String>(template.value);
    }
    if (starter.present) {
      map['starter'] = Variable<bool>(starter.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (startup.present) {
      map['startup'] = Variable<bool>(startup.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SnippetsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('template: $template, ')
          ..write('starter: $starter, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('hostId: $hostId, ')
          ..write('tag: $tag, ')
          ..write('startup: $startup, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HostTagsTable extends HostTags
    with TableInfo<$HostTagsTable, HostTagRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HostTagsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _tagMeta = const VerificationMeta('tag');
  @override
  late final GeneratedColumn<String> tag = GeneratedColumn<String>(
    'tag',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, tag];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'host_tags';
  @override
  VerificationContext validateIntegrity(
    Insertable<HostTagRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('tag')) {
      context.handle(
        _tagMeta,
        tag.isAcceptableOrUnknown(data['tag']!, _tagMeta),
      );
    } else if (isInserting) {
      context.missing(_tagMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, tag};
  @override
  HostTagRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HostTagRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      tag: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}tag'],
      )!,
    );
  }

  @override
  $HostTagsTable createAlias(String alias) {
    return $HostTagsTable(attachedDatabase, alias);
  }
}

class HostTagRow extends DataClass implements Insertable<HostTagRow> {
  final String hostId;
  final String tag;
  const HostTagRow({required this.hostId, required this.tag});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['tag'] = Variable<String>(tag);
    return map;
  }

  HostTagsCompanion toCompanion(bool nullToAbsent) {
    return HostTagsCompanion(hostId: Value(hostId), tag: Value(tag));
  }

  factory HostTagRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HostTagRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      tag: serializer.fromJson<String>(json['tag']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'tag': serializer.toJson<String>(tag),
    };
  }

  HostTagRow copyWith({String? hostId, String? tag}) =>
      HostTagRow(hostId: hostId ?? this.hostId, tag: tag ?? this.tag);
  HostTagRow copyWithCompanion(HostTagsCompanion data) {
    return HostTagRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      tag: data.tag.present ? data.tag.value : this.tag,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HostTagRow(')
          ..write('hostId: $hostId, ')
          ..write('tag: $tag')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, tag);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HostTagRow &&
          other.hostId == this.hostId &&
          other.tag == this.tag);
}

class HostTagsCompanion extends UpdateCompanion<HostTagRow> {
  final Value<String> hostId;
  final Value<String> tag;
  final Value<int> rowid;
  const HostTagsCompanion({
    this.hostId = const Value.absent(),
    this.tag = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HostTagsCompanion.insert({
    required String hostId,
    required String tag,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       tag = Value(tag);
  static Insertable<HostTagRow> custom({
    Expression<String>? hostId,
    Expression<String>? tag,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (tag != null) 'tag': tag,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HostTagsCompanion copyWith({
    Value<String>? hostId,
    Value<String>? tag,
    Value<int>? rowid,
  }) {
    return HostTagsCompanion(
      hostId: hostId ?? this.hostId,
      tag: tag ?? this.tag,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (tag.present) {
      map['tag'] = Variable<String>(tag.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HostTagsCompanion(')
          ..write('hostId: $hostId, ')
          ..write('tag: $tag, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FleetCacheTable extends FleetCache
    with TableInfo<$FleetCacheTable, FleetCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FleetCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _reachableMeta = const VerificationMeta(
    'reachable',
  );
  @override
  late final GeneratedColumn<bool> reachable = GeneratedColumn<bool>(
    'reachable',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reachable" IN (0, 1))',
    ),
  );
  static const VerificationMeta _load1Meta = const VerificationMeta('load1');
  @override
  late final GeneratedColumn<double> load1 = GeneratedColumn<double>(
    'load1',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _diskRootPercentMeta = const VerificationMeta(
    'diskRootPercent',
  );
  @override
  late final GeneratedColumn<int> diskRootPercent = GeneratedColumn<int>(
    'disk_root_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _failedUnitCountMeta = const VerificationMeta(
    'failedUnitCount',
  );
  @override
  late final GeneratedColumn<int> failedUnitCount = GeneratedColumn<int>(
    'failed_unit_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pendingUpdatesMeta = const VerificationMeta(
    'pendingUpdates',
  );
  @override
  late final GeneratedColumn<int> pendingUpdates = GeneratedColumn<int>(
    'pending_updates',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nprocCoresMeta = const VerificationMeta(
    'nprocCores',
  );
  @override
  late final GeneratedColumn<int> nprocCores = GeneratedColumn<int>(
    'nproc_cores',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _memPercentMeta = const VerificationMeta(
    'memPercent',
  );
  @override
  late final GeneratedColumn<int> memPercent = GeneratedColumn<int>(
    'mem_percent',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _highDiskJsonMeta = const VerificationMeta(
    'highDiskJson',
  );
  @override
  late final GeneratedColumn<String> highDiskJson = GeneratedColumn<String>(
    'high_disk_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('[]'),
  );
  static const VerificationMeta _securityUpdatesMeta = const VerificationMeta(
    'securityUpdates',
  );
  @override
  late final GeneratedColumn<int> securityUpdates = GeneratedColumn<int>(
    'security_updates',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _containersDownMeta = const VerificationMeta(
    'containersDown',
  );
  @override
  late final GeneratedColumn<int> containersDown = GeneratedColumn<int>(
    'containers_down',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _containersUnhealthyMeta =
      const VerificationMeta('containersUnhealthy');
  @override
  late final GeneratedColumn<int> containersUnhealthy = GeneratedColumn<int>(
    'containers_unhealthy',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _uptimeSecondsMeta = const VerificationMeta(
    'uptimeSeconds',
  );
  @override
  late final GeneratedColumn<int> uptimeSeconds = GeneratedColumn<int>(
    'uptime_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _rebootRequiredMeta = const VerificationMeta(
    'rebootRequired',
  );
  @override
  late final GeneratedColumn<bool> rebootRequired = GeneratedColumn<bool>(
    'reboot_required',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("reboot_required" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _k8sJsonMeta = const VerificationMeta(
    'k8sJson',
  );
  @override
  late final GeneratedColumn<String> k8sJson = GeneratedColumn<String>(
    'k8s_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  @override
  List<GeneratedColumn> get $columns => [
    hostId,
    reachable,
    load1,
    diskRootPercent,
    failedUnitCount,
    pendingUpdates,
    fetchedAt,
    nprocCores,
    memPercent,
    highDiskJson,
    securityUpdates,
    containersDown,
    containersUnhealthy,
    uptimeSeconds,
    rebootRequired,
    k8sJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fleet_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<FleetCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('reachable')) {
      context.handle(
        _reachableMeta,
        reachable.isAcceptableOrUnknown(data['reachable']!, _reachableMeta),
      );
    } else if (isInserting) {
      context.missing(_reachableMeta);
    }
    if (data.containsKey('load1')) {
      context.handle(
        _load1Meta,
        load1.isAcceptableOrUnknown(data['load1']!, _load1Meta),
      );
    } else if (isInserting) {
      context.missing(_load1Meta);
    }
    if (data.containsKey('disk_root_percent')) {
      context.handle(
        _diskRootPercentMeta,
        diskRootPercent.isAcceptableOrUnknown(
          data['disk_root_percent']!,
          _diskRootPercentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_diskRootPercentMeta);
    }
    if (data.containsKey('failed_unit_count')) {
      context.handle(
        _failedUnitCountMeta,
        failedUnitCount.isAcceptableOrUnknown(
          data['failed_unit_count']!,
          _failedUnitCountMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_failedUnitCountMeta);
    }
    if (data.containsKey('pending_updates')) {
      context.handle(
        _pendingUpdatesMeta,
        pendingUpdates.isAcceptableOrUnknown(
          data['pending_updates']!,
          _pendingUpdatesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_pendingUpdatesMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    if (data.containsKey('nproc_cores')) {
      context.handle(
        _nprocCoresMeta,
        nprocCores.isAcceptableOrUnknown(data['nproc_cores']!, _nprocCoresMeta),
      );
    }
    if (data.containsKey('mem_percent')) {
      context.handle(
        _memPercentMeta,
        memPercent.isAcceptableOrUnknown(data['mem_percent']!, _memPercentMeta),
      );
    }
    if (data.containsKey('high_disk_json')) {
      context.handle(
        _highDiskJsonMeta,
        highDiskJson.isAcceptableOrUnknown(
          data['high_disk_json']!,
          _highDiskJsonMeta,
        ),
      );
    }
    if (data.containsKey('security_updates')) {
      context.handle(
        _securityUpdatesMeta,
        securityUpdates.isAcceptableOrUnknown(
          data['security_updates']!,
          _securityUpdatesMeta,
        ),
      );
    }
    if (data.containsKey('containers_down')) {
      context.handle(
        _containersDownMeta,
        containersDown.isAcceptableOrUnknown(
          data['containers_down']!,
          _containersDownMeta,
        ),
      );
    }
    if (data.containsKey('containers_unhealthy')) {
      context.handle(
        _containersUnhealthyMeta,
        containersUnhealthy.isAcceptableOrUnknown(
          data['containers_unhealthy']!,
          _containersUnhealthyMeta,
        ),
      );
    }
    if (data.containsKey('uptime_seconds')) {
      context.handle(
        _uptimeSecondsMeta,
        uptimeSeconds.isAcceptableOrUnknown(
          data['uptime_seconds']!,
          _uptimeSecondsMeta,
        ),
      );
    }
    if (data.containsKey('reboot_required')) {
      context.handle(
        _rebootRequiredMeta,
        rebootRequired.isAcceptableOrUnknown(
          data['reboot_required']!,
          _rebootRequiredMeta,
        ),
      );
    }
    if (data.containsKey('k8s_json')) {
      context.handle(
        _k8sJsonMeta,
        k8sJson.isAcceptableOrUnknown(data['k8s_json']!, _k8sJsonMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId};
  @override
  FleetCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FleetCacheRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      reachable: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reachable'],
      )!,
      load1: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}load1'],
      )!,
      diskRootPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}disk_root_percent'],
      )!,
      failedUnitCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}failed_unit_count'],
      )!,
      pendingUpdates: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pending_updates'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
      nprocCores: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}nproc_cores'],
      ),
      memPercent: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}mem_percent'],
      )!,
      highDiskJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}high_disk_json'],
      )!,
      securityUpdates: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}security_updates'],
      )!,
      containersDown: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}containers_down'],
      )!,
      containersUnhealthy: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}containers_unhealthy'],
      )!,
      uptimeSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}uptime_seconds'],
      )!,
      rebootRequired: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}reboot_required'],
      )!,
      k8sJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}k8s_json'],
      )!,
    );
  }

  @override
  $FleetCacheTable createAlias(String alias) {
    return $FleetCacheTable(attachedDatabase, alias);
  }
}

class FleetCacheRow extends DataClass implements Insertable<FleetCacheRow> {
  final String hostId;
  final bool reachable;
  final double load1;
  final int diskRootPercent;
  final int failedUnitCount;
  final int pendingUpdates;
  final DateTime fetchedAt;
  final int? nprocCores;
  final int memPercent;
  final String highDiskJson;
  final int securityUpdates;
  final int containersDown;
  final int containersUnhealthy;
  final int uptimeSeconds;
  final bool rebootRequired;

  /// M32 `FleetK8sSummary` as JSON; empty = host has no kubectl.
  final String k8sJson;
  const FleetCacheRow({
    required this.hostId,
    required this.reachable,
    required this.load1,
    required this.diskRootPercent,
    required this.failedUnitCount,
    required this.pendingUpdates,
    required this.fetchedAt,
    this.nprocCores,
    required this.memPercent,
    required this.highDiskJson,
    required this.securityUpdates,
    required this.containersDown,
    required this.containersUnhealthy,
    required this.uptimeSeconds,
    required this.rebootRequired,
    required this.k8sJson,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['reachable'] = Variable<bool>(reachable);
    map['load1'] = Variable<double>(load1);
    map['disk_root_percent'] = Variable<int>(diskRootPercent);
    map['failed_unit_count'] = Variable<int>(failedUnitCount);
    map['pending_updates'] = Variable<int>(pendingUpdates);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    if (!nullToAbsent || nprocCores != null) {
      map['nproc_cores'] = Variable<int>(nprocCores);
    }
    map['mem_percent'] = Variable<int>(memPercent);
    map['high_disk_json'] = Variable<String>(highDiskJson);
    map['security_updates'] = Variable<int>(securityUpdates);
    map['containers_down'] = Variable<int>(containersDown);
    map['containers_unhealthy'] = Variable<int>(containersUnhealthy);
    map['uptime_seconds'] = Variable<int>(uptimeSeconds);
    map['reboot_required'] = Variable<bool>(rebootRequired);
    map['k8s_json'] = Variable<String>(k8sJson);
    return map;
  }

  FleetCacheCompanion toCompanion(bool nullToAbsent) {
    return FleetCacheCompanion(
      hostId: Value(hostId),
      reachable: Value(reachable),
      load1: Value(load1),
      diskRootPercent: Value(diskRootPercent),
      failedUnitCount: Value(failedUnitCount),
      pendingUpdates: Value(pendingUpdates),
      fetchedAt: Value(fetchedAt),
      nprocCores: nprocCores == null && nullToAbsent
          ? const Value.absent()
          : Value(nprocCores),
      memPercent: Value(memPercent),
      highDiskJson: Value(highDiskJson),
      securityUpdates: Value(securityUpdates),
      containersDown: Value(containersDown),
      containersUnhealthy: Value(containersUnhealthy),
      uptimeSeconds: Value(uptimeSeconds),
      rebootRequired: Value(rebootRequired),
      k8sJson: Value(k8sJson),
    );
  }

  factory FleetCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FleetCacheRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      reachable: serializer.fromJson<bool>(json['reachable']),
      load1: serializer.fromJson<double>(json['load1']),
      diskRootPercent: serializer.fromJson<int>(json['diskRootPercent']),
      failedUnitCount: serializer.fromJson<int>(json['failedUnitCount']),
      pendingUpdates: serializer.fromJson<int>(json['pendingUpdates']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
      nprocCores: serializer.fromJson<int?>(json['nprocCores']),
      memPercent: serializer.fromJson<int>(json['memPercent']),
      highDiskJson: serializer.fromJson<String>(json['highDiskJson']),
      securityUpdates: serializer.fromJson<int>(json['securityUpdates']),
      containersDown: serializer.fromJson<int>(json['containersDown']),
      containersUnhealthy: serializer.fromJson<int>(
        json['containersUnhealthy'],
      ),
      uptimeSeconds: serializer.fromJson<int>(json['uptimeSeconds']),
      rebootRequired: serializer.fromJson<bool>(json['rebootRequired']),
      k8sJson: serializer.fromJson<String>(json['k8sJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'reachable': serializer.toJson<bool>(reachable),
      'load1': serializer.toJson<double>(load1),
      'diskRootPercent': serializer.toJson<int>(diskRootPercent),
      'failedUnitCount': serializer.toJson<int>(failedUnitCount),
      'pendingUpdates': serializer.toJson<int>(pendingUpdates),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
      'nprocCores': serializer.toJson<int?>(nprocCores),
      'memPercent': serializer.toJson<int>(memPercent),
      'highDiskJson': serializer.toJson<String>(highDiskJson),
      'securityUpdates': serializer.toJson<int>(securityUpdates),
      'containersDown': serializer.toJson<int>(containersDown),
      'containersUnhealthy': serializer.toJson<int>(containersUnhealthy),
      'uptimeSeconds': serializer.toJson<int>(uptimeSeconds),
      'rebootRequired': serializer.toJson<bool>(rebootRequired),
      'k8sJson': serializer.toJson<String>(k8sJson),
    };
  }

  FleetCacheRow copyWith({
    String? hostId,
    bool? reachable,
    double? load1,
    int? diskRootPercent,
    int? failedUnitCount,
    int? pendingUpdates,
    DateTime? fetchedAt,
    Value<int?> nprocCores = const Value.absent(),
    int? memPercent,
    String? highDiskJson,
    int? securityUpdates,
    int? containersDown,
    int? containersUnhealthy,
    int? uptimeSeconds,
    bool? rebootRequired,
    String? k8sJson,
  }) => FleetCacheRow(
    hostId: hostId ?? this.hostId,
    reachable: reachable ?? this.reachable,
    load1: load1 ?? this.load1,
    diskRootPercent: diskRootPercent ?? this.diskRootPercent,
    failedUnitCount: failedUnitCount ?? this.failedUnitCount,
    pendingUpdates: pendingUpdates ?? this.pendingUpdates,
    fetchedAt: fetchedAt ?? this.fetchedAt,
    nprocCores: nprocCores.present ? nprocCores.value : this.nprocCores,
    memPercent: memPercent ?? this.memPercent,
    highDiskJson: highDiskJson ?? this.highDiskJson,
    securityUpdates: securityUpdates ?? this.securityUpdates,
    containersDown: containersDown ?? this.containersDown,
    containersUnhealthy: containersUnhealthy ?? this.containersUnhealthy,
    uptimeSeconds: uptimeSeconds ?? this.uptimeSeconds,
    rebootRequired: rebootRequired ?? this.rebootRequired,
    k8sJson: k8sJson ?? this.k8sJson,
  );
  FleetCacheRow copyWithCompanion(FleetCacheCompanion data) {
    return FleetCacheRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      reachable: data.reachable.present ? data.reachable.value : this.reachable,
      load1: data.load1.present ? data.load1.value : this.load1,
      diskRootPercent: data.diskRootPercent.present
          ? data.diskRootPercent.value
          : this.diskRootPercent,
      failedUnitCount: data.failedUnitCount.present
          ? data.failedUnitCount.value
          : this.failedUnitCount,
      pendingUpdates: data.pendingUpdates.present
          ? data.pendingUpdates.value
          : this.pendingUpdates,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
      nprocCores: data.nprocCores.present
          ? data.nprocCores.value
          : this.nprocCores,
      memPercent: data.memPercent.present
          ? data.memPercent.value
          : this.memPercent,
      highDiskJson: data.highDiskJson.present
          ? data.highDiskJson.value
          : this.highDiskJson,
      securityUpdates: data.securityUpdates.present
          ? data.securityUpdates.value
          : this.securityUpdates,
      containersDown: data.containersDown.present
          ? data.containersDown.value
          : this.containersDown,
      containersUnhealthy: data.containersUnhealthy.present
          ? data.containersUnhealthy.value
          : this.containersUnhealthy,
      uptimeSeconds: data.uptimeSeconds.present
          ? data.uptimeSeconds.value
          : this.uptimeSeconds,
      rebootRequired: data.rebootRequired.present
          ? data.rebootRequired.value
          : this.rebootRequired,
      k8sJson: data.k8sJson.present ? data.k8sJson.value : this.k8sJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FleetCacheRow(')
          ..write('hostId: $hostId, ')
          ..write('reachable: $reachable, ')
          ..write('load1: $load1, ')
          ..write('diskRootPercent: $diskRootPercent, ')
          ..write('failedUnitCount: $failedUnitCount, ')
          ..write('pendingUpdates: $pendingUpdates, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('nprocCores: $nprocCores, ')
          ..write('memPercent: $memPercent, ')
          ..write('highDiskJson: $highDiskJson, ')
          ..write('securityUpdates: $securityUpdates, ')
          ..write('containersDown: $containersDown, ')
          ..write('containersUnhealthy: $containersUnhealthy, ')
          ..write('uptimeSeconds: $uptimeSeconds, ')
          ..write('rebootRequired: $rebootRequired, ')
          ..write('k8sJson: $k8sJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    hostId,
    reachable,
    load1,
    diskRootPercent,
    failedUnitCount,
    pendingUpdates,
    fetchedAt,
    nprocCores,
    memPercent,
    highDiskJson,
    securityUpdates,
    containersDown,
    containersUnhealthy,
    uptimeSeconds,
    rebootRequired,
    k8sJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FleetCacheRow &&
          other.hostId == this.hostId &&
          other.reachable == this.reachable &&
          other.load1 == this.load1 &&
          other.diskRootPercent == this.diskRootPercent &&
          other.failedUnitCount == this.failedUnitCount &&
          other.pendingUpdates == this.pendingUpdates &&
          other.fetchedAt == this.fetchedAt &&
          other.nprocCores == this.nprocCores &&
          other.memPercent == this.memPercent &&
          other.highDiskJson == this.highDiskJson &&
          other.securityUpdates == this.securityUpdates &&
          other.containersDown == this.containersDown &&
          other.containersUnhealthy == this.containersUnhealthy &&
          other.uptimeSeconds == this.uptimeSeconds &&
          other.rebootRequired == this.rebootRequired &&
          other.k8sJson == this.k8sJson);
}

class FleetCacheCompanion extends UpdateCompanion<FleetCacheRow> {
  final Value<String> hostId;
  final Value<bool> reachable;
  final Value<double> load1;
  final Value<int> diskRootPercent;
  final Value<int> failedUnitCount;
  final Value<int> pendingUpdates;
  final Value<DateTime> fetchedAt;
  final Value<int?> nprocCores;
  final Value<int> memPercent;
  final Value<String> highDiskJson;
  final Value<int> securityUpdates;
  final Value<int> containersDown;
  final Value<int> containersUnhealthy;
  final Value<int> uptimeSeconds;
  final Value<bool> rebootRequired;
  final Value<String> k8sJson;
  final Value<int> rowid;
  const FleetCacheCompanion({
    this.hostId = const Value.absent(),
    this.reachable = const Value.absent(),
    this.load1 = const Value.absent(),
    this.diskRootPercent = const Value.absent(),
    this.failedUnitCount = const Value.absent(),
    this.pendingUpdates = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.nprocCores = const Value.absent(),
    this.memPercent = const Value.absent(),
    this.highDiskJson = const Value.absent(),
    this.securityUpdates = const Value.absent(),
    this.containersDown = const Value.absent(),
    this.containersUnhealthy = const Value.absent(),
    this.uptimeSeconds = const Value.absent(),
    this.rebootRequired = const Value.absent(),
    this.k8sJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FleetCacheCompanion.insert({
    required String hostId,
    required bool reachable,
    required double load1,
    required int diskRootPercent,
    required int failedUnitCount,
    required int pendingUpdates,
    required DateTime fetchedAt,
    this.nprocCores = const Value.absent(),
    this.memPercent = const Value.absent(),
    this.highDiskJson = const Value.absent(),
    this.securityUpdates = const Value.absent(),
    this.containersDown = const Value.absent(),
    this.containersUnhealthy = const Value.absent(),
    this.uptimeSeconds = const Value.absent(),
    this.rebootRequired = const Value.absent(),
    this.k8sJson = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       reachable = Value(reachable),
       load1 = Value(load1),
       diskRootPercent = Value(diskRootPercent),
       failedUnitCount = Value(failedUnitCount),
       pendingUpdates = Value(pendingUpdates),
       fetchedAt = Value(fetchedAt);
  static Insertable<FleetCacheRow> custom({
    Expression<String>? hostId,
    Expression<bool>? reachable,
    Expression<double>? load1,
    Expression<int>? diskRootPercent,
    Expression<int>? failedUnitCount,
    Expression<int>? pendingUpdates,
    Expression<DateTime>? fetchedAt,
    Expression<int>? nprocCores,
    Expression<int>? memPercent,
    Expression<String>? highDiskJson,
    Expression<int>? securityUpdates,
    Expression<int>? containersDown,
    Expression<int>? containersUnhealthy,
    Expression<int>? uptimeSeconds,
    Expression<bool>? rebootRequired,
    Expression<String>? k8sJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (reachable != null) 'reachable': reachable,
      if (load1 != null) 'load1': load1,
      if (diskRootPercent != null) 'disk_root_percent': diskRootPercent,
      if (failedUnitCount != null) 'failed_unit_count': failedUnitCount,
      if (pendingUpdates != null) 'pending_updates': pendingUpdates,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (nprocCores != null) 'nproc_cores': nprocCores,
      if (memPercent != null) 'mem_percent': memPercent,
      if (highDiskJson != null) 'high_disk_json': highDiskJson,
      if (securityUpdates != null) 'security_updates': securityUpdates,
      if (containersDown != null) 'containers_down': containersDown,
      if (containersUnhealthy != null)
        'containers_unhealthy': containersUnhealthy,
      if (uptimeSeconds != null) 'uptime_seconds': uptimeSeconds,
      if (rebootRequired != null) 'reboot_required': rebootRequired,
      if (k8sJson != null) 'k8s_json': k8sJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FleetCacheCompanion copyWith({
    Value<String>? hostId,
    Value<bool>? reachable,
    Value<double>? load1,
    Value<int>? diskRootPercent,
    Value<int>? failedUnitCount,
    Value<int>? pendingUpdates,
    Value<DateTime>? fetchedAt,
    Value<int?>? nprocCores,
    Value<int>? memPercent,
    Value<String>? highDiskJson,
    Value<int>? securityUpdates,
    Value<int>? containersDown,
    Value<int>? containersUnhealthy,
    Value<int>? uptimeSeconds,
    Value<bool>? rebootRequired,
    Value<String>? k8sJson,
    Value<int>? rowid,
  }) {
    return FleetCacheCompanion(
      hostId: hostId ?? this.hostId,
      reachable: reachable ?? this.reachable,
      load1: load1 ?? this.load1,
      diskRootPercent: diskRootPercent ?? this.diskRootPercent,
      failedUnitCount: failedUnitCount ?? this.failedUnitCount,
      pendingUpdates: pendingUpdates ?? this.pendingUpdates,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      nprocCores: nprocCores ?? this.nprocCores,
      memPercent: memPercent ?? this.memPercent,
      highDiskJson: highDiskJson ?? this.highDiskJson,
      securityUpdates: securityUpdates ?? this.securityUpdates,
      containersDown: containersDown ?? this.containersDown,
      containersUnhealthy: containersUnhealthy ?? this.containersUnhealthy,
      uptimeSeconds: uptimeSeconds ?? this.uptimeSeconds,
      rebootRequired: rebootRequired ?? this.rebootRequired,
      k8sJson: k8sJson ?? this.k8sJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (reachable.present) {
      map['reachable'] = Variable<bool>(reachable.value);
    }
    if (load1.present) {
      map['load1'] = Variable<double>(load1.value);
    }
    if (diskRootPercent.present) {
      map['disk_root_percent'] = Variable<int>(diskRootPercent.value);
    }
    if (failedUnitCount.present) {
      map['failed_unit_count'] = Variable<int>(failedUnitCount.value);
    }
    if (pendingUpdates.present) {
      map['pending_updates'] = Variable<int>(pendingUpdates.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (nprocCores.present) {
      map['nproc_cores'] = Variable<int>(nprocCores.value);
    }
    if (memPercent.present) {
      map['mem_percent'] = Variable<int>(memPercent.value);
    }
    if (highDiskJson.present) {
      map['high_disk_json'] = Variable<String>(highDiskJson.value);
    }
    if (securityUpdates.present) {
      map['security_updates'] = Variable<int>(securityUpdates.value);
    }
    if (containersDown.present) {
      map['containers_down'] = Variable<int>(containersDown.value);
    }
    if (containersUnhealthy.present) {
      map['containers_unhealthy'] = Variable<int>(containersUnhealthy.value);
    }
    if (uptimeSeconds.present) {
      map['uptime_seconds'] = Variable<int>(uptimeSeconds.value);
    }
    if (rebootRequired.present) {
      map['reboot_required'] = Variable<bool>(rebootRequired.value);
    }
    if (k8sJson.present) {
      map['k8s_json'] = Variable<String>(k8sJson.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FleetCacheCompanion(')
          ..write('hostId: $hostId, ')
          ..write('reachable: $reachable, ')
          ..write('load1: $load1, ')
          ..write('diskRootPercent: $diskRootPercent, ')
          ..write('failedUnitCount: $failedUnitCount, ')
          ..write('pendingUpdates: $pendingUpdates, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('nprocCores: $nprocCores, ')
          ..write('memPercent: $memPercent, ')
          ..write('highDiskJson: $highDiskJson, ')
          ..write('securityUpdates: $securityUpdates, ')
          ..write('containersDown: $containersDown, ')
          ..write('containersUnhealthy: $containersUnhealthy, ')
          ..write('uptimeSeconds: $uptimeSeconds, ')
          ..write('rebootRequired: $rebootRequired, ')
          ..write('k8sJson: $k8sJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TunnelTargetsTable extends TunnelTargets
    with TableInfo<$TunnelTargetsTable, TunnelTargetRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TunnelTargetsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remoteHostMeta = const VerificationMeta(
    'remoteHost',
  );
  @override
  late final GeneratedColumn<String> remoteHost = GeneratedColumn<String>(
    'remote_host',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _remotePortMeta = const VerificationMeta(
    'remotePort',
  );
  @override
  late final GeneratedColumn<int> remotePort = GeneratedColumn<int>(
    'remote_port',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _schemeMeta = const VerificationMeta('scheme');
  @override
  late final GeneratedColumn<String> scheme = GeneratedColumn<String>(
    'scheme',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('local'),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    label,
    remoteHost,
    remotePort,
    scheme,
    path,
    kind,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'tunnel_targets';
  @override
  VerificationContext validateIntegrity(
    Insertable<TunnelTargetRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('remote_host')) {
      context.handle(
        _remoteHostMeta,
        remoteHost.isAcceptableOrUnknown(data['remote_host']!, _remoteHostMeta),
      );
    } else if (isInserting) {
      context.missing(_remoteHostMeta);
    }
    if (data.containsKey('remote_port')) {
      context.handle(
        _remotePortMeta,
        remotePort.isAcceptableOrUnknown(data['remote_port']!, _remotePortMeta),
      );
    } else if (isInserting) {
      context.missing(_remotePortMeta);
    }
    if (data.containsKey('scheme')) {
      context.handle(
        _schemeMeta,
        scheme.isAcceptableOrUnknown(data['scheme']!, _schemeMeta),
      );
    } else if (isInserting) {
      context.missing(_schemeMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TunnelTargetRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TunnelTargetRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      remoteHost: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}remote_host'],
      )!,
      remotePort: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}remote_port'],
      )!,
      scheme: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheme'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
    );
  }

  @override
  $TunnelTargetsTable createAlias(String alias) {
    return $TunnelTargetsTable(attachedDatabase, alias);
  }
}

class TunnelTargetRow extends DataClass implements Insertable<TunnelTargetRow> {
  final String id;
  final String hostId;
  final String label;
  final String remoteHost;
  final int remotePort;
  final String scheme;
  final String path;
  final String kind;
  const TunnelTargetRow({
    required this.id,
    required this.hostId,
    required this.label,
    required this.remoteHost,
    required this.remotePort,
    required this.scheme,
    required this.path,
    required this.kind,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['host_id'] = Variable<String>(hostId);
    map['label'] = Variable<String>(label);
    map['remote_host'] = Variable<String>(remoteHost);
    map['remote_port'] = Variable<int>(remotePort);
    map['scheme'] = Variable<String>(scheme);
    map['path'] = Variable<String>(path);
    map['kind'] = Variable<String>(kind);
    return map;
  }

  TunnelTargetsCompanion toCompanion(bool nullToAbsent) {
    return TunnelTargetsCompanion(
      id: Value(id),
      hostId: Value(hostId),
      label: Value(label),
      remoteHost: Value(remoteHost),
      remotePort: Value(remotePort),
      scheme: Value(scheme),
      path: Value(path),
      kind: Value(kind),
    );
  }

  factory TunnelTargetRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TunnelTargetRow(
      id: serializer.fromJson<String>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      label: serializer.fromJson<String>(json['label']),
      remoteHost: serializer.fromJson<String>(json['remoteHost']),
      remotePort: serializer.fromJson<int>(json['remotePort']),
      scheme: serializer.fromJson<String>(json['scheme']),
      path: serializer.fromJson<String>(json['path']),
      kind: serializer.fromJson<String>(json['kind']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hostId': serializer.toJson<String>(hostId),
      'label': serializer.toJson<String>(label),
      'remoteHost': serializer.toJson<String>(remoteHost),
      'remotePort': serializer.toJson<int>(remotePort),
      'scheme': serializer.toJson<String>(scheme),
      'path': serializer.toJson<String>(path),
      'kind': serializer.toJson<String>(kind),
    };
  }

  TunnelTargetRow copyWith({
    String? id,
    String? hostId,
    String? label,
    String? remoteHost,
    int? remotePort,
    String? scheme,
    String? path,
    String? kind,
  }) => TunnelTargetRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    label: label ?? this.label,
    remoteHost: remoteHost ?? this.remoteHost,
    remotePort: remotePort ?? this.remotePort,
    scheme: scheme ?? this.scheme,
    path: path ?? this.path,
    kind: kind ?? this.kind,
  );
  TunnelTargetRow copyWithCompanion(TunnelTargetsCompanion data) {
    return TunnelTargetRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      label: data.label.present ? data.label.value : this.label,
      remoteHost: data.remoteHost.present
          ? data.remoteHost.value
          : this.remoteHost,
      remotePort: data.remotePort.present
          ? data.remotePort.value
          : this.remotePort,
      scheme: data.scheme.present ? data.scheme.value : this.scheme,
      path: data.path.present ? data.path.value : this.path,
      kind: data.kind.present ? data.kind.value : this.kind,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TunnelTargetRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('remoteHost: $remoteHost, ')
          ..write('remotePort: $remotePort, ')
          ..write('scheme: $scheme, ')
          ..write('path: $path, ')
          ..write('kind: $kind')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hostId,
    label,
    remoteHost,
    remotePort,
    scheme,
    path,
    kind,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TunnelTargetRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.label == this.label &&
          other.remoteHost == this.remoteHost &&
          other.remotePort == this.remotePort &&
          other.scheme == this.scheme &&
          other.path == this.path &&
          other.kind == this.kind);
}

class TunnelTargetsCompanion extends UpdateCompanion<TunnelTargetRow> {
  final Value<String> id;
  final Value<String> hostId;
  final Value<String> label;
  final Value<String> remoteHost;
  final Value<int> remotePort;
  final Value<String> scheme;
  final Value<String> path;
  final Value<String> kind;
  final Value<int> rowid;
  const TunnelTargetsCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.label = const Value.absent(),
    this.remoteHost = const Value.absent(),
    this.remotePort = const Value.absent(),
    this.scheme = const Value.absent(),
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TunnelTargetsCompanion.insert({
    required String id,
    required String hostId,
    required String label,
    required String remoteHost,
    required int remotePort,
    required String scheme,
    this.path = const Value.absent(),
    this.kind = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hostId = Value(hostId),
       label = Value(label),
       remoteHost = Value(remoteHost),
       remotePort = Value(remotePort),
       scheme = Value(scheme);
  static Insertable<TunnelTargetRow> custom({
    Expression<String>? id,
    Expression<String>? hostId,
    Expression<String>? label,
    Expression<String>? remoteHost,
    Expression<int>? remotePort,
    Expression<String>? scheme,
    Expression<String>? path,
    Expression<String>? kind,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (label != null) 'label': label,
      if (remoteHost != null) 'remote_host': remoteHost,
      if (remotePort != null) 'remote_port': remotePort,
      if (scheme != null) 'scheme': scheme,
      if (path != null) 'path': path,
      if (kind != null) 'kind': kind,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TunnelTargetsCompanion copyWith({
    Value<String>? id,
    Value<String>? hostId,
    Value<String>? label,
    Value<String>? remoteHost,
    Value<int>? remotePort,
    Value<String>? scheme,
    Value<String>? path,
    Value<String>? kind,
    Value<int>? rowid,
  }) {
    return TunnelTargetsCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      label: label ?? this.label,
      remoteHost: remoteHost ?? this.remoteHost,
      remotePort: remotePort ?? this.remotePort,
      scheme: scheme ?? this.scheme,
      path: path ?? this.path,
      kind: kind ?? this.kind,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (remoteHost.present) {
      map['remote_host'] = Variable<String>(remoteHost.value);
    }
    if (remotePort.present) {
      map['remote_port'] = Variable<int>(remotePort.value);
    }
    if (scheme.present) {
      map['scheme'] = Variable<String>(scheme.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TunnelTargetsCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('remoteHost: $remoteHost, ')
          ..write('remotePort: $remotePort, ')
          ..write('scheme: $scheme, ')
          ..write('path: $path, ')
          ..write('kind: $kind, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CommandHistoryTable extends CommandHistory
    with TableInfo<$CommandHistoryTable, CommandHistoryRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CommandHistoryTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandMeta = const VerificationMeta(
    'command',
  );
  @override
  late final GeneratedColumn<String> command = GeneratedColumn<String>(
    'command',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _usedAtMeta = const VerificationMeta('usedAt');
  @override
  late final GeneratedColumn<DateTime> usedAt = GeneratedColumn<DateTime>(
    'used_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, command, usedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'command_history';
  @override
  VerificationContext validateIntegrity(
    Insertable<CommandHistoryRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('command')) {
      context.handle(
        _commandMeta,
        command.isAcceptableOrUnknown(data['command']!, _commandMeta),
      );
    } else if (isInserting) {
      context.missing(_commandMeta);
    }
    if (data.containsKey('used_at')) {
      context.handle(
        _usedAtMeta,
        usedAt.isAcceptableOrUnknown(data['used_at']!, _usedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_usedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, command};
  @override
  CommandHistoryRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CommandHistoryRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      command: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command'],
      )!,
      usedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}used_at'],
      )!,
    );
  }

  @override
  $CommandHistoryTable createAlias(String alias) {
    return $CommandHistoryTable(attachedDatabase, alias);
  }
}

class CommandHistoryRow extends DataClass
    implements Insertable<CommandHistoryRow> {
  final String hostId;
  final String command;
  final DateTime usedAt;
  const CommandHistoryRow({
    required this.hostId,
    required this.command,
    required this.usedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['command'] = Variable<String>(command);
    map['used_at'] = Variable<DateTime>(usedAt);
    return map;
  }

  CommandHistoryCompanion toCompanion(bool nullToAbsent) {
    return CommandHistoryCompanion(
      hostId: Value(hostId),
      command: Value(command),
      usedAt: Value(usedAt),
    );
  }

  factory CommandHistoryRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CommandHistoryRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      command: serializer.fromJson<String>(json['command']),
      usedAt: serializer.fromJson<DateTime>(json['usedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'command': serializer.toJson<String>(command),
      'usedAt': serializer.toJson<DateTime>(usedAt),
    };
  }

  CommandHistoryRow copyWith({
    String? hostId,
    String? command,
    DateTime? usedAt,
  }) => CommandHistoryRow(
    hostId: hostId ?? this.hostId,
    command: command ?? this.command,
    usedAt: usedAt ?? this.usedAt,
  );
  CommandHistoryRow copyWithCompanion(CommandHistoryCompanion data) {
    return CommandHistoryRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      command: data.command.present ? data.command.value : this.command,
      usedAt: data.usedAt.present ? data.usedAt.value : this.usedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CommandHistoryRow(')
          ..write('hostId: $hostId, ')
          ..write('command: $command, ')
          ..write('usedAt: $usedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, command, usedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CommandHistoryRow &&
          other.hostId == this.hostId &&
          other.command == this.command &&
          other.usedAt == this.usedAt);
}

class CommandHistoryCompanion extends UpdateCompanion<CommandHistoryRow> {
  final Value<String> hostId;
  final Value<String> command;
  final Value<DateTime> usedAt;
  final Value<int> rowid;
  const CommandHistoryCompanion({
    this.hostId = const Value.absent(),
    this.command = const Value.absent(),
    this.usedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CommandHistoryCompanion.insert({
    required String hostId,
    required String command,
    required DateTime usedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       command = Value(command),
       usedAt = Value(usedAt);
  static Insertable<CommandHistoryRow> custom({
    Expression<String>? hostId,
    Expression<String>? command,
    Expression<DateTime>? usedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (command != null) 'command': command,
      if (usedAt != null) 'used_at': usedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CommandHistoryCompanion copyWith({
    Value<String>? hostId,
    Value<String>? command,
    Value<DateTime>? usedAt,
    Value<int>? rowid,
  }) {
    return CommandHistoryCompanion(
      hostId: hostId ?? this.hostId,
      command: command ?? this.command,
      usedAt: usedAt ?? this.usedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (command.present) {
      map['command'] = Variable<String>(command.value);
    }
    if (usedAt.present) {
      map['used_at'] = Variable<DateTime>(usedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CommandHistoryCompanion(')
          ..write('hostId: $hostId, ')
          ..write('command: $command, ')
          ..write('usedAt: $usedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionLogsTable extends SessionLogs
    with TableInfo<$SessionLogsTable, SessionLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('command'),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bodyMeta = const VerificationMeta('body');
  @override
  late final GeneratedColumn<String> body = GeneratedColumn<String>(
    'body',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bookmarkedMeta = const VerificationMeta(
    'bookmarked',
  );
  @override
  late final GeneratedColumn<bool> bookmarked = GeneratedColumn<bool>(
    'bookmarked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("bookmarked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    kind,
    title,
    body,
    createdAt,
    bookmarked,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('body')) {
      context.handle(
        _bodyMeta,
        body.isAcceptableOrUnknown(data['body']!, _bodyMeta),
      );
    } else if (isInserting) {
      context.missing(_bodyMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('bookmarked')) {
      context.handle(
        _bookmarkedMeta,
        bookmarked.isAcceptableOrUnknown(data['bookmarked']!, _bookmarkedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionLogRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      body: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}body'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      bookmarked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}bookmarked'],
      )!,
    );
  }

  @override
  $SessionLogsTable createAlias(String alias) {
    return $SessionLogsTable(attachedDatabase, alias);
  }
}

class SessionLogRow extends DataClass implements Insertable<SessionLogRow> {
  final String id;
  final String hostId;
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final bool bookmarked;
  const SessionLogRow({
    required this.id,
    required this.hostId,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    required this.bookmarked,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['host_id'] = Variable<String>(hostId);
    map['kind'] = Variable<String>(kind);
    map['title'] = Variable<String>(title);
    map['body'] = Variable<String>(body);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['bookmarked'] = Variable<bool>(bookmarked);
    return map;
  }

  SessionLogsCompanion toCompanion(bool nullToAbsent) {
    return SessionLogsCompanion(
      id: Value(id),
      hostId: Value(hostId),
      kind: Value(kind),
      title: Value(title),
      body: Value(body),
      createdAt: Value(createdAt),
      bookmarked: Value(bookmarked),
    );
  }

  factory SessionLogRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionLogRow(
      id: serializer.fromJson<String>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: serializer.fromJson<String>(json['kind']),
      title: serializer.fromJson<String>(json['title']),
      body: serializer.fromJson<String>(json['body']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      bookmarked: serializer.fromJson<bool>(json['bookmarked']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>(kind),
      'title': serializer.toJson<String>(title),
      'body': serializer.toJson<String>(body),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'bookmarked': serializer.toJson<bool>(bookmarked),
    };
  }

  SessionLogRow copyWith({
    String? id,
    String? hostId,
    String? kind,
    String? title,
    String? body,
    DateTime? createdAt,
    bool? bookmarked,
  }) => SessionLogRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    kind: kind ?? this.kind,
    title: title ?? this.title,
    body: body ?? this.body,
    createdAt: createdAt ?? this.createdAt,
    bookmarked: bookmarked ?? this.bookmarked,
  );
  SessionLogRow copyWithCompanion(SessionLogsCompanion data) {
    return SessionLogRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      title: data.title.present ? data.title.value : this.title,
      body: data.body.present ? data.body.value : this.body,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      bookmarked: data.bookmarked.present
          ? data.bookmarked.value
          : this.bookmarked,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionLogRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt, ')
          ..write('bookmarked: $bookmarked')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hostId, kind, title, body, createdAt, bookmarked);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionLogRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.title == this.title &&
          other.body == this.body &&
          other.createdAt == this.createdAt &&
          other.bookmarked == this.bookmarked);
}

class SessionLogsCompanion extends UpdateCompanion<SessionLogRow> {
  final Value<String> id;
  final Value<String> hostId;
  final Value<String> kind;
  final Value<String> title;
  final Value<String> body;
  final Value<DateTime> createdAt;
  final Value<bool> bookmarked;
  final Value<int> rowid;
  const SessionLogsCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.title = const Value.absent(),
    this.body = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.bookmarked = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionLogsCompanion.insert({
    required String id,
    required String hostId,
    this.kind = const Value.absent(),
    required String title,
    required String body,
    required DateTime createdAt,
    this.bookmarked = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hostId = Value(hostId),
       title = Value(title),
       body = Value(body),
       createdAt = Value(createdAt);
  static Insertable<SessionLogRow> custom({
    Expression<String>? id,
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? title,
    Expression<String>? body,
    Expression<DateTime>? createdAt,
    Expression<bool>? bookmarked,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (title != null) 'title': title,
      if (body != null) 'body': body,
      if (createdAt != null) 'created_at': createdAt,
      if (bookmarked != null) 'bookmarked': bookmarked,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? hostId,
    Value<String>? kind,
    Value<String>? title,
    Value<String>? body,
    Value<DateTime>? createdAt,
    Value<bool>? bookmarked,
    Value<int>? rowid,
  }) {
    return SessionLogsCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      title: title ?? this.title,
      body: body ?? this.body,
      createdAt: createdAt ?? this.createdAt,
      bookmarked: bookmarked ?? this.bookmarked,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (body.present) {
      map['body'] = Variable<String>(body.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (bookmarked.present) {
      map['bookmarked'] = Variable<bool>(bookmarked.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionLogsCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('title: $title, ')
          ..write('body: $body, ')
          ..write('createdAt: $createdAt, ')
          ..write('bookmarked: $bookmarked, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $JournalBookmarksTable extends JournalBookmarks
    with TableInfo<$JournalBookmarksTable, JournalBookmarkRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $JournalBookmarksTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unitMeta = const VerificationMeta('unit');
  @override
  late final GeneratedColumn<String> unit = GeneratedColumn<String>(
    'unit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _queryMeta = const VerificationMeta('query');
  @override
  late final GeneratedColumn<String> query = GeneratedColumn<String>(
    'query',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('all'),
  );
  static const VerificationMeta _priorityMeta = const VerificationMeta(
    'priority',
  );
  @override
  late final GeneratedColumn<int> priority = GeneratedColumn<int>(
    'priority',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastHourMeta = const VerificationMeta(
    'lastHour',
  );
  @override
  late final GeneratedColumn<bool> lastHour = GeneratedColumn<bool>(
    'last_hour',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("last_hour" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    label,
    unit,
    query,
    scope,
    priority,
    lastHour,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'journal_bookmarks';
  @override
  VerificationContext validateIntegrity(
    Insertable<JournalBookmarkRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('unit')) {
      context.handle(
        _unitMeta,
        unit.isAcceptableOrUnknown(data['unit']!, _unitMeta),
      );
    }
    if (data.containsKey('query')) {
      context.handle(
        _queryMeta,
        query.isAcceptableOrUnknown(data['query']!, _queryMeta),
      );
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    }
    if (data.containsKey('priority')) {
      context.handle(
        _priorityMeta,
        priority.isAcceptableOrUnknown(data['priority']!, _priorityMeta),
      );
    }
    if (data.containsKey('last_hour')) {
      context.handle(
        _lastHourMeta,
        lastHour.isAcceptableOrUnknown(data['last_hour']!, _lastHourMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  JournalBookmarkRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return JournalBookmarkRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      unit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}unit'],
      ),
      query: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}query'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      priority: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}priority'],
      ),
      lastHour: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}last_hour'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $JournalBookmarksTable createAlias(String alias) {
    return $JournalBookmarksTable(attachedDatabase, alias);
  }
}

class JournalBookmarkRow extends DataClass
    implements Insertable<JournalBookmarkRow> {
  final String id;
  final String hostId;
  final String label;
  final String? unit;
  final String query;
  final String scope;
  final int? priority;
  final bool lastHour;
  final DateTime createdAt;
  const JournalBookmarkRow({
    required this.id,
    required this.hostId,
    required this.label,
    this.unit,
    required this.query,
    required this.scope,
    this.priority,
    required this.lastHour,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['host_id'] = Variable<String>(hostId);
    map['label'] = Variable<String>(label);
    if (!nullToAbsent || unit != null) {
      map['unit'] = Variable<String>(unit);
    }
    map['query'] = Variable<String>(query);
    map['scope'] = Variable<String>(scope);
    if (!nullToAbsent || priority != null) {
      map['priority'] = Variable<int>(priority);
    }
    map['last_hour'] = Variable<bool>(lastHour);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  JournalBookmarksCompanion toCompanion(bool nullToAbsent) {
    return JournalBookmarksCompanion(
      id: Value(id),
      hostId: Value(hostId),
      label: Value(label),
      unit: unit == null && nullToAbsent ? const Value.absent() : Value(unit),
      query: Value(query),
      scope: Value(scope),
      priority: priority == null && nullToAbsent
          ? const Value.absent()
          : Value(priority),
      lastHour: Value(lastHour),
      createdAt: Value(createdAt),
    );
  }

  factory JournalBookmarkRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return JournalBookmarkRow(
      id: serializer.fromJson<String>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      label: serializer.fromJson<String>(json['label']),
      unit: serializer.fromJson<String?>(json['unit']),
      query: serializer.fromJson<String>(json['query']),
      scope: serializer.fromJson<String>(json['scope']),
      priority: serializer.fromJson<int?>(json['priority']),
      lastHour: serializer.fromJson<bool>(json['lastHour']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hostId': serializer.toJson<String>(hostId),
      'label': serializer.toJson<String>(label),
      'unit': serializer.toJson<String?>(unit),
      'query': serializer.toJson<String>(query),
      'scope': serializer.toJson<String>(scope),
      'priority': serializer.toJson<int?>(priority),
      'lastHour': serializer.toJson<bool>(lastHour),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  JournalBookmarkRow copyWith({
    String? id,
    String? hostId,
    String? label,
    Value<String?> unit = const Value.absent(),
    String? query,
    String? scope,
    Value<int?> priority = const Value.absent(),
    bool? lastHour,
    DateTime? createdAt,
  }) => JournalBookmarkRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    label: label ?? this.label,
    unit: unit.present ? unit.value : this.unit,
    query: query ?? this.query,
    scope: scope ?? this.scope,
    priority: priority.present ? priority.value : this.priority,
    lastHour: lastHour ?? this.lastHour,
    createdAt: createdAt ?? this.createdAt,
  );
  JournalBookmarkRow copyWithCompanion(JournalBookmarksCompanion data) {
    return JournalBookmarkRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      label: data.label.present ? data.label.value : this.label,
      unit: data.unit.present ? data.unit.value : this.unit,
      query: data.query.present ? data.query.value : this.query,
      scope: data.scope.present ? data.scope.value : this.scope,
      priority: data.priority.present ? data.priority.value : this.priority,
      lastHour: data.lastHour.present ? data.lastHour.value : this.lastHour,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('JournalBookmarkRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('unit: $unit, ')
          ..write('query: $query, ')
          ..write('scope: $scope, ')
          ..write('priority: $priority, ')
          ..write('lastHour: $lastHour, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hostId,
    label,
    unit,
    query,
    scope,
    priority,
    lastHour,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is JournalBookmarkRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.label == this.label &&
          other.unit == this.unit &&
          other.query == this.query &&
          other.scope == this.scope &&
          other.priority == this.priority &&
          other.lastHour == this.lastHour &&
          other.createdAt == this.createdAt);
}

class JournalBookmarksCompanion extends UpdateCompanion<JournalBookmarkRow> {
  final Value<String> id;
  final Value<String> hostId;
  final Value<String> label;
  final Value<String?> unit;
  final Value<String> query;
  final Value<String> scope;
  final Value<int?> priority;
  final Value<bool> lastHour;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const JournalBookmarksCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.label = const Value.absent(),
    this.unit = const Value.absent(),
    this.query = const Value.absent(),
    this.scope = const Value.absent(),
    this.priority = const Value.absent(),
    this.lastHour = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  JournalBookmarksCompanion.insert({
    required String id,
    required String hostId,
    required String label,
    this.unit = const Value.absent(),
    this.query = const Value.absent(),
    this.scope = const Value.absent(),
    this.priority = const Value.absent(),
    this.lastHour = const Value.absent(),
    required DateTime createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hostId = Value(hostId),
       label = Value(label),
       createdAt = Value(createdAt);
  static Insertable<JournalBookmarkRow> custom({
    Expression<String>? id,
    Expression<String>? hostId,
    Expression<String>? label,
    Expression<String>? unit,
    Expression<String>? query,
    Expression<String>? scope,
    Expression<int>? priority,
    Expression<bool>? lastHour,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (label != null) 'label': label,
      if (unit != null) 'unit': unit,
      if (query != null) 'query': query,
      if (scope != null) 'scope': scope,
      if (priority != null) 'priority': priority,
      if (lastHour != null) 'last_hour': lastHour,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  JournalBookmarksCompanion copyWith({
    Value<String>? id,
    Value<String>? hostId,
    Value<String>? label,
    Value<String?>? unit,
    Value<String>? query,
    Value<String>? scope,
    Value<int?>? priority,
    Value<bool>? lastHour,
    Value<DateTime>? createdAt,
    Value<int>? rowid,
  }) {
    return JournalBookmarksCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      label: label ?? this.label,
      unit: unit ?? this.unit,
      query: query ?? this.query,
      scope: scope ?? this.scope,
      priority: priority ?? this.priority,
      lastHour: lastHour ?? this.lastHour,
      createdAt: createdAt ?? this.createdAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (unit.present) {
      map['unit'] = Variable<String>(unit.value);
    }
    if (query.present) {
      map['query'] = Variable<String>(query.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (priority.present) {
      map['priority'] = Variable<int>(priority.value);
    }
    if (lastHour.present) {
      map['last_hour'] = Variable<bool>(lastHour.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('JournalBookmarksCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('label: $label, ')
          ..write('unit: $unit, ')
          ..write('query: $query, ')
          ..write('scope: $scope, ')
          ..write('priority: $priority, ')
          ..write('lastHour: $lastHour, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $FleetWatchStateTable extends FleetWatchState
    with TableInfo<$FleetWatchStateTable, FleetWatchStateRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FleetWatchStateTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fingerprintMeta = const VerificationMeta(
    'fingerprint',
  );
  @override
  late final GeneratedColumn<String> fingerprint = GeneratedColumn<String>(
    'fingerprint',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, fingerprint, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'fleet_watch_state';
  @override
  VerificationContext validateIntegrity(
    Insertable<FleetWatchStateRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('fingerprint')) {
      context.handle(
        _fingerprintMeta,
        fingerprint.isAcceptableOrUnknown(
          data['fingerprint']!,
          _fingerprintMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_fingerprintMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId};
  @override
  FleetWatchStateRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return FleetWatchStateRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      fingerprint: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}fingerprint'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $FleetWatchStateTable createAlias(String alias) {
    return $FleetWatchStateTable(attachedDatabase, alias);
  }
}

class FleetWatchStateRow extends DataClass
    implements Insertable<FleetWatchStateRow> {
  final String hostId;
  final String fingerprint;
  final DateTime updatedAt;
  const FleetWatchStateRow({
    required this.hostId,
    required this.fingerprint,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['fingerprint'] = Variable<String>(fingerprint);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FleetWatchStateCompanion toCompanion(bool nullToAbsent) {
    return FleetWatchStateCompanion(
      hostId: Value(hostId),
      fingerprint: Value(fingerprint),
      updatedAt: Value(updatedAt),
    );
  }

  factory FleetWatchStateRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return FleetWatchStateRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      fingerprint: serializer.fromJson<String>(json['fingerprint']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'fingerprint': serializer.toJson<String>(fingerprint),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  FleetWatchStateRow copyWith({
    String? hostId,
    String? fingerprint,
    DateTime? updatedAt,
  }) => FleetWatchStateRow(
    hostId: hostId ?? this.hostId,
    fingerprint: fingerprint ?? this.fingerprint,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  FleetWatchStateRow copyWithCompanion(FleetWatchStateCompanion data) {
    return FleetWatchStateRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      fingerprint: data.fingerprint.present
          ? data.fingerprint.value
          : this.fingerprint,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('FleetWatchStateRow(')
          ..write('hostId: $hostId, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, fingerprint, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is FleetWatchStateRow &&
          other.hostId == this.hostId &&
          other.fingerprint == this.fingerprint &&
          other.updatedAt == this.updatedAt);
}

class FleetWatchStateCompanion extends UpdateCompanion<FleetWatchStateRow> {
  final Value<String> hostId;
  final Value<String> fingerprint;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FleetWatchStateCompanion({
    this.hostId = const Value.absent(),
    this.fingerprint = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FleetWatchStateCompanion.insert({
    required String hostId,
    required String fingerprint,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       fingerprint = Value(fingerprint),
       updatedAt = Value(updatedAt);
  static Insertable<FleetWatchStateRow> custom({
    Expression<String>? hostId,
    Expression<String>? fingerprint,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (fingerprint != null) 'fingerprint': fingerprint,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FleetWatchStateCompanion copyWith({
    Value<String>? hostId,
    Value<String>? fingerprint,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return FleetWatchStateCompanion(
      hostId: hostId ?? this.hostId,
      fingerprint: fingerprint ?? this.fingerprint,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (fingerprint.present) {
      map['fingerprint'] = Variable<String>(fingerprint.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('FleetWatchStateCompanion(')
          ..write('hostId: $hostId, ')
          ..write('fingerprint: $fingerprint, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VaultTombstonesTable extends VaultTombstones
    with TableInfo<$VaultTombstonesTable, VaultTombstoneRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VaultTombstonesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<DateTime> deletedAt = GeneratedColumn<DateTime>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deviceIdMeta = const VerificationMeta(
    'deviceId',
  );
  @override
  late final GeneratedColumn<String> deviceId = GeneratedColumn<String>(
    'device_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, kind, deletedAt, deviceId];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vault_tombstones';
  @override
  VerificationContext validateIntegrity(
    Insertable<VaultTombstoneRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('kind')) {
      context.handle(
        _kindMeta,
        kind.isAcceptableOrUnknown(data['kind']!, _kindMeta),
      );
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    if (data.containsKey('device_id')) {
      context.handle(
        _deviceIdMeta,
        deviceId.isAcceptableOrUnknown(data['device_id']!, _deviceIdMeta),
      );
    } else if (isInserting) {
      context.missing(_deviceIdMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VaultTombstoneRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VaultTombstoneRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      kind: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}kind'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}deleted_at'],
      )!,
      deviceId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}device_id'],
      )!,
    );
  }

  @override
  $VaultTombstonesTable createAlias(String alias) {
    return $VaultTombstonesTable(attachedDatabase, alias);
  }
}

class VaultTombstoneRow extends DataClass
    implements Insertable<VaultTombstoneRow> {
  final String id;
  final String kind;
  final DateTime deletedAt;
  final String deviceId;
  const VaultTombstoneRow({
    required this.id,
    required this.kind,
    required this.deletedAt,
    required this.deviceId,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['kind'] = Variable<String>(kind);
    map['deleted_at'] = Variable<DateTime>(deletedAt);
    map['device_id'] = Variable<String>(deviceId);
    return map;
  }

  VaultTombstonesCompanion toCompanion(bool nullToAbsent) {
    return VaultTombstonesCompanion(
      id: Value(id),
      kind: Value(kind),
      deletedAt: Value(deletedAt),
      deviceId: Value(deviceId),
    );
  }

  factory VaultTombstoneRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VaultTombstoneRow(
      id: serializer.fromJson<String>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      deletedAt: serializer.fromJson<DateTime>(json['deletedAt']),
      deviceId: serializer.fromJson<String>(json['deviceId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'kind': serializer.toJson<String>(kind),
      'deletedAt': serializer.toJson<DateTime>(deletedAt),
      'deviceId': serializer.toJson<String>(deviceId),
    };
  }

  VaultTombstoneRow copyWith({
    String? id,
    String? kind,
    DateTime? deletedAt,
    String? deviceId,
  }) => VaultTombstoneRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    deletedAt: deletedAt ?? this.deletedAt,
    deviceId: deviceId ?? this.deviceId,
  );
  VaultTombstoneRow copyWithCompanion(VaultTombstonesCompanion data) {
    return VaultTombstoneRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      deletedAt: data.deletedAt.present ? data.deletedAt.value : this.deletedAt,
      deviceId: data.deviceId.present ? data.deviceId.value : this.deviceId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VaultTombstoneRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, kind, deletedAt, deviceId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VaultTombstoneRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.deletedAt == this.deletedAt &&
          other.deviceId == this.deviceId);
}

class VaultTombstonesCompanion extends UpdateCompanion<VaultTombstoneRow> {
  final Value<String> id;
  final Value<String> kind;
  final Value<DateTime> deletedAt;
  final Value<String> deviceId;
  final Value<int> rowid;
  const VaultTombstonesCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.deletedAt = const Value.absent(),
    this.deviceId = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VaultTombstonesCompanion.insert({
    required String id,
    required String kind,
    required DateTime deletedAt,
    required String deviceId,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       kind = Value(kind),
       deletedAt = Value(deletedAt),
       deviceId = Value(deviceId);
  static Insertable<VaultTombstoneRow> custom({
    Expression<String>? id,
    Expression<String>? kind,
    Expression<DateTime>? deletedAt,
    Expression<String>? deviceId,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (deletedAt != null) 'deleted_at': deletedAt,
      if (deviceId != null) 'device_id': deviceId,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VaultTombstonesCompanion copyWith({
    Value<String>? id,
    Value<String>? kind,
    Value<DateTime>? deletedAt,
    Value<String>? deviceId,
    Value<int>? rowid,
  }) {
    return VaultTombstonesCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      deletedAt: deletedAt ?? this.deletedAt,
      deviceId: deviceId ?? this.deviceId,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<DateTime>(deletedAt.value);
    }
    if (deviceId.present) {
      map['device_id'] = Variable<String>(deviceId.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VaultTombstonesCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('deletedAt: $deletedAt, ')
          ..write('deviceId: $deviceId, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $EnvVarsTable extends EnvVars with TableInfo<$EnvVarsTable, EnvVarRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $EnvVarsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeMeta = const VerificationMeta('scope');
  @override
  late final GeneratedColumn<String> scope = GeneratedColumn<String>(
    'scope',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scopeIdMeta = const VerificationMeta(
    'scopeId',
  );
  @override
  late final GeneratedColumn<String> scopeId = GeneratedColumn<String>(
    'scope_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    scope,
    scopeId,
    name,
    value,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'env_vars';
  @override
  VerificationContext validateIntegrity(
    Insertable<EnvVarRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('scope')) {
      context.handle(
        _scopeMeta,
        scope.isAcceptableOrUnknown(data['scope']!, _scopeMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeMeta);
    }
    if (data.containsKey('scope_id')) {
      context.handle(
        _scopeIdMeta,
        scopeId.isAcceptableOrUnknown(data['scope_id']!, _scopeIdMeta),
      );
    } else if (isInserting) {
      context.missing(_scopeIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
        _valueMeta,
        value.isAcceptableOrUnknown(data['value']!, _valueMeta),
      );
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  EnvVarRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return EnvVarRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      scope: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope'],
      )!,
      scopeId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scope_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $EnvVarsTable createAlias(String alias) {
    return $EnvVarsTable(attachedDatabase, alias);
  }
}

class EnvVarRow extends DataClass implements Insertable<EnvVarRow> {
  final String id;
  final String scope;
  final String scopeId;
  final String name;
  final String value;
  final DateTime updatedAt;
  const EnvVarRow({
    required this.id,
    required this.scope,
    required this.scopeId,
    required this.name,
    required this.value,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['scope'] = Variable<String>(scope);
    map['scope_id'] = Variable<String>(scopeId);
    map['name'] = Variable<String>(name);
    map['value'] = Variable<String>(value);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  EnvVarsCompanion toCompanion(bool nullToAbsent) {
    return EnvVarsCompanion(
      id: Value(id),
      scope: Value(scope),
      scopeId: Value(scopeId),
      name: Value(name),
      value: Value(value),
      updatedAt: Value(updatedAt),
    );
  }

  factory EnvVarRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return EnvVarRow(
      id: serializer.fromJson<String>(json['id']),
      scope: serializer.fromJson<String>(json['scope']),
      scopeId: serializer.fromJson<String>(json['scopeId']),
      name: serializer.fromJson<String>(json['name']),
      value: serializer.fromJson<String>(json['value']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'scope': serializer.toJson<String>(scope),
      'scopeId': serializer.toJson<String>(scopeId),
      'name': serializer.toJson<String>(name),
      'value': serializer.toJson<String>(value),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  EnvVarRow copyWith({
    String? id,
    String? scope,
    String? scopeId,
    String? name,
    String? value,
    DateTime? updatedAt,
  }) => EnvVarRow(
    id: id ?? this.id,
    scope: scope ?? this.scope,
    scopeId: scopeId ?? this.scopeId,
    name: name ?? this.name,
    value: value ?? this.value,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  EnvVarRow copyWithCompanion(EnvVarsCompanion data) {
    return EnvVarRow(
      id: data.id.present ? data.id.value : this.id,
      scope: data.scope.present ? data.scope.value : this.scope,
      scopeId: data.scopeId.present ? data.scopeId.value : this.scopeId,
      name: data.name.present ? data.name.value : this.name,
      value: data.value.present ? data.value.value : this.value,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('EnvVarRow(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('scopeId: $scopeId, ')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, scope, scopeId, name, value, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is EnvVarRow &&
          other.id == this.id &&
          other.scope == this.scope &&
          other.scopeId == this.scopeId &&
          other.name == this.name &&
          other.value == this.value &&
          other.updatedAt == this.updatedAt);
}

class EnvVarsCompanion extends UpdateCompanion<EnvVarRow> {
  final Value<String> id;
  final Value<String> scope;
  final Value<String> scopeId;
  final Value<String> name;
  final Value<String> value;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const EnvVarsCompanion({
    this.id = const Value.absent(),
    this.scope = const Value.absent(),
    this.scopeId = const Value.absent(),
    this.name = const Value.absent(),
    this.value = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  EnvVarsCompanion.insert({
    required String id,
    required String scope,
    required String scopeId,
    required String name,
    required String value,
    required DateTime updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       scope = Value(scope),
       scopeId = Value(scopeId),
       name = Value(name),
       value = Value(value),
       updatedAt = Value(updatedAt);
  static Insertable<EnvVarRow> custom({
    Expression<String>? id,
    Expression<String>? scope,
    Expression<String>? scopeId,
    Expression<String>? name,
    Expression<String>? value,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (scope != null) 'scope': scope,
      if (scopeId != null) 'scope_id': scopeId,
      if (name != null) 'name': name,
      if (value != null) 'value': value,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  EnvVarsCompanion copyWith({
    Value<String>? id,
    Value<String>? scope,
    Value<String>? scopeId,
    Value<String>? name,
    Value<String>? value,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return EnvVarsCompanion(
      id: id ?? this.id,
      scope: scope ?? this.scope,
      scopeId: scopeId ?? this.scopeId,
      name: name ?? this.name,
      value: value ?? this.value,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(scope.value);
    }
    if (scopeId.present) {
      map['scope_id'] = Variable<String>(scopeId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('EnvVarsCompanion(')
          ..write('id: $id, ')
          ..write('scope: $scope, ')
          ..write('scopeId: $scopeId, ')
          ..write('name: $name, ')
          ..write('value: $value, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PackageListCacheTable extends PackageListCache
    with TableInfo<$PackageListCacheTable, PackageListCacheRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PackageListCacheTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _snapshotJsonMeta = const VerificationMeta(
    'snapshotJson',
  );
  @override
  late final GeneratedColumn<String> snapshotJson = GeneratedColumn<String>(
    'snapshot_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _fetchedAtMeta = const VerificationMeta(
    'fetchedAt',
  );
  @override
  late final GeneratedColumn<DateTime> fetchedAt = GeneratedColumn<DateTime>(
    'fetched_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, snapshotJson, fetchedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'package_list_cache';
  @override
  VerificationContext validateIntegrity(
    Insertable<PackageListCacheRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('snapshot_json')) {
      context.handle(
        _snapshotJsonMeta,
        snapshotJson.isAcceptableOrUnknown(
          data['snapshot_json']!,
          _snapshotJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_snapshotJsonMeta);
    }
    if (data.containsKey('fetched_at')) {
      context.handle(
        _fetchedAtMeta,
        fetchedAt.isAcceptableOrUnknown(data['fetched_at']!, _fetchedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_fetchedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId};
  @override
  PackageListCacheRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PackageListCacheRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      snapshotJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}snapshot_json'],
      )!,
      fetchedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}fetched_at'],
      )!,
    );
  }

  @override
  $PackageListCacheTable createAlias(String alias) {
    return $PackageListCacheTable(attachedDatabase, alias);
  }
}

class PackageListCacheRow extends DataClass
    implements Insertable<PackageListCacheRow> {
  final String hostId;
  final String snapshotJson;
  final DateTime fetchedAt;
  const PackageListCacheRow({
    required this.hostId,
    required this.snapshotJson,
    required this.fetchedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['snapshot_json'] = Variable<String>(snapshotJson);
    map['fetched_at'] = Variable<DateTime>(fetchedAt);
    return map;
  }

  PackageListCacheCompanion toCompanion(bool nullToAbsent) {
    return PackageListCacheCompanion(
      hostId: Value(hostId),
      snapshotJson: Value(snapshotJson),
      fetchedAt: Value(fetchedAt),
    );
  }

  factory PackageListCacheRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PackageListCacheRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      snapshotJson: serializer.fromJson<String>(json['snapshotJson']),
      fetchedAt: serializer.fromJson<DateTime>(json['fetchedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'snapshotJson': serializer.toJson<String>(snapshotJson),
      'fetchedAt': serializer.toJson<DateTime>(fetchedAt),
    };
  }

  PackageListCacheRow copyWith({
    String? hostId,
    String? snapshotJson,
    DateTime? fetchedAt,
  }) => PackageListCacheRow(
    hostId: hostId ?? this.hostId,
    snapshotJson: snapshotJson ?? this.snapshotJson,
    fetchedAt: fetchedAt ?? this.fetchedAt,
  );
  PackageListCacheRow copyWithCompanion(PackageListCacheCompanion data) {
    return PackageListCacheRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      snapshotJson: data.snapshotJson.present
          ? data.snapshotJson.value
          : this.snapshotJson,
      fetchedAt: data.fetchedAt.present ? data.fetchedAt.value : this.fetchedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PackageListCacheRow(')
          ..write('hostId: $hostId, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('fetchedAt: $fetchedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, snapshotJson, fetchedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PackageListCacheRow &&
          other.hostId == this.hostId &&
          other.snapshotJson == this.snapshotJson &&
          other.fetchedAt == this.fetchedAt);
}

class PackageListCacheCompanion extends UpdateCompanion<PackageListCacheRow> {
  final Value<String> hostId;
  final Value<String> snapshotJson;
  final Value<DateTime> fetchedAt;
  final Value<int> rowid;
  const PackageListCacheCompanion({
    this.hostId = const Value.absent(),
    this.snapshotJson = const Value.absent(),
    this.fetchedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PackageListCacheCompanion.insert({
    required String hostId,
    required String snapshotJson,
    required DateTime fetchedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       snapshotJson = Value(snapshotJson),
       fetchedAt = Value(fetchedAt);
  static Insertable<PackageListCacheRow> custom({
    Expression<String>? hostId,
    Expression<String>? snapshotJson,
    Expression<DateTime>? fetchedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (snapshotJson != null) 'snapshot_json': snapshotJson,
      if (fetchedAt != null) 'fetched_at': fetchedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PackageListCacheCompanion copyWith({
    Value<String>? hostId,
    Value<String>? snapshotJson,
    Value<DateTime>? fetchedAt,
    Value<int>? rowid,
  }) {
    return PackageListCacheCompanion(
      hostId: hostId ?? this.hostId,
      snapshotJson: snapshotJson ?? this.snapshotJson,
      fetchedAt: fetchedAt ?? this.fetchedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (snapshotJson.present) {
      map['snapshot_json'] = Variable<String>(snapshotJson.value);
    }
    if (fetchedAt.present) {
      map['fetched_at'] = Variable<DateTime>(fetchedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PackageListCacheCompanion(')
          ..write('hostId: $hostId, ')
          ..write('snapshotJson: $snapshotJson, ')
          ..write('fetchedAt: $fetchedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $HandoffEventsTable extends HandoffEvents
    with TableInfo<$HandoffEventsTable, HandoffEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HandoffEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timestampUtcMeta = const VerificationMeta(
    'timestampUtc',
  );
  @override
  late final GeneratedColumn<DateTime> timestampUtc = GeneratedColumn<DateTime>(
    'timestamp_utc',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerLabelMeta = const VerificationMeta(
    'peerLabel',
  );
  @override
  late final GeneratedColumn<String> peerLabel = GeneratedColumn<String>(
    'peer_label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _peerKeyFpMeta = const VerificationMeta(
    'peerKeyFp',
  );
  @override
  late final GeneratedColumn<String> peerKeyFp = GeneratedColumn<String>(
    'peer_key_fp',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
    'action',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _resultMeta = const VerificationMeta('result');
  @override
  late final GeneratedColumn<String> result = GeneratedColumn<String>(
    'result',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _errorExcerptMeta = const VerificationMeta(
    'errorExcerpt',
  );
  @override
  late final GeneratedColumn<String> errorExcerpt = GeneratedColumn<String>(
    'error_excerpt',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    timestampUtc,
    role,
    peerLabel,
    peerKeyFp,
    hostId,
    action,
    result,
    errorExcerpt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'handoff_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<HandoffEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('timestamp_utc')) {
      context.handle(
        _timestampUtcMeta,
        timestampUtc.isAcceptableOrUnknown(
          data['timestamp_utc']!,
          _timestampUtcMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_timestampUtcMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('peer_label')) {
      context.handle(
        _peerLabelMeta,
        peerLabel.isAcceptableOrUnknown(data['peer_label']!, _peerLabelMeta),
      );
    } else if (isInserting) {
      context.missing(_peerLabelMeta);
    }
    if (data.containsKey('peer_key_fp')) {
      context.handle(
        _peerKeyFpMeta,
        peerKeyFp.isAcceptableOrUnknown(data['peer_key_fp']!, _peerKeyFpMeta),
      );
    } else if (isInserting) {
      context.missing(_peerKeyFpMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(
        _hostIdMeta,
        hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta),
      );
    }
    if (data.containsKey('action')) {
      context.handle(
        _actionMeta,
        action.isAcceptableOrUnknown(data['action']!, _actionMeta),
      );
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('result')) {
      context.handle(
        _resultMeta,
        result.isAcceptableOrUnknown(data['result']!, _resultMeta),
      );
    } else if (isInserting) {
      context.missing(_resultMeta);
    }
    if (data.containsKey('error_excerpt')) {
      context.handle(
        _errorExcerptMeta,
        errorExcerpt.isAcceptableOrUnknown(
          data['error_excerpt']!,
          _errorExcerptMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HandoffEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HandoffEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      timestampUtc: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}timestamp_utc'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      peerLabel: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_label'],
      )!,
      peerKeyFp: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}peer_key_fp'],
      )!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      ),
      action: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action'],
      )!,
      result: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}result'],
      )!,
      errorExcerpt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}error_excerpt'],
      ),
    );
  }

  @override
  $HandoffEventsTable createAlias(String alias) {
    return $HandoffEventsTable(attachedDatabase, alias);
  }
}

class HandoffEventRow extends DataClass implements Insertable<HandoffEventRow> {
  final String id;
  final DateTime timestampUtc;
  final String role;
  final String peerLabel;
  final String peerKeyFp;
  final String? hostId;
  final String action;
  final String result;
  final String? errorExcerpt;
  const HandoffEventRow({
    required this.id,
    required this.timestampUtc,
    required this.role,
    required this.peerLabel,
    required this.peerKeyFp,
    this.hostId,
    required this.action,
    required this.result,
    this.errorExcerpt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['timestamp_utc'] = Variable<DateTime>(timestampUtc);
    map['role'] = Variable<String>(role);
    map['peer_label'] = Variable<String>(peerLabel);
    map['peer_key_fp'] = Variable<String>(peerKeyFp);
    if (!nullToAbsent || hostId != null) {
      map['host_id'] = Variable<String>(hostId);
    }
    map['action'] = Variable<String>(action);
    map['result'] = Variable<String>(result);
    if (!nullToAbsent || errorExcerpt != null) {
      map['error_excerpt'] = Variable<String>(errorExcerpt);
    }
    return map;
  }

  HandoffEventsCompanion toCompanion(bool nullToAbsent) {
    return HandoffEventsCompanion(
      id: Value(id),
      timestampUtc: Value(timestampUtc),
      role: Value(role),
      peerLabel: Value(peerLabel),
      peerKeyFp: Value(peerKeyFp),
      hostId: hostId == null && nullToAbsent
          ? const Value.absent()
          : Value(hostId),
      action: Value(action),
      result: Value(result),
      errorExcerpt: errorExcerpt == null && nullToAbsent
          ? const Value.absent()
          : Value(errorExcerpt),
    );
  }

  factory HandoffEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HandoffEventRow(
      id: serializer.fromJson<String>(json['id']),
      timestampUtc: serializer.fromJson<DateTime>(json['timestampUtc']),
      role: serializer.fromJson<String>(json['role']),
      peerLabel: serializer.fromJson<String>(json['peerLabel']),
      peerKeyFp: serializer.fromJson<String>(json['peerKeyFp']),
      hostId: serializer.fromJson<String?>(json['hostId']),
      action: serializer.fromJson<String>(json['action']),
      result: serializer.fromJson<String>(json['result']),
      errorExcerpt: serializer.fromJson<String?>(json['errorExcerpt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'timestampUtc': serializer.toJson<DateTime>(timestampUtc),
      'role': serializer.toJson<String>(role),
      'peerLabel': serializer.toJson<String>(peerLabel),
      'peerKeyFp': serializer.toJson<String>(peerKeyFp),
      'hostId': serializer.toJson<String?>(hostId),
      'action': serializer.toJson<String>(action),
      'result': serializer.toJson<String>(result),
      'errorExcerpt': serializer.toJson<String?>(errorExcerpt),
    };
  }

  HandoffEventRow copyWith({
    String? id,
    DateTime? timestampUtc,
    String? role,
    String? peerLabel,
    String? peerKeyFp,
    Value<String?> hostId = const Value.absent(),
    String? action,
    String? result,
    Value<String?> errorExcerpt = const Value.absent(),
  }) => HandoffEventRow(
    id: id ?? this.id,
    timestampUtc: timestampUtc ?? this.timestampUtc,
    role: role ?? this.role,
    peerLabel: peerLabel ?? this.peerLabel,
    peerKeyFp: peerKeyFp ?? this.peerKeyFp,
    hostId: hostId.present ? hostId.value : this.hostId,
    action: action ?? this.action,
    result: result ?? this.result,
    errorExcerpt: errorExcerpt.present ? errorExcerpt.value : this.errorExcerpt,
  );
  HandoffEventRow copyWithCompanion(HandoffEventsCompanion data) {
    return HandoffEventRow(
      id: data.id.present ? data.id.value : this.id,
      timestampUtc: data.timestampUtc.present
          ? data.timestampUtc.value
          : this.timestampUtc,
      role: data.role.present ? data.role.value : this.role,
      peerLabel: data.peerLabel.present ? data.peerLabel.value : this.peerLabel,
      peerKeyFp: data.peerKeyFp.present ? data.peerKeyFp.value : this.peerKeyFp,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      action: data.action.present ? data.action.value : this.action,
      result: data.result.present ? data.result.value : this.result,
      errorExcerpt: data.errorExcerpt.present
          ? data.errorExcerpt.value
          : this.errorExcerpt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HandoffEventRow(')
          ..write('id: $id, ')
          ..write('timestampUtc: $timestampUtc, ')
          ..write('role: $role, ')
          ..write('peerLabel: $peerLabel, ')
          ..write('peerKeyFp: $peerKeyFp, ')
          ..write('hostId: $hostId, ')
          ..write('action: $action, ')
          ..write('result: $result, ')
          ..write('errorExcerpt: $errorExcerpt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    timestampUtc,
    role,
    peerLabel,
    peerKeyFp,
    hostId,
    action,
    result,
    errorExcerpt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HandoffEventRow &&
          other.id == this.id &&
          other.timestampUtc == this.timestampUtc &&
          other.role == this.role &&
          other.peerLabel == this.peerLabel &&
          other.peerKeyFp == this.peerKeyFp &&
          other.hostId == this.hostId &&
          other.action == this.action &&
          other.result == this.result &&
          other.errorExcerpt == this.errorExcerpt);
}

class HandoffEventsCompanion extends UpdateCompanion<HandoffEventRow> {
  final Value<String> id;
  final Value<DateTime> timestampUtc;
  final Value<String> role;
  final Value<String> peerLabel;
  final Value<String> peerKeyFp;
  final Value<String?> hostId;
  final Value<String> action;
  final Value<String> result;
  final Value<String?> errorExcerpt;
  final Value<int> rowid;
  const HandoffEventsCompanion({
    this.id = const Value.absent(),
    this.timestampUtc = const Value.absent(),
    this.role = const Value.absent(),
    this.peerLabel = const Value.absent(),
    this.peerKeyFp = const Value.absent(),
    this.hostId = const Value.absent(),
    this.action = const Value.absent(),
    this.result = const Value.absent(),
    this.errorExcerpt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HandoffEventsCompanion.insert({
    required String id,
    required DateTime timestampUtc,
    required String role,
    required String peerLabel,
    required String peerKeyFp,
    this.hostId = const Value.absent(),
    required String action,
    required String result,
    this.errorExcerpt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       timestampUtc = Value(timestampUtc),
       role = Value(role),
       peerLabel = Value(peerLabel),
       peerKeyFp = Value(peerKeyFp),
       action = Value(action),
       result = Value(result);
  static Insertable<HandoffEventRow> custom({
    Expression<String>? id,
    Expression<DateTime>? timestampUtc,
    Expression<String>? role,
    Expression<String>? peerLabel,
    Expression<String>? peerKeyFp,
    Expression<String>? hostId,
    Expression<String>? action,
    Expression<String>? result,
    Expression<String>? errorExcerpt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (timestampUtc != null) 'timestamp_utc': timestampUtc,
      if (role != null) 'role': role,
      if (peerLabel != null) 'peer_label': peerLabel,
      if (peerKeyFp != null) 'peer_key_fp': peerKeyFp,
      if (hostId != null) 'host_id': hostId,
      if (action != null) 'action': action,
      if (result != null) 'result': result,
      if (errorExcerpt != null) 'error_excerpt': errorExcerpt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HandoffEventsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? timestampUtc,
    Value<String>? role,
    Value<String>? peerLabel,
    Value<String>? peerKeyFp,
    Value<String?>? hostId,
    Value<String>? action,
    Value<String>? result,
    Value<String?>? errorExcerpt,
    Value<int>? rowid,
  }) {
    return HandoffEventsCompanion(
      id: id ?? this.id,
      timestampUtc: timestampUtc ?? this.timestampUtc,
      role: role ?? this.role,
      peerLabel: peerLabel ?? this.peerLabel,
      peerKeyFp: peerKeyFp ?? this.peerKeyFp,
      hostId: hostId ?? this.hostId,
      action: action ?? this.action,
      result: result ?? this.result,
      errorExcerpt: errorExcerpt ?? this.errorExcerpt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (timestampUtc.present) {
      map['timestamp_utc'] = Variable<DateTime>(timestampUtc.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (peerLabel.present) {
      map['peer_label'] = Variable<String>(peerLabel.value);
    }
    if (peerKeyFp.present) {
      map['peer_key_fp'] = Variable<String>(peerKeyFp.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (result.present) {
      map['result'] = Variable<String>(result.value);
    }
    if (errorExcerpt.present) {
      map['error_excerpt'] = Variable<String>(errorExcerpt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HandoffEventsCompanion(')
          ..write('id: $id, ')
          ..write('timestampUtc: $timestampUtc, ')
          ..write('role: $role, ')
          ..write('peerLabel: $peerLabel, ')
          ..write('peerKeyFp: $peerKeyFp, ')
          ..write('hostId: $hostId, ')
          ..write('action: $action, ')
          ..write('result: $result, ')
          ..write('errorExcerpt: $errorExcerpt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$KelolaDatabase extends GeneratedDatabase {
  _$KelolaDatabase(QueryExecutor e) : super(e);
  $KelolaDatabaseManager get managers => $KelolaDatabaseManager(this);
  late final $HostsTable hosts = $HostsTable(this);
  late final $HostKeysTable hostKeys = $HostKeysTable(this);
  late final $CachedFactsTable cachedFacts = $CachedFactsTable(this);
  late final $RecentsTable recents = $RecentsTable(this);
  late final $PinsTable pins = $PinsTable(this);
  late final $AuditRecordsTable auditRecords = $AuditRecordsTable(this);
  late final $AppSettingsTable appSettings = $AppSettingsTable(this);
  late final $SearchIndexCacheTable searchIndexCache = $SearchIndexCacheTable(
    this,
  );
  late final $SnippetsTable snippets = $SnippetsTable(this);
  late final $HostTagsTable hostTags = $HostTagsTable(this);
  late final $FleetCacheTable fleetCache = $FleetCacheTable(this);
  late final $TunnelTargetsTable tunnelTargets = $TunnelTargetsTable(this);
  late final $CommandHistoryTable commandHistory = $CommandHistoryTable(this);
  late final $SessionLogsTable sessionLogs = $SessionLogsTable(this);
  late final $JournalBookmarksTable journalBookmarks = $JournalBookmarksTable(
    this,
  );
  late final $FleetWatchStateTable fleetWatchState = $FleetWatchStateTable(
    this,
  );
  late final $VaultTombstonesTable vaultTombstones = $VaultTombstonesTable(
    this,
  );
  late final $EnvVarsTable envVars = $EnvVarsTable(this);
  late final $PackageListCacheTable packageListCache = $PackageListCacheTable(
    this,
  );
  late final $HandoffEventsTable handoffEvents = $HandoffEventsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    hosts,
    hostKeys,
    cachedFacts,
    recents,
    pins,
    auditRecords,
    appSettings,
    searchIndexCache,
    snippets,
    hostTags,
    fleetCache,
    tunnelTargets,
    commandHistory,
    sessionLogs,
    journalBookmarks,
    fleetWatchState,
    vaultTombstones,
    envVars,
    packageListCache,
    handoffEvents,
  ];
}

typedef $$HostsTableCreateCompanionBuilder =
    HostsCompanion Function({
      required String id,
      required String alias,
      required String address,
      Value<int> port,
      required String username,
      required String keyAlias,
      Value<String?> jumpHostId,
      Value<bool> readOnly,
      Value<int> sortOrder,
      Value<String?> note,
      Value<int?> lastRttMs,
      Value<String> attention,
      Value<int?> failedUnitCount,
      Value<int?> diskRootPercent,
      Value<DateTime?> attentionAt,
      Value<DateTime?> lastSeenAt,
      required DateTime createdAt,
      Value<DateTime?> updatedAt,
      Value<bool> sudoNeedsPassword,
      Value<bool> agentForward,
      Value<String?> sshCertificate,
      Value<String?> trustedKeyFp,
      Value<int> rowid,
    });
typedef $$HostsTableUpdateCompanionBuilder =
    HostsCompanion Function({
      Value<String> id,
      Value<String> alias,
      Value<String> address,
      Value<int> port,
      Value<String> username,
      Value<String> keyAlias,
      Value<String?> jumpHostId,
      Value<bool> readOnly,
      Value<int> sortOrder,
      Value<String?> note,
      Value<int?> lastRttMs,
      Value<String> attention,
      Value<int?> failedUnitCount,
      Value<int?> diskRootPercent,
      Value<DateTime?> attentionAt,
      Value<DateTime?> lastSeenAt,
      Value<DateTime> createdAt,
      Value<DateTime?> updatedAt,
      Value<bool> sudoNeedsPassword,
      Value<bool> agentForward,
      Value<String?> sshCertificate,
      Value<String?> trustedKeyFp,
      Value<int> rowid,
    });

class $$HostsTableFilterComposer
    extends Composer<_$KelolaDatabase, $HostsTable> {
  $$HostsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyAlias => $composableBuilder(
    column: $table.keyAlias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get jumpHostId => $composableBuilder(
    column: $table.jumpHostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get readOnly => $composableBuilder(
    column: $table.readOnly,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastRttMs => $composableBuilder(
    column: $table.lastRttMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get attention => $composableBuilder(
    column: $table.attention,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get attentionAt => $composableBuilder(
    column: $table.attentionAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get sudoNeedsPassword => $composableBuilder(
    column: $table.sudoNeedsPassword,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get agentForward => $composableBuilder(
    column: $table.agentForward,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sshCertificate => $composableBuilder(
    column: $table.sshCertificate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get trustedKeyFp => $composableBuilder(
    column: $table.trustedKeyFp,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HostsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $HostsTable> {
  $$HostsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get alias => $composableBuilder(
    column: $table.alias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get address => $composableBuilder(
    column: $table.address,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get port => $composableBuilder(
    column: $table.port,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get username => $composableBuilder(
    column: $table.username,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyAlias => $composableBuilder(
    column: $table.keyAlias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get jumpHostId => $composableBuilder(
    column: $table.jumpHostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get readOnly => $composableBuilder(
    column: $table.readOnly,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastRttMs => $composableBuilder(
    column: $table.lastRttMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attention => $composableBuilder(
    column: $table.attention,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get attentionAt => $composableBuilder(
    column: $table.attentionAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get sudoNeedsPassword => $composableBuilder(
    column: $table.sudoNeedsPassword,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get agentForward => $composableBuilder(
    column: $table.agentForward,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sshCertificate => $composableBuilder(
    column: $table.sshCertificate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get trustedKeyFp => $composableBuilder(
    column: $table.trustedKeyFp,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HostsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $HostsTable> {
  $$HostsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get port =>
      $composableBuilder(column: $table.port, builder: (column) => column);

  GeneratedColumn<String> get username =>
      $composableBuilder(column: $table.username, builder: (column) => column);

  GeneratedColumn<String> get keyAlias =>
      $composableBuilder(column: $table.keyAlias, builder: (column) => column);

  GeneratedColumn<String> get jumpHostId => $composableBuilder(
    column: $table.jumpHostId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get readOnly =>
      $composableBuilder(column: $table.readOnly, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get lastRttMs =>
      $composableBuilder(column: $table.lastRttMs, builder: (column) => column);

  GeneratedColumn<String> get attention =>
      $composableBuilder(column: $table.attention, builder: (column) => column);

  GeneratedColumn<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get attentionAt => $composableBuilder(
    column: $table.attentionAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get sudoNeedsPassword => $composableBuilder(
    column: $table.sudoNeedsPassword,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get agentForward => $composableBuilder(
    column: $table.agentForward,
    builder: (column) => column,
  );

  GeneratedColumn<String> get sshCertificate => $composableBuilder(
    column: $table.sshCertificate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get trustedKeyFp => $composableBuilder(
    column: $table.trustedKeyFp,
    builder: (column) => column,
  );
}

class $$HostsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $HostsTable,
          HostRow,
          $$HostsTableFilterComposer,
          $$HostsTableOrderingComposer,
          $$HostsTableAnnotationComposer,
          $$HostsTableCreateCompanionBuilder,
          $$HostsTableUpdateCompanionBuilder,
          (HostRow, BaseReferences<_$KelolaDatabase, $HostsTable, HostRow>),
          HostRow,
          PrefetchHooks Function()
        > {
  $$HostsTableTableManager(_$KelolaDatabase db, $HostsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HostsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HostsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HostsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> alias = const Value.absent(),
                Value<String> address = const Value.absent(),
                Value<int> port = const Value.absent(),
                Value<String> username = const Value.absent(),
                Value<String> keyAlias = const Value.absent(),
                Value<String?> jumpHostId = const Value.absent(),
                Value<bool> readOnly = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> lastRttMs = const Value.absent(),
                Value<String> attention = const Value.absent(),
                Value<int?> failedUnitCount = const Value.absent(),
                Value<int?> diskRootPercent = const Value.absent(),
                Value<DateTime?> attentionAt = const Value.absent(),
                Value<DateTime?> lastSeenAt = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<bool> sudoNeedsPassword = const Value.absent(),
                Value<bool> agentForward = const Value.absent(),
                Value<String?> sshCertificate = const Value.absent(),
                Value<String?> trustedKeyFp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostsCompanion(
                id: id,
                alias: alias,
                address: address,
                port: port,
                username: username,
                keyAlias: keyAlias,
                jumpHostId: jumpHostId,
                readOnly: readOnly,
                sortOrder: sortOrder,
                note: note,
                lastRttMs: lastRttMs,
                attention: attention,
                failedUnitCount: failedUnitCount,
                diskRootPercent: diskRootPercent,
                attentionAt: attentionAt,
                lastSeenAt: lastSeenAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sudoNeedsPassword: sudoNeedsPassword,
                agentForward: agentForward,
                sshCertificate: sshCertificate,
                trustedKeyFp: trustedKeyFp,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String alias,
                required String address,
                Value<int> port = const Value.absent(),
                required String username,
                required String keyAlias,
                Value<String?> jumpHostId = const Value.absent(),
                Value<bool> readOnly = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int?> lastRttMs = const Value.absent(),
                Value<String> attention = const Value.absent(),
                Value<int?> failedUnitCount = const Value.absent(),
                Value<int?> diskRootPercent = const Value.absent(),
                Value<DateTime?> attentionAt = const Value.absent(),
                Value<DateTime?> lastSeenAt = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> updatedAt = const Value.absent(),
                Value<bool> sudoNeedsPassword = const Value.absent(),
                Value<bool> agentForward = const Value.absent(),
                Value<String?> sshCertificate = const Value.absent(),
                Value<String?> trustedKeyFp = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostsCompanion.insert(
                id: id,
                alias: alias,
                address: address,
                port: port,
                username: username,
                keyAlias: keyAlias,
                jumpHostId: jumpHostId,
                readOnly: readOnly,
                sortOrder: sortOrder,
                note: note,
                lastRttMs: lastRttMs,
                attention: attention,
                failedUnitCount: failedUnitCount,
                diskRootPercent: diskRootPercent,
                attentionAt: attentionAt,
                lastSeenAt: lastSeenAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
                sudoNeedsPassword: sudoNeedsPassword,
                agentForward: agentForward,
                sshCertificate: sshCertificate,
                trustedKeyFp: trustedKeyFp,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HostsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $HostsTable,
      HostRow,
      $$HostsTableFilterComposer,
      $$HostsTableOrderingComposer,
      $$HostsTableAnnotationComposer,
      $$HostsTableCreateCompanionBuilder,
      $$HostsTableUpdateCompanionBuilder,
      (HostRow, BaseReferences<_$KelolaDatabase, $HostsTable, HostRow>),
      HostRow,
      PrefetchHooks Function()
    >;
typedef $$HostKeysTableCreateCompanionBuilder =
    HostKeysCompanion Function({
      required String hostId,
      required String algorithm,
      required String fingerprint,
      required DateTime pinnedAt,
      Value<int> rowid,
    });
typedef $$HostKeysTableUpdateCompanionBuilder =
    HostKeysCompanion Function({
      Value<String> hostId,
      Value<String> algorithm,
      Value<String> fingerprint,
      Value<DateTime> pinnedAt,
      Value<int> rowid,
    });

class $$HostKeysTableFilterComposer
    extends Composer<_$KelolaDatabase, $HostKeysTable> {
  $$HostKeysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get pinnedAt => $composableBuilder(
    column: $table.pinnedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HostKeysTableOrderingComposer
    extends Composer<_$KelolaDatabase, $HostKeysTable> {
  $$HostKeysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get algorithm => $composableBuilder(
    column: $table.algorithm,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get pinnedAt => $composableBuilder(
    column: $table.pinnedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HostKeysTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $HostKeysTable> {
  $$HostKeysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get algorithm =>
      $composableBuilder(column: $table.algorithm, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get pinnedAt =>
      $composableBuilder(column: $table.pinnedAt, builder: (column) => column);
}

class $$HostKeysTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $HostKeysTable,
          HostKeyRow,
          $$HostKeysTableFilterComposer,
          $$HostKeysTableOrderingComposer,
          $$HostKeysTableAnnotationComposer,
          $$HostKeysTableCreateCompanionBuilder,
          $$HostKeysTableUpdateCompanionBuilder,
          (
            HostKeyRow,
            BaseReferences<_$KelolaDatabase, $HostKeysTable, HostKeyRow>,
          ),
          HostKeyRow,
          PrefetchHooks Function()
        > {
  $$HostKeysTableTableManager(_$KelolaDatabase db, $HostKeysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HostKeysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HostKeysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HostKeysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> algorithm = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<DateTime> pinnedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostKeysCompanion(
                hostId: hostId,
                algorithm: algorithm,
                fingerprint: fingerprint,
                pinnedAt: pinnedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String algorithm,
                required String fingerprint,
                required DateTime pinnedAt,
                Value<int> rowid = const Value.absent(),
              }) => HostKeysCompanion.insert(
                hostId: hostId,
                algorithm: algorithm,
                fingerprint: fingerprint,
                pinnedAt: pinnedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HostKeysTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $HostKeysTable,
      HostKeyRow,
      $$HostKeysTableFilterComposer,
      $$HostKeysTableOrderingComposer,
      $$HostKeysTableAnnotationComposer,
      $$HostKeysTableCreateCompanionBuilder,
      $$HostKeysTableUpdateCompanionBuilder,
      (
        HostKeyRow,
        BaseReferences<_$KelolaDatabase, $HostKeysTable, HostKeyRow>,
      ),
      HostKeyRow,
      PrefetchHooks Function()
    >;
typedef $$CachedFactsTableCreateCompanionBuilder =
    CachedFactsCompanion Function({
      required String hostId,
      required String osId,
      required String osVersionId,
      Value<String?> prettyName,
      required String initSystem,
      Value<int?> systemdVersion,
      required String pkg,
      required String fw,
      required bool hasJournald,
      required bool journalReadable,
      Value<String> journalAccess,
      required String arch,
      required DateTime discoveredAt,
      Value<String> runtimes,
      Value<int> rowid,
    });
typedef $$CachedFactsTableUpdateCompanionBuilder =
    CachedFactsCompanion Function({
      Value<String> hostId,
      Value<String> osId,
      Value<String> osVersionId,
      Value<String?> prettyName,
      Value<String> initSystem,
      Value<int?> systemdVersion,
      Value<String> pkg,
      Value<String> fw,
      Value<bool> hasJournald,
      Value<bool> journalReadable,
      Value<String> journalAccess,
      Value<String> arch,
      Value<DateTime> discoveredAt,
      Value<String> runtimes,
      Value<int> rowid,
    });

class $$CachedFactsTableFilterComposer
    extends Composer<_$KelolaDatabase, $CachedFactsTable> {
  $$CachedFactsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get osId => $composableBuilder(
    column: $table.osId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get osVersionId => $composableBuilder(
    column: $table.osVersionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prettyName => $composableBuilder(
    column: $table.prettyName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get initSystem => $composableBuilder(
    column: $table.initSystem,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get systemdVersion => $composableBuilder(
    column: $table.systemdVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pkg => $composableBuilder(
    column: $table.pkg,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fw => $composableBuilder(
    column: $table.fw,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hasJournald => $composableBuilder(
    column: $table.hasJournald,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get journalReadable => $composableBuilder(
    column: $table.journalReadable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get journalAccess => $composableBuilder(
    column: $table.journalAccess,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get arch => $composableBuilder(
    column: $table.arch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get runtimes => $composableBuilder(
    column: $table.runtimes,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CachedFactsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $CachedFactsTable> {
  $$CachedFactsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get osId => $composableBuilder(
    column: $table.osId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get osVersionId => $composableBuilder(
    column: $table.osVersionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prettyName => $composableBuilder(
    column: $table.prettyName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get initSystem => $composableBuilder(
    column: $table.initSystem,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get systemdVersion => $composableBuilder(
    column: $table.systemdVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pkg => $composableBuilder(
    column: $table.pkg,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fw => $composableBuilder(
    column: $table.fw,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hasJournald => $composableBuilder(
    column: $table.hasJournald,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get journalReadable => $composableBuilder(
    column: $table.journalReadable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get journalAccess => $composableBuilder(
    column: $table.journalAccess,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get arch => $composableBuilder(
    column: $table.arch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get runtimes => $composableBuilder(
    column: $table.runtimes,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CachedFactsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $CachedFactsTable> {
  $$CachedFactsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get osId =>
      $composableBuilder(column: $table.osId, builder: (column) => column);

  GeneratedColumn<String> get osVersionId => $composableBuilder(
    column: $table.osVersionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get prettyName => $composableBuilder(
    column: $table.prettyName,
    builder: (column) => column,
  );

  GeneratedColumn<String> get initSystem => $composableBuilder(
    column: $table.initSystem,
    builder: (column) => column,
  );

  GeneratedColumn<int> get systemdVersion => $composableBuilder(
    column: $table.systemdVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pkg =>
      $composableBuilder(column: $table.pkg, builder: (column) => column);

  GeneratedColumn<String> get fw =>
      $composableBuilder(column: $table.fw, builder: (column) => column);

  GeneratedColumn<bool> get hasJournald => $composableBuilder(
    column: $table.hasJournald,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get journalReadable => $composableBuilder(
    column: $table.journalReadable,
    builder: (column) => column,
  );

  GeneratedColumn<String> get journalAccess => $composableBuilder(
    column: $table.journalAccess,
    builder: (column) => column,
  );

  GeneratedColumn<String> get arch =>
      $composableBuilder(column: $table.arch, builder: (column) => column);

  GeneratedColumn<DateTime> get discoveredAt => $composableBuilder(
    column: $table.discoveredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get runtimes =>
      $composableBuilder(column: $table.runtimes, builder: (column) => column);
}

class $$CachedFactsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $CachedFactsTable,
          CachedFactsRow,
          $$CachedFactsTableFilterComposer,
          $$CachedFactsTableOrderingComposer,
          $$CachedFactsTableAnnotationComposer,
          $$CachedFactsTableCreateCompanionBuilder,
          $$CachedFactsTableUpdateCompanionBuilder,
          (
            CachedFactsRow,
            BaseReferences<_$KelolaDatabase, $CachedFactsTable, CachedFactsRow>,
          ),
          CachedFactsRow,
          PrefetchHooks Function()
        > {
  $$CachedFactsTableTableManager(_$KelolaDatabase db, $CachedFactsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CachedFactsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CachedFactsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CachedFactsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> osId = const Value.absent(),
                Value<String> osVersionId = const Value.absent(),
                Value<String?> prettyName = const Value.absent(),
                Value<String> initSystem = const Value.absent(),
                Value<int?> systemdVersion = const Value.absent(),
                Value<String> pkg = const Value.absent(),
                Value<String> fw = const Value.absent(),
                Value<bool> hasJournald = const Value.absent(),
                Value<bool> journalReadable = const Value.absent(),
                Value<String> journalAccess = const Value.absent(),
                Value<String> arch = const Value.absent(),
                Value<DateTime> discoveredAt = const Value.absent(),
                Value<String> runtimes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFactsCompanion(
                hostId: hostId,
                osId: osId,
                osVersionId: osVersionId,
                prettyName: prettyName,
                initSystem: initSystem,
                systemdVersion: systemdVersion,
                pkg: pkg,
                fw: fw,
                hasJournald: hasJournald,
                journalReadable: journalReadable,
                journalAccess: journalAccess,
                arch: arch,
                discoveredAt: discoveredAt,
                runtimes: runtimes,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String osId,
                required String osVersionId,
                Value<String?> prettyName = const Value.absent(),
                required String initSystem,
                Value<int?> systemdVersion = const Value.absent(),
                required String pkg,
                required String fw,
                required bool hasJournald,
                required bool journalReadable,
                Value<String> journalAccess = const Value.absent(),
                required String arch,
                required DateTime discoveredAt,
                Value<String> runtimes = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CachedFactsCompanion.insert(
                hostId: hostId,
                osId: osId,
                osVersionId: osVersionId,
                prettyName: prettyName,
                initSystem: initSystem,
                systemdVersion: systemdVersion,
                pkg: pkg,
                fw: fw,
                hasJournald: hasJournald,
                journalReadable: journalReadable,
                journalAccess: journalAccess,
                arch: arch,
                discoveredAt: discoveredAt,
                runtimes: runtimes,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CachedFactsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $CachedFactsTable,
      CachedFactsRow,
      $$CachedFactsTableFilterComposer,
      $$CachedFactsTableOrderingComposer,
      $$CachedFactsTableAnnotationComposer,
      $$CachedFactsTableCreateCompanionBuilder,
      $$CachedFactsTableUpdateCompanionBuilder,
      (
        CachedFactsRow,
        BaseReferences<_$KelolaDatabase, $CachedFactsTable, CachedFactsRow>,
      ),
      CachedFactsRow,
      PrefetchHooks Function()
    >;
typedef $$RecentsTableCreateCompanionBuilder =
    RecentsCompanion Function({
      Value<int> id,
      required String kind,
      required String hostId,
      required String label,
      required DateTime viewedAt,
    });
typedef $$RecentsTableUpdateCompanionBuilder =
    RecentsCompanion Function({
      Value<int> id,
      Value<String> kind,
      Value<String> hostId,
      Value<String> label,
      Value<DateTime> viewedAt,
    });

class $$RecentsTableFilterComposer
    extends Composer<_$KelolaDatabase, $RecentsTable> {
  $$RecentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get viewedAt => $composableBuilder(
    column: $table.viewedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$RecentsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $RecentsTable> {
  $$RecentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get viewedAt => $composableBuilder(
    column: $table.viewedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$RecentsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $RecentsTable> {
  $$RecentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<DateTime> get viewedAt =>
      $composableBuilder(column: $table.viewedAt, builder: (column) => column);
}

class $$RecentsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $RecentsTable,
          RecentRow,
          $$RecentsTableFilterComposer,
          $$RecentsTableOrderingComposer,
          $$RecentsTableAnnotationComposer,
          $$RecentsTableCreateCompanionBuilder,
          $$RecentsTableUpdateCompanionBuilder,
          (
            RecentRow,
            BaseReferences<_$KelolaDatabase, $RecentsTable, RecentRow>,
          ),
          RecentRow,
          PrefetchHooks Function()
        > {
  $$RecentsTableTableManager(_$KelolaDatabase db, $RecentsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RecentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RecentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RecentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<DateTime> viewedAt = const Value.absent(),
              }) => RecentsCompanion(
                id: id,
                kind: kind,
                hostId: hostId,
                label: label,
                viewedAt: viewedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                required String hostId,
                required String label,
                required DateTime viewedAt,
              }) => RecentsCompanion.insert(
                id: id,
                kind: kind,
                hostId: hostId,
                label: label,
                viewedAt: viewedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RecentsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $RecentsTable,
      RecentRow,
      $$RecentsTableFilterComposer,
      $$RecentsTableOrderingComposer,
      $$RecentsTableAnnotationComposer,
      $$RecentsTableCreateCompanionBuilder,
      $$RecentsTableUpdateCompanionBuilder,
      (RecentRow, BaseReferences<_$KelolaDatabase, $RecentsTable, RecentRow>),
      RecentRow,
      PrefetchHooks Function()
    >;
typedef $$PinsTableCreateCompanionBuilder =
    PinsCompanion Function({
      Value<int> id,
      required String hostId,
      required String kind,
      required String label,
      required String route,
      required int sortOrder,
    });
typedef $$PinsTableUpdateCompanionBuilder =
    PinsCompanion Function({
      Value<int> id,
      Value<String> hostId,
      Value<String> kind,
      Value<String> label,
      Value<String> route,
      Value<int> sortOrder,
    });

class $$PinsTableFilterComposer extends Composer<_$KelolaDatabase, $PinsTable> {
  $$PinsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PinsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $PinsTable> {
  $$PinsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get route => $composableBuilder(
    column: $table.route,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PinsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $PinsTable> {
  $$PinsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get route =>
      $composableBuilder(column: $table.route, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);
}

class $$PinsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $PinsTable,
          PinRow,
          $$PinsTableFilterComposer,
          $$PinsTableOrderingComposer,
          $$PinsTableAnnotationComposer,
          $$PinsTableCreateCompanionBuilder,
          $$PinsTableUpdateCompanionBuilder,
          (PinRow, BaseReferences<_$KelolaDatabase, $PinsTable, PinRow>),
          PinRow,
          PrefetchHooks Function()
        > {
  $$PinsTableTableManager(_$KelolaDatabase db, $PinsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PinsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PinsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PinsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> route = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
              }) => PinsCompanion(
                id: id,
                hostId: hostId,
                kind: kind,
                label: label,
                route: route,
                sortOrder: sortOrder,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String hostId,
                required String kind,
                required String label,
                required String route,
                required int sortOrder,
              }) => PinsCompanion.insert(
                id: id,
                hostId: hostId,
                kind: kind,
                label: label,
                route: route,
                sortOrder: sortOrder,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PinsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $PinsTable,
      PinRow,
      $$PinsTableFilterComposer,
      $$PinsTableOrderingComposer,
      $$PinsTableAnnotationComposer,
      $$PinsTableCreateCompanionBuilder,
      $$PinsTableUpdateCompanionBuilder,
      (PinRow, BaseReferences<_$KelolaDatabase, $PinsTable, PinRow>),
      PinRow,
      PrefetchHooks Function()
    >;
typedef $$AuditRecordsTableCreateCompanionBuilder =
    AuditRecordsCompanion Function({
      required String id,
      required DateTime timestampUtc,
      required String hostId,
      required String hostAlias,
      required String remoteUser,
      Value<String> title,
      required String command,
      required String risk,
      required bool usedSudo,
      Value<int?> exitCode,
      Value<int> durationMs,
      Value<String?> errorSummary,
      required String appVersion,
      Value<String?> closeReason,
      Value<int> rowid,
    });
typedef $$AuditRecordsTableUpdateCompanionBuilder =
    AuditRecordsCompanion Function({
      Value<String> id,
      Value<DateTime> timestampUtc,
      Value<String> hostId,
      Value<String> hostAlias,
      Value<String> remoteUser,
      Value<String> title,
      Value<String> command,
      Value<String> risk,
      Value<bool> usedSudo,
      Value<int?> exitCode,
      Value<int> durationMs,
      Value<String?> errorSummary,
      Value<String> appVersion,
      Value<String?> closeReason,
      Value<int> rowid,
    });

class $$AuditRecordsTableFilterComposer
    extends Composer<_$KelolaDatabase, $AuditRecordsTable> {
  $$AuditRecordsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostAlias => $composableBuilder(
    column: $table.hostAlias,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteUser => $composableBuilder(
    column: $table.remoteUser,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get risk => $composableBuilder(
    column: $table.risk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get usedSudo => $composableBuilder(
    column: $table.usedSudo,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get exitCode => $composableBuilder(
    column: $table.exitCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get closeReason => $composableBuilder(
    column: $table.closeReason,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AuditRecordsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $AuditRecordsTable> {
  $$AuditRecordsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostAlias => $composableBuilder(
    column: $table.hostAlias,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteUser => $composableBuilder(
    column: $table.remoteUser,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get risk => $composableBuilder(
    column: $table.risk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get usedSudo => $composableBuilder(
    column: $table.usedSudo,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get exitCode => $composableBuilder(
    column: $table.exitCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get closeReason => $composableBuilder(
    column: $table.closeReason,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AuditRecordsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $AuditRecordsTable> {
  $$AuditRecordsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get hostAlias =>
      $composableBuilder(column: $table.hostAlias, builder: (column) => column);

  GeneratedColumn<String> get remoteUser => $composableBuilder(
    column: $table.remoteUser,
    builder: (column) => column,
  );

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get command =>
      $composableBuilder(column: $table.command, builder: (column) => column);

  GeneratedColumn<String> get risk =>
      $composableBuilder(column: $table.risk, builder: (column) => column);

  GeneratedColumn<bool> get usedSudo =>
      $composableBuilder(column: $table.usedSudo, builder: (column) => column);

  GeneratedColumn<int> get exitCode =>
      $composableBuilder(column: $table.exitCode, builder: (column) => column);

  GeneratedColumn<int> get durationMs => $composableBuilder(
    column: $table.durationMs,
    builder: (column) => column,
  );

  GeneratedColumn<String> get errorSummary => $composableBuilder(
    column: $table.errorSummary,
    builder: (column) => column,
  );

  GeneratedColumn<String> get appVersion => $composableBuilder(
    column: $table.appVersion,
    builder: (column) => column,
  );

  GeneratedColumn<String> get closeReason => $composableBuilder(
    column: $table.closeReason,
    builder: (column) => column,
  );
}

class $$AuditRecordsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $AuditRecordsTable,
          AuditRow,
          $$AuditRecordsTableFilterComposer,
          $$AuditRecordsTableOrderingComposer,
          $$AuditRecordsTableAnnotationComposer,
          $$AuditRecordsTableCreateCompanionBuilder,
          $$AuditRecordsTableUpdateCompanionBuilder,
          (
            AuditRow,
            BaseReferences<_$KelolaDatabase, $AuditRecordsTable, AuditRow>,
          ),
          AuditRow,
          PrefetchHooks Function()
        > {
  $$AuditRecordsTableTableManager(_$KelolaDatabase db, $AuditRecordsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AuditRecordsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AuditRecordsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AuditRecordsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> timestampUtc = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> hostAlias = const Value.absent(),
                Value<String> remoteUser = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> command = const Value.absent(),
                Value<String> risk = const Value.absent(),
                Value<bool> usedSudo = const Value.absent(),
                Value<int?> exitCode = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
                Value<String> appVersion = const Value.absent(),
                Value<String?> closeReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditRecordsCompanion(
                id: id,
                timestampUtc: timestampUtc,
                hostId: hostId,
                hostAlias: hostAlias,
                remoteUser: remoteUser,
                title: title,
                command: command,
                risk: risk,
                usedSudo: usedSudo,
                exitCode: exitCode,
                durationMs: durationMs,
                errorSummary: errorSummary,
                appVersion: appVersion,
                closeReason: closeReason,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime timestampUtc,
                required String hostId,
                required String hostAlias,
                required String remoteUser,
                Value<String> title = const Value.absent(),
                required String command,
                required String risk,
                required bool usedSudo,
                Value<int?> exitCode = const Value.absent(),
                Value<int> durationMs = const Value.absent(),
                Value<String?> errorSummary = const Value.absent(),
                required String appVersion,
                Value<String?> closeReason = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AuditRecordsCompanion.insert(
                id: id,
                timestampUtc: timestampUtc,
                hostId: hostId,
                hostAlias: hostAlias,
                remoteUser: remoteUser,
                title: title,
                command: command,
                risk: risk,
                usedSudo: usedSudo,
                exitCode: exitCode,
                durationMs: durationMs,
                errorSummary: errorSummary,
                appVersion: appVersion,
                closeReason: closeReason,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AuditRecordsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $AuditRecordsTable,
      AuditRow,
      $$AuditRecordsTableFilterComposer,
      $$AuditRecordsTableOrderingComposer,
      $$AuditRecordsTableAnnotationComposer,
      $$AuditRecordsTableCreateCompanionBuilder,
      $$AuditRecordsTableUpdateCompanionBuilder,
      (
        AuditRow,
        BaseReferences<_$KelolaDatabase, $AuditRecordsTable, AuditRow>,
      ),
      AuditRow,
      PrefetchHooks Function()
    >;
typedef $$AppSettingsTableCreateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> lastHostId,
      Value<String?> publicKeySpkiB64,
      Value<String?> keyBackend,
      Value<bool> widgetEnabled,
      Value<String> llmProvider,
      Value<String?> llmBaseUrl,
      Value<String?> llmApiKey,
      Value<String?> llmModel,
      Value<String?> llmOllamaBaseUrl,
      Value<String?> llmOllamaModel,
      Value<String?> llmOpenaiBaseUrl,
      Value<String?> llmOpenaiApiKey,
      Value<String?> llmOpenaiModel,
      Value<int> tunnelIdleMinutes,
      Value<bool> snippetLibraryReady,
      Value<int> appLockTimeoutSec,
      Value<bool> allowScreenshots,
      Value<int> sessionLogRetentionDays,
      Value<bool> fleetWatchEnabled,
      Value<int> fleetWatchDiskPercent,
      Value<int> fleetWatchMemPercent,
      Value<int> fleetWatchFailedUnits,
      Value<int> fleetWatchContainers,
      Value<bool> fleetWatchReboot,
      Value<DateTime?> fleetWatchLastTickAt,
      Value<String?> deviceId,
      Value<bool> vaultIncludeSecrets,
      Value<String> seenVersion,
    });
typedef $$AppSettingsTableUpdateCompanionBuilder =
    AppSettingsCompanion Function({
      Value<int> id,
      Value<String?> lastHostId,
      Value<String?> publicKeySpkiB64,
      Value<String?> keyBackend,
      Value<bool> widgetEnabled,
      Value<String> llmProvider,
      Value<String?> llmBaseUrl,
      Value<String?> llmApiKey,
      Value<String?> llmModel,
      Value<String?> llmOllamaBaseUrl,
      Value<String?> llmOllamaModel,
      Value<String?> llmOpenaiBaseUrl,
      Value<String?> llmOpenaiApiKey,
      Value<String?> llmOpenaiModel,
      Value<int> tunnelIdleMinutes,
      Value<bool> snippetLibraryReady,
      Value<int> appLockTimeoutSec,
      Value<bool> allowScreenshots,
      Value<int> sessionLogRetentionDays,
      Value<bool> fleetWatchEnabled,
      Value<int> fleetWatchDiskPercent,
      Value<int> fleetWatchMemPercent,
      Value<int> fleetWatchFailedUnits,
      Value<int> fleetWatchContainers,
      Value<bool> fleetWatchReboot,
      Value<DateTime?> fleetWatchLastTickAt,
      Value<String?> deviceId,
      Value<bool> vaultIncludeSecrets,
      Value<String> seenVersion,
    });

class $$AppSettingsTableFilterComposer
    extends Composer<_$KelolaDatabase, $AppSettingsTable> {
  $$AppSettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastHostId => $composableBuilder(
    column: $table.lastHostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get publicKeySpkiB64 => $composableBuilder(
    column: $table.publicKeySpkiB64,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get keyBackend => $composableBuilder(
    column: $table.keyBackend,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get widgetEnabled => $composableBuilder(
    column: $table.widgetEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmProvider => $composableBuilder(
    column: $table.llmProvider,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmBaseUrl => $composableBuilder(
    column: $table.llmBaseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmApiKey => $composableBuilder(
    column: $table.llmApiKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmModel => $composableBuilder(
    column: $table.llmModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmOllamaBaseUrl => $composableBuilder(
    column: $table.llmOllamaBaseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmOllamaModel => $composableBuilder(
    column: $table.llmOllamaModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmOpenaiBaseUrl => $composableBuilder(
    column: $table.llmOpenaiBaseUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmOpenaiApiKey => $composableBuilder(
    column: $table.llmOpenaiApiKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get llmOpenaiModel => $composableBuilder(
    column: $table.llmOpenaiModel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get tunnelIdleMinutes => $composableBuilder(
    column: $table.tunnelIdleMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get snippetLibraryReady => $composableBuilder(
    column: $table.snippetLibraryReady,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get appLockTimeoutSec => $composableBuilder(
    column: $table.appLockTimeoutSec,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get allowScreenshots => $composableBuilder(
    column: $table.allowScreenshots,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionLogRetentionDays => $composableBuilder(
    column: $table.sessionLogRetentionDays,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fleetWatchEnabled => $composableBuilder(
    column: $table.fleetWatchEnabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fleetWatchDiskPercent => $composableBuilder(
    column: $table.fleetWatchDiskPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fleetWatchMemPercent => $composableBuilder(
    column: $table.fleetWatchMemPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fleetWatchFailedUnits => $composableBuilder(
    column: $table.fleetWatchFailedUnits,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get fleetWatchContainers => $composableBuilder(
    column: $table.fleetWatchContainers,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fleetWatchReboot => $composableBuilder(
    column: $table.fleetWatchReboot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fleetWatchLastTickAt => $composableBuilder(
    column: $table.fleetWatchLastTickAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get vaultIncludeSecrets => $composableBuilder(
    column: $table.vaultIncludeSecrets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get seenVersion => $composableBuilder(
    column: $table.seenVersion,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AppSettingsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $AppSettingsTable> {
  $$AppSettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastHostId => $composableBuilder(
    column: $table.lastHostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get publicKeySpkiB64 => $composableBuilder(
    column: $table.publicKeySpkiB64,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get keyBackend => $composableBuilder(
    column: $table.keyBackend,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get widgetEnabled => $composableBuilder(
    column: $table.widgetEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmProvider => $composableBuilder(
    column: $table.llmProvider,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmBaseUrl => $composableBuilder(
    column: $table.llmBaseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmApiKey => $composableBuilder(
    column: $table.llmApiKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmModel => $composableBuilder(
    column: $table.llmModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmOllamaBaseUrl => $composableBuilder(
    column: $table.llmOllamaBaseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmOllamaModel => $composableBuilder(
    column: $table.llmOllamaModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmOpenaiBaseUrl => $composableBuilder(
    column: $table.llmOpenaiBaseUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmOpenaiApiKey => $composableBuilder(
    column: $table.llmOpenaiApiKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get llmOpenaiModel => $composableBuilder(
    column: $table.llmOpenaiModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get tunnelIdleMinutes => $composableBuilder(
    column: $table.tunnelIdleMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get snippetLibraryReady => $composableBuilder(
    column: $table.snippetLibraryReady,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get appLockTimeoutSec => $composableBuilder(
    column: $table.appLockTimeoutSec,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get allowScreenshots => $composableBuilder(
    column: $table.allowScreenshots,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionLogRetentionDays => $composableBuilder(
    column: $table.sessionLogRetentionDays,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fleetWatchEnabled => $composableBuilder(
    column: $table.fleetWatchEnabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fleetWatchDiskPercent => $composableBuilder(
    column: $table.fleetWatchDiskPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fleetWatchMemPercent => $composableBuilder(
    column: $table.fleetWatchMemPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fleetWatchFailedUnits => $composableBuilder(
    column: $table.fleetWatchFailedUnits,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get fleetWatchContainers => $composableBuilder(
    column: $table.fleetWatchContainers,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fleetWatchReboot => $composableBuilder(
    column: $table.fleetWatchReboot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fleetWatchLastTickAt => $composableBuilder(
    column: $table.fleetWatchLastTickAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get vaultIncludeSecrets => $composableBuilder(
    column: $table.vaultIncludeSecrets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get seenVersion => $composableBuilder(
    column: $table.seenVersion,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AppSettingsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $AppSettingsTable> {
  $$AppSettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get lastHostId => $composableBuilder(
    column: $table.lastHostId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get publicKeySpkiB64 => $composableBuilder(
    column: $table.publicKeySpkiB64,
    builder: (column) => column,
  );

  GeneratedColumn<String> get keyBackend => $composableBuilder(
    column: $table.keyBackend,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get widgetEnabled => $composableBuilder(
    column: $table.widgetEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmProvider => $composableBuilder(
    column: $table.llmProvider,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmBaseUrl => $composableBuilder(
    column: $table.llmBaseUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmApiKey =>
      $composableBuilder(column: $table.llmApiKey, builder: (column) => column);

  GeneratedColumn<String> get llmModel =>
      $composableBuilder(column: $table.llmModel, builder: (column) => column);

  GeneratedColumn<String> get llmOllamaBaseUrl => $composableBuilder(
    column: $table.llmOllamaBaseUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmOllamaModel => $composableBuilder(
    column: $table.llmOllamaModel,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmOpenaiBaseUrl => $composableBuilder(
    column: $table.llmOpenaiBaseUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmOpenaiApiKey => $composableBuilder(
    column: $table.llmOpenaiApiKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get llmOpenaiModel => $composableBuilder(
    column: $table.llmOpenaiModel,
    builder: (column) => column,
  );

  GeneratedColumn<int> get tunnelIdleMinutes => $composableBuilder(
    column: $table.tunnelIdleMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get snippetLibraryReady => $composableBuilder(
    column: $table.snippetLibraryReady,
    builder: (column) => column,
  );

  GeneratedColumn<int> get appLockTimeoutSec => $composableBuilder(
    column: $table.appLockTimeoutSec,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get allowScreenshots => $composableBuilder(
    column: $table.allowScreenshots,
    builder: (column) => column,
  );

  GeneratedColumn<int> get sessionLogRetentionDays => $composableBuilder(
    column: $table.sessionLogRetentionDays,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fleetWatchEnabled => $composableBuilder(
    column: $table.fleetWatchEnabled,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fleetWatchDiskPercent => $composableBuilder(
    column: $table.fleetWatchDiskPercent,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fleetWatchMemPercent => $composableBuilder(
    column: $table.fleetWatchMemPercent,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fleetWatchFailedUnits => $composableBuilder(
    column: $table.fleetWatchFailedUnits,
    builder: (column) => column,
  );

  GeneratedColumn<int> get fleetWatchContainers => $composableBuilder(
    column: $table.fleetWatchContainers,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fleetWatchReboot => $composableBuilder(
    column: $table.fleetWatchReboot,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fleetWatchLastTickAt => $composableBuilder(
    column: $table.fleetWatchLastTickAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);

  GeneratedColumn<bool> get vaultIncludeSecrets => $composableBuilder(
    column: $table.vaultIncludeSecrets,
    builder: (column) => column,
  );

  GeneratedColumn<String> get seenVersion => $composableBuilder(
    column: $table.seenVersion,
    builder: (column) => column,
  );
}

class $$AppSettingsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $AppSettingsTable,
          AppSettingsRow,
          $$AppSettingsTableFilterComposer,
          $$AppSettingsTableOrderingComposer,
          $$AppSettingsTableAnnotationComposer,
          $$AppSettingsTableCreateCompanionBuilder,
          $$AppSettingsTableUpdateCompanionBuilder,
          (
            AppSettingsRow,
            BaseReferences<_$KelolaDatabase, $AppSettingsTable, AppSettingsRow>,
          ),
          AppSettingsRow,
          PrefetchHooks Function()
        > {
  $$AppSettingsTableTableManager(_$KelolaDatabase db, $AppSettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$AppSettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$AppSettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AppSettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> lastHostId = const Value.absent(),
                Value<String?> publicKeySpkiB64 = const Value.absent(),
                Value<String?> keyBackend = const Value.absent(),
                Value<bool> widgetEnabled = const Value.absent(),
                Value<String> llmProvider = const Value.absent(),
                Value<String?> llmBaseUrl = const Value.absent(),
                Value<String?> llmApiKey = const Value.absent(),
                Value<String?> llmModel = const Value.absent(),
                Value<String?> llmOllamaBaseUrl = const Value.absent(),
                Value<String?> llmOllamaModel = const Value.absent(),
                Value<String?> llmOpenaiBaseUrl = const Value.absent(),
                Value<String?> llmOpenaiApiKey = const Value.absent(),
                Value<String?> llmOpenaiModel = const Value.absent(),
                Value<int> tunnelIdleMinutes = const Value.absent(),
                Value<bool> snippetLibraryReady = const Value.absent(),
                Value<int> appLockTimeoutSec = const Value.absent(),
                Value<bool> allowScreenshots = const Value.absent(),
                Value<int> sessionLogRetentionDays = const Value.absent(),
                Value<bool> fleetWatchEnabled = const Value.absent(),
                Value<int> fleetWatchDiskPercent = const Value.absent(),
                Value<int> fleetWatchMemPercent = const Value.absent(),
                Value<int> fleetWatchFailedUnits = const Value.absent(),
                Value<int> fleetWatchContainers = const Value.absent(),
                Value<bool> fleetWatchReboot = const Value.absent(),
                Value<DateTime?> fleetWatchLastTickAt = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<bool> vaultIncludeSecrets = const Value.absent(),
                Value<String> seenVersion = const Value.absent(),
              }) => AppSettingsCompanion(
                id: id,
                lastHostId: lastHostId,
                publicKeySpkiB64: publicKeySpkiB64,
                keyBackend: keyBackend,
                widgetEnabled: widgetEnabled,
                llmProvider: llmProvider,
                llmBaseUrl: llmBaseUrl,
                llmApiKey: llmApiKey,
                llmModel: llmModel,
                llmOllamaBaseUrl: llmOllamaBaseUrl,
                llmOllamaModel: llmOllamaModel,
                llmOpenaiBaseUrl: llmOpenaiBaseUrl,
                llmOpenaiApiKey: llmOpenaiApiKey,
                llmOpenaiModel: llmOpenaiModel,
                tunnelIdleMinutes: tunnelIdleMinutes,
                snippetLibraryReady: snippetLibraryReady,
                appLockTimeoutSec: appLockTimeoutSec,
                allowScreenshots: allowScreenshots,
                sessionLogRetentionDays: sessionLogRetentionDays,
                fleetWatchEnabled: fleetWatchEnabled,
                fleetWatchDiskPercent: fleetWatchDiskPercent,
                fleetWatchMemPercent: fleetWatchMemPercent,
                fleetWatchFailedUnits: fleetWatchFailedUnits,
                fleetWatchContainers: fleetWatchContainers,
                fleetWatchReboot: fleetWatchReboot,
                fleetWatchLastTickAt: fleetWatchLastTickAt,
                deviceId: deviceId,
                vaultIncludeSecrets: vaultIncludeSecrets,
                seenVersion: seenVersion,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String?> lastHostId = const Value.absent(),
                Value<String?> publicKeySpkiB64 = const Value.absent(),
                Value<String?> keyBackend = const Value.absent(),
                Value<bool> widgetEnabled = const Value.absent(),
                Value<String> llmProvider = const Value.absent(),
                Value<String?> llmBaseUrl = const Value.absent(),
                Value<String?> llmApiKey = const Value.absent(),
                Value<String?> llmModel = const Value.absent(),
                Value<String?> llmOllamaBaseUrl = const Value.absent(),
                Value<String?> llmOllamaModel = const Value.absent(),
                Value<String?> llmOpenaiBaseUrl = const Value.absent(),
                Value<String?> llmOpenaiApiKey = const Value.absent(),
                Value<String?> llmOpenaiModel = const Value.absent(),
                Value<int> tunnelIdleMinutes = const Value.absent(),
                Value<bool> snippetLibraryReady = const Value.absent(),
                Value<int> appLockTimeoutSec = const Value.absent(),
                Value<bool> allowScreenshots = const Value.absent(),
                Value<int> sessionLogRetentionDays = const Value.absent(),
                Value<bool> fleetWatchEnabled = const Value.absent(),
                Value<int> fleetWatchDiskPercent = const Value.absent(),
                Value<int> fleetWatchMemPercent = const Value.absent(),
                Value<int> fleetWatchFailedUnits = const Value.absent(),
                Value<int> fleetWatchContainers = const Value.absent(),
                Value<bool> fleetWatchReboot = const Value.absent(),
                Value<DateTime?> fleetWatchLastTickAt = const Value.absent(),
                Value<String?> deviceId = const Value.absent(),
                Value<bool> vaultIncludeSecrets = const Value.absent(),
                Value<String> seenVersion = const Value.absent(),
              }) => AppSettingsCompanion.insert(
                id: id,
                lastHostId: lastHostId,
                publicKeySpkiB64: publicKeySpkiB64,
                keyBackend: keyBackend,
                widgetEnabled: widgetEnabled,
                llmProvider: llmProvider,
                llmBaseUrl: llmBaseUrl,
                llmApiKey: llmApiKey,
                llmModel: llmModel,
                llmOllamaBaseUrl: llmOllamaBaseUrl,
                llmOllamaModel: llmOllamaModel,
                llmOpenaiBaseUrl: llmOpenaiBaseUrl,
                llmOpenaiApiKey: llmOpenaiApiKey,
                llmOpenaiModel: llmOpenaiModel,
                tunnelIdleMinutes: tunnelIdleMinutes,
                snippetLibraryReady: snippetLibraryReady,
                appLockTimeoutSec: appLockTimeoutSec,
                allowScreenshots: allowScreenshots,
                sessionLogRetentionDays: sessionLogRetentionDays,
                fleetWatchEnabled: fleetWatchEnabled,
                fleetWatchDiskPercent: fleetWatchDiskPercent,
                fleetWatchMemPercent: fleetWatchMemPercent,
                fleetWatchFailedUnits: fleetWatchFailedUnits,
                fleetWatchContainers: fleetWatchContainers,
                fleetWatchReboot: fleetWatchReboot,
                fleetWatchLastTickAt: fleetWatchLastTickAt,
                deviceId: deviceId,
                vaultIncludeSecrets: vaultIncludeSecrets,
                seenVersion: seenVersion,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AppSettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $AppSettingsTable,
      AppSettingsRow,
      $$AppSettingsTableFilterComposer,
      $$AppSettingsTableOrderingComposer,
      $$AppSettingsTableAnnotationComposer,
      $$AppSettingsTableCreateCompanionBuilder,
      $$AppSettingsTableUpdateCompanionBuilder,
      (
        AppSettingsRow,
        BaseReferences<_$KelolaDatabase, $AppSettingsTable, AppSettingsRow>,
      ),
      AppSettingsRow,
      PrefetchHooks Function()
    >;
typedef $$SearchIndexCacheTableCreateCompanionBuilder =
    SearchIndexCacheCompanion Function({
      required String hostId,
      required String kind,
      required String name,
      required DateTime indexedAt,
      Value<int> rowid,
    });
typedef $$SearchIndexCacheTableUpdateCompanionBuilder =
    SearchIndexCacheCompanion Function({
      Value<String> hostId,
      Value<String> kind,
      Value<String> name,
      Value<DateTime> indexedAt,
      Value<int> rowid,
    });

class $$SearchIndexCacheTableFilterComposer
    extends Composer<_$KelolaDatabase, $SearchIndexCacheTable> {
  $$SearchIndexCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SearchIndexCacheTableOrderingComposer
    extends Composer<_$KelolaDatabase, $SearchIndexCacheTable> {
  $$SearchIndexCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get indexedAt => $composableBuilder(
    column: $table.indexedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SearchIndexCacheTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $SearchIndexCacheTable> {
  $$SearchIndexCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<DateTime> get indexedAt =>
      $composableBuilder(column: $table.indexedAt, builder: (column) => column);
}

class $$SearchIndexCacheTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $SearchIndexCacheTable,
          SearchIndexRow,
          $$SearchIndexCacheTableFilterComposer,
          $$SearchIndexCacheTableOrderingComposer,
          $$SearchIndexCacheTableAnnotationComposer,
          $$SearchIndexCacheTableCreateCompanionBuilder,
          $$SearchIndexCacheTableUpdateCompanionBuilder,
          (
            SearchIndexRow,
            BaseReferences<
              _$KelolaDatabase,
              $SearchIndexCacheTable,
              SearchIndexRow
            >,
          ),
          SearchIndexRow,
          PrefetchHooks Function()
        > {
  $$SearchIndexCacheTableTableManager(
    _$KelolaDatabase db,
    $SearchIndexCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SearchIndexCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SearchIndexCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SearchIndexCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<DateTime> indexedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SearchIndexCacheCompanion(
                hostId: hostId,
                kind: kind,
                name: name,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String kind,
                required String name,
                required DateTime indexedAt,
                Value<int> rowid = const Value.absent(),
              }) => SearchIndexCacheCompanion.insert(
                hostId: hostId,
                kind: kind,
                name: name,
                indexedAt: indexedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SearchIndexCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $SearchIndexCacheTable,
      SearchIndexRow,
      $$SearchIndexCacheTableFilterComposer,
      $$SearchIndexCacheTableOrderingComposer,
      $$SearchIndexCacheTableAnnotationComposer,
      $$SearchIndexCacheTableCreateCompanionBuilder,
      $$SearchIndexCacheTableUpdateCompanionBuilder,
      (
        SearchIndexRow,
        BaseReferences<
          _$KelolaDatabase,
          $SearchIndexCacheTable,
          SearchIndexRow
        >,
      ),
      SearchIndexRow,
      PrefetchHooks Function()
    >;
typedef $$SnippetsTableCreateCompanionBuilder =
    SnippetsCompanion Function({
      required String id,
      required String name,
      required String template,
      Value<bool> starter,
      required DateTime updatedAt,
      Value<String?> hostId,
      Value<String?> tag,
      Value<bool> startup,
      Value<int> rowid,
    });
typedef $$SnippetsTableUpdateCompanionBuilder =
    SnippetsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String> template,
      Value<bool> starter,
      Value<DateTime> updatedAt,
      Value<String?> hostId,
      Value<String?> tag,
      Value<bool> startup,
      Value<int> rowid,
    });

class $$SnippetsTableFilterComposer
    extends Composer<_$KelolaDatabase, $SnippetsTable> {
  $$SnippetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get starter => $composableBuilder(
    column: $table.starter,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get startup => $composableBuilder(
    column: $table.startup,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SnippetsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $SnippetsTable> {
  $$SnippetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get template => $composableBuilder(
    column: $table.template,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get starter => $composableBuilder(
    column: $table.starter,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get startup => $composableBuilder(
    column: $table.startup,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SnippetsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $SnippetsTable> {
  $$SnippetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get template =>
      $composableBuilder(column: $table.template, builder: (column) => column);

  GeneratedColumn<bool> get starter =>
      $composableBuilder(column: $table.starter, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);

  GeneratedColumn<bool> get startup =>
      $composableBuilder(column: $table.startup, builder: (column) => column);
}

class $$SnippetsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $SnippetsTable,
          SnippetRow,
          $$SnippetsTableFilterComposer,
          $$SnippetsTableOrderingComposer,
          $$SnippetsTableAnnotationComposer,
          $$SnippetsTableCreateCompanionBuilder,
          $$SnippetsTableUpdateCompanionBuilder,
          (
            SnippetRow,
            BaseReferences<_$KelolaDatabase, $SnippetsTable, SnippetRow>,
          ),
          SnippetRow,
          PrefetchHooks Function()
        > {
  $$SnippetsTableTableManager(_$KelolaDatabase db, $SnippetsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SnippetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SnippetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SnippetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> template = const Value.absent(),
                Value<bool> starter = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<String?> hostId = const Value.absent(),
                Value<String?> tag = const Value.absent(),
                Value<bool> startup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SnippetsCompanion(
                id: id,
                name: name,
                template: template,
                starter: starter,
                updatedAt: updatedAt,
                hostId: hostId,
                tag: tag,
                startup: startup,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String template,
                Value<bool> starter = const Value.absent(),
                required DateTime updatedAt,
                Value<String?> hostId = const Value.absent(),
                Value<String?> tag = const Value.absent(),
                Value<bool> startup = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SnippetsCompanion.insert(
                id: id,
                name: name,
                template: template,
                starter: starter,
                updatedAt: updatedAt,
                hostId: hostId,
                tag: tag,
                startup: startup,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SnippetsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $SnippetsTable,
      SnippetRow,
      $$SnippetsTableFilterComposer,
      $$SnippetsTableOrderingComposer,
      $$SnippetsTableAnnotationComposer,
      $$SnippetsTableCreateCompanionBuilder,
      $$SnippetsTableUpdateCompanionBuilder,
      (
        SnippetRow,
        BaseReferences<_$KelolaDatabase, $SnippetsTable, SnippetRow>,
      ),
      SnippetRow,
      PrefetchHooks Function()
    >;
typedef $$HostTagsTableCreateCompanionBuilder =
    HostTagsCompanion Function({
      required String hostId,
      required String tag,
      Value<int> rowid,
    });
typedef $$HostTagsTableUpdateCompanionBuilder =
    HostTagsCompanion Function({
      Value<String> hostId,
      Value<String> tag,
      Value<int> rowid,
    });

class $$HostTagsTableFilterComposer
    extends Composer<_$KelolaDatabase, $HostTagsTable> {
  $$HostTagsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HostTagsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $HostTagsTable> {
  $$HostTagsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get tag => $composableBuilder(
    column: $table.tag,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HostTagsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $HostTagsTable> {
  $$HostTagsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get tag =>
      $composableBuilder(column: $table.tag, builder: (column) => column);
}

class $$HostTagsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $HostTagsTable,
          HostTagRow,
          $$HostTagsTableFilterComposer,
          $$HostTagsTableOrderingComposer,
          $$HostTagsTableAnnotationComposer,
          $$HostTagsTableCreateCompanionBuilder,
          $$HostTagsTableUpdateCompanionBuilder,
          (
            HostTagRow,
            BaseReferences<_$KelolaDatabase, $HostTagsTable, HostTagRow>,
          ),
          HostTagRow,
          PrefetchHooks Function()
        > {
  $$HostTagsTableTableManager(_$KelolaDatabase db, $HostTagsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HostTagsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HostTagsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HostTagsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> tag = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostTagsCompanion(hostId: hostId, tag: tag, rowid: rowid),
          createCompanionCallback:
              ({
                required String hostId,
                required String tag,
                Value<int> rowid = const Value.absent(),
              }) => HostTagsCompanion.insert(
                hostId: hostId,
                tag: tag,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HostTagsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $HostTagsTable,
      HostTagRow,
      $$HostTagsTableFilterComposer,
      $$HostTagsTableOrderingComposer,
      $$HostTagsTableAnnotationComposer,
      $$HostTagsTableCreateCompanionBuilder,
      $$HostTagsTableUpdateCompanionBuilder,
      (
        HostTagRow,
        BaseReferences<_$KelolaDatabase, $HostTagsTable, HostTagRow>,
      ),
      HostTagRow,
      PrefetchHooks Function()
    >;
typedef $$FleetCacheTableCreateCompanionBuilder =
    FleetCacheCompanion Function({
      required String hostId,
      required bool reachable,
      required double load1,
      required int diskRootPercent,
      required int failedUnitCount,
      required int pendingUpdates,
      required DateTime fetchedAt,
      Value<int?> nprocCores,
      Value<int> memPercent,
      Value<String> highDiskJson,
      Value<int> securityUpdates,
      Value<int> containersDown,
      Value<int> containersUnhealthy,
      Value<int> uptimeSeconds,
      Value<bool> rebootRequired,
      Value<String> k8sJson,
      Value<int> rowid,
    });
typedef $$FleetCacheTableUpdateCompanionBuilder =
    FleetCacheCompanion Function({
      Value<String> hostId,
      Value<bool> reachable,
      Value<double> load1,
      Value<int> diskRootPercent,
      Value<int> failedUnitCount,
      Value<int> pendingUpdates,
      Value<DateTime> fetchedAt,
      Value<int?> nprocCores,
      Value<int> memPercent,
      Value<String> highDiskJson,
      Value<int> securityUpdates,
      Value<int> containersDown,
      Value<int> containersUnhealthy,
      Value<int> uptimeSeconds,
      Value<bool> rebootRequired,
      Value<String> k8sJson,
      Value<int> rowid,
    });

class $$FleetCacheTableFilterComposer
    extends Composer<_$KelolaDatabase, $FleetCacheTable> {
  $$FleetCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get reachable => $composableBuilder(
    column: $table.reachable,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get load1 => $composableBuilder(
    column: $table.load1,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pendingUpdates => $composableBuilder(
    column: $table.pendingUpdates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nprocCores => $composableBuilder(
    column: $table.nprocCores,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get memPercent => $composableBuilder(
    column: $table.memPercent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get highDiskJson => $composableBuilder(
    column: $table.highDiskJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get securityUpdates => $composableBuilder(
    column: $table.securityUpdates,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get containersDown => $composableBuilder(
    column: $table.containersDown,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get containersUnhealthy => $composableBuilder(
    column: $table.containersUnhealthy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get uptimeSeconds => $composableBuilder(
    column: $table.uptimeSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get rebootRequired => $composableBuilder(
    column: $table.rebootRequired,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get k8sJson => $composableBuilder(
    column: $table.k8sJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FleetCacheTableOrderingComposer
    extends Composer<_$KelolaDatabase, $FleetCacheTable> {
  $$FleetCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get reachable => $composableBuilder(
    column: $table.reachable,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get load1 => $composableBuilder(
    column: $table.load1,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pendingUpdates => $composableBuilder(
    column: $table.pendingUpdates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nprocCores => $composableBuilder(
    column: $table.nprocCores,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get memPercent => $composableBuilder(
    column: $table.memPercent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get highDiskJson => $composableBuilder(
    column: $table.highDiskJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get securityUpdates => $composableBuilder(
    column: $table.securityUpdates,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get containersDown => $composableBuilder(
    column: $table.containersDown,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get containersUnhealthy => $composableBuilder(
    column: $table.containersUnhealthy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get uptimeSeconds => $composableBuilder(
    column: $table.uptimeSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get rebootRequired => $composableBuilder(
    column: $table.rebootRequired,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get k8sJson => $composableBuilder(
    column: $table.k8sJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FleetCacheTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $FleetCacheTable> {
  $$FleetCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<bool> get reachable =>
      $composableBuilder(column: $table.reachable, builder: (column) => column);

  GeneratedColumn<double> get load1 =>
      $composableBuilder(column: $table.load1, builder: (column) => column);

  GeneratedColumn<int> get diskRootPercent => $composableBuilder(
    column: $table.diskRootPercent,
    builder: (column) => column,
  );

  GeneratedColumn<int> get failedUnitCount => $composableBuilder(
    column: $table.failedUnitCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pendingUpdates => $composableBuilder(
    column: $table.pendingUpdates,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);

  GeneratedColumn<int> get nprocCores => $composableBuilder(
    column: $table.nprocCores,
    builder: (column) => column,
  );

  GeneratedColumn<int> get memPercent => $composableBuilder(
    column: $table.memPercent,
    builder: (column) => column,
  );

  GeneratedColumn<String> get highDiskJson => $composableBuilder(
    column: $table.highDiskJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get securityUpdates => $composableBuilder(
    column: $table.securityUpdates,
    builder: (column) => column,
  );

  GeneratedColumn<int> get containersDown => $composableBuilder(
    column: $table.containersDown,
    builder: (column) => column,
  );

  GeneratedColumn<int> get containersUnhealthy => $composableBuilder(
    column: $table.containersUnhealthy,
    builder: (column) => column,
  );

  GeneratedColumn<int> get uptimeSeconds => $composableBuilder(
    column: $table.uptimeSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get rebootRequired => $composableBuilder(
    column: $table.rebootRequired,
    builder: (column) => column,
  );

  GeneratedColumn<String> get k8sJson =>
      $composableBuilder(column: $table.k8sJson, builder: (column) => column);
}

class $$FleetCacheTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $FleetCacheTable,
          FleetCacheRow,
          $$FleetCacheTableFilterComposer,
          $$FleetCacheTableOrderingComposer,
          $$FleetCacheTableAnnotationComposer,
          $$FleetCacheTableCreateCompanionBuilder,
          $$FleetCacheTableUpdateCompanionBuilder,
          (
            FleetCacheRow,
            BaseReferences<_$KelolaDatabase, $FleetCacheTable, FleetCacheRow>,
          ),
          FleetCacheRow,
          PrefetchHooks Function()
        > {
  $$FleetCacheTableTableManager(_$KelolaDatabase db, $FleetCacheTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FleetCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FleetCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FleetCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<bool> reachable = const Value.absent(),
                Value<double> load1 = const Value.absent(),
                Value<int> diskRootPercent = const Value.absent(),
                Value<int> failedUnitCount = const Value.absent(),
                Value<int> pendingUpdates = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int?> nprocCores = const Value.absent(),
                Value<int> memPercent = const Value.absent(),
                Value<String> highDiskJson = const Value.absent(),
                Value<int> securityUpdates = const Value.absent(),
                Value<int> containersDown = const Value.absent(),
                Value<int> containersUnhealthy = const Value.absent(),
                Value<int> uptimeSeconds = const Value.absent(),
                Value<bool> rebootRequired = const Value.absent(),
                Value<String> k8sJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FleetCacheCompanion(
                hostId: hostId,
                reachable: reachable,
                load1: load1,
                diskRootPercent: diskRootPercent,
                failedUnitCount: failedUnitCount,
                pendingUpdates: pendingUpdates,
                fetchedAt: fetchedAt,
                nprocCores: nprocCores,
                memPercent: memPercent,
                highDiskJson: highDiskJson,
                securityUpdates: securityUpdates,
                containersDown: containersDown,
                containersUnhealthy: containersUnhealthy,
                uptimeSeconds: uptimeSeconds,
                rebootRequired: rebootRequired,
                k8sJson: k8sJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required bool reachable,
                required double load1,
                required int diskRootPercent,
                required int failedUnitCount,
                required int pendingUpdates,
                required DateTime fetchedAt,
                Value<int?> nprocCores = const Value.absent(),
                Value<int> memPercent = const Value.absent(),
                Value<String> highDiskJson = const Value.absent(),
                Value<int> securityUpdates = const Value.absent(),
                Value<int> containersDown = const Value.absent(),
                Value<int> containersUnhealthy = const Value.absent(),
                Value<int> uptimeSeconds = const Value.absent(),
                Value<bool> rebootRequired = const Value.absent(),
                Value<String> k8sJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FleetCacheCompanion.insert(
                hostId: hostId,
                reachable: reachable,
                load1: load1,
                diskRootPercent: diskRootPercent,
                failedUnitCount: failedUnitCount,
                pendingUpdates: pendingUpdates,
                fetchedAt: fetchedAt,
                nprocCores: nprocCores,
                memPercent: memPercent,
                highDiskJson: highDiskJson,
                securityUpdates: securityUpdates,
                containersDown: containersDown,
                containersUnhealthy: containersUnhealthy,
                uptimeSeconds: uptimeSeconds,
                rebootRequired: rebootRequired,
                k8sJson: k8sJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FleetCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $FleetCacheTable,
      FleetCacheRow,
      $$FleetCacheTableFilterComposer,
      $$FleetCacheTableOrderingComposer,
      $$FleetCacheTableAnnotationComposer,
      $$FleetCacheTableCreateCompanionBuilder,
      $$FleetCacheTableUpdateCompanionBuilder,
      (
        FleetCacheRow,
        BaseReferences<_$KelolaDatabase, $FleetCacheTable, FleetCacheRow>,
      ),
      FleetCacheRow,
      PrefetchHooks Function()
    >;
typedef $$TunnelTargetsTableCreateCompanionBuilder =
    TunnelTargetsCompanion Function({
      required String id,
      required String hostId,
      required String label,
      required String remoteHost,
      required int remotePort,
      required String scheme,
      Value<String> path,
      Value<String> kind,
      Value<int> rowid,
    });
typedef $$TunnelTargetsTableUpdateCompanionBuilder =
    TunnelTargetsCompanion Function({
      Value<String> id,
      Value<String> hostId,
      Value<String> label,
      Value<String> remoteHost,
      Value<int> remotePort,
      Value<String> scheme,
      Value<String> path,
      Value<String> kind,
      Value<int> rowid,
    });

class $$TunnelTargetsTableFilterComposer
    extends Composer<_$KelolaDatabase, $TunnelTargetsTable> {
  $$TunnelTargetsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get remoteHost => $composableBuilder(
    column: $table.remoteHost,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get remotePort => $composableBuilder(
    column: $table.remotePort,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );
}

class $$TunnelTargetsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $TunnelTargetsTable> {
  $$TunnelTargetsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get remoteHost => $composableBuilder(
    column: $table.remoteHost,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get remotePort => $composableBuilder(
    column: $table.remotePort,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheme => $composableBuilder(
    column: $table.scheme,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$TunnelTargetsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $TunnelTargetsTable> {
  $$TunnelTargetsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get remoteHost => $composableBuilder(
    column: $table.remoteHost,
    builder: (column) => column,
  );

  GeneratedColumn<int> get remotePort => $composableBuilder(
    column: $table.remotePort,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheme =>
      $composableBuilder(column: $table.scheme, builder: (column) => column);

  GeneratedColumn<String> get path =>
      $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);
}

class $$TunnelTargetsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $TunnelTargetsTable,
          TunnelTargetRow,
          $$TunnelTargetsTableFilterComposer,
          $$TunnelTargetsTableOrderingComposer,
          $$TunnelTargetsTableAnnotationComposer,
          $$TunnelTargetsTableCreateCompanionBuilder,
          $$TunnelTargetsTableUpdateCompanionBuilder,
          (
            TunnelTargetRow,
            BaseReferences<
              _$KelolaDatabase,
              $TunnelTargetsTable,
              TunnelTargetRow
            >,
          ),
          TunnelTargetRow,
          PrefetchHooks Function()
        > {
  $$TunnelTargetsTableTableManager(
    _$KelolaDatabase db,
    $TunnelTargetsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$TunnelTargetsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$TunnelTargetsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TunnelTargetsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> remoteHost = const Value.absent(),
                Value<int> remotePort = const Value.absent(),
                Value<String> scheme = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TunnelTargetsCompanion(
                id: id,
                hostId: hostId,
                label: label,
                remoteHost: remoteHost,
                remotePort: remotePort,
                scheme: scheme,
                path: path,
                kind: kind,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hostId,
                required String label,
                required String remoteHost,
                required int remotePort,
                required String scheme,
                Value<String> path = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TunnelTargetsCompanion.insert(
                id: id,
                hostId: hostId,
                label: label,
                remoteHost: remoteHost,
                remotePort: remotePort,
                scheme: scheme,
                path: path,
                kind: kind,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TunnelTargetsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $TunnelTargetsTable,
      TunnelTargetRow,
      $$TunnelTargetsTableFilterComposer,
      $$TunnelTargetsTableOrderingComposer,
      $$TunnelTargetsTableAnnotationComposer,
      $$TunnelTargetsTableCreateCompanionBuilder,
      $$TunnelTargetsTableUpdateCompanionBuilder,
      (
        TunnelTargetRow,
        BaseReferences<_$KelolaDatabase, $TunnelTargetsTable, TunnelTargetRow>,
      ),
      TunnelTargetRow,
      PrefetchHooks Function()
    >;
typedef $$CommandHistoryTableCreateCompanionBuilder =
    CommandHistoryCompanion Function({
      required String hostId,
      required String command,
      required DateTime usedAt,
      Value<int> rowid,
    });
typedef $$CommandHistoryTableUpdateCompanionBuilder =
    CommandHistoryCompanion Function({
      Value<String> hostId,
      Value<String> command,
      Value<DateTime> usedAt,
      Value<int> rowid,
    });

class $$CommandHistoryTableFilterComposer
    extends Composer<_$KelolaDatabase, $CommandHistoryTable> {
  $$CommandHistoryTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CommandHistoryTableOrderingComposer
    extends Composer<_$KelolaDatabase, $CommandHistoryTable> {
  $$CommandHistoryTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get usedAt => $composableBuilder(
    column: $table.usedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CommandHistoryTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $CommandHistoryTable> {
  $$CommandHistoryTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get command =>
      $composableBuilder(column: $table.command, builder: (column) => column);

  GeneratedColumn<DateTime> get usedAt =>
      $composableBuilder(column: $table.usedAt, builder: (column) => column);
}

class $$CommandHistoryTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $CommandHistoryTable,
          CommandHistoryRow,
          $$CommandHistoryTableFilterComposer,
          $$CommandHistoryTableOrderingComposer,
          $$CommandHistoryTableAnnotationComposer,
          $$CommandHistoryTableCreateCompanionBuilder,
          $$CommandHistoryTableUpdateCompanionBuilder,
          (
            CommandHistoryRow,
            BaseReferences<
              _$KelolaDatabase,
              $CommandHistoryTable,
              CommandHistoryRow
            >,
          ),
          CommandHistoryRow,
          PrefetchHooks Function()
        > {
  $$CommandHistoryTableTableManager(
    _$KelolaDatabase db,
    $CommandHistoryTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CommandHistoryTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CommandHistoryTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CommandHistoryTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> command = const Value.absent(),
                Value<DateTime> usedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CommandHistoryCompanion(
                hostId: hostId,
                command: command,
                usedAt: usedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String command,
                required DateTime usedAt,
                Value<int> rowid = const Value.absent(),
              }) => CommandHistoryCompanion.insert(
                hostId: hostId,
                command: command,
                usedAt: usedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CommandHistoryTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $CommandHistoryTable,
      CommandHistoryRow,
      $$CommandHistoryTableFilterComposer,
      $$CommandHistoryTableOrderingComposer,
      $$CommandHistoryTableAnnotationComposer,
      $$CommandHistoryTableCreateCompanionBuilder,
      $$CommandHistoryTableUpdateCompanionBuilder,
      (
        CommandHistoryRow,
        BaseReferences<
          _$KelolaDatabase,
          $CommandHistoryTable,
          CommandHistoryRow
        >,
      ),
      CommandHistoryRow,
      PrefetchHooks Function()
    >;
typedef $$SessionLogsTableCreateCompanionBuilder =
    SessionLogsCompanion Function({
      required String id,
      required String hostId,
      Value<String> kind,
      required String title,
      required String body,
      required DateTime createdAt,
      Value<bool> bookmarked,
      Value<int> rowid,
    });
typedef $$SessionLogsTableUpdateCompanionBuilder =
    SessionLogsCompanion Function({
      Value<String> id,
      Value<String> hostId,
      Value<String> kind,
      Value<String> title,
      Value<String> body,
      Value<DateTime> createdAt,
      Value<bool> bookmarked,
      Value<int> rowid,
    });

class $$SessionLogsTableFilterComposer
    extends Composer<_$KelolaDatabase, $SessionLogsTable> {
  $$SessionLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionLogsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $SessionLogsTable> {
  $$SessionLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get body => $composableBuilder(
    column: $table.body,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionLogsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $SessionLogsTable> {
  $$SessionLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get body =>
      $composableBuilder(column: $table.body, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get bookmarked => $composableBuilder(
    column: $table.bookmarked,
    builder: (column) => column,
  );
}

class $$SessionLogsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $SessionLogsTable,
          SessionLogRow,
          $$SessionLogsTableFilterComposer,
          $$SessionLogsTableOrderingComposer,
          $$SessionLogsTableAnnotationComposer,
          $$SessionLogsTableCreateCompanionBuilder,
          $$SessionLogsTableUpdateCompanionBuilder,
          (
            SessionLogRow,
            BaseReferences<_$KelolaDatabase, $SessionLogsTable, SessionLogRow>,
          ),
          SessionLogRow,
          PrefetchHooks Function()
        > {
  $$SessionLogsTableTableManager(_$KelolaDatabase db, $SessionLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> body = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<bool> bookmarked = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionLogsCompanion(
                id: id,
                hostId: hostId,
                kind: kind,
                title: title,
                body: body,
                createdAt: createdAt,
                bookmarked: bookmarked,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hostId,
                Value<String> kind = const Value.absent(),
                required String title,
                required String body,
                required DateTime createdAt,
                Value<bool> bookmarked = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionLogsCompanion.insert(
                id: id,
                hostId: hostId,
                kind: kind,
                title: title,
                body: body,
                createdAt: createdAt,
                bookmarked: bookmarked,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $SessionLogsTable,
      SessionLogRow,
      $$SessionLogsTableFilterComposer,
      $$SessionLogsTableOrderingComposer,
      $$SessionLogsTableAnnotationComposer,
      $$SessionLogsTableCreateCompanionBuilder,
      $$SessionLogsTableUpdateCompanionBuilder,
      (
        SessionLogRow,
        BaseReferences<_$KelolaDatabase, $SessionLogsTable, SessionLogRow>,
      ),
      SessionLogRow,
      PrefetchHooks Function()
    >;
typedef $$JournalBookmarksTableCreateCompanionBuilder =
    JournalBookmarksCompanion Function({
      required String id,
      required String hostId,
      required String label,
      Value<String?> unit,
      Value<String> query,
      Value<String> scope,
      Value<int?> priority,
      Value<bool> lastHour,
      required DateTime createdAt,
      Value<int> rowid,
    });
typedef $$JournalBookmarksTableUpdateCompanionBuilder =
    JournalBookmarksCompanion Function({
      Value<String> id,
      Value<String> hostId,
      Value<String> label,
      Value<String?> unit,
      Value<String> query,
      Value<String> scope,
      Value<int?> priority,
      Value<bool> lastHour,
      Value<DateTime> createdAt,
      Value<int> rowid,
    });

class $$JournalBookmarksTableFilterComposer
    extends Composer<_$KelolaDatabase, $JournalBookmarksTable> {
  $$JournalBookmarksTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get lastHour => $composableBuilder(
    column: $table.lastHour,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$JournalBookmarksTableOrderingComposer
    extends Composer<_$KelolaDatabase, $JournalBookmarksTable> {
  $$JournalBookmarksTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get unit => $composableBuilder(
    column: $table.unit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get query => $composableBuilder(
    column: $table.query,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get lastHour => $composableBuilder(
    column: $table.lastHour,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$JournalBookmarksTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $JournalBookmarksTable> {
  $$JournalBookmarksTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get label =>
      $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get unit =>
      $composableBuilder(column: $table.unit, builder: (column) => column);

  GeneratedColumn<String> get query =>
      $composableBuilder(column: $table.query, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<int> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumn<bool> get lastHour =>
      $composableBuilder(column: $table.lastHour, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$JournalBookmarksTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $JournalBookmarksTable,
          JournalBookmarkRow,
          $$JournalBookmarksTableFilterComposer,
          $$JournalBookmarksTableOrderingComposer,
          $$JournalBookmarksTableAnnotationComposer,
          $$JournalBookmarksTableCreateCompanionBuilder,
          $$JournalBookmarksTableUpdateCompanionBuilder,
          (
            JournalBookmarkRow,
            BaseReferences<
              _$KelolaDatabase,
              $JournalBookmarksTable,
              JournalBookmarkRow
            >,
          ),
          JournalBookmarkRow,
          PrefetchHooks Function()
        > {
  $$JournalBookmarksTableTableManager(
    _$KelolaDatabase db,
    $JournalBookmarksTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$JournalBookmarksTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$JournalBookmarksTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$JournalBookmarksTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String?> unit = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int?> priority = const Value.absent(),
                Value<bool> lastHour = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => JournalBookmarksCompanion(
                id: id,
                hostId: hostId,
                label: label,
                unit: unit,
                query: query,
                scope: scope,
                priority: priority,
                lastHour: lastHour,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hostId,
                required String label,
                Value<String?> unit = const Value.absent(),
                Value<String> query = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<int?> priority = const Value.absent(),
                Value<bool> lastHour = const Value.absent(),
                required DateTime createdAt,
                Value<int> rowid = const Value.absent(),
              }) => JournalBookmarksCompanion.insert(
                id: id,
                hostId: hostId,
                label: label,
                unit: unit,
                query: query,
                scope: scope,
                priority: priority,
                lastHour: lastHour,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$JournalBookmarksTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $JournalBookmarksTable,
      JournalBookmarkRow,
      $$JournalBookmarksTableFilterComposer,
      $$JournalBookmarksTableOrderingComposer,
      $$JournalBookmarksTableAnnotationComposer,
      $$JournalBookmarksTableCreateCompanionBuilder,
      $$JournalBookmarksTableUpdateCompanionBuilder,
      (
        JournalBookmarkRow,
        BaseReferences<
          _$KelolaDatabase,
          $JournalBookmarksTable,
          JournalBookmarkRow
        >,
      ),
      JournalBookmarkRow,
      PrefetchHooks Function()
    >;
typedef $$FleetWatchStateTableCreateCompanionBuilder =
    FleetWatchStateCompanion Function({
      required String hostId,
      required String fingerprint,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$FleetWatchStateTableUpdateCompanionBuilder =
    FleetWatchStateCompanion Function({
      Value<String> hostId,
      Value<String> fingerprint,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$FleetWatchStateTableFilterComposer
    extends Composer<_$KelolaDatabase, $FleetWatchStateTable> {
  $$FleetWatchStateTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$FleetWatchStateTableOrderingComposer
    extends Composer<_$KelolaDatabase, $FleetWatchStateTable> {
  $$FleetWatchStateTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$FleetWatchStateTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $FleetWatchStateTable> {
  $$FleetWatchStateTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get fingerprint => $composableBuilder(
    column: $table.fingerprint,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$FleetWatchStateTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $FleetWatchStateTable,
          FleetWatchStateRow,
          $$FleetWatchStateTableFilterComposer,
          $$FleetWatchStateTableOrderingComposer,
          $$FleetWatchStateTableAnnotationComposer,
          $$FleetWatchStateTableCreateCompanionBuilder,
          $$FleetWatchStateTableUpdateCompanionBuilder,
          (
            FleetWatchStateRow,
            BaseReferences<
              _$KelolaDatabase,
              $FleetWatchStateTable,
              FleetWatchStateRow
            >,
          ),
          FleetWatchStateRow,
          PrefetchHooks Function()
        > {
  $$FleetWatchStateTableTableManager(
    _$KelolaDatabase db,
    $FleetWatchStateTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FleetWatchStateTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FleetWatchStateTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FleetWatchStateTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> fingerprint = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => FleetWatchStateCompanion(
                hostId: hostId,
                fingerprint: fingerprint,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String fingerprint,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => FleetWatchStateCompanion.insert(
                hostId: hostId,
                fingerprint: fingerprint,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$FleetWatchStateTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $FleetWatchStateTable,
      FleetWatchStateRow,
      $$FleetWatchStateTableFilterComposer,
      $$FleetWatchStateTableOrderingComposer,
      $$FleetWatchStateTableAnnotationComposer,
      $$FleetWatchStateTableCreateCompanionBuilder,
      $$FleetWatchStateTableUpdateCompanionBuilder,
      (
        FleetWatchStateRow,
        BaseReferences<
          _$KelolaDatabase,
          $FleetWatchStateTable,
          FleetWatchStateRow
        >,
      ),
      FleetWatchStateRow,
      PrefetchHooks Function()
    >;
typedef $$VaultTombstonesTableCreateCompanionBuilder =
    VaultTombstonesCompanion Function({
      required String id,
      required String kind,
      required DateTime deletedAt,
      required String deviceId,
      Value<int> rowid,
    });
typedef $$VaultTombstonesTableUpdateCompanionBuilder =
    VaultTombstonesCompanion Function({
      Value<String> id,
      Value<String> kind,
      Value<DateTime> deletedAt,
      Value<String> deviceId,
      Value<int> rowid,
    });

class $$VaultTombstonesTableFilterComposer
    extends Composer<_$KelolaDatabase, $VaultTombstonesTable> {
  $$VaultTombstonesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnFilters(column),
  );
}

class $$VaultTombstonesTableOrderingComposer
    extends Composer<_$KelolaDatabase, $VaultTombstonesTable> {
  $$VaultTombstonesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get deviceId => $composableBuilder(
    column: $table.deviceId,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$VaultTombstonesTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $VaultTombstonesTable> {
  $$VaultTombstonesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<DateTime> get deletedAt =>
      $composableBuilder(column: $table.deletedAt, builder: (column) => column);

  GeneratedColumn<String> get deviceId =>
      $composableBuilder(column: $table.deviceId, builder: (column) => column);
}

class $$VaultTombstonesTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $VaultTombstonesTable,
          VaultTombstoneRow,
          $$VaultTombstonesTableFilterComposer,
          $$VaultTombstonesTableOrderingComposer,
          $$VaultTombstonesTableAnnotationComposer,
          $$VaultTombstonesTableCreateCompanionBuilder,
          $$VaultTombstonesTableUpdateCompanionBuilder,
          (
            VaultTombstoneRow,
            BaseReferences<
              _$KelolaDatabase,
              $VaultTombstonesTable,
              VaultTombstoneRow
            >,
          ),
          VaultTombstoneRow,
          PrefetchHooks Function()
        > {
  $$VaultTombstonesTableTableManager(
    _$KelolaDatabase db,
    $VaultTombstonesTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VaultTombstonesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VaultTombstonesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VaultTombstonesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<DateTime> deletedAt = const Value.absent(),
                Value<String> deviceId = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VaultTombstonesCompanion(
                id: id,
                kind: kind,
                deletedAt: deletedAt,
                deviceId: deviceId,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String kind,
                required DateTime deletedAt,
                required String deviceId,
                Value<int> rowid = const Value.absent(),
              }) => VaultTombstonesCompanion.insert(
                id: id,
                kind: kind,
                deletedAt: deletedAt,
                deviceId: deviceId,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VaultTombstonesTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $VaultTombstonesTable,
      VaultTombstoneRow,
      $$VaultTombstonesTableFilterComposer,
      $$VaultTombstonesTableOrderingComposer,
      $$VaultTombstonesTableAnnotationComposer,
      $$VaultTombstonesTableCreateCompanionBuilder,
      $$VaultTombstonesTableUpdateCompanionBuilder,
      (
        VaultTombstoneRow,
        BaseReferences<
          _$KelolaDatabase,
          $VaultTombstonesTable,
          VaultTombstoneRow
        >,
      ),
      VaultTombstoneRow,
      PrefetchHooks Function()
    >;
typedef $$EnvVarsTableCreateCompanionBuilder =
    EnvVarsCompanion Function({
      required String id,
      required String scope,
      required String scopeId,
      required String name,
      required String value,
      required DateTime updatedAt,
      Value<int> rowid,
    });
typedef $$EnvVarsTableUpdateCompanionBuilder =
    EnvVarsCompanion Function({
      Value<String> id,
      Value<String> scope,
      Value<String> scopeId,
      Value<String> name,
      Value<String> value,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

class $$EnvVarsTableFilterComposer
    extends Composer<_$KelolaDatabase, $EnvVarsTable> {
  $$EnvVarsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$EnvVarsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $EnvVarsTable> {
  $$EnvVarsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scopeId => $composableBuilder(
    column: $table.scopeId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get value => $composableBuilder(
    column: $table.value,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$EnvVarsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $EnvVarsTable> {
  $$EnvVarsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get scopeId =>
      $composableBuilder(column: $table.scopeId, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$EnvVarsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $EnvVarsTable,
          EnvVarRow,
          $$EnvVarsTableFilterComposer,
          $$EnvVarsTableOrderingComposer,
          $$EnvVarsTableAnnotationComposer,
          $$EnvVarsTableCreateCompanionBuilder,
          $$EnvVarsTableUpdateCompanionBuilder,
          (
            EnvVarRow,
            BaseReferences<_$KelolaDatabase, $EnvVarsTable, EnvVarRow>,
          ),
          EnvVarRow,
          PrefetchHooks Function()
        > {
  $$EnvVarsTableTableManager(_$KelolaDatabase db, $EnvVarsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$EnvVarsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$EnvVarsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$EnvVarsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> scope = const Value.absent(),
                Value<String> scopeId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> value = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => EnvVarsCompanion(
                id: id,
                scope: scope,
                scopeId: scopeId,
                name: name,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String scope,
                required String scopeId,
                required String name,
                required String value,
                required DateTime updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => EnvVarsCompanion.insert(
                id: id,
                scope: scope,
                scopeId: scopeId,
                name: name,
                value: value,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$EnvVarsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $EnvVarsTable,
      EnvVarRow,
      $$EnvVarsTableFilterComposer,
      $$EnvVarsTableOrderingComposer,
      $$EnvVarsTableAnnotationComposer,
      $$EnvVarsTableCreateCompanionBuilder,
      $$EnvVarsTableUpdateCompanionBuilder,
      (EnvVarRow, BaseReferences<_$KelolaDatabase, $EnvVarsTable, EnvVarRow>),
      EnvVarRow,
      PrefetchHooks Function()
    >;
typedef $$PackageListCacheTableCreateCompanionBuilder =
    PackageListCacheCompanion Function({
      required String hostId,
      required String snapshotJson,
      required DateTime fetchedAt,
      Value<int> rowid,
    });
typedef $$PackageListCacheTableUpdateCompanionBuilder =
    PackageListCacheCompanion Function({
      Value<String> hostId,
      Value<String> snapshotJson,
      Value<DateTime> fetchedAt,
      Value<int> rowid,
    });

class $$PackageListCacheTableFilterComposer
    extends Composer<_$KelolaDatabase, $PackageListCacheTable> {
  $$PackageListCacheTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PackageListCacheTableOrderingComposer
    extends Composer<_$KelolaDatabase, $PackageListCacheTable> {
  $$PackageListCacheTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get fetchedAt => $composableBuilder(
    column: $table.fetchedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PackageListCacheTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $PackageListCacheTable> {
  $$PackageListCacheTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get snapshotJson => $composableBuilder(
    column: $table.snapshotJson,
    builder: (column) => column,
  );

  GeneratedColumn<DateTime> get fetchedAt =>
      $composableBuilder(column: $table.fetchedAt, builder: (column) => column);
}

class $$PackageListCacheTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $PackageListCacheTable,
          PackageListCacheRow,
          $$PackageListCacheTableFilterComposer,
          $$PackageListCacheTableOrderingComposer,
          $$PackageListCacheTableAnnotationComposer,
          $$PackageListCacheTableCreateCompanionBuilder,
          $$PackageListCacheTableUpdateCompanionBuilder,
          (
            PackageListCacheRow,
            BaseReferences<
              _$KelolaDatabase,
              $PackageListCacheTable,
              PackageListCacheRow
            >,
          ),
          PackageListCacheRow,
          PrefetchHooks Function()
        > {
  $$PackageListCacheTableTableManager(
    _$KelolaDatabase db,
    $PackageListCacheTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PackageListCacheTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PackageListCacheTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PackageListCacheTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> snapshotJson = const Value.absent(),
                Value<DateTime> fetchedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PackageListCacheCompanion(
                hostId: hostId,
                snapshotJson: snapshotJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String snapshotJson,
                required DateTime fetchedAt,
                Value<int> rowid = const Value.absent(),
              }) => PackageListCacheCompanion.insert(
                hostId: hostId,
                snapshotJson: snapshotJson,
                fetchedAt: fetchedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PackageListCacheTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $PackageListCacheTable,
      PackageListCacheRow,
      $$PackageListCacheTableFilterComposer,
      $$PackageListCacheTableOrderingComposer,
      $$PackageListCacheTableAnnotationComposer,
      $$PackageListCacheTableCreateCompanionBuilder,
      $$PackageListCacheTableUpdateCompanionBuilder,
      (
        PackageListCacheRow,
        BaseReferences<
          _$KelolaDatabase,
          $PackageListCacheTable,
          PackageListCacheRow
        >,
      ),
      PackageListCacheRow,
      PrefetchHooks Function()
    >;
typedef $$HandoffEventsTableCreateCompanionBuilder =
    HandoffEventsCompanion Function({
      required String id,
      required DateTime timestampUtc,
      required String role,
      required String peerLabel,
      required String peerKeyFp,
      Value<String?> hostId,
      required String action,
      required String result,
      Value<String?> errorExcerpt,
      Value<int> rowid,
    });
typedef $$HandoffEventsTableUpdateCompanionBuilder =
    HandoffEventsCompanion Function({
      Value<String> id,
      Value<DateTime> timestampUtc,
      Value<String> role,
      Value<String> peerLabel,
      Value<String> peerKeyFp,
      Value<String?> hostId,
      Value<String> action,
      Value<String> result,
      Value<String?> errorExcerpt,
      Value<int> rowid,
    });

class $$HandoffEventsTableFilterComposer
    extends Composer<_$KelolaDatabase, $HandoffEventsTable> {
  $$HandoffEventsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerLabel => $composableBuilder(
    column: $table.peerLabel,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get peerKeyFp => $composableBuilder(
    column: $table.peerKeyFp,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get errorExcerpt => $composableBuilder(
    column: $table.errorExcerpt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$HandoffEventsTableOrderingComposer
    extends Composer<_$KelolaDatabase, $HandoffEventsTable> {
  $$HandoffEventsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerLabel => $composableBuilder(
    column: $table.peerLabel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get peerKeyFp => $composableBuilder(
    column: $table.peerKeyFp,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get hostId => $composableBuilder(
    column: $table.hostId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get action => $composableBuilder(
    column: $table.action,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get result => $composableBuilder(
    column: $table.result,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get errorExcerpt => $composableBuilder(
    column: $table.errorExcerpt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HandoffEventsTableAnnotationComposer
    extends Composer<_$KelolaDatabase, $HandoffEventsTable> {
  $$HandoffEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get timestampUtc => $composableBuilder(
    column: $table.timestampUtc,
    builder: (column) => column,
  );

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get peerLabel =>
      $composableBuilder(column: $table.peerLabel, builder: (column) => column);

  GeneratedColumn<String> get peerKeyFp =>
      $composableBuilder(column: $table.peerKeyFp, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get result =>
      $composableBuilder(column: $table.result, builder: (column) => column);

  GeneratedColumn<String> get errorExcerpt => $composableBuilder(
    column: $table.errorExcerpt,
    builder: (column) => column,
  );
}

class $$HandoffEventsTableTableManager
    extends
        RootTableManager<
          _$KelolaDatabase,
          $HandoffEventsTable,
          HandoffEventRow,
          $$HandoffEventsTableFilterComposer,
          $$HandoffEventsTableOrderingComposer,
          $$HandoffEventsTableAnnotationComposer,
          $$HandoffEventsTableCreateCompanionBuilder,
          $$HandoffEventsTableUpdateCompanionBuilder,
          (
            HandoffEventRow,
            BaseReferences<
              _$KelolaDatabase,
              $HandoffEventsTable,
              HandoffEventRow
            >,
          ),
          HandoffEventRow,
          PrefetchHooks Function()
        > {
  $$HandoffEventsTableTableManager(
    _$KelolaDatabase db,
    $HandoffEventsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$HandoffEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$HandoffEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$HandoffEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> timestampUtc = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> peerLabel = const Value.absent(),
                Value<String> peerKeyFp = const Value.absent(),
                Value<String?> hostId = const Value.absent(),
                Value<String> action = const Value.absent(),
                Value<String> result = const Value.absent(),
                Value<String?> errorExcerpt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HandoffEventsCompanion(
                id: id,
                timestampUtc: timestampUtc,
                role: role,
                peerLabel: peerLabel,
                peerKeyFp: peerKeyFp,
                hostId: hostId,
                action: action,
                result: result,
                errorExcerpt: errorExcerpt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime timestampUtc,
                required String role,
                required String peerLabel,
                required String peerKeyFp,
                Value<String?> hostId = const Value.absent(),
                required String action,
                required String result,
                Value<String?> errorExcerpt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HandoffEventsCompanion.insert(
                id: id,
                timestampUtc: timestampUtc,
                role: role,
                peerLabel: peerLabel,
                peerKeyFp: peerKeyFp,
                hostId: hostId,
                action: action,
                result: result,
                errorExcerpt: errorExcerpt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HandoffEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$KelolaDatabase,
      $HandoffEventsTable,
      HandoffEventRow,
      $$HandoffEventsTableFilterComposer,
      $$HandoffEventsTableOrderingComposer,
      $$HandoffEventsTableAnnotationComposer,
      $$HandoffEventsTableCreateCompanionBuilder,
      $$HandoffEventsTableUpdateCompanionBuilder,
      (
        HandoffEventRow,
        BaseReferences<_$KelolaDatabase, $HandoffEventsTable, HandoffEventRow>,
      ),
      HandoffEventRow,
      PrefetchHooks Function()
    >;

class $KelolaDatabaseManager {
  final _$KelolaDatabase _db;
  $KelolaDatabaseManager(this._db);
  $$HostsTableTableManager get hosts =>
      $$HostsTableTableManager(_db, _db.hosts);
  $$HostKeysTableTableManager get hostKeys =>
      $$HostKeysTableTableManager(_db, _db.hostKeys);
  $$CachedFactsTableTableManager get cachedFacts =>
      $$CachedFactsTableTableManager(_db, _db.cachedFacts);
  $$RecentsTableTableManager get recents =>
      $$RecentsTableTableManager(_db, _db.recents);
  $$PinsTableTableManager get pins => $$PinsTableTableManager(_db, _db.pins);
  $$AuditRecordsTableTableManager get auditRecords =>
      $$AuditRecordsTableTableManager(_db, _db.auditRecords);
  $$AppSettingsTableTableManager get appSettings =>
      $$AppSettingsTableTableManager(_db, _db.appSettings);
  $$SearchIndexCacheTableTableManager get searchIndexCache =>
      $$SearchIndexCacheTableTableManager(_db, _db.searchIndexCache);
  $$SnippetsTableTableManager get snippets =>
      $$SnippetsTableTableManager(_db, _db.snippets);
  $$HostTagsTableTableManager get hostTags =>
      $$HostTagsTableTableManager(_db, _db.hostTags);
  $$FleetCacheTableTableManager get fleetCache =>
      $$FleetCacheTableTableManager(_db, _db.fleetCache);
  $$TunnelTargetsTableTableManager get tunnelTargets =>
      $$TunnelTargetsTableTableManager(_db, _db.tunnelTargets);
  $$CommandHistoryTableTableManager get commandHistory =>
      $$CommandHistoryTableTableManager(_db, _db.commandHistory);
  $$SessionLogsTableTableManager get sessionLogs =>
      $$SessionLogsTableTableManager(_db, _db.sessionLogs);
  $$JournalBookmarksTableTableManager get journalBookmarks =>
      $$JournalBookmarksTableTableManager(_db, _db.journalBookmarks);
  $$FleetWatchStateTableTableManager get fleetWatchState =>
      $$FleetWatchStateTableTableManager(_db, _db.fleetWatchState);
  $$VaultTombstonesTableTableManager get vaultTombstones =>
      $$VaultTombstonesTableTableManager(_db, _db.vaultTombstones);
  $$EnvVarsTableTableManager get envVars =>
      $$EnvVarsTableTableManager(_db, _db.envVars);
  $$PackageListCacheTableTableManager get packageListCache =>
      $$PackageListCacheTableTableManager(_db, _db.packageListCache);
  $$HandoffEventsTableTableManager get handoffEvents =>
      $$HandoffEventsTableTableManager(_db, _db.handoffEvents);
}
