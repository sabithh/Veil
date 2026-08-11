// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'local_db.dart';

// ignore_for_file: type=lint
class $FriendConfigsTable extends FriendConfigs
    with TableInfo<$FriendConfigsTable, StoredFriend> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $FriendConfigsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _friendIdMeta =
      const VerificationMeta('friendId');
  @override
  late final GeneratedColumn<String> friendId = GeneratedColumn<String>(
      'friend_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _friendUsernameMeta =
      const VerificationMeta('friendUsername');
  @override
  late final GeneratedColumn<String> friendUsername = GeneratedColumn<String>(
      'friend_username', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _friendPublicKeyMeta =
      const VerificationMeta('friendPublicKey');
  @override
  late final GeneratedColumn<String> friendPublicKey = GeneratedColumn<String>(
      'friend_public_key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _primaryFrequencyMeta =
      const VerificationMeta('primaryFrequency');
  @override
  late final GeneratedColumn<double> primaryFrequency = GeneratedColumn<double>(
      'primary_frequency', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _backupFrequenciesMeta =
      const VerificationMeta('backupFrequencies');
  @override
  late final GeneratedColumn<String> backupFrequencies =
      GeneratedColumn<String>('backup_frequencies', aliasedName, false,
          type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _beaconPatternMeta =
      const VerificationMeta('beaconPattern');
  @override
  late final GeneratedColumn<String> beaconPattern = GeneratedColumn<String>(
      'beacon_pattern', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _beaconIntervalSecondsMeta =
      const VerificationMeta('beaconIntervalSeconds');
  @override
  late final GeneratedColumn<int> beaconIntervalSeconds = GeneratedColumn<int>(
      'beacon_interval_seconds', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(30));
  static const VerificationMeta _protocolVersionMeta =
      const VerificationMeta('protocolVersion');
  @override
  late final GeneratedColumn<int> protocolVersion = GeneratedColumn<int>(
      'protocol_version', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _pairedAtMeta =
      const VerificationMeta('pairedAt');
  @override
  late final GeneratedColumn<DateTime> pairedAt = GeneratedColumn<DateTime>(
      'paired_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
      'updated_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        friendId,
        friendUsername,
        friendPublicKey,
        primaryFrequency,
        backupFrequencies,
        beaconPattern,
        beaconIntervalSeconds,
        protocolVersion,
        pairedAt,
        updatedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'friend_configs';
  @override
  VerificationContext validateIntegrity(Insertable<StoredFriend> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('friend_id')) {
      context.handle(_friendIdMeta,
          friendId.isAcceptableOrUnknown(data['friend_id']!, _friendIdMeta));
    } else if (isInserting) {
      context.missing(_friendIdMeta);
    }
    if (data.containsKey('friend_username')) {
      context.handle(
          _friendUsernameMeta,
          friendUsername.isAcceptableOrUnknown(
              data['friend_username']!, _friendUsernameMeta));
    } else if (isInserting) {
      context.missing(_friendUsernameMeta);
    }
    if (data.containsKey('friend_public_key')) {
      context.handle(
          _friendPublicKeyMeta,
          friendPublicKey.isAcceptableOrUnknown(
              data['friend_public_key']!, _friendPublicKeyMeta));
    } else if (isInserting) {
      context.missing(_friendPublicKeyMeta);
    }
    if (data.containsKey('primary_frequency')) {
      context.handle(
          _primaryFrequencyMeta,
          primaryFrequency.isAcceptableOrUnknown(
              data['primary_frequency']!, _primaryFrequencyMeta));
    } else if (isInserting) {
      context.missing(_primaryFrequencyMeta);
    }
    if (data.containsKey('backup_frequencies')) {
      context.handle(
          _backupFrequenciesMeta,
          backupFrequencies.isAcceptableOrUnknown(
              data['backup_frequencies']!, _backupFrequenciesMeta));
    } else if (isInserting) {
      context.missing(_backupFrequenciesMeta);
    }
    if (data.containsKey('beacon_pattern')) {
      context.handle(
          _beaconPatternMeta,
          beaconPattern.isAcceptableOrUnknown(
              data['beacon_pattern']!, _beaconPatternMeta));
    } else if (isInserting) {
      context.missing(_beaconPatternMeta);
    }
    if (data.containsKey('beacon_interval_seconds')) {
      context.handle(
          _beaconIntervalSecondsMeta,
          beaconIntervalSeconds.isAcceptableOrUnknown(
              data['beacon_interval_seconds']!, _beaconIntervalSecondsMeta));
    }
    if (data.containsKey('protocol_version')) {
      context.handle(
          _protocolVersionMeta,
          protocolVersion.isAcceptableOrUnknown(
              data['protocol_version']!, _protocolVersionMeta));
    }
    if (data.containsKey('paired_at')) {
      context.handle(_pairedAtMeta,
          pairedAt.isAcceptableOrUnknown(data['paired_at']!, _pairedAtMeta));
    } else if (isInserting) {
      context.missing(_pairedAtMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StoredFriend map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StoredFriend(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      friendId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}friend_id'])!,
      friendUsername: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}friend_username'])!,
      friendPublicKey: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}friend_public_key'])!,
      primaryFrequency: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}primary_frequency'])!,
      backupFrequencies: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}backup_frequencies'])!,
      beaconPattern: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}beacon_pattern'])!,
      beaconIntervalSeconds: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}beacon_interval_seconds'])!,
      protocolVersion: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}protocol_version'])!,
      pairedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}paired_at'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}updated_at'])!,
    );
  }

  @override
  $FriendConfigsTable createAlias(String alias) {
    return $FriendConfigsTable(attachedDatabase, alias);
  }
}

class StoredFriend extends DataClass implements Insertable<StoredFriend> {
  final String id;
  final String friendId;
  final String friendUsername;
  final String friendPublicKey;
  final double primaryFrequency;
  final String backupFrequencies;
  final String beaconPattern;
  final int beaconIntervalSeconds;
  final int protocolVersion;
  final DateTime pairedAt;
  final DateTime updatedAt;
  const StoredFriend(
      {required this.id,
      required this.friendId,
      required this.friendUsername,
      required this.friendPublicKey,
      required this.primaryFrequency,
      required this.backupFrequencies,
      required this.beaconPattern,
      required this.beaconIntervalSeconds,
      required this.protocolVersion,
      required this.pairedAt,
      required this.updatedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['friend_id'] = Variable<String>(friendId);
    map['friend_username'] = Variable<String>(friendUsername);
    map['friend_public_key'] = Variable<String>(friendPublicKey);
    map['primary_frequency'] = Variable<double>(primaryFrequency);
    map['backup_frequencies'] = Variable<String>(backupFrequencies);
    map['beacon_pattern'] = Variable<String>(beaconPattern);
    map['beacon_interval_seconds'] = Variable<int>(beaconIntervalSeconds);
    map['protocol_version'] = Variable<int>(protocolVersion);
    map['paired_at'] = Variable<DateTime>(pairedAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  FriendConfigsCompanion toCompanion(bool nullToAbsent) {
    return FriendConfigsCompanion(
      id: Value(id),
      friendId: Value(friendId),
      friendUsername: Value(friendUsername),
      friendPublicKey: Value(friendPublicKey),
      primaryFrequency: Value(primaryFrequency),
      backupFrequencies: Value(backupFrequencies),
      beaconPattern: Value(beaconPattern),
      beaconIntervalSeconds: Value(beaconIntervalSeconds),
      protocolVersion: Value(protocolVersion),
      pairedAt: Value(pairedAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory StoredFriend.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StoredFriend(
      id: serializer.fromJson<String>(json['id']),
      friendId: serializer.fromJson<String>(json['friendId']),
      friendUsername: serializer.fromJson<String>(json['friendUsername']),
      friendPublicKey: serializer.fromJson<String>(json['friendPublicKey']),
      primaryFrequency: serializer.fromJson<double>(json['primaryFrequency']),
      backupFrequencies: serializer.fromJson<String>(json['backupFrequencies']),
      beaconPattern: serializer.fromJson<String>(json['beaconPattern']),
      beaconIntervalSeconds:
          serializer.fromJson<int>(json['beaconIntervalSeconds']),
      protocolVersion: serializer.fromJson<int>(json['protocolVersion']),
      pairedAt: serializer.fromJson<DateTime>(json['pairedAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'friendId': serializer.toJson<String>(friendId),
      'friendUsername': serializer.toJson<String>(friendUsername),
      'friendPublicKey': serializer.toJson<String>(friendPublicKey),
      'primaryFrequency': serializer.toJson<double>(primaryFrequency),
      'backupFrequencies': serializer.toJson<String>(backupFrequencies),
      'beaconPattern': serializer.toJson<String>(beaconPattern),
      'beaconIntervalSeconds': serializer.toJson<int>(beaconIntervalSeconds),
      'protocolVersion': serializer.toJson<int>(protocolVersion),
      'pairedAt': serializer.toJson<DateTime>(pairedAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  StoredFriend copyWith(
          {String? id,
          String? friendId,
          String? friendUsername,
          String? friendPublicKey,
          double? primaryFrequency,
          String? backupFrequencies,
          String? beaconPattern,
          int? beaconIntervalSeconds,
          int? protocolVersion,
          DateTime? pairedAt,
          DateTime? updatedAt}) =>
      StoredFriend(
        id: id ?? this.id,
        friendId: friendId ?? this.friendId,
        friendUsername: friendUsername ?? this.friendUsername,
        friendPublicKey: friendPublicKey ?? this.friendPublicKey,
        primaryFrequency: primaryFrequency ?? this.primaryFrequency,
        backupFrequencies: backupFrequencies ?? this.backupFrequencies,
        beaconPattern: beaconPattern ?? this.beaconPattern,
        beaconIntervalSeconds:
            beaconIntervalSeconds ?? this.beaconIntervalSeconds,
        protocolVersion: protocolVersion ?? this.protocolVersion,
        pairedAt: pairedAt ?? this.pairedAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  StoredFriend copyWithCompanion(FriendConfigsCompanion data) {
    return StoredFriend(
      id: data.id.present ? data.id.value : this.id,
      friendId: data.friendId.present ? data.friendId.value : this.friendId,
      friendUsername: data.friendUsername.present
          ? data.friendUsername.value
          : this.friendUsername,
      friendPublicKey: data.friendPublicKey.present
          ? data.friendPublicKey.value
          : this.friendPublicKey,
      primaryFrequency: data.primaryFrequency.present
          ? data.primaryFrequency.value
          : this.primaryFrequency,
      backupFrequencies: data.backupFrequencies.present
          ? data.backupFrequencies.value
          : this.backupFrequencies,
      beaconPattern: data.beaconPattern.present
          ? data.beaconPattern.value
          : this.beaconPattern,
      beaconIntervalSeconds: data.beaconIntervalSeconds.present
          ? data.beaconIntervalSeconds.value
          : this.beaconIntervalSeconds,
      protocolVersion: data.protocolVersion.present
          ? data.protocolVersion.value
          : this.protocolVersion,
      pairedAt: data.pairedAt.present ? data.pairedAt.value : this.pairedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StoredFriend(')
          ..write('id: $id, ')
          ..write('friendId: $friendId, ')
          ..write('friendUsername: $friendUsername, ')
          ..write('friendPublicKey: $friendPublicKey, ')
          ..write('primaryFrequency: $primaryFrequency, ')
          ..write('backupFrequencies: $backupFrequencies, ')
          ..write('beaconPattern: $beaconPattern, ')
          ..write('beaconIntervalSeconds: $beaconIntervalSeconds, ')
          ..write('protocolVersion: $protocolVersion, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      friendId,
      friendUsername,
      friendPublicKey,
      primaryFrequency,
      backupFrequencies,
      beaconPattern,
      beaconIntervalSeconds,
      protocolVersion,
      pairedAt,
      updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StoredFriend &&
          other.id == this.id &&
          other.friendId == this.friendId &&
          other.friendUsername == this.friendUsername &&
          other.friendPublicKey == this.friendPublicKey &&
          other.primaryFrequency == this.primaryFrequency &&
          other.backupFrequencies == this.backupFrequencies &&
          other.beaconPattern == this.beaconPattern &&
          other.beaconIntervalSeconds == this.beaconIntervalSeconds &&
          other.protocolVersion == this.protocolVersion &&
          other.pairedAt == this.pairedAt &&
          other.updatedAt == this.updatedAt);
}

class FriendConfigsCompanion extends UpdateCompanion<StoredFriend> {
  final Value<String> id;
  final Value<String> friendId;
  final Value<String> friendUsername;
  final Value<String> friendPublicKey;
  final Value<double> primaryFrequency;
  final Value<String> backupFrequencies;
  final Value<String> beaconPattern;
  final Value<int> beaconIntervalSeconds;
  final Value<int> protocolVersion;
  final Value<DateTime> pairedAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const FriendConfigsCompanion({
    this.id = const Value.absent(),
    this.friendId = const Value.absent(),
    this.friendUsername = const Value.absent(),
    this.friendPublicKey = const Value.absent(),
    this.primaryFrequency = const Value.absent(),
    this.backupFrequencies = const Value.absent(),
    this.beaconPattern = const Value.absent(),
    this.beaconIntervalSeconds = const Value.absent(),
    this.protocolVersion = const Value.absent(),
    this.pairedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  FriendConfigsCompanion.insert({
    required String id,
    required String friendId,
    required String friendUsername,
    required String friendPublicKey,
    required double primaryFrequency,
    required String backupFrequencies,
    required String beaconPattern,
    this.beaconIntervalSeconds = const Value.absent(),
    this.protocolVersion = const Value.absent(),
    required DateTime pairedAt,
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        friendId = Value(friendId),
        friendUsername = Value(friendUsername),
        friendPublicKey = Value(friendPublicKey),
        primaryFrequency = Value(primaryFrequency),
        backupFrequencies = Value(backupFrequencies),
        beaconPattern = Value(beaconPattern),
        pairedAt = Value(pairedAt);
  static Insertable<StoredFriend> custom({
    Expression<String>? id,
    Expression<String>? friendId,
    Expression<String>? friendUsername,
    Expression<String>? friendPublicKey,
    Expression<double>? primaryFrequency,
    Expression<String>? backupFrequencies,
    Expression<String>? beaconPattern,
    Expression<int>? beaconIntervalSeconds,
    Expression<int>? protocolVersion,
    Expression<DateTime>? pairedAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (friendId != null) 'friend_id': friendId,
      if (friendUsername != null) 'friend_username': friendUsername,
      if (friendPublicKey != null) 'friend_public_key': friendPublicKey,
      if (primaryFrequency != null) 'primary_frequency': primaryFrequency,
      if (backupFrequencies != null) 'backup_frequencies': backupFrequencies,
      if (beaconPattern != null) 'beacon_pattern': beaconPattern,
      if (beaconIntervalSeconds != null)
        'beacon_interval_seconds': beaconIntervalSeconds,
      if (protocolVersion != null) 'protocol_version': protocolVersion,
      if (pairedAt != null) 'paired_at': pairedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  FriendConfigsCompanion copyWith(
      {Value<String>? id,
      Value<String>? friendId,
      Value<String>? friendUsername,
      Value<String>? friendPublicKey,
      Value<double>? primaryFrequency,
      Value<String>? backupFrequencies,
      Value<String>? beaconPattern,
      Value<int>? beaconIntervalSeconds,
      Value<int>? protocolVersion,
      Value<DateTime>? pairedAt,
      Value<DateTime>? updatedAt,
      Value<int>? rowid}) {
    return FriendConfigsCompanion(
      id: id ?? this.id,
      friendId: friendId ?? this.friendId,
      friendUsername: friendUsername ?? this.friendUsername,
      friendPublicKey: friendPublicKey ?? this.friendPublicKey,
      primaryFrequency: primaryFrequency ?? this.primaryFrequency,
      backupFrequencies: backupFrequencies ?? this.backupFrequencies,
      beaconPattern: beaconPattern ?? this.beaconPattern,
      beaconIntervalSeconds:
          beaconIntervalSeconds ?? this.beaconIntervalSeconds,
      protocolVersion: protocolVersion ?? this.protocolVersion,
      pairedAt: pairedAt ?? this.pairedAt,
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
    if (friendId.present) {
      map['friend_id'] = Variable<String>(friendId.value);
    }
    if (friendUsername.present) {
      map['friend_username'] = Variable<String>(friendUsername.value);
    }
    if (friendPublicKey.present) {
      map['friend_public_key'] = Variable<String>(friendPublicKey.value);
    }
    if (primaryFrequency.present) {
      map['primary_frequency'] = Variable<double>(primaryFrequency.value);
    }
    if (backupFrequencies.present) {
      map['backup_frequencies'] = Variable<String>(backupFrequencies.value);
    }
    if (beaconPattern.present) {
      map['beacon_pattern'] = Variable<String>(beaconPattern.value);
    }
    if (beaconIntervalSeconds.present) {
      map['beacon_interval_seconds'] =
          Variable<int>(beaconIntervalSeconds.value);
    }
    if (protocolVersion.present) {
      map['protocol_version'] = Variable<int>(protocolVersion.value);
    }
    if (pairedAt.present) {
      map['paired_at'] = Variable<DateTime>(pairedAt.value);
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
    return (StringBuffer('FriendConfigsCompanion(')
          ..write('id: $id, ')
          ..write('friendId: $friendId, ')
          ..write('friendUsername: $friendUsername, ')
          ..write('friendPublicKey: $friendPublicKey, ')
          ..write('primaryFrequency: $primaryFrequency, ')
          ..write('backupFrequencies: $backupFrequencies, ')
          ..write('beaconPattern: $beaconPattern, ')
          ..write('beaconIntervalSeconds: $beaconIntervalSeconds, ')
          ..write('protocolVersion: $protocolVersion, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $LocalMessagesTable extends LocalMessages
    with TableInfo<$LocalMessagesTable, LocalMessage> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $LocalMessagesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _friendIdMeta =
      const VerificationMeta('friendId');
  @override
  late final GeneratedColumn<String> friendId = GeneratedColumn<String>(
      'friend_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES friend_configs (friend_id)'));
  static const VerificationMeta _encryptedContentMeta =
      const VerificationMeta('encryptedContent');
  @override
  late final GeneratedColumn<String> encryptedContent = GeneratedColumn<String>(
      'encrypted_content', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _isSentMeta = const VerificationMeta('isSent');
  @override
  late final GeneratedColumn<bool> isSent = GeneratedColumn<bool>(
      'is_sent', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: true,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_sent" IN (0, 1))'));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<int> status = GeneratedColumn<int>(
      'status', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _channelMeta =
      const VerificationMeta('channel');
  @override
  late final GeneratedColumn<int> channel = GeneratedColumn<int>(
      'channel', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _timestampMeta =
      const VerificationMeta('timestamp');
  @override
  late final GeneratedColumn<DateTime> timestamp = GeneratedColumn<DateTime>(
      'timestamp', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        friendId,
        encryptedContent,
        isSent,
        status,
        channel,
        timestamp,
        createdAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'local_messages';
  @override
  VerificationContext validateIntegrity(Insertable<LocalMessage> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('friend_id')) {
      context.handle(_friendIdMeta,
          friendId.isAcceptableOrUnknown(data['friend_id']!, _friendIdMeta));
    } else if (isInserting) {
      context.missing(_friendIdMeta);
    }
    if (data.containsKey('encrypted_content')) {
      context.handle(
          _encryptedContentMeta,
          encryptedContent.isAcceptableOrUnknown(
              data['encrypted_content']!, _encryptedContentMeta));
    } else if (isInserting) {
      context.missing(_encryptedContentMeta);
    }
    if (data.containsKey('is_sent')) {
      context.handle(_isSentMeta,
          isSent.isAcceptableOrUnknown(data['is_sent']!, _isSentMeta));
    } else if (isInserting) {
      context.missing(_isSentMeta);
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('channel')) {
      context.handle(_channelMeta,
          channel.isAcceptableOrUnknown(data['channel']!, _channelMeta));
    }
    if (data.containsKey('timestamp')) {
      context.handle(_timestampMeta,
          timestamp.isAcceptableOrUnknown(data['timestamp']!, _timestampMeta));
    } else if (isInserting) {
      context.missing(_timestampMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  LocalMessage map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return LocalMessage(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      friendId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}friend_id'])!,
      encryptedContent: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}encrypted_content'])!,
      isSent: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_sent'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}status'])!,
      channel: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}channel'])!,
      timestamp: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}timestamp'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
    );
  }

  @override
  $LocalMessagesTable createAlias(String alias) {
    return $LocalMessagesTable(attachedDatabase, alias);
  }
}

class LocalMessage extends DataClass implements Insertable<LocalMessage> {
  final String id;
  final String friendId;
  final String encryptedContent;
  final bool isSent;
  final int status;
  final int channel;
  final DateTime timestamp;
  final DateTime createdAt;
  const LocalMessage(
      {required this.id,
      required this.friendId,
      required this.encryptedContent,
      required this.isSent,
      required this.status,
      required this.channel,
      required this.timestamp,
      required this.createdAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['friend_id'] = Variable<String>(friendId);
    map['encrypted_content'] = Variable<String>(encryptedContent);
    map['is_sent'] = Variable<bool>(isSent);
    map['status'] = Variable<int>(status);
    map['channel'] = Variable<int>(channel);
    map['timestamp'] = Variable<DateTime>(timestamp);
    map['created_at'] = Variable<DateTime>(createdAt);
    return map;
  }

  LocalMessagesCompanion toCompanion(bool nullToAbsent) {
    return LocalMessagesCompanion(
      id: Value(id),
      friendId: Value(friendId),
      encryptedContent: Value(encryptedContent),
      isSent: Value(isSent),
      status: Value(status),
      channel: Value(channel),
      timestamp: Value(timestamp),
      createdAt: Value(createdAt),
    );
  }

  factory LocalMessage.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return LocalMessage(
      id: serializer.fromJson<String>(json['id']),
      friendId: serializer.fromJson<String>(json['friendId']),
      encryptedContent: serializer.fromJson<String>(json['encryptedContent']),
      isSent: serializer.fromJson<bool>(json['isSent']),
      status: serializer.fromJson<int>(json['status']),
      channel: serializer.fromJson<int>(json['channel']),
      timestamp: serializer.fromJson<DateTime>(json['timestamp']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'friendId': serializer.toJson<String>(friendId),
      'encryptedContent': serializer.toJson<String>(encryptedContent),
      'isSent': serializer.toJson<bool>(isSent),
      'status': serializer.toJson<int>(status),
      'channel': serializer.toJson<int>(channel),
      'timestamp': serializer.toJson<DateTime>(timestamp),
      'createdAt': serializer.toJson<DateTime>(createdAt),
    };
  }

  LocalMessage copyWith(
          {String? id,
          String? friendId,
          String? encryptedContent,
          bool? isSent,
          int? status,
          int? channel,
          DateTime? timestamp,
          DateTime? createdAt}) =>
      LocalMessage(
        id: id ?? this.id,
        friendId: friendId ?? this.friendId,
        encryptedContent: encryptedContent ?? this.encryptedContent,
        isSent: isSent ?? this.isSent,
        status: status ?? this.status,
        channel: channel ?? this.channel,
        timestamp: timestamp ?? this.timestamp,
        createdAt: createdAt ?? this.createdAt,
      );
  LocalMessage copyWithCompanion(LocalMessagesCompanion data) {
    return LocalMessage(
      id: data.id.present ? data.id.value : this.id,
      friendId: data.friendId.present ? data.friendId.value : this.friendId,
      encryptedContent: data.encryptedContent.present
          ? data.encryptedContent.value
          : this.encryptedContent,
      isSent: data.isSent.present ? data.isSent.value : this.isSent,
      status: data.status.present ? data.status.value : this.status,
      channel: data.channel.present ? data.channel.value : this.channel,
      timestamp: data.timestamp.present ? data.timestamp.value : this.timestamp,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('LocalMessage(')
          ..write('id: $id, ')
          ..write('friendId: $friendId, ')
          ..write('encryptedContent: $encryptedContent, ')
          ..write('isSent: $isSent, ')
          ..write('status: $status, ')
          ..write('channel: $channel, ')
          ..write('timestamp: $timestamp, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, friendId, encryptedContent, isSent,
      status, channel, timestamp, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LocalMessage &&
          other.id == this.id &&
          other.friendId == this.friendId &&
          other.encryptedContent == this.encryptedContent &&
          other.isSent == this.isSent &&
          other.status == this.status &&
          other.channel == this.channel &&
          other.timestamp == this.timestamp &&
          other.createdAt == this.createdAt);
}

class LocalMessagesCompanion extends UpdateCompanion<LocalMessage> {
  final Value<String> id;
  final Value<String> friendId;
  final Value<String> encryptedContent;
  final Value<bool> isSent;
  final Value<int> status;
  final Value<int> channel;
  final Value<DateTime> timestamp;
  final Value<DateTime> createdAt;
  final Value<int> rowid;
  const LocalMessagesCompanion({
    this.id = const Value.absent(),
    this.friendId = const Value.absent(),
    this.encryptedContent = const Value.absent(),
    this.isSent = const Value.absent(),
    this.status = const Value.absent(),
    this.channel = const Value.absent(),
    this.timestamp = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  LocalMessagesCompanion.insert({
    required String id,
    required String friendId,
    required String encryptedContent,
    required bool isSent,
    this.status = const Value.absent(),
    this.channel = const Value.absent(),
    required DateTime timestamp,
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        friendId = Value(friendId),
        encryptedContent = Value(encryptedContent),
        isSent = Value(isSent),
        timestamp = Value(timestamp);
  static Insertable<LocalMessage> custom({
    Expression<String>? id,
    Expression<String>? friendId,
    Expression<String>? encryptedContent,
    Expression<bool>? isSent,
    Expression<int>? status,
    Expression<int>? channel,
    Expression<DateTime>? timestamp,
    Expression<DateTime>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (friendId != null) 'friend_id': friendId,
      if (encryptedContent != null) 'encrypted_content': encryptedContent,
      if (isSent != null) 'is_sent': isSent,
      if (status != null) 'status': status,
      if (channel != null) 'channel': channel,
      if (timestamp != null) 'timestamp': timestamp,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  LocalMessagesCompanion copyWith(
      {Value<String>? id,
      Value<String>? friendId,
      Value<String>? encryptedContent,
      Value<bool>? isSent,
      Value<int>? status,
      Value<int>? channel,
      Value<DateTime>? timestamp,
      Value<DateTime>? createdAt,
      Value<int>? rowid}) {
    return LocalMessagesCompanion(
      id: id ?? this.id,
      friendId: friendId ?? this.friendId,
      encryptedContent: encryptedContent ?? this.encryptedContent,
      isSent: isSent ?? this.isSent,
      status: status ?? this.status,
      channel: channel ?? this.channel,
      timestamp: timestamp ?? this.timestamp,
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
    if (friendId.present) {
      map['friend_id'] = Variable<String>(friendId.value);
    }
    if (encryptedContent.present) {
      map['encrypted_content'] = Variable<String>(encryptedContent.value);
    }
    if (isSent.present) {
      map['is_sent'] = Variable<bool>(isSent.value);
    }
    if (status.present) {
      map['status'] = Variable<int>(status.value);
    }
    if (channel.present) {
      map['channel'] = Variable<int>(channel.value);
    }
    if (timestamp.present) {
      map['timestamp'] = Variable<DateTime>(timestamp.value);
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
    return (StringBuffer('LocalMessagesCompanion(')
          ..write('id: $id, ')
          ..write('friendId: $friendId, ')
          ..write('encryptedContent: $encryptedContent, ')
          ..write('isSent: $isSent, ')
          ..write('status: $status, ')
          ..write('channel: $channel, ')
          ..write('timestamp: $timestamp, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RadioStatesTable extends RadioStates
    with TableInfo<$RadioStatesTable, RadioState> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RadioStatesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _friendIdMeta =
      const VerificationMeta('friendId');
  @override
  late final GeneratedColumn<String> friendId = GeneratedColumn<String>(
      'friend_id', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: true,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'REFERENCES friend_configs (friend_id)'));
  static const VerificationMeta _activeFrequencyMeta =
      const VerificationMeta('activeFrequency');
  @override
  late final GeneratedColumn<double> activeFrequency = GeneratedColumn<double>(
      'active_frequency', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _signalStrengthMeta =
      const VerificationMeta('signalStrength');
  @override
  late final GeneratedColumn<double> signalStrength = GeneratedColumn<double>(
      'signal_strength', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(-999.0));
  static const VerificationMeta _qualityMeta =
      const VerificationMeta('quality');
  @override
  late final GeneratedColumn<double> quality = GeneratedColumn<double>(
      'quality', aliasedName, false,
      type: DriftSqlType.double,
      requiredDuringInsert: false,
      defaultValue: const Constant(0.0));
  static const VerificationMeta _hopCountMeta =
      const VerificationMeta('hopCount');
  @override
  late final GeneratedColumn<int> hopCount = GeneratedColumn<int>(
      'hop_count', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _isConnectedMeta =
      const VerificationMeta('isConnected');
  @override
  late final GeneratedColumn<bool> isConnected = GeneratedColumn<bool>(
      'is_connected', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("is_connected" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _lastBeaconAtMeta =
      const VerificationMeta('lastBeaconAt');
  @override
  late final GeneratedColumn<DateTime> lastBeaconAt = GeneratedColumn<DateTime>(
      'last_beacon_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  static const VerificationMeta _connectedAtMeta =
      const VerificationMeta('connectedAt');
  @override
  late final GeneratedColumn<DateTime> connectedAt = GeneratedColumn<DateTime>(
      'connected_at', aliasedName, true,
      type: DriftSqlType.dateTime, requiredDuringInsert: false);
  @override
  List<GeneratedColumn> get $columns => [
        friendId,
        activeFrequency,
        signalStrength,
        quality,
        hopCount,
        isConnected,
        lastBeaconAt,
        connectedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'radio_states';
  @override
  VerificationContext validateIntegrity(Insertable<RadioState> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('friend_id')) {
      context.handle(_friendIdMeta,
          friendId.isAcceptableOrUnknown(data['friend_id']!, _friendIdMeta));
    } else if (isInserting) {
      context.missing(_friendIdMeta);
    }
    if (data.containsKey('active_frequency')) {
      context.handle(
          _activeFrequencyMeta,
          activeFrequency.isAcceptableOrUnknown(
              data['active_frequency']!, _activeFrequencyMeta));
    } else if (isInserting) {
      context.missing(_activeFrequencyMeta);
    }
    if (data.containsKey('signal_strength')) {
      context.handle(
          _signalStrengthMeta,
          signalStrength.isAcceptableOrUnknown(
              data['signal_strength']!, _signalStrengthMeta));
    }
    if (data.containsKey('quality')) {
      context.handle(_qualityMeta,
          quality.isAcceptableOrUnknown(data['quality']!, _qualityMeta));
    }
    if (data.containsKey('hop_count')) {
      context.handle(_hopCountMeta,
          hopCount.isAcceptableOrUnknown(data['hop_count']!, _hopCountMeta));
    }
    if (data.containsKey('is_connected')) {
      context.handle(
          _isConnectedMeta,
          isConnected.isAcceptableOrUnknown(
              data['is_connected']!, _isConnectedMeta));
    }
    if (data.containsKey('last_beacon_at')) {
      context.handle(
          _lastBeaconAtMeta,
          lastBeaconAt.isAcceptableOrUnknown(
              data['last_beacon_at']!, _lastBeaconAtMeta));
    }
    if (data.containsKey('connected_at')) {
      context.handle(
          _connectedAtMeta,
          connectedAt.isAcceptableOrUnknown(
              data['connected_at']!, _connectedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {friendId};
  @override
  RadioState map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RadioState(
      friendId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}friend_id'])!,
      activeFrequency: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}active_frequency'])!,
      signalStrength: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}signal_strength'])!,
      quality: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}quality'])!,
      hopCount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}hop_count'])!,
      isConnected: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_connected'])!,
      lastBeaconAt: attachedDatabase.typeMapping.read(
          DriftSqlType.dateTime, data['${effectivePrefix}last_beacon_at']),
      connectedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}connected_at']),
    );
  }

  @override
  $RadioStatesTable createAlias(String alias) {
    return $RadioStatesTable(attachedDatabase, alias);
  }
}

class RadioState extends DataClass implements Insertable<RadioState> {
  final String friendId;
  final double activeFrequency;
  final double signalStrength;
  final double quality;
  final int hopCount;
  final bool isConnected;
  final DateTime? lastBeaconAt;
  final DateTime? connectedAt;
  const RadioState(
      {required this.friendId,
      required this.activeFrequency,
      required this.signalStrength,
      required this.quality,
      required this.hopCount,
      required this.isConnected,
      this.lastBeaconAt,
      this.connectedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['friend_id'] = Variable<String>(friendId);
    map['active_frequency'] = Variable<double>(activeFrequency);
    map['signal_strength'] = Variable<double>(signalStrength);
    map['quality'] = Variable<double>(quality);
    map['hop_count'] = Variable<int>(hopCount);
    map['is_connected'] = Variable<bool>(isConnected);
    if (!nullToAbsent || lastBeaconAt != null) {
      map['last_beacon_at'] = Variable<DateTime>(lastBeaconAt);
    }
    if (!nullToAbsent || connectedAt != null) {
      map['connected_at'] = Variable<DateTime>(connectedAt);
    }
    return map;
  }

  RadioStatesCompanion toCompanion(bool nullToAbsent) {
    return RadioStatesCompanion(
      friendId: Value(friendId),
      activeFrequency: Value(activeFrequency),
      signalStrength: Value(signalStrength),
      quality: Value(quality),
      hopCount: Value(hopCount),
      isConnected: Value(isConnected),
      lastBeaconAt: lastBeaconAt == null && nullToAbsent
          ? const Value.absent()
          : Value(lastBeaconAt),
      connectedAt: connectedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(connectedAt),
    );
  }

  factory RadioState.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RadioState(
      friendId: serializer.fromJson<String>(json['friendId']),
      activeFrequency: serializer.fromJson<double>(json['activeFrequency']),
      signalStrength: serializer.fromJson<double>(json['signalStrength']),
      quality: serializer.fromJson<double>(json['quality']),
      hopCount: serializer.fromJson<int>(json['hopCount']),
      isConnected: serializer.fromJson<bool>(json['isConnected']),
      lastBeaconAt: serializer.fromJson<DateTime?>(json['lastBeaconAt']),
      connectedAt: serializer.fromJson<DateTime?>(json['connectedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'friendId': serializer.toJson<String>(friendId),
      'activeFrequency': serializer.toJson<double>(activeFrequency),
      'signalStrength': serializer.toJson<double>(signalStrength),
      'quality': serializer.toJson<double>(quality),
      'hopCount': serializer.toJson<int>(hopCount),
      'isConnected': serializer.toJson<bool>(isConnected),
      'lastBeaconAt': serializer.toJson<DateTime?>(lastBeaconAt),
      'connectedAt': serializer.toJson<DateTime?>(connectedAt),
    };
  }

  RadioState copyWith(
          {String? friendId,
          double? activeFrequency,
          double? signalStrength,
          double? quality,
          int? hopCount,
          bool? isConnected,
          Value<DateTime?> lastBeaconAt = const Value.absent(),
          Value<DateTime?> connectedAt = const Value.absent()}) =>
      RadioState(
        friendId: friendId ?? this.friendId,
        activeFrequency: activeFrequency ?? this.activeFrequency,
        signalStrength: signalStrength ?? this.signalStrength,
        quality: quality ?? this.quality,
        hopCount: hopCount ?? this.hopCount,
        isConnected: isConnected ?? this.isConnected,
        lastBeaconAt:
            lastBeaconAt.present ? lastBeaconAt.value : this.lastBeaconAt,
        connectedAt: connectedAt.present ? connectedAt.value : this.connectedAt,
      );
  RadioState copyWithCompanion(RadioStatesCompanion data) {
    return RadioState(
      friendId: data.friendId.present ? data.friendId.value : this.friendId,
      activeFrequency: data.activeFrequency.present
          ? data.activeFrequency.value
          : this.activeFrequency,
      signalStrength: data.signalStrength.present
          ? data.signalStrength.value
          : this.signalStrength,
      quality: data.quality.present ? data.quality.value : this.quality,
      hopCount: data.hopCount.present ? data.hopCount.value : this.hopCount,
      isConnected:
          data.isConnected.present ? data.isConnected.value : this.isConnected,
      lastBeaconAt: data.lastBeaconAt.present
          ? data.lastBeaconAt.value
          : this.lastBeaconAt,
      connectedAt:
          data.connectedAt.present ? data.connectedAt.value : this.connectedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RadioState(')
          ..write('friendId: $friendId, ')
          ..write('activeFrequency: $activeFrequency, ')
          ..write('signalStrength: $signalStrength, ')
          ..write('quality: $quality, ')
          ..write('hopCount: $hopCount, ')
          ..write('isConnected: $isConnected, ')
          ..write('lastBeaconAt: $lastBeaconAt, ')
          ..write('connectedAt: $connectedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(friendId, activeFrequency, signalStrength,
      quality, hopCount, isConnected, lastBeaconAt, connectedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RadioState &&
          other.friendId == this.friendId &&
          other.activeFrequency == this.activeFrequency &&
          other.signalStrength == this.signalStrength &&
          other.quality == this.quality &&
          other.hopCount == this.hopCount &&
          other.isConnected == this.isConnected &&
          other.lastBeaconAt == this.lastBeaconAt &&
          other.connectedAt == this.connectedAt);
}

class RadioStatesCompanion extends UpdateCompanion<RadioState> {
  final Value<String> friendId;
  final Value<double> activeFrequency;
  final Value<double> signalStrength;
  final Value<double> quality;
  final Value<int> hopCount;
  final Value<bool> isConnected;
  final Value<DateTime?> lastBeaconAt;
  final Value<DateTime?> connectedAt;
  final Value<int> rowid;
  const RadioStatesCompanion({
    this.friendId = const Value.absent(),
    this.activeFrequency = const Value.absent(),
    this.signalStrength = const Value.absent(),
    this.quality = const Value.absent(),
    this.hopCount = const Value.absent(),
    this.isConnected = const Value.absent(),
    this.lastBeaconAt = const Value.absent(),
    this.connectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RadioStatesCompanion.insert({
    required String friendId,
    required double activeFrequency,
    this.signalStrength = const Value.absent(),
    this.quality = const Value.absent(),
    this.hopCount = const Value.absent(),
    this.isConnected = const Value.absent(),
    this.lastBeaconAt = const Value.absent(),
    this.connectedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : friendId = Value(friendId),
        activeFrequency = Value(activeFrequency);
  static Insertable<RadioState> custom({
    Expression<String>? friendId,
    Expression<double>? activeFrequency,
    Expression<double>? signalStrength,
    Expression<double>? quality,
    Expression<int>? hopCount,
    Expression<bool>? isConnected,
    Expression<DateTime>? lastBeaconAt,
    Expression<DateTime>? connectedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (friendId != null) 'friend_id': friendId,
      if (activeFrequency != null) 'active_frequency': activeFrequency,
      if (signalStrength != null) 'signal_strength': signalStrength,
      if (quality != null) 'quality': quality,
      if (hopCount != null) 'hop_count': hopCount,
      if (isConnected != null) 'is_connected': isConnected,
      if (lastBeaconAt != null) 'last_beacon_at': lastBeaconAt,
      if (connectedAt != null) 'connected_at': connectedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RadioStatesCompanion copyWith(
      {Value<String>? friendId,
      Value<double>? activeFrequency,
      Value<double>? signalStrength,
      Value<double>? quality,
      Value<int>? hopCount,
      Value<bool>? isConnected,
      Value<DateTime?>? lastBeaconAt,
      Value<DateTime?>? connectedAt,
      Value<int>? rowid}) {
    return RadioStatesCompanion(
      friendId: friendId ?? this.friendId,
      activeFrequency: activeFrequency ?? this.activeFrequency,
      signalStrength: signalStrength ?? this.signalStrength,
      quality: quality ?? this.quality,
      hopCount: hopCount ?? this.hopCount,
      isConnected: isConnected ?? this.isConnected,
      lastBeaconAt: lastBeaconAt ?? this.lastBeaconAt,
      connectedAt: connectedAt ?? this.connectedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (friendId.present) {
      map['friend_id'] = Variable<String>(friendId.value);
    }
    if (activeFrequency.present) {
      map['active_frequency'] = Variable<double>(activeFrequency.value);
    }
    if (signalStrength.present) {
      map['signal_strength'] = Variable<double>(signalStrength.value);
    }
    if (quality.present) {
      map['quality'] = Variable<double>(quality.value);
    }
    if (hopCount.present) {
      map['hop_count'] = Variable<int>(hopCount.value);
    }
    if (isConnected.present) {
      map['is_connected'] = Variable<bool>(isConnected.value);
    }
    if (lastBeaconAt.present) {
      map['last_beacon_at'] = Variable<DateTime>(lastBeaconAt.value);
    }
    if (connectedAt.present) {
      map['connected_at'] = Variable<DateTime>(connectedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RadioStatesCompanion(')
          ..write('friendId: $friendId, ')
          ..write('activeFrequency: $activeFrequency, ')
          ..write('signalStrength: $signalStrength, ')
          ..write('quality: $quality, ')
          ..write('hopCount: $hopCount, ')
          ..write('isConnected: $isConnected, ')
          ..write('lastBeaconAt: $lastBeaconAt, ')
          ..write('connectedAt: $connectedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SpectrumObservationsTable extends SpectrumObservations
    with TableInfo<$SpectrumObservationsTable, SpectrumObservation> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SpectrumObservationsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _frequencyMeta =
      const VerificationMeta('frequency');
  @override
  late final GeneratedColumn<double> frequency = GeneratedColumn<double>(
      'frequency', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _noiseLevelDbmMeta =
      const VerificationMeta('noiseLevelDbm');
  @override
  late final GeneratedColumn<double> noiseLevelDbm = GeneratedColumn<double>(
      'noise_level_dbm', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _hourOfDayMeta =
      const VerificationMeta('hourOfDay');
  @override
  late final GeneratedColumn<int> hourOfDay = GeneratedColumn<int>(
      'hour_of_day', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _dayOfWeekMeta =
      const VerificationMeta('dayOfWeek');
  @override
  late final GeneratedColumn<int> dayOfWeek = GeneratedColumn<int>(
      'day_of_week', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _qualityScoreMeta =
      const VerificationMeta('qualityScore');
  @override
  late final GeneratedColumn<double> qualityScore = GeneratedColumn<double>(
      'quality_score', aliasedName, false,
      type: DriftSqlType.double, requiredDuringInsert: true);
  static const VerificationMeta _wasSelectedMeta =
      const VerificationMeta('wasSelected');
  @override
  late final GeneratedColumn<bool> wasSelected = GeneratedColumn<bool>(
      'was_selected', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints: GeneratedColumn.constraintIsAlways(
          'CHECK ("was_selected" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _observedAtMeta =
      const VerificationMeta('observedAt');
  @override
  late final GeneratedColumn<DateTime> observedAt = GeneratedColumn<DateTime>(
      'observed_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  @override
  List<GeneratedColumn> get $columns => [
        id,
        frequency,
        noiseLevelDbm,
        hourOfDay,
        dayOfWeek,
        qualityScore,
        wasSelected,
        observedAt
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'spectrum_observations';
  @override
  VerificationContext validateIntegrity(
      Insertable<SpectrumObservation> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('frequency')) {
      context.handle(_frequencyMeta,
          frequency.isAcceptableOrUnknown(data['frequency']!, _frequencyMeta));
    } else if (isInserting) {
      context.missing(_frequencyMeta);
    }
    if (data.containsKey('noise_level_dbm')) {
      context.handle(
          _noiseLevelDbmMeta,
          noiseLevelDbm.isAcceptableOrUnknown(
              data['noise_level_dbm']!, _noiseLevelDbmMeta));
    } else if (isInserting) {
      context.missing(_noiseLevelDbmMeta);
    }
    if (data.containsKey('hour_of_day')) {
      context.handle(
          _hourOfDayMeta,
          hourOfDay.isAcceptableOrUnknown(
              data['hour_of_day']!, _hourOfDayMeta));
    } else if (isInserting) {
      context.missing(_hourOfDayMeta);
    }
    if (data.containsKey('day_of_week')) {
      context.handle(
          _dayOfWeekMeta,
          dayOfWeek.isAcceptableOrUnknown(
              data['day_of_week']!, _dayOfWeekMeta));
    } else if (isInserting) {
      context.missing(_dayOfWeekMeta);
    }
    if (data.containsKey('quality_score')) {
      context.handle(
          _qualityScoreMeta,
          qualityScore.isAcceptableOrUnknown(
              data['quality_score']!, _qualityScoreMeta));
    } else if (isInserting) {
      context.missing(_qualityScoreMeta);
    }
    if (data.containsKey('was_selected')) {
      context.handle(
          _wasSelectedMeta,
          wasSelected.isAcceptableOrUnknown(
              data['was_selected']!, _wasSelectedMeta));
    }
    if (data.containsKey('observed_at')) {
      context.handle(
          _observedAtMeta,
          observedAt.isAcceptableOrUnknown(
              data['observed_at']!, _observedAtMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SpectrumObservation map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SpectrumObservation(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      frequency: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}frequency'])!,
      noiseLevelDbm: attachedDatabase.typeMapping.read(
          DriftSqlType.double, data['${effectivePrefix}noise_level_dbm'])!,
      hourOfDay: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}hour_of_day'])!,
      dayOfWeek: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}day_of_week'])!,
      qualityScore: attachedDatabase.typeMapping
          .read(DriftSqlType.double, data['${effectivePrefix}quality_score'])!,
      wasSelected: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}was_selected'])!,
      observedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}observed_at'])!,
    );
  }

  @override
  $SpectrumObservationsTable createAlias(String alias) {
    return $SpectrumObservationsTable(attachedDatabase, alias);
  }
}

class SpectrumObservation extends DataClass
    implements Insertable<SpectrumObservation> {
  final int id;
  final double frequency;
  final double noiseLevelDbm;
  final int hourOfDay;
  final int dayOfWeek;
  final double qualityScore;
  final bool wasSelected;
  final DateTime observedAt;
  const SpectrumObservation(
      {required this.id,
      required this.frequency,
      required this.noiseLevelDbm,
      required this.hourOfDay,
      required this.dayOfWeek,
      required this.qualityScore,
      required this.wasSelected,
      required this.observedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['frequency'] = Variable<double>(frequency);
    map['noise_level_dbm'] = Variable<double>(noiseLevelDbm);
    map['hour_of_day'] = Variable<int>(hourOfDay);
    map['day_of_week'] = Variable<int>(dayOfWeek);
    map['quality_score'] = Variable<double>(qualityScore);
    map['was_selected'] = Variable<bool>(wasSelected);
    map['observed_at'] = Variable<DateTime>(observedAt);
    return map;
  }

  SpectrumObservationsCompanion toCompanion(bool nullToAbsent) {
    return SpectrumObservationsCompanion(
      id: Value(id),
      frequency: Value(frequency),
      noiseLevelDbm: Value(noiseLevelDbm),
      hourOfDay: Value(hourOfDay),
      dayOfWeek: Value(dayOfWeek),
      qualityScore: Value(qualityScore),
      wasSelected: Value(wasSelected),
      observedAt: Value(observedAt),
    );
  }

  factory SpectrumObservation.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SpectrumObservation(
      id: serializer.fromJson<int>(json['id']),
      frequency: serializer.fromJson<double>(json['frequency']),
      noiseLevelDbm: serializer.fromJson<double>(json['noiseLevelDbm']),
      hourOfDay: serializer.fromJson<int>(json['hourOfDay']),
      dayOfWeek: serializer.fromJson<int>(json['dayOfWeek']),
      qualityScore: serializer.fromJson<double>(json['qualityScore']),
      wasSelected: serializer.fromJson<bool>(json['wasSelected']),
      observedAt: serializer.fromJson<DateTime>(json['observedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'frequency': serializer.toJson<double>(frequency),
      'noiseLevelDbm': serializer.toJson<double>(noiseLevelDbm),
      'hourOfDay': serializer.toJson<int>(hourOfDay),
      'dayOfWeek': serializer.toJson<int>(dayOfWeek),
      'qualityScore': serializer.toJson<double>(qualityScore),
      'wasSelected': serializer.toJson<bool>(wasSelected),
      'observedAt': serializer.toJson<DateTime>(observedAt),
    };
  }

  SpectrumObservation copyWith(
          {int? id,
          double? frequency,
          double? noiseLevelDbm,
          int? hourOfDay,
          int? dayOfWeek,
          double? qualityScore,
          bool? wasSelected,
          DateTime? observedAt}) =>
      SpectrumObservation(
        id: id ?? this.id,
        frequency: frequency ?? this.frequency,
        noiseLevelDbm: noiseLevelDbm ?? this.noiseLevelDbm,
        hourOfDay: hourOfDay ?? this.hourOfDay,
        dayOfWeek: dayOfWeek ?? this.dayOfWeek,
        qualityScore: qualityScore ?? this.qualityScore,
        wasSelected: wasSelected ?? this.wasSelected,
        observedAt: observedAt ?? this.observedAt,
      );
  SpectrumObservation copyWithCompanion(SpectrumObservationsCompanion data) {
    return SpectrumObservation(
      id: data.id.present ? data.id.value : this.id,
      frequency: data.frequency.present ? data.frequency.value : this.frequency,
      noiseLevelDbm: data.noiseLevelDbm.present
          ? data.noiseLevelDbm.value
          : this.noiseLevelDbm,
      hourOfDay: data.hourOfDay.present ? data.hourOfDay.value : this.hourOfDay,
      dayOfWeek: data.dayOfWeek.present ? data.dayOfWeek.value : this.dayOfWeek,
      qualityScore: data.qualityScore.present
          ? data.qualityScore.value
          : this.qualityScore,
      wasSelected:
          data.wasSelected.present ? data.wasSelected.value : this.wasSelected,
      observedAt:
          data.observedAt.present ? data.observedAt.value : this.observedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SpectrumObservation(')
          ..write('id: $id, ')
          ..write('frequency: $frequency, ')
          ..write('noiseLevelDbm: $noiseLevelDbm, ')
          ..write('hourOfDay: $hourOfDay, ')
          ..write('dayOfWeek: $dayOfWeek, ')
          ..write('qualityScore: $qualityScore, ')
          ..write('wasSelected: $wasSelected, ')
          ..write('observedAt: $observedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, frequency, noiseLevelDbm, hourOfDay,
      dayOfWeek, qualityScore, wasSelected, observedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SpectrumObservation &&
          other.id == this.id &&
          other.frequency == this.frequency &&
          other.noiseLevelDbm == this.noiseLevelDbm &&
          other.hourOfDay == this.hourOfDay &&
          other.dayOfWeek == this.dayOfWeek &&
          other.qualityScore == this.qualityScore &&
          other.wasSelected == this.wasSelected &&
          other.observedAt == this.observedAt);
}

class SpectrumObservationsCompanion
    extends UpdateCompanion<SpectrumObservation> {
  final Value<int> id;
  final Value<double> frequency;
  final Value<double> noiseLevelDbm;
  final Value<int> hourOfDay;
  final Value<int> dayOfWeek;
  final Value<double> qualityScore;
  final Value<bool> wasSelected;
  final Value<DateTime> observedAt;
  const SpectrumObservationsCompanion({
    this.id = const Value.absent(),
    this.frequency = const Value.absent(),
    this.noiseLevelDbm = const Value.absent(),
    this.hourOfDay = const Value.absent(),
    this.dayOfWeek = const Value.absent(),
    this.qualityScore = const Value.absent(),
    this.wasSelected = const Value.absent(),
    this.observedAt = const Value.absent(),
  });
  SpectrumObservationsCompanion.insert({
    this.id = const Value.absent(),
    required double frequency,
    required double noiseLevelDbm,
    required int hourOfDay,
    required int dayOfWeek,
    required double qualityScore,
    this.wasSelected = const Value.absent(),
    this.observedAt = const Value.absent(),
  })  : frequency = Value(frequency),
        noiseLevelDbm = Value(noiseLevelDbm),
        hourOfDay = Value(hourOfDay),
        dayOfWeek = Value(dayOfWeek),
        qualityScore = Value(qualityScore);
  static Insertable<SpectrumObservation> custom({
    Expression<int>? id,
    Expression<double>? frequency,
    Expression<double>? noiseLevelDbm,
    Expression<int>? hourOfDay,
    Expression<int>? dayOfWeek,
    Expression<double>? qualityScore,
    Expression<bool>? wasSelected,
    Expression<DateTime>? observedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (frequency != null) 'frequency': frequency,
      if (noiseLevelDbm != null) 'noise_level_dbm': noiseLevelDbm,
      if (hourOfDay != null) 'hour_of_day': hourOfDay,
      if (dayOfWeek != null) 'day_of_week': dayOfWeek,
      if (qualityScore != null) 'quality_score': qualityScore,
      if (wasSelected != null) 'was_selected': wasSelected,
      if (observedAt != null) 'observed_at': observedAt,
    });
  }

  SpectrumObservationsCompanion copyWith(
      {Value<int>? id,
      Value<double>? frequency,
      Value<double>? noiseLevelDbm,
      Value<int>? hourOfDay,
      Value<int>? dayOfWeek,
      Value<double>? qualityScore,
      Value<bool>? wasSelected,
      Value<DateTime>? observedAt}) {
    return SpectrumObservationsCompanion(
      id: id ?? this.id,
      frequency: frequency ?? this.frequency,
      noiseLevelDbm: noiseLevelDbm ?? this.noiseLevelDbm,
      hourOfDay: hourOfDay ?? this.hourOfDay,
      dayOfWeek: dayOfWeek ?? this.dayOfWeek,
      qualityScore: qualityScore ?? this.qualityScore,
      wasSelected: wasSelected ?? this.wasSelected,
      observedAt: observedAt ?? this.observedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (frequency.present) {
      map['frequency'] = Variable<double>(frequency.value);
    }
    if (noiseLevelDbm.present) {
      map['noise_level_dbm'] = Variable<double>(noiseLevelDbm.value);
    }
    if (hourOfDay.present) {
      map['hour_of_day'] = Variable<int>(hourOfDay.value);
    }
    if (dayOfWeek.present) {
      map['day_of_week'] = Variable<int>(dayOfWeek.value);
    }
    if (qualityScore.present) {
      map['quality_score'] = Variable<double>(qualityScore.value);
    }
    if (wasSelected.present) {
      map['was_selected'] = Variable<bool>(wasSelected.value);
    }
    if (observedAt.present) {
      map['observed_at'] = Variable<DateTime>(observedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SpectrumObservationsCompanion(')
          ..write('id: $id, ')
          ..write('frequency: $frequency, ')
          ..write('noiseLevelDbm: $noiseLevelDbm, ')
          ..write('hourOfDay: $hourOfDay, ')
          ..write('dayOfWeek: $dayOfWeek, ')
          ..write('qualityScore: $qualityScore, ')
          ..write('wasSelected: $wasSelected, ')
          ..write('observedAt: $observedAt')
          ..write(')'))
        .toString();
  }
}

class $MeshOutboxTable extends MeshOutbox
    with TableInfo<$MeshOutboxTable, MeshOutboxData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MeshOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _packetIdMeta =
      const VerificationMeta('packetId');
  @override
  late final GeneratedColumn<String> packetId = GeneratedColumn<String>(
      'packet_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _toIdMeta = const VerificationMeta('toId');
  @override
  late final GeneratedColumn<String> toId = GeneratedColumn<String>(
      'to_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _relayIdMeta =
      const VerificationMeta('relayId');
  @override
  late final GeneratedColumn<String> relayId = GeneratedColumn<String>(
      'relay_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadMeta =
      const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
      'payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _attemptsMeta =
      const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
      'attempts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
      'created_at', aliasedName, false,
      type: DriftSqlType.dateTime,
      requiredDuringInsert: false,
      defaultValue: currentDateAndTime);
  static const VerificationMeta _expiresAtMeta =
      const VerificationMeta('expiresAt');
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
      'expires_at', aliasedName, false,
      type: DriftSqlType.dateTime, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns =>
      [packetId, toId, relayId, payload, attempts, createdAt, expiresAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'mesh_outbox';
  @override
  VerificationContext validateIntegrity(Insertable<MeshOutboxData> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('packet_id')) {
      context.handle(_packetIdMeta,
          packetId.isAcceptableOrUnknown(data['packet_id']!, _packetIdMeta));
    } else if (isInserting) {
      context.missing(_packetIdMeta);
    }
    if (data.containsKey('to_id')) {
      context.handle(
          _toIdMeta, toId.isAcceptableOrUnknown(data['to_id']!, _toIdMeta));
    } else if (isInserting) {
      context.missing(_toIdMeta);
    }
    if (data.containsKey('relay_id')) {
      context.handle(_relayIdMeta,
          relayId.isAcceptableOrUnknown(data['relay_id']!, _relayIdMeta));
    } else if (isInserting) {
      context.missing(_relayIdMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta,
          payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta,
          attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('expires_at')) {
      context.handle(_expiresAtMeta,
          expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta));
    } else if (isInserting) {
      context.missing(_expiresAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {packetId};
  @override
  MeshOutboxData map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MeshOutboxData(
      packetId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}packet_id'])!,
      toId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}to_id'])!,
      relayId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}relay_id'])!,
      payload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
      attempts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}created_at'])!,
      expiresAt: attachedDatabase.typeMapping
          .read(DriftSqlType.dateTime, data['${effectivePrefix}expires_at'])!,
    );
  }

  @override
  $MeshOutboxTable createAlias(String alias) {
    return $MeshOutboxTable(attachedDatabase, alias);
  }
}

class MeshOutboxData extends DataClass implements Insertable<MeshOutboxData> {
  final String packetId;
  final String toId;
  final String relayId;
  final String payload;
  final int attempts;
  final DateTime createdAt;
  final DateTime expiresAt;
  const MeshOutboxData(
      {required this.packetId,
      required this.toId,
      required this.relayId,
      required this.payload,
      required this.attempts,
      required this.createdAt,
      required this.expiresAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['packet_id'] = Variable<String>(packetId);
    map['to_id'] = Variable<String>(toId);
    map['relay_id'] = Variable<String>(relayId);
    map['payload'] = Variable<String>(payload);
    map['attempts'] = Variable<int>(attempts);
    map['created_at'] = Variable<DateTime>(createdAt);
    map['expires_at'] = Variable<DateTime>(expiresAt);
    return map;
  }

  MeshOutboxCompanion toCompanion(bool nullToAbsent) {
    return MeshOutboxCompanion(
      packetId: Value(packetId),
      toId: Value(toId),
      relayId: Value(relayId),
      payload: Value(payload),
      attempts: Value(attempts),
      createdAt: Value(createdAt),
      expiresAt: Value(expiresAt),
    );
  }

  factory MeshOutboxData.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MeshOutboxData(
      packetId: serializer.fromJson<String>(json['packetId']),
      toId: serializer.fromJson<String>(json['toId']),
      relayId: serializer.fromJson<String>(json['relayId']),
      payload: serializer.fromJson<String>(json['payload']),
      attempts: serializer.fromJson<int>(json['attempts']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      expiresAt: serializer.fromJson<DateTime>(json['expiresAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'packetId': serializer.toJson<String>(packetId),
      'toId': serializer.toJson<String>(toId),
      'relayId': serializer.toJson<String>(relayId),
      'payload': serializer.toJson<String>(payload),
      'attempts': serializer.toJson<int>(attempts),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'expiresAt': serializer.toJson<DateTime>(expiresAt),
    };
  }

  MeshOutboxData copyWith(
          {String? packetId,
          String? toId,
          String? relayId,
          String? payload,
          int? attempts,
          DateTime? createdAt,
          DateTime? expiresAt}) =>
      MeshOutboxData(
        packetId: packetId ?? this.packetId,
        toId: toId ?? this.toId,
        relayId: relayId ?? this.relayId,
        payload: payload ?? this.payload,
        attempts: attempts ?? this.attempts,
        createdAt: createdAt ?? this.createdAt,
        expiresAt: expiresAt ?? this.expiresAt,
      );
  MeshOutboxData copyWithCompanion(MeshOutboxCompanion data) {
    return MeshOutboxData(
      packetId: data.packetId.present ? data.packetId.value : this.packetId,
      toId: data.toId.present ? data.toId.value : this.toId,
      relayId: data.relayId.present ? data.relayId.value : this.relayId,
      payload: data.payload.present ? data.payload.value : this.payload,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MeshOutboxData(')
          ..write('packetId: $packetId, ')
          ..write('toId: $toId, ')
          ..write('relayId: $relayId, ')
          ..write('payload: $payload, ')
          ..write('attempts: $attempts, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      packetId, toId, relayId, payload, attempts, createdAt, expiresAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MeshOutboxData &&
          other.packetId == this.packetId &&
          other.toId == this.toId &&
          other.relayId == this.relayId &&
          other.payload == this.payload &&
          other.attempts == this.attempts &&
          other.createdAt == this.createdAt &&
          other.expiresAt == this.expiresAt);
}

class MeshOutboxCompanion extends UpdateCompanion<MeshOutboxData> {
  final Value<String> packetId;
  final Value<String> toId;
  final Value<String> relayId;
  final Value<String> payload;
  final Value<int> attempts;
  final Value<DateTime> createdAt;
  final Value<DateTime> expiresAt;
  final Value<int> rowid;
  const MeshOutboxCompanion({
    this.packetId = const Value.absent(),
    this.toId = const Value.absent(),
    this.relayId = const Value.absent(),
    this.payload = const Value.absent(),
    this.attempts = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MeshOutboxCompanion.insert({
    required String packetId,
    required String toId,
    required String relayId,
    required String payload,
    this.attempts = const Value.absent(),
    this.createdAt = const Value.absent(),
    required DateTime expiresAt,
    this.rowid = const Value.absent(),
  })  : packetId = Value(packetId),
        toId = Value(toId),
        relayId = Value(relayId),
        payload = Value(payload),
        expiresAt = Value(expiresAt);
  static Insertable<MeshOutboxData> custom({
    Expression<String>? packetId,
    Expression<String>? toId,
    Expression<String>? relayId,
    Expression<String>? payload,
    Expression<int>? attempts,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? expiresAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (packetId != null) 'packet_id': packetId,
      if (toId != null) 'to_id': toId,
      if (relayId != null) 'relay_id': relayId,
      if (payload != null) 'payload': payload,
      if (attempts != null) 'attempts': attempts,
      if (createdAt != null) 'created_at': createdAt,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MeshOutboxCompanion copyWith(
      {Value<String>? packetId,
      Value<String>? toId,
      Value<String>? relayId,
      Value<String>? payload,
      Value<int>? attempts,
      Value<DateTime>? createdAt,
      Value<DateTime>? expiresAt,
      Value<int>? rowid}) {
    return MeshOutboxCompanion(
      packetId: packetId ?? this.packetId,
      toId: toId ?? this.toId,
      relayId: relayId ?? this.relayId,
      payload: payload ?? this.payload,
      attempts: attempts ?? this.attempts,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (packetId.present) {
      map['packet_id'] = Variable<String>(packetId.value);
    }
    if (toId.present) {
      map['to_id'] = Variable<String>(toId.value);
    }
    if (relayId.present) {
      map['relay_id'] = Variable<String>(relayId.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MeshOutboxCompanion(')
          ..write('packetId: $packetId, ')
          ..write('toId: $toId, ')
          ..write('relayId: $relayId, ')
          ..write('payload: $payload, ')
          ..write('attempts: $attempts, ')
          ..write('createdAt: $createdAt, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$VeilLocalDatabase extends GeneratedDatabase {
  _$VeilLocalDatabase(QueryExecutor e) : super(e);
  $VeilLocalDatabaseManager get managers => $VeilLocalDatabaseManager(this);
  late final $FriendConfigsTable friendConfigs = $FriendConfigsTable(this);
  late final $LocalMessagesTable localMessages = $LocalMessagesTable(this);
  late final $RadioStatesTable radioStates = $RadioStatesTable(this);
  late final $SpectrumObservationsTable spectrumObservations =
      $SpectrumObservationsTable(this);
  late final $MeshOutboxTable meshOutbox = $MeshOutboxTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        friendConfigs,
        localMessages,
        radioStates,
        spectrumObservations,
        meshOutbox
      ];
}

typedef $$FriendConfigsTableCreateCompanionBuilder = FriendConfigsCompanion
    Function({
  required String id,
  required String friendId,
  required String friendUsername,
  required String friendPublicKey,
  required double primaryFrequency,
  required String backupFrequencies,
  required String beaconPattern,
  Value<int> beaconIntervalSeconds,
  Value<int> protocolVersion,
  required DateTime pairedAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});
typedef $$FriendConfigsTableUpdateCompanionBuilder = FriendConfigsCompanion
    Function({
  Value<String> id,
  Value<String> friendId,
  Value<String> friendUsername,
  Value<String> friendPublicKey,
  Value<double> primaryFrequency,
  Value<String> backupFrequencies,
  Value<String> beaconPattern,
  Value<int> beaconIntervalSeconds,
  Value<int> protocolVersion,
  Value<DateTime> pairedAt,
  Value<DateTime> updatedAt,
  Value<int> rowid,
});

final class $$FriendConfigsTableReferences extends BaseReferences<
    _$VeilLocalDatabase, $FriendConfigsTable, StoredFriend> {
  $$FriendConfigsTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$LocalMessagesTable, List<LocalMessage>>
      _localMessagesRefsTable(_$VeilLocalDatabase db) =>
          MultiTypedResultKey.fromTable(db.localMessages,
              aliasName: $_aliasNameGenerator(
                  db.friendConfigs.friendId, db.localMessages.friendId));

  $$LocalMessagesTableProcessedTableManager get localMessagesRefs {
    final manager = $$LocalMessagesTableTableManager($_db, $_db.localMessages)
        .filter((f) => f.friendId.friendId($_item.friendId));

    final cache = $_typedResult.readTableOrNull(_localMessagesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$RadioStatesTable, List<RadioState>>
      _radioStatesRefsTable(_$VeilLocalDatabase db) =>
          MultiTypedResultKey.fromTable(db.radioStates,
              aliasName: $_aliasNameGenerator(
                  db.friendConfigs.friendId, db.radioStates.friendId));

  $$RadioStatesTableProcessedTableManager get radioStatesRefs {
    final manager = $$RadioStatesTableTableManager($_db, $_db.radioStates)
        .filter((f) => f.friendId.friendId($_item.friendId));

    final cache = $_typedResult.readTableOrNull(_radioStatesRefsTable($_db));
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$FriendConfigsTableFilterComposer
    extends Composer<_$VeilLocalDatabase, $FriendConfigsTable> {
  $$FriendConfigsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get friendId => $composableBuilder(
      column: $table.friendId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get friendUsername => $composableBuilder(
      column: $table.friendUsername,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get friendPublicKey => $composableBuilder(
      column: $table.friendPublicKey,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get primaryFrequency => $composableBuilder(
      column: $table.primaryFrequency,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get backupFrequencies => $composableBuilder(
      column: $table.backupFrequencies,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get beaconPattern => $composableBuilder(
      column: $table.beaconPattern, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get beaconIntervalSeconds => $composableBuilder(
      column: $table.beaconIntervalSeconds,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get protocolVersion => $composableBuilder(
      column: $table.protocolVersion,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get pairedAt => $composableBuilder(
      column: $table.pairedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> localMessagesRefs(
      Expression<bool> Function($$LocalMessagesTableFilterComposer f) f) {
    final $$LocalMessagesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.localMessages,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$LocalMessagesTableFilterComposer(
              $db: $db,
              $table: $db.localMessages,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<bool> radioStatesRefs(
      Expression<bool> Function($$RadioStatesTableFilterComposer f) f) {
    final $$RadioStatesTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.radioStates,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RadioStatesTableFilterComposer(
              $db: $db,
              $table: $db.radioStates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FriendConfigsTableOrderingComposer
    extends Composer<_$VeilLocalDatabase, $FriendConfigsTable> {
  $$FriendConfigsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get friendId => $composableBuilder(
      column: $table.friendId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get friendUsername => $composableBuilder(
      column: $table.friendUsername,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get friendPublicKey => $composableBuilder(
      column: $table.friendPublicKey,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get primaryFrequency => $composableBuilder(
      column: $table.primaryFrequency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get backupFrequencies => $composableBuilder(
      column: $table.backupFrequencies,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get beaconPattern => $composableBuilder(
      column: $table.beaconPattern,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get beaconIntervalSeconds => $composableBuilder(
      column: $table.beaconIntervalSeconds,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get protocolVersion => $composableBuilder(
      column: $table.protocolVersion,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get pairedAt => $composableBuilder(
      column: $table.pairedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$FriendConfigsTableAnnotationComposer
    extends Composer<_$VeilLocalDatabase, $FriendConfigsTable> {
  $$FriendConfigsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get friendId =>
      $composableBuilder(column: $table.friendId, builder: (column) => column);

  GeneratedColumn<String> get friendUsername => $composableBuilder(
      column: $table.friendUsername, builder: (column) => column);

  GeneratedColumn<String> get friendPublicKey => $composableBuilder(
      column: $table.friendPublicKey, builder: (column) => column);

  GeneratedColumn<double> get primaryFrequency => $composableBuilder(
      column: $table.primaryFrequency, builder: (column) => column);

  GeneratedColumn<String> get backupFrequencies => $composableBuilder(
      column: $table.backupFrequencies, builder: (column) => column);

  GeneratedColumn<String> get beaconPattern => $composableBuilder(
      column: $table.beaconPattern, builder: (column) => column);

  GeneratedColumn<int> get beaconIntervalSeconds => $composableBuilder(
      column: $table.beaconIntervalSeconds, builder: (column) => column);

  GeneratedColumn<int> get protocolVersion => $composableBuilder(
      column: $table.protocolVersion, builder: (column) => column);

  GeneratedColumn<DateTime> get pairedAt =>
      $composableBuilder(column: $table.pairedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> localMessagesRefs<T extends Object>(
      Expression<T> Function($$LocalMessagesTableAnnotationComposer a) f) {
    final $$LocalMessagesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.localMessages,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$LocalMessagesTableAnnotationComposer(
              $db: $db,
              $table: $db.localMessages,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }

  Expression<T> radioStatesRefs<T extends Object>(
      Expression<T> Function($$RadioStatesTableAnnotationComposer a) f) {
    final $$RadioStatesTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.radioStates,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$RadioStatesTableAnnotationComposer(
              $db: $db,
              $table: $db.radioStates,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return f(composer);
  }
}

class $$FriendConfigsTableTableManager extends RootTableManager<
    _$VeilLocalDatabase,
    $FriendConfigsTable,
    StoredFriend,
    $$FriendConfigsTableFilterComposer,
    $$FriendConfigsTableOrderingComposer,
    $$FriendConfigsTableAnnotationComposer,
    $$FriendConfigsTableCreateCompanionBuilder,
    $$FriendConfigsTableUpdateCompanionBuilder,
    (StoredFriend, $$FriendConfigsTableReferences),
    StoredFriend,
    PrefetchHooks Function({bool localMessagesRefs, bool radioStatesRefs})> {
  $$FriendConfigsTableTableManager(
      _$VeilLocalDatabase db, $FriendConfigsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$FriendConfigsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$FriendConfigsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$FriendConfigsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> friendId = const Value.absent(),
            Value<String> friendUsername = const Value.absent(),
            Value<String> friendPublicKey = const Value.absent(),
            Value<double> primaryFrequency = const Value.absent(),
            Value<String> backupFrequencies = const Value.absent(),
            Value<String> beaconPattern = const Value.absent(),
            Value<int> beaconIntervalSeconds = const Value.absent(),
            Value<int> protocolVersion = const Value.absent(),
            Value<DateTime> pairedAt = const Value.absent(),
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FriendConfigsCompanion(
            id: id,
            friendId: friendId,
            friendUsername: friendUsername,
            friendPublicKey: friendPublicKey,
            primaryFrequency: primaryFrequency,
            backupFrequencies: backupFrequencies,
            beaconPattern: beaconPattern,
            beaconIntervalSeconds: beaconIntervalSeconds,
            protocolVersion: protocolVersion,
            pairedAt: pairedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String friendId,
            required String friendUsername,
            required String friendPublicKey,
            required double primaryFrequency,
            required String backupFrequencies,
            required String beaconPattern,
            Value<int> beaconIntervalSeconds = const Value.absent(),
            Value<int> protocolVersion = const Value.absent(),
            required DateTime pairedAt,
            Value<DateTime> updatedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              FriendConfigsCompanion.insert(
            id: id,
            friendId: friendId,
            friendUsername: friendUsername,
            friendPublicKey: friendPublicKey,
            primaryFrequency: primaryFrequency,
            backupFrequencies: backupFrequencies,
            beaconPattern: beaconPattern,
            beaconIntervalSeconds: beaconIntervalSeconds,
            protocolVersion: protocolVersion,
            pairedAt: pairedAt,
            updatedAt: updatedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$FriendConfigsTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: (
              {localMessagesRefs = false, radioStatesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (localMessagesRefs) db.localMessages,
                if (radioStatesRefs) db.radioStates
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (localMessagesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$FriendConfigsTableReferences
                            ._localMessagesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$FriendConfigsTableReferences(db, table, p0)
                                .localMessagesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.friendId == item.friendId),
                        typedResults: items),
                  if (radioStatesRefs)
                    await $_getPrefetchedData(
                        currentTable: table,
                        referencedTable: $$FriendConfigsTableReferences
                            ._radioStatesRefsTable(db),
                        managerFromTypedResult: (p0) =>
                            $$FriendConfigsTableReferences(db, table, p0)
                                .radioStatesRefs,
                        referencedItemsForCurrentItem:
                            (item, referencedItems) => referencedItems
                                .where((e) => e.friendId == item.friendId),
                        typedResults: items)
                ];
              },
            );
          },
        ));
}

typedef $$FriendConfigsTableProcessedTableManager = ProcessedTableManager<
    _$VeilLocalDatabase,
    $FriendConfigsTable,
    StoredFriend,
    $$FriendConfigsTableFilterComposer,
    $$FriendConfigsTableOrderingComposer,
    $$FriendConfigsTableAnnotationComposer,
    $$FriendConfigsTableCreateCompanionBuilder,
    $$FriendConfigsTableUpdateCompanionBuilder,
    (StoredFriend, $$FriendConfigsTableReferences),
    StoredFriend,
    PrefetchHooks Function({bool localMessagesRefs, bool radioStatesRefs})>;
typedef $$LocalMessagesTableCreateCompanionBuilder = LocalMessagesCompanion
    Function({
  required String id,
  required String friendId,
  required String encryptedContent,
  required bool isSent,
  Value<int> status,
  Value<int> channel,
  required DateTime timestamp,
  Value<DateTime> createdAt,
  Value<int> rowid,
});
typedef $$LocalMessagesTableUpdateCompanionBuilder = LocalMessagesCompanion
    Function({
  Value<String> id,
  Value<String> friendId,
  Value<String> encryptedContent,
  Value<bool> isSent,
  Value<int> status,
  Value<int> channel,
  Value<DateTime> timestamp,
  Value<DateTime> createdAt,
  Value<int> rowid,
});

final class $$LocalMessagesTableReferences extends BaseReferences<
    _$VeilLocalDatabase, $LocalMessagesTable, LocalMessage> {
  $$LocalMessagesTableReferences(
      super.$_db, super.$_table, super.$_typedResult);

  static $FriendConfigsTable _friendIdTable(_$VeilLocalDatabase db) =>
      db.friendConfigs.createAlias($_aliasNameGenerator(
          db.localMessages.friendId, db.friendConfigs.friendId));

  $$FriendConfigsTableProcessedTableManager? get friendId {
    if ($_item.friendId == null) return null;
    final manager = $$FriendConfigsTableTableManager($_db, $_db.friendConfigs)
        .filter((f) => f.friendId($_item.friendId!));
    final item = $_typedResult.readTableOrNull(_friendIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$LocalMessagesTableFilterComposer
    extends Composer<_$VeilLocalDatabase, $LocalMessagesTable> {
  $$LocalMessagesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get encryptedContent => $composableBuilder(
      column: $table.encryptedContent,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isSent => $composableBuilder(
      column: $table.isSent, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get channel => $composableBuilder(
      column: $table.channel, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  $$FriendConfigsTableFilterComposer get friendId {
    final $$FriendConfigsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableFilterComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$LocalMessagesTableOrderingComposer
    extends Composer<_$VeilLocalDatabase, $LocalMessagesTable> {
  $$LocalMessagesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get encryptedContent => $composableBuilder(
      column: $table.encryptedContent,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isSent => $composableBuilder(
      column: $table.isSent, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get channel => $composableBuilder(
      column: $table.channel, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get timestamp => $composableBuilder(
      column: $table.timestamp, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  $$FriendConfigsTableOrderingComposer get friendId {
    final $$FriendConfigsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableOrderingComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$LocalMessagesTableAnnotationComposer
    extends Composer<_$VeilLocalDatabase, $LocalMessagesTable> {
  $$LocalMessagesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get encryptedContent => $composableBuilder(
      column: $table.encryptedContent, builder: (column) => column);

  GeneratedColumn<bool> get isSent =>
      $composableBuilder(column: $table.isSent, builder: (column) => column);

  GeneratedColumn<int> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get channel =>
      $composableBuilder(column: $table.channel, builder: (column) => column);

  GeneratedColumn<DateTime> get timestamp =>
      $composableBuilder(column: $table.timestamp, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$FriendConfigsTableAnnotationComposer get friendId {
    final $$FriendConfigsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableAnnotationComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$LocalMessagesTableTableManager extends RootTableManager<
    _$VeilLocalDatabase,
    $LocalMessagesTable,
    LocalMessage,
    $$LocalMessagesTableFilterComposer,
    $$LocalMessagesTableOrderingComposer,
    $$LocalMessagesTableAnnotationComposer,
    $$LocalMessagesTableCreateCompanionBuilder,
    $$LocalMessagesTableUpdateCompanionBuilder,
    (LocalMessage, $$LocalMessagesTableReferences),
    LocalMessage,
    PrefetchHooks Function({bool friendId})> {
  $$LocalMessagesTableTableManager(
      _$VeilLocalDatabase db, $LocalMessagesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$LocalMessagesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$LocalMessagesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$LocalMessagesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> friendId = const Value.absent(),
            Value<String> encryptedContent = const Value.absent(),
            Value<bool> isSent = const Value.absent(),
            Value<int> status = const Value.absent(),
            Value<int> channel = const Value.absent(),
            Value<DateTime> timestamp = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalMessagesCompanion(
            id: id,
            friendId: friendId,
            encryptedContent: encryptedContent,
            isSent: isSent,
            status: status,
            channel: channel,
            timestamp: timestamp,
            createdAt: createdAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String friendId,
            required String encryptedContent,
            required bool isSent,
            Value<int> status = const Value.absent(),
            Value<int> channel = const Value.absent(),
            required DateTime timestamp,
            Value<DateTime> createdAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              LocalMessagesCompanion.insert(
            id: id,
            friendId: friendId,
            encryptedContent: encryptedContent,
            isSent: isSent,
            status: status,
            channel: channel,
            timestamp: timestamp,
            createdAt: createdAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$LocalMessagesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({friendId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (friendId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.friendId,
                    referencedTable:
                        $$LocalMessagesTableReferences._friendIdTable(db),
                    referencedColumn: $$LocalMessagesTableReferences
                        ._friendIdTable(db)
                        .friendId,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$LocalMessagesTableProcessedTableManager = ProcessedTableManager<
    _$VeilLocalDatabase,
    $LocalMessagesTable,
    LocalMessage,
    $$LocalMessagesTableFilterComposer,
    $$LocalMessagesTableOrderingComposer,
    $$LocalMessagesTableAnnotationComposer,
    $$LocalMessagesTableCreateCompanionBuilder,
    $$LocalMessagesTableUpdateCompanionBuilder,
    (LocalMessage, $$LocalMessagesTableReferences),
    LocalMessage,
    PrefetchHooks Function({bool friendId})>;
typedef $$RadioStatesTableCreateCompanionBuilder = RadioStatesCompanion
    Function({
  required String friendId,
  required double activeFrequency,
  Value<double> signalStrength,
  Value<double> quality,
  Value<int> hopCount,
  Value<bool> isConnected,
  Value<DateTime?> lastBeaconAt,
  Value<DateTime?> connectedAt,
  Value<int> rowid,
});
typedef $$RadioStatesTableUpdateCompanionBuilder = RadioStatesCompanion
    Function({
  Value<String> friendId,
  Value<double> activeFrequency,
  Value<double> signalStrength,
  Value<double> quality,
  Value<int> hopCount,
  Value<bool> isConnected,
  Value<DateTime?> lastBeaconAt,
  Value<DateTime?> connectedAt,
  Value<int> rowid,
});

final class $$RadioStatesTableReferences
    extends BaseReferences<_$VeilLocalDatabase, $RadioStatesTable, RadioState> {
  $$RadioStatesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $FriendConfigsTable _friendIdTable(_$VeilLocalDatabase db) =>
      db.friendConfigs.createAlias($_aliasNameGenerator(
          db.radioStates.friendId, db.friendConfigs.friendId));

  $$FriendConfigsTableProcessedTableManager? get friendId {
    if ($_item.friendId == null) return null;
    final manager = $$FriendConfigsTableTableManager($_db, $_db.friendConfigs)
        .filter((f) => f.friendId($_item.friendId!));
    final item = $_typedResult.readTableOrNull(_friendIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
        manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$RadioStatesTableFilterComposer
    extends Composer<_$VeilLocalDatabase, $RadioStatesTable> {
  $$RadioStatesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<double> get activeFrequency => $composableBuilder(
      column: $table.activeFrequency,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get signalStrength => $composableBuilder(
      column: $table.signalStrength,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get quality => $composableBuilder(
      column: $table.quality, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hopCount => $composableBuilder(
      column: $table.hopCount, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isConnected => $composableBuilder(
      column: $table.isConnected, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get lastBeaconAt => $composableBuilder(
      column: $table.lastBeaconAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get connectedAt => $composableBuilder(
      column: $table.connectedAt, builder: (column) => ColumnFilters(column));

  $$FriendConfigsTableFilterComposer get friendId {
    final $$FriendConfigsTableFilterComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableFilterComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RadioStatesTableOrderingComposer
    extends Composer<_$VeilLocalDatabase, $RadioStatesTable> {
  $$RadioStatesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<double> get activeFrequency => $composableBuilder(
      column: $table.activeFrequency,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get signalStrength => $composableBuilder(
      column: $table.signalStrength,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get quality => $composableBuilder(
      column: $table.quality, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hopCount => $composableBuilder(
      column: $table.hopCount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isConnected => $composableBuilder(
      column: $table.isConnected, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get lastBeaconAt => $composableBuilder(
      column: $table.lastBeaconAt,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get connectedAt => $composableBuilder(
      column: $table.connectedAt, builder: (column) => ColumnOrderings(column));

  $$FriendConfigsTableOrderingComposer get friendId {
    final $$FriendConfigsTableOrderingComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableOrderingComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RadioStatesTableAnnotationComposer
    extends Composer<_$VeilLocalDatabase, $RadioStatesTable> {
  $$RadioStatesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<double> get activeFrequency => $composableBuilder(
      column: $table.activeFrequency, builder: (column) => column);

  GeneratedColumn<double> get signalStrength => $composableBuilder(
      column: $table.signalStrength, builder: (column) => column);

  GeneratedColumn<double> get quality =>
      $composableBuilder(column: $table.quality, builder: (column) => column);

  GeneratedColumn<int> get hopCount =>
      $composableBuilder(column: $table.hopCount, builder: (column) => column);

  GeneratedColumn<bool> get isConnected => $composableBuilder(
      column: $table.isConnected, builder: (column) => column);

  GeneratedColumn<DateTime> get lastBeaconAt => $composableBuilder(
      column: $table.lastBeaconAt, builder: (column) => column);

  GeneratedColumn<DateTime> get connectedAt => $composableBuilder(
      column: $table.connectedAt, builder: (column) => column);

  $$FriendConfigsTableAnnotationComposer get friendId {
    final $$FriendConfigsTableAnnotationComposer composer = $composerBuilder(
        composer: this,
        getCurrentColumn: (t) => t.friendId,
        referencedTable: $db.friendConfigs,
        getReferencedColumn: (t) => t.friendId,
        builder: (joinBuilder,
                {$addJoinBuilderToRootComposer,
                $removeJoinBuilderFromRootComposer}) =>
            $$FriendConfigsTableAnnotationComposer(
              $db: $db,
              $table: $db.friendConfigs,
              $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
              joinBuilder: joinBuilder,
              $removeJoinBuilderFromRootComposer:
                  $removeJoinBuilderFromRootComposer,
            ));
    return composer;
  }
}

class $$RadioStatesTableTableManager extends RootTableManager<
    _$VeilLocalDatabase,
    $RadioStatesTable,
    RadioState,
    $$RadioStatesTableFilterComposer,
    $$RadioStatesTableOrderingComposer,
    $$RadioStatesTableAnnotationComposer,
    $$RadioStatesTableCreateCompanionBuilder,
    $$RadioStatesTableUpdateCompanionBuilder,
    (RadioState, $$RadioStatesTableReferences),
    RadioState,
    PrefetchHooks Function({bool friendId})> {
  $$RadioStatesTableTableManager(
      _$VeilLocalDatabase db, $RadioStatesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$RadioStatesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RadioStatesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RadioStatesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> friendId = const Value.absent(),
            Value<double> activeFrequency = const Value.absent(),
            Value<double> signalStrength = const Value.absent(),
            Value<double> quality = const Value.absent(),
            Value<int> hopCount = const Value.absent(),
            Value<bool> isConnected = const Value.absent(),
            Value<DateTime?> lastBeaconAt = const Value.absent(),
            Value<DateTime?> connectedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RadioStatesCompanion(
            friendId: friendId,
            activeFrequency: activeFrequency,
            signalStrength: signalStrength,
            quality: quality,
            hopCount: hopCount,
            isConnected: isConnected,
            lastBeaconAt: lastBeaconAt,
            connectedAt: connectedAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String friendId,
            required double activeFrequency,
            Value<double> signalStrength = const Value.absent(),
            Value<double> quality = const Value.absent(),
            Value<int> hopCount = const Value.absent(),
            Value<bool> isConnected = const Value.absent(),
            Value<DateTime?> lastBeaconAt = const Value.absent(),
            Value<DateTime?> connectedAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              RadioStatesCompanion.insert(
            friendId: friendId,
            activeFrequency: activeFrequency,
            signalStrength: signalStrength,
            quality: quality,
            hopCount: hopCount,
            isConnected: isConnected,
            lastBeaconAt: lastBeaconAt,
            connectedAt: connectedAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (
                    e.readTable(table),
                    $$RadioStatesTableReferences(db, table, e)
                  ))
              .toList(),
          prefetchHooksCallback: ({friendId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins: <
                  T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic>>(state) {
                if (friendId) {
                  state = state.withJoin(
                    currentTable: table,
                    currentColumn: table.friendId,
                    referencedTable:
                        $$RadioStatesTableReferences._friendIdTable(db),
                    referencedColumn: $$RadioStatesTableReferences
                        ._friendIdTable(db)
                        .friendId,
                  ) as T;
                }

                return state;
              },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ));
}

typedef $$RadioStatesTableProcessedTableManager = ProcessedTableManager<
    _$VeilLocalDatabase,
    $RadioStatesTable,
    RadioState,
    $$RadioStatesTableFilterComposer,
    $$RadioStatesTableOrderingComposer,
    $$RadioStatesTableAnnotationComposer,
    $$RadioStatesTableCreateCompanionBuilder,
    $$RadioStatesTableUpdateCompanionBuilder,
    (RadioState, $$RadioStatesTableReferences),
    RadioState,
    PrefetchHooks Function({bool friendId})>;
typedef $$SpectrumObservationsTableCreateCompanionBuilder
    = SpectrumObservationsCompanion Function({
  Value<int> id,
  required double frequency,
  required double noiseLevelDbm,
  required int hourOfDay,
  required int dayOfWeek,
  required double qualityScore,
  Value<bool> wasSelected,
  Value<DateTime> observedAt,
});
typedef $$SpectrumObservationsTableUpdateCompanionBuilder
    = SpectrumObservationsCompanion Function({
  Value<int> id,
  Value<double> frequency,
  Value<double> noiseLevelDbm,
  Value<int> hourOfDay,
  Value<int> dayOfWeek,
  Value<double> qualityScore,
  Value<bool> wasSelected,
  Value<DateTime> observedAt,
});

class $$SpectrumObservationsTableFilterComposer
    extends Composer<_$VeilLocalDatabase, $SpectrumObservationsTable> {
  $$SpectrumObservationsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get noiseLevelDbm => $composableBuilder(
      column: $table.noiseLevelDbm, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get hourOfDay => $composableBuilder(
      column: $table.hourOfDay, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get dayOfWeek => $composableBuilder(
      column: $table.dayOfWeek, builder: (column) => ColumnFilters(column));

  ColumnFilters<double> get qualityScore => $composableBuilder(
      column: $table.qualityScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get wasSelected => $composableBuilder(
      column: $table.wasSelected, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get observedAt => $composableBuilder(
      column: $table.observedAt, builder: (column) => ColumnFilters(column));
}

class $$SpectrumObservationsTableOrderingComposer
    extends Composer<_$VeilLocalDatabase, $SpectrumObservationsTable> {
  $$SpectrumObservationsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get frequency => $composableBuilder(
      column: $table.frequency, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get noiseLevelDbm => $composableBuilder(
      column: $table.noiseLevelDbm,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get hourOfDay => $composableBuilder(
      column: $table.hourOfDay, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get dayOfWeek => $composableBuilder(
      column: $table.dayOfWeek, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<double> get qualityScore => $composableBuilder(
      column: $table.qualityScore,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get wasSelected => $composableBuilder(
      column: $table.wasSelected, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get observedAt => $composableBuilder(
      column: $table.observedAt, builder: (column) => ColumnOrderings(column));
}

class $$SpectrumObservationsTableAnnotationComposer
    extends Composer<_$VeilLocalDatabase, $SpectrumObservationsTable> {
  $$SpectrumObservationsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<double> get frequency =>
      $composableBuilder(column: $table.frequency, builder: (column) => column);

  GeneratedColumn<double> get noiseLevelDbm => $composableBuilder(
      column: $table.noiseLevelDbm, builder: (column) => column);

  GeneratedColumn<int> get hourOfDay =>
      $composableBuilder(column: $table.hourOfDay, builder: (column) => column);

  GeneratedColumn<int> get dayOfWeek =>
      $composableBuilder(column: $table.dayOfWeek, builder: (column) => column);

  GeneratedColumn<double> get qualityScore => $composableBuilder(
      column: $table.qualityScore, builder: (column) => column);

  GeneratedColumn<bool> get wasSelected => $composableBuilder(
      column: $table.wasSelected, builder: (column) => column);

  GeneratedColumn<DateTime> get observedAt => $composableBuilder(
      column: $table.observedAt, builder: (column) => column);
}

class $$SpectrumObservationsTableTableManager extends RootTableManager<
    _$VeilLocalDatabase,
    $SpectrumObservationsTable,
    SpectrumObservation,
    $$SpectrumObservationsTableFilterComposer,
    $$SpectrumObservationsTableOrderingComposer,
    $$SpectrumObservationsTableAnnotationComposer,
    $$SpectrumObservationsTableCreateCompanionBuilder,
    $$SpectrumObservationsTableUpdateCompanionBuilder,
    (
      SpectrumObservation,
      BaseReferences<_$VeilLocalDatabase, $SpectrumObservationsTable,
          SpectrumObservation>
    ),
    SpectrumObservation,
    PrefetchHooks Function()> {
  $$SpectrumObservationsTableTableManager(
      _$VeilLocalDatabase db, $SpectrumObservationsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SpectrumObservationsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SpectrumObservationsTableOrderingComposer(
                  $db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SpectrumObservationsTableAnnotationComposer(
                  $db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<double> frequency = const Value.absent(),
            Value<double> noiseLevelDbm = const Value.absent(),
            Value<int> hourOfDay = const Value.absent(),
            Value<int> dayOfWeek = const Value.absent(),
            Value<double> qualityScore = const Value.absent(),
            Value<bool> wasSelected = const Value.absent(),
            Value<DateTime> observedAt = const Value.absent(),
          }) =>
              SpectrumObservationsCompanion(
            id: id,
            frequency: frequency,
            noiseLevelDbm: noiseLevelDbm,
            hourOfDay: hourOfDay,
            dayOfWeek: dayOfWeek,
            qualityScore: qualityScore,
            wasSelected: wasSelected,
            observedAt: observedAt,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required double frequency,
            required double noiseLevelDbm,
            required int hourOfDay,
            required int dayOfWeek,
            required double qualityScore,
            Value<bool> wasSelected = const Value.absent(),
            Value<DateTime> observedAt = const Value.absent(),
          }) =>
              SpectrumObservationsCompanion.insert(
            id: id,
            frequency: frequency,
            noiseLevelDbm: noiseLevelDbm,
            hourOfDay: hourOfDay,
            dayOfWeek: dayOfWeek,
            qualityScore: qualityScore,
            wasSelected: wasSelected,
            observedAt: observedAt,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SpectrumObservationsTableProcessedTableManager
    = ProcessedTableManager<
        _$VeilLocalDatabase,
        $SpectrumObservationsTable,
        SpectrumObservation,
        $$SpectrumObservationsTableFilterComposer,
        $$SpectrumObservationsTableOrderingComposer,
        $$SpectrumObservationsTableAnnotationComposer,
        $$SpectrumObservationsTableCreateCompanionBuilder,
        $$SpectrumObservationsTableUpdateCompanionBuilder,
        (
          SpectrumObservation,
          BaseReferences<_$VeilLocalDatabase, $SpectrumObservationsTable,
              SpectrumObservation>
        ),
        SpectrumObservation,
        PrefetchHooks Function()>;
typedef $$MeshOutboxTableCreateCompanionBuilder = MeshOutboxCompanion Function({
  required String packetId,
  required String toId,
  required String relayId,
  required String payload,
  Value<int> attempts,
  Value<DateTime> createdAt,
  required DateTime expiresAt,
  Value<int> rowid,
});
typedef $$MeshOutboxTableUpdateCompanionBuilder = MeshOutboxCompanion Function({
  Value<String> packetId,
  Value<String> toId,
  Value<String> relayId,
  Value<String> payload,
  Value<int> attempts,
  Value<DateTime> createdAt,
  Value<DateTime> expiresAt,
  Value<int> rowid,
});

class $$MeshOutboxTableFilterComposer
    extends Composer<_$VeilLocalDatabase, $MeshOutboxTable> {
  $$MeshOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get packetId => $composableBuilder(
      column: $table.packetId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get toId => $composableBuilder(
      column: $table.toId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get relayId => $composableBuilder(
      column: $table.relayId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get expiresAt => $composableBuilder(
      column: $table.expiresAt, builder: (column) => ColumnFilters(column));
}

class $$MeshOutboxTableOrderingComposer
    extends Composer<_$VeilLocalDatabase, $MeshOutboxTable> {
  $$MeshOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get packetId => $composableBuilder(
      column: $table.packetId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get toId => $composableBuilder(
      column: $table.toId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get relayId => $composableBuilder(
      column: $table.relayId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get expiresAt => $composableBuilder(
      column: $table.expiresAt, builder: (column) => ColumnOrderings(column));
}

class $$MeshOutboxTableAnnotationComposer
    extends Composer<_$VeilLocalDatabase, $MeshOutboxTable> {
  $$MeshOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get packetId =>
      $composableBuilder(column: $table.packetId, builder: (column) => column);

  GeneratedColumn<String> get toId =>
      $composableBuilder(column: $table.toId, builder: (column) => column);

  GeneratedColumn<String> get relayId =>
      $composableBuilder(column: $table.relayId, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);
}

class $$MeshOutboxTableTableManager extends RootTableManager<
    _$VeilLocalDatabase,
    $MeshOutboxTable,
    MeshOutboxData,
    $$MeshOutboxTableFilterComposer,
    $$MeshOutboxTableOrderingComposer,
    $$MeshOutboxTableAnnotationComposer,
    $$MeshOutboxTableCreateCompanionBuilder,
    $$MeshOutboxTableUpdateCompanionBuilder,
    (
      MeshOutboxData,
      BaseReferences<_$VeilLocalDatabase, $MeshOutboxTable, MeshOutboxData>
    ),
    MeshOutboxData,
    PrefetchHooks Function()> {
  $$MeshOutboxTableTableManager(_$VeilLocalDatabase db, $MeshOutboxTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MeshOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MeshOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MeshOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> packetId = const Value.absent(),
            Value<String> toId = const Value.absent(),
            Value<String> relayId = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            Value<DateTime> expiresAt = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              MeshOutboxCompanion(
            packetId: packetId,
            toId: toId,
            relayId: relayId,
            payload: payload,
            attempts: attempts,
            createdAt: createdAt,
            expiresAt: expiresAt,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String packetId,
            required String toId,
            required String relayId,
            required String payload,
            Value<int> attempts = const Value.absent(),
            Value<DateTime> createdAt = const Value.absent(),
            required DateTime expiresAt,
            Value<int> rowid = const Value.absent(),
          }) =>
              MeshOutboxCompanion.insert(
            packetId: packetId,
            toId: toId,
            relayId: relayId,
            payload: payload,
            attempts: attempts,
            createdAt: createdAt,
            expiresAt: expiresAt,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$MeshOutboxTableProcessedTableManager = ProcessedTableManager<
    _$VeilLocalDatabase,
    $MeshOutboxTable,
    MeshOutboxData,
    $$MeshOutboxTableFilterComposer,
    $$MeshOutboxTableOrderingComposer,
    $$MeshOutboxTableAnnotationComposer,
    $$MeshOutboxTableCreateCompanionBuilder,
    $$MeshOutboxTableUpdateCompanionBuilder,
    (
      MeshOutboxData,
      BaseReferences<_$VeilLocalDatabase, $MeshOutboxTable, MeshOutboxData>
    ),
    MeshOutboxData,
    PrefetchHooks Function()>;

class $VeilLocalDatabaseManager {
  final _$VeilLocalDatabase _db;
  $VeilLocalDatabaseManager(this._db);
  $$FriendConfigsTableTableManager get friendConfigs =>
      $$FriendConfigsTableTableManager(_db, _db.friendConfigs);
  $$LocalMessagesTableTableManager get localMessages =>
      $$LocalMessagesTableTableManager(_db, _db.localMessages);
  $$RadioStatesTableTableManager get radioStates =>
      $$RadioStatesTableTableManager(_db, _db.radioStates);
  $$SpectrumObservationsTableTableManager get spectrumObservations =>
      $$SpectrumObservationsTableTableManager(_db, _db.spectrumObservations);
  $$MeshOutboxTableTableManager get meshOutbox =>
      $$MeshOutboxTableTableManager(_db, _db.meshOutbox);
}
