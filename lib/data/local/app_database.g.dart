// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GroupsTable extends Groups with TableInfo<$GroupsTable, GroupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupsTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _syncCodeMeta = const VerificationMeta(
    'syncCode',
  );
  @override
  late final GeneratedColumn<String> syncCode = GeneratedColumn<String>(
    'sync_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _requireGkMeta = const VerificationMeta(
    'requireGk',
  );
  @override
  late final GeneratedColumn<bool> requireGk = GeneratedColumn<bool>(
    'require_gk',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("require_gk" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _showTacticalPitchMeta = const VerificationMeta(
    'showTacticalPitch',
  );
  @override
  late final GeneratedColumn<bool> showTacticalPitch = GeneratedColumn<bool>(
    'show_tactical_pitch',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("show_tactical_pitch" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  static const VerificationMeta _creatorIdMeta = const VerificationMeta(
    'creatorId',
  );
  @override
  late final GeneratedColumn<String> creatorId = GeneratedColumn<String>(
    'creator_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _inviteCodeMeta = const VerificationMeta(
    'inviteCode',
  );
  @override
  late final GeneratedColumn<String> inviteCode = GeneratedColumn<String>(
    'invite_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    syncCode,
    createdAt,
    requireGk,
    showTacticalPitch,
    creatorId,
    inviteCode,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'groups';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupRow> instance, {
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
    if (data.containsKey('sync_code')) {
      context.handle(
        _syncCodeMeta,
        syncCode.isAcceptableOrUnknown(data['sync_code']!, _syncCodeMeta),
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
    if (data.containsKey('require_gk')) {
      context.handle(
        _requireGkMeta,
        requireGk.isAcceptableOrUnknown(data['require_gk']!, _requireGkMeta),
      );
    }
    if (data.containsKey('show_tactical_pitch')) {
      context.handle(
        _showTacticalPitchMeta,
        showTacticalPitch.isAcceptableOrUnknown(
          data['show_tactical_pitch']!,
          _showTacticalPitchMeta,
        ),
      );
    }
    if (data.containsKey('creator_id')) {
      context.handle(
        _creatorIdMeta,
        creatorId.isAcceptableOrUnknown(data['creator_id']!, _creatorIdMeta),
      );
    }
    if (data.containsKey('invite_code')) {
      context.handle(
        _inviteCodeMeta,
        inviteCode.isAcceptableOrUnknown(data['invite_code']!, _inviteCodeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GroupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      syncCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}sync_code'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      requireGk: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}require_gk'],
      )!,
      showTacticalPitch: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}show_tactical_pitch'],
      )!,
      creatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creator_id'],
      ),
      inviteCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}invite_code'],
      ),
    );
  }

  @override
  $GroupsTable createAlias(String alias) {
    return $GroupsTable(attachedDatabase, alias);
  }
}

class GroupRow extends DataClass implements Insertable<GroupRow> {
  final String id;
  final String name;
  final String? syncCode;
  final String createdAt;
  final bool requireGk;
  final bool showTacticalPitch;
  final String? creatorId;
  final String? inviteCode;
  const GroupRow({
    required this.id,
    required this.name,
    this.syncCode,
    required this.createdAt,
    required this.requireGk,
    required this.showTacticalPitch,
    this.creatorId,
    this.inviteCode,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || syncCode != null) {
      map['sync_code'] = Variable<String>(syncCode);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['require_gk'] = Variable<bool>(requireGk);
    map['show_tactical_pitch'] = Variable<bool>(showTacticalPitch);
    if (!nullToAbsent || creatorId != null) {
      map['creator_id'] = Variable<String>(creatorId);
    }
    if (!nullToAbsent || inviteCode != null) {
      map['invite_code'] = Variable<String>(inviteCode);
    }
    return map;
  }

  GroupsCompanion toCompanion(bool nullToAbsent) {
    return GroupsCompanion(
      id: Value(id),
      name: Value(name),
      syncCode: syncCode == null && nullToAbsent
          ? const Value.absent()
          : Value(syncCode),
      createdAt: Value(createdAt),
      requireGk: Value(requireGk),
      showTacticalPitch: Value(showTacticalPitch),
      creatorId: creatorId == null && nullToAbsent
          ? const Value.absent()
          : Value(creatorId),
      inviteCode: inviteCode == null && nullToAbsent
          ? const Value.absent()
          : Value(inviteCode),
    );
  }

  factory GroupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      syncCode: serializer.fromJson<String?>(json['syncCode']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      requireGk: serializer.fromJson<bool>(json['requireGk']),
      showTacticalPitch: serializer.fromJson<bool>(json['showTacticalPitch']),
      creatorId: serializer.fromJson<String?>(json['creatorId']),
      inviteCode: serializer.fromJson<String?>(json['inviteCode']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'syncCode': serializer.toJson<String?>(syncCode),
      'createdAt': serializer.toJson<String>(createdAt),
      'requireGk': serializer.toJson<bool>(requireGk),
      'showTacticalPitch': serializer.toJson<bool>(showTacticalPitch),
      'creatorId': serializer.toJson<String?>(creatorId),
      'inviteCode': serializer.toJson<String?>(inviteCode),
    };
  }

  GroupRow copyWith({
    String? id,
    String? name,
    Value<String?> syncCode = const Value.absent(),
    String? createdAt,
    bool? requireGk,
    bool? showTacticalPitch,
    Value<String?> creatorId = const Value.absent(),
    Value<String?> inviteCode = const Value.absent(),
  }) => GroupRow(
    id: id ?? this.id,
    name: name ?? this.name,
    syncCode: syncCode.present ? syncCode.value : this.syncCode,
    createdAt: createdAt ?? this.createdAt,
    requireGk: requireGk ?? this.requireGk,
    showTacticalPitch: showTacticalPitch ?? this.showTacticalPitch,
    creatorId: creatorId.present ? creatorId.value : this.creatorId,
    inviteCode: inviteCode.present ? inviteCode.value : this.inviteCode,
  );
  GroupRow copyWithCompanion(GroupsCompanion data) {
    return GroupRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      syncCode: data.syncCode.present ? data.syncCode.value : this.syncCode,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      requireGk: data.requireGk.present ? data.requireGk.value : this.requireGk,
      showTacticalPitch: data.showTacticalPitch.present
          ? data.showTacticalPitch.value
          : this.showTacticalPitch,
      creatorId: data.creatorId.present ? data.creatorId.value : this.creatorId,
      inviteCode: data.inviteCode.present
          ? data.inviteCode.value
          : this.inviteCode,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('syncCode: $syncCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('requireGk: $requireGk, ')
          ..write('showTacticalPitch: $showTacticalPitch, ')
          ..write('creatorId: $creatorId, ')
          ..write('inviteCode: $inviteCode')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    syncCode,
    createdAt,
    requireGk,
    showTacticalPitch,
    creatorId,
    inviteCode,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.syncCode == this.syncCode &&
          other.createdAt == this.createdAt &&
          other.requireGk == this.requireGk &&
          other.showTacticalPitch == this.showTacticalPitch &&
          other.creatorId == this.creatorId &&
          other.inviteCode == this.inviteCode);
}

class GroupsCompanion extends UpdateCompanion<GroupRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> syncCode;
  final Value<String> createdAt;
  final Value<bool> requireGk;
  final Value<bool> showTacticalPitch;
  final Value<String?> creatorId;
  final Value<String?> inviteCode;
  final Value<int> rowid;
  const GroupsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.syncCode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.requireGk = const Value.absent(),
    this.showTacticalPitch = const Value.absent(),
    this.creatorId = const Value.absent(),
    this.inviteCode = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupsCompanion.insert({
    required String id,
    required String name,
    this.syncCode = const Value.absent(),
    required String createdAt,
    this.requireGk = const Value.absent(),
    this.showTacticalPitch = const Value.absent(),
    this.creatorId = const Value.absent(),
    this.inviteCode = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<GroupRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? syncCode,
    Expression<String>? createdAt,
    Expression<bool>? requireGk,
    Expression<bool>? showTacticalPitch,
    Expression<String>? creatorId,
    Expression<String>? inviteCode,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (syncCode != null) 'sync_code': syncCode,
      if (createdAt != null) 'created_at': createdAt,
      if (requireGk != null) 'require_gk': requireGk,
      if (showTacticalPitch != null) 'show_tactical_pitch': showTacticalPitch,
      if (creatorId != null) 'creator_id': creatorId,
      if (inviteCode != null) 'invite_code': inviteCode,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupsCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? syncCode,
    Value<String>? createdAt,
    Value<bool>? requireGk,
    Value<bool>? showTacticalPitch,
    Value<String?>? creatorId,
    Value<String?>? inviteCode,
    Value<int>? rowid,
  }) {
    return GroupsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      syncCode: syncCode ?? this.syncCode,
      createdAt: createdAt ?? this.createdAt,
      requireGk: requireGk ?? this.requireGk,
      showTacticalPitch: showTacticalPitch ?? this.showTacticalPitch,
      creatorId: creatorId ?? this.creatorId,
      inviteCode: inviteCode ?? this.inviteCode,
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
    if (syncCode.present) {
      map['sync_code'] = Variable<String>(syncCode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (requireGk.present) {
      map['require_gk'] = Variable<bool>(requireGk.value);
    }
    if (showTacticalPitch.present) {
      map['show_tactical_pitch'] = Variable<bool>(showTacticalPitch.value);
    }
    if (creatorId.present) {
      map['creator_id'] = Variable<String>(creatorId.value);
    }
    if (inviteCode.present) {
      map['invite_code'] = Variable<String>(inviteCode.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('syncCode: $syncCode, ')
          ..write('createdAt: $createdAt, ')
          ..write('requireGk: $requireGk, ')
          ..write('showTacticalPitch: $showTacticalPitch, ')
          ..write('creatorId: $creatorId, ')
          ..write('inviteCode: $inviteCode, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlayersTable extends Players with TableInfo<$PlayersTable, PlayerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayersTable(this.attachedDatabase, [this._alias]);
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
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ratingMeta = const VerificationMeta('rating');
  @override
  late final GeneratedColumn<double> rating = GeneratedColumn<double>(
    'rating',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
    defaultValue: const Constant(6.5),
  );
  static const VerificationMeta _totalGamesMeta = const VerificationMeta(
    'totalGames',
  );
  @override
  late final GeneratedColumn<int> totalGames = GeneratedColumn<int>(
    'total_games',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _gamesMeta = const VerificationMeta('games');
  @override
  late final GeneratedColumn<int> games = GeneratedColumn<int>(
    'games',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _winsMeta = const VerificationMeta('wins');
  @override
  late final GeneratedColumn<int> wins = GeneratedColumn<int>(
    'wins',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _drawsMeta = const VerificationMeta('draws');
  @override
  late final GeneratedColumn<int> draws = GeneratedColumn<int>(
    'draws',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lossesMeta = const VerificationMeta('losses');
  @override
  late final GeneratedColumn<int> losses = GeneratedColumn<int>(
    'losses',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalsMeta = const VerificationMeta('goals');
  @override
  late final GeneratedColumn<int> goals = GeneratedColumn<int>(
    'goals',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _assistsMeta = const VerificationMeta(
    'assists',
  );
  @override
  late final GeneratedColumn<int> assists = GeneratedColumn<int>(
    'assists',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _yellowCardsMeta = const VerificationMeta(
    'yellowCards',
  );
  @override
  late final GeneratedColumn<int> yellowCards = GeneratedColumn<int>(
    'yellow_cards',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _redCardsMeta = const VerificationMeta(
    'redCards',
  );
  @override
  late final GeneratedColumn<int> redCards = GeneratedColumn<int>(
    'red_cards',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _ownGoalsMeta = const VerificationMeta(
    'ownGoals',
  );
  @override
  late final GeneratedColumn<int> ownGoals = GeneratedColumn<int>(
    'own_goals',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _cleanSheetsMeta = const VerificationMeta(
    'cleanSheets',
  );
  @override
  late final GeneratedColumn<int> cleanSheets = GeneratedColumn<int>(
    'clean_sheets',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _hatTricksMeta = const VerificationMeta(
    'hatTricks',
  );
  @override
  late final GeneratedColumn<int> hatTricks = GeneratedColumn<int>(
    'hat_tricks',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalTeamGoalsMeta = const VerificationMeta(
    'totalTeamGoals',
  );
  @override
  late final GeneratedColumn<int> totalTeamGoals = GeneratedColumn<int>(
    'total_team_goals',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _biggestWinMarginMeta = const VerificationMeta(
    'biggestWinMargin',
  );
  @override
  late final GeneratedColumn<int> biggestWinMargin = GeneratedColumn<int>(
    'biggest_win_margin',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _biggestWinScoreMeta = const VerificationMeta(
    'biggestWinScore',
  );
  @override
  late final GeneratedColumn<String> biggestWinScore = GeneratedColumn<String>(
    'biggest_win_score',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _biggestLossMarginMeta = const VerificationMeta(
    'biggestLossMargin',
  );
  @override
  late final GeneratedColumn<int> biggestLossMargin = GeneratedColumn<int>(
    'biggest_loss_margin',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _biggestLossScoreMeta = const VerificationMeta(
    'biggestLossScore',
  );
  @override
  late final GeneratedColumn<String> biggestLossScore = GeneratedColumn<String>(
    'biggest_loss_score',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _currentUnbeatenMeta = const VerificationMeta(
    'currentUnbeaten',
  );
  @override
  late final GeneratedColumn<int> currentUnbeaten = GeneratedColumn<int>(
    'current_unbeaten',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _maxUnbeatenMeta = const VerificationMeta(
    'maxUnbeaten',
  );
  @override
  late final GeneratedColumn<int> maxUnbeaten = GeneratedColumn<int>(
    'max_unbeaten',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _advancedStatsMeta = const VerificationMeta(
    'advancedStats',
  );
  @override
  late final GeneratedColumn<String> advancedStats = GeneratedColumn<String>(
    'advanced_stats',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _manualBadgesMeta = const VerificationMeta(
    'manualBadges',
  );
  @override
  late final GeneratedColumn<String> manualBadges = GeneratedColumn<String>(
    'manual_badges',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creatorIdMeta = const VerificationMeta(
    'creatorId',
  );
  @override
  late final GeneratedColumn<String> creatorId = GeneratedColumn<String>(
    'creator_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _emailMeta = const VerificationMeta('email');
  @override
  late final GeneratedColumn<String> email = GeneratedColumn<String>(
    'email',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _goalSoundUrlMeta = const VerificationMeta(
    'goalSoundUrl',
  );
  @override
  late final GeneratedColumn<String> goalSoundUrl = GeneratedColumn<String>(
    'goal_sound_url',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameEffectMeta = const VerificationMeta(
    'nameEffect',
  );
  @override
  late final GeneratedColumn<String> nameEffect = GeneratedColumn<String>(
    'name_effect',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _monthlyHighlightMeta = const VerificationMeta(
    'monthlyHighlight',
  );
  @override
  late final GeneratedColumn<bool> monthlyHighlight = GeneratedColumn<bool>(
    'monthly_highlight',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("monthly_highlight" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _communityPacMeta = const VerificationMeta(
    'communityPac',
  );
  @override
  late final GeneratedColumn<int> communityPac = GeneratedColumn<int>(
    'community_pac',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityShoMeta = const VerificationMeta(
    'communitySho',
  );
  @override
  late final GeneratedColumn<int> communitySho = GeneratedColumn<int>(
    'community_sho',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityPasMeta = const VerificationMeta(
    'communityPas',
  );
  @override
  late final GeneratedColumn<int> communityPas = GeneratedColumn<int>(
    'community_pas',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityDriMeta = const VerificationMeta(
    'communityDri',
  );
  @override
  late final GeneratedColumn<int> communityDri = GeneratedColumn<int>(
    'community_dri',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityDefMeta = const VerificationMeta(
    'communityDef',
  );
  @override
  late final GeneratedColumn<int> communityDef = GeneratedColumn<int>(
    'community_def',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityPhyMeta = const VerificationMeta(
    'communityPhy',
  );
  @override
  late final GeneratedColumn<int> communityPhy = GeneratedColumn<int>(
    'community_phy',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _communityRatingOverrideMeta =
      const VerificationMeta('communityRatingOverride');
  @override
  late final GeneratedColumn<double> communityRatingOverride =
      GeneratedColumn<double>(
        'community_rating_override',
        aliasedName,
        true,
        type: DriftSqlType.double,
        requiredDuringInsert: false,
      );
  static const VerificationMeta _goldenBallMeta = const VerificationMeta(
    'goldenBall',
  );
  @override
  late final GeneratedColumn<bool> goldenBall = GeneratedColumn<bool>(
    'golden_ball',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("golden_ball" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _monthlyStarCountMeta = const VerificationMeta(
    'monthlyStarCount',
  );
  @override
  late final GeneratedColumn<int> monthlyStarCount = GeneratedColumn<int>(
    'monthly_star_count',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    icon,
    rating,
    totalGames,
    games,
    wins,
    draws,
    losses,
    goals,
    assists,
    yellowCards,
    redCards,
    ownGoals,
    cleanSheets,
    hatTricks,
    totalTeamGoals,
    biggestWinMargin,
    biggestWinScore,
    biggestLossMargin,
    biggestLossScore,
    currentUnbeaten,
    maxUnbeaten,
    advancedStats,
    manualBadges,
    createdAt,
    creatorId,
    email,
    goalSoundUrl,
    nameEffect,
    monthlyHighlight,
    communityPac,
    communitySho,
    communityPas,
    communityDri,
    communityDef,
    communityPhy,
    communityRatingOverride,
    goldenBall,
    monthlyStarCount,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'players';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayerRow> instance, {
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
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    }
    if (data.containsKey('rating')) {
      context.handle(
        _ratingMeta,
        rating.isAcceptableOrUnknown(data['rating']!, _ratingMeta),
      );
    }
    if (data.containsKey('total_games')) {
      context.handle(
        _totalGamesMeta,
        totalGames.isAcceptableOrUnknown(data['total_games']!, _totalGamesMeta),
      );
    }
    if (data.containsKey('games')) {
      context.handle(
        _gamesMeta,
        games.isAcceptableOrUnknown(data['games']!, _gamesMeta),
      );
    }
    if (data.containsKey('wins')) {
      context.handle(
        _winsMeta,
        wins.isAcceptableOrUnknown(data['wins']!, _winsMeta),
      );
    }
    if (data.containsKey('draws')) {
      context.handle(
        _drawsMeta,
        draws.isAcceptableOrUnknown(data['draws']!, _drawsMeta),
      );
    }
    if (data.containsKey('losses')) {
      context.handle(
        _lossesMeta,
        losses.isAcceptableOrUnknown(data['losses']!, _lossesMeta),
      );
    }
    if (data.containsKey('goals')) {
      context.handle(
        _goalsMeta,
        goals.isAcceptableOrUnknown(data['goals']!, _goalsMeta),
      );
    }
    if (data.containsKey('assists')) {
      context.handle(
        _assistsMeta,
        assists.isAcceptableOrUnknown(data['assists']!, _assistsMeta),
      );
    }
    if (data.containsKey('yellow_cards')) {
      context.handle(
        _yellowCardsMeta,
        yellowCards.isAcceptableOrUnknown(
          data['yellow_cards']!,
          _yellowCardsMeta,
        ),
      );
    }
    if (data.containsKey('red_cards')) {
      context.handle(
        _redCardsMeta,
        redCards.isAcceptableOrUnknown(data['red_cards']!, _redCardsMeta),
      );
    }
    if (data.containsKey('own_goals')) {
      context.handle(
        _ownGoalsMeta,
        ownGoals.isAcceptableOrUnknown(data['own_goals']!, _ownGoalsMeta),
      );
    }
    if (data.containsKey('clean_sheets')) {
      context.handle(
        _cleanSheetsMeta,
        cleanSheets.isAcceptableOrUnknown(
          data['clean_sheets']!,
          _cleanSheetsMeta,
        ),
      );
    }
    if (data.containsKey('hat_tricks')) {
      context.handle(
        _hatTricksMeta,
        hatTricks.isAcceptableOrUnknown(data['hat_tricks']!, _hatTricksMeta),
      );
    }
    if (data.containsKey('total_team_goals')) {
      context.handle(
        _totalTeamGoalsMeta,
        totalTeamGoals.isAcceptableOrUnknown(
          data['total_team_goals']!,
          _totalTeamGoalsMeta,
        ),
      );
    }
    if (data.containsKey('biggest_win_margin')) {
      context.handle(
        _biggestWinMarginMeta,
        biggestWinMargin.isAcceptableOrUnknown(
          data['biggest_win_margin']!,
          _biggestWinMarginMeta,
        ),
      );
    }
    if (data.containsKey('biggest_win_score')) {
      context.handle(
        _biggestWinScoreMeta,
        biggestWinScore.isAcceptableOrUnknown(
          data['biggest_win_score']!,
          _biggestWinScoreMeta,
        ),
      );
    }
    if (data.containsKey('biggest_loss_margin')) {
      context.handle(
        _biggestLossMarginMeta,
        biggestLossMargin.isAcceptableOrUnknown(
          data['biggest_loss_margin']!,
          _biggestLossMarginMeta,
        ),
      );
    }
    if (data.containsKey('biggest_loss_score')) {
      context.handle(
        _biggestLossScoreMeta,
        biggestLossScore.isAcceptableOrUnknown(
          data['biggest_loss_score']!,
          _biggestLossScoreMeta,
        ),
      );
    }
    if (data.containsKey('current_unbeaten')) {
      context.handle(
        _currentUnbeatenMeta,
        currentUnbeaten.isAcceptableOrUnknown(
          data['current_unbeaten']!,
          _currentUnbeatenMeta,
        ),
      );
    }
    if (data.containsKey('max_unbeaten')) {
      context.handle(
        _maxUnbeatenMeta,
        maxUnbeaten.isAcceptableOrUnknown(
          data['max_unbeaten']!,
          _maxUnbeatenMeta,
        ),
      );
    }
    if (data.containsKey('advanced_stats')) {
      context.handle(
        _advancedStatsMeta,
        advancedStats.isAcceptableOrUnknown(
          data['advanced_stats']!,
          _advancedStatsMeta,
        ),
      );
    }
    if (data.containsKey('manual_badges')) {
      context.handle(
        _manualBadgesMeta,
        manualBadges.isAcceptableOrUnknown(
          data['manual_badges']!,
          _manualBadgesMeta,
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
    if (data.containsKey('creator_id')) {
      context.handle(
        _creatorIdMeta,
        creatorId.isAcceptableOrUnknown(data['creator_id']!, _creatorIdMeta),
      );
    }
    if (data.containsKey('email')) {
      context.handle(
        _emailMeta,
        email.isAcceptableOrUnknown(data['email']!, _emailMeta),
      );
    }
    if (data.containsKey('goal_sound_url')) {
      context.handle(
        _goalSoundUrlMeta,
        goalSoundUrl.isAcceptableOrUnknown(
          data['goal_sound_url']!,
          _goalSoundUrlMeta,
        ),
      );
    }
    if (data.containsKey('name_effect')) {
      context.handle(
        _nameEffectMeta,
        nameEffect.isAcceptableOrUnknown(data['name_effect']!, _nameEffectMeta),
      );
    }
    if (data.containsKey('monthly_highlight')) {
      context.handle(
        _monthlyHighlightMeta,
        monthlyHighlight.isAcceptableOrUnknown(
          data['monthly_highlight']!,
          _monthlyHighlightMeta,
        ),
      );
    }
    if (data.containsKey('community_pac')) {
      context.handle(
        _communityPacMeta,
        communityPac.isAcceptableOrUnknown(
          data['community_pac']!,
          _communityPacMeta,
        ),
      );
    }
    if (data.containsKey('community_sho')) {
      context.handle(
        _communityShoMeta,
        communitySho.isAcceptableOrUnknown(
          data['community_sho']!,
          _communityShoMeta,
        ),
      );
    }
    if (data.containsKey('community_pas')) {
      context.handle(
        _communityPasMeta,
        communityPas.isAcceptableOrUnknown(
          data['community_pas']!,
          _communityPasMeta,
        ),
      );
    }
    if (data.containsKey('community_dri')) {
      context.handle(
        _communityDriMeta,
        communityDri.isAcceptableOrUnknown(
          data['community_dri']!,
          _communityDriMeta,
        ),
      );
    }
    if (data.containsKey('community_def')) {
      context.handle(
        _communityDefMeta,
        communityDef.isAcceptableOrUnknown(
          data['community_def']!,
          _communityDefMeta,
        ),
      );
    }
    if (data.containsKey('community_phy')) {
      context.handle(
        _communityPhyMeta,
        communityPhy.isAcceptableOrUnknown(
          data['community_phy']!,
          _communityPhyMeta,
        ),
      );
    }
    if (data.containsKey('community_rating_override')) {
      context.handle(
        _communityRatingOverrideMeta,
        communityRatingOverride.isAcceptableOrUnknown(
          data['community_rating_override']!,
          _communityRatingOverrideMeta,
        ),
      );
    }
    if (data.containsKey('golden_ball')) {
      context.handle(
        _goldenBallMeta,
        goldenBall.isAcceptableOrUnknown(data['golden_ball']!, _goldenBallMeta),
      );
    }
    if (data.containsKey('monthly_star_count')) {
      context.handle(
        _monthlyStarCountMeta,
        monthlyStarCount.isAcceptableOrUnknown(
          data['monthly_star_count']!,
          _monthlyStarCountMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlayerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayerRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      ),
      rating: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating'],
      )!,
      totalGames: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_games'],
      )!,
      games: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}games'],
      ),
      wins: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}wins'],
      ),
      draws: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}draws'],
      ),
      losses: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}losses'],
      ),
      goals: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}goals'],
      ),
      assists: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}assists'],
      ),
      yellowCards: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}yellow_cards'],
      ),
      redCards: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}red_cards'],
      ),
      ownGoals: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}own_goals'],
      ),
      cleanSheets: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}clean_sheets'],
      ),
      hatTricks: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}hat_tricks'],
      ),
      totalTeamGoals: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_team_goals'],
      ),
      biggestWinMargin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}biggest_win_margin'],
      ),
      biggestWinScore: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}biggest_win_score'],
      ),
      biggestLossMargin: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}biggest_loss_margin'],
      ),
      biggestLossScore: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}biggest_loss_score'],
      ),
      currentUnbeaten: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_unbeaten'],
      ),
      maxUnbeaten: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}max_unbeaten'],
      ),
      advancedStats: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}advanced_stats'],
      ),
      manualBadges: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}manual_badges'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
      creatorId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creator_id'],
      ),
      email: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}email'],
      ),
      goalSoundUrl: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}goal_sound_url'],
      ),
      nameEffect: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name_effect'],
      ),
      monthlyHighlight: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}monthly_highlight'],
      )!,
      communityPac: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_pac'],
      ),
      communitySho: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_sho'],
      ),
      communityPas: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_pas'],
      ),
      communityDri: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_dri'],
      ),
      communityDef: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_def'],
      ),
      communityPhy: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}community_phy'],
      ),
      communityRatingOverride: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}community_rating_override'],
      ),
      goldenBall: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}golden_ball'],
      )!,
      monthlyStarCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}monthly_star_count'],
      )!,
    );
  }

  @override
  $PlayersTable createAlias(String alias) {
    return $PlayersTable(attachedDatabase, alias);
  }
}

class PlayerRow extends DataClass implements Insertable<PlayerRow> {
  final String id;
  final String name;
  final String? icon;
  final double rating;
  final int totalGames;
  final int? games;
  final int? wins;
  final int? draws;
  final int? losses;
  final int? goals;
  final int? assists;
  final int? yellowCards;
  final int? redCards;
  final int? ownGoals;
  final int? cleanSheets;
  final int? hatTricks;
  final int? totalTeamGoals;
  final int? biggestWinMargin;
  final String? biggestWinScore;
  final int? biggestLossMargin;
  final String? biggestLossScore;
  final int? currentUnbeaten;
  final int? maxUnbeaten;
  final String? advancedStats;
  final String? manualBadges;
  final String createdAt;
  final String? creatorId;
  final String? email;
  final String? goalSoundUrl;
  final String? nameEffect;
  final bool monthlyHighlight;
  final int? communityPac;
  final int? communitySho;
  final int? communityPas;
  final int? communityDri;
  final int? communityDef;
  final int? communityPhy;
  final double? communityRatingOverride;
  final bool goldenBall;
  final int monthlyStarCount;
  const PlayerRow({
    required this.id,
    required this.name,
    this.icon,
    required this.rating,
    required this.totalGames,
    this.games,
    this.wins,
    this.draws,
    this.losses,
    this.goals,
    this.assists,
    this.yellowCards,
    this.redCards,
    this.ownGoals,
    this.cleanSheets,
    this.hatTricks,
    this.totalTeamGoals,
    this.biggestWinMargin,
    this.biggestWinScore,
    this.biggestLossMargin,
    this.biggestLossScore,
    this.currentUnbeaten,
    this.maxUnbeaten,
    this.advancedStats,
    this.manualBadges,
    required this.createdAt,
    this.creatorId,
    this.email,
    this.goalSoundUrl,
    this.nameEffect,
    required this.monthlyHighlight,
    this.communityPac,
    this.communitySho,
    this.communityPas,
    this.communityDri,
    this.communityDef,
    this.communityPhy,
    this.communityRatingOverride,
    required this.goldenBall,
    required this.monthlyStarCount,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || icon != null) {
      map['icon'] = Variable<String>(icon);
    }
    map['rating'] = Variable<double>(rating);
    map['total_games'] = Variable<int>(totalGames);
    if (!nullToAbsent || games != null) {
      map['games'] = Variable<int>(games);
    }
    if (!nullToAbsent || wins != null) {
      map['wins'] = Variable<int>(wins);
    }
    if (!nullToAbsent || draws != null) {
      map['draws'] = Variable<int>(draws);
    }
    if (!nullToAbsent || losses != null) {
      map['losses'] = Variable<int>(losses);
    }
    if (!nullToAbsent || goals != null) {
      map['goals'] = Variable<int>(goals);
    }
    if (!nullToAbsent || assists != null) {
      map['assists'] = Variable<int>(assists);
    }
    if (!nullToAbsent || yellowCards != null) {
      map['yellow_cards'] = Variable<int>(yellowCards);
    }
    if (!nullToAbsent || redCards != null) {
      map['red_cards'] = Variable<int>(redCards);
    }
    if (!nullToAbsent || ownGoals != null) {
      map['own_goals'] = Variable<int>(ownGoals);
    }
    if (!nullToAbsent || cleanSheets != null) {
      map['clean_sheets'] = Variable<int>(cleanSheets);
    }
    if (!nullToAbsent || hatTricks != null) {
      map['hat_tricks'] = Variable<int>(hatTricks);
    }
    if (!nullToAbsent || totalTeamGoals != null) {
      map['total_team_goals'] = Variable<int>(totalTeamGoals);
    }
    if (!nullToAbsent || biggestWinMargin != null) {
      map['biggest_win_margin'] = Variable<int>(biggestWinMargin);
    }
    if (!nullToAbsent || biggestWinScore != null) {
      map['biggest_win_score'] = Variable<String>(biggestWinScore);
    }
    if (!nullToAbsent || biggestLossMargin != null) {
      map['biggest_loss_margin'] = Variable<int>(biggestLossMargin);
    }
    if (!nullToAbsent || biggestLossScore != null) {
      map['biggest_loss_score'] = Variable<String>(biggestLossScore);
    }
    if (!nullToAbsent || currentUnbeaten != null) {
      map['current_unbeaten'] = Variable<int>(currentUnbeaten);
    }
    if (!nullToAbsent || maxUnbeaten != null) {
      map['max_unbeaten'] = Variable<int>(maxUnbeaten);
    }
    if (!nullToAbsent || advancedStats != null) {
      map['advanced_stats'] = Variable<String>(advancedStats);
    }
    if (!nullToAbsent || manualBadges != null) {
      map['manual_badges'] = Variable<String>(manualBadges);
    }
    map['created_at'] = Variable<String>(createdAt);
    if (!nullToAbsent || creatorId != null) {
      map['creator_id'] = Variable<String>(creatorId);
    }
    if (!nullToAbsent || email != null) {
      map['email'] = Variable<String>(email);
    }
    if (!nullToAbsent || goalSoundUrl != null) {
      map['goal_sound_url'] = Variable<String>(goalSoundUrl);
    }
    if (!nullToAbsent || nameEffect != null) {
      map['name_effect'] = Variable<String>(nameEffect);
    }
    map['monthly_highlight'] = Variable<bool>(monthlyHighlight);
    if (!nullToAbsent || communityPac != null) {
      map['community_pac'] = Variable<int>(communityPac);
    }
    if (!nullToAbsent || communitySho != null) {
      map['community_sho'] = Variable<int>(communitySho);
    }
    if (!nullToAbsent || communityPas != null) {
      map['community_pas'] = Variable<int>(communityPas);
    }
    if (!nullToAbsent || communityDri != null) {
      map['community_dri'] = Variable<int>(communityDri);
    }
    if (!nullToAbsent || communityDef != null) {
      map['community_def'] = Variable<int>(communityDef);
    }
    if (!nullToAbsent || communityPhy != null) {
      map['community_phy'] = Variable<int>(communityPhy);
    }
    if (!nullToAbsent || communityRatingOverride != null) {
      map['community_rating_override'] = Variable<double>(
        communityRatingOverride,
      );
    }
    map['golden_ball'] = Variable<bool>(goldenBall);
    map['monthly_star_count'] = Variable<int>(monthlyStarCount);
    return map;
  }

  PlayersCompanion toCompanion(bool nullToAbsent) {
    return PlayersCompanion(
      id: Value(id),
      name: Value(name),
      icon: icon == null && nullToAbsent ? const Value.absent() : Value(icon),
      rating: Value(rating),
      totalGames: Value(totalGames),
      games: games == null && nullToAbsent
          ? const Value.absent()
          : Value(games),
      wins: wins == null && nullToAbsent ? const Value.absent() : Value(wins),
      draws: draws == null && nullToAbsent
          ? const Value.absent()
          : Value(draws),
      losses: losses == null && nullToAbsent
          ? const Value.absent()
          : Value(losses),
      goals: goals == null && nullToAbsent
          ? const Value.absent()
          : Value(goals),
      assists: assists == null && nullToAbsent
          ? const Value.absent()
          : Value(assists),
      yellowCards: yellowCards == null && nullToAbsent
          ? const Value.absent()
          : Value(yellowCards),
      redCards: redCards == null && nullToAbsent
          ? const Value.absent()
          : Value(redCards),
      ownGoals: ownGoals == null && nullToAbsent
          ? const Value.absent()
          : Value(ownGoals),
      cleanSheets: cleanSheets == null && nullToAbsent
          ? const Value.absent()
          : Value(cleanSheets),
      hatTricks: hatTricks == null && nullToAbsent
          ? const Value.absent()
          : Value(hatTricks),
      totalTeamGoals: totalTeamGoals == null && nullToAbsent
          ? const Value.absent()
          : Value(totalTeamGoals),
      biggestWinMargin: biggestWinMargin == null && nullToAbsent
          ? const Value.absent()
          : Value(biggestWinMargin),
      biggestWinScore: biggestWinScore == null && nullToAbsent
          ? const Value.absent()
          : Value(biggestWinScore),
      biggestLossMargin: biggestLossMargin == null && nullToAbsent
          ? const Value.absent()
          : Value(biggestLossMargin),
      biggestLossScore: biggestLossScore == null && nullToAbsent
          ? const Value.absent()
          : Value(biggestLossScore),
      currentUnbeaten: currentUnbeaten == null && nullToAbsent
          ? const Value.absent()
          : Value(currentUnbeaten),
      maxUnbeaten: maxUnbeaten == null && nullToAbsent
          ? const Value.absent()
          : Value(maxUnbeaten),
      advancedStats: advancedStats == null && nullToAbsent
          ? const Value.absent()
          : Value(advancedStats),
      manualBadges: manualBadges == null && nullToAbsent
          ? const Value.absent()
          : Value(manualBadges),
      createdAt: Value(createdAt),
      creatorId: creatorId == null && nullToAbsent
          ? const Value.absent()
          : Value(creatorId),
      email: email == null && nullToAbsent
          ? const Value.absent()
          : Value(email),
      goalSoundUrl: goalSoundUrl == null && nullToAbsent
          ? const Value.absent()
          : Value(goalSoundUrl),
      nameEffect: nameEffect == null && nullToAbsent
          ? const Value.absent()
          : Value(nameEffect),
      monthlyHighlight: Value(monthlyHighlight),
      communityPac: communityPac == null && nullToAbsent
          ? const Value.absent()
          : Value(communityPac),
      communitySho: communitySho == null && nullToAbsent
          ? const Value.absent()
          : Value(communitySho),
      communityPas: communityPas == null && nullToAbsent
          ? const Value.absent()
          : Value(communityPas),
      communityDri: communityDri == null && nullToAbsent
          ? const Value.absent()
          : Value(communityDri),
      communityDef: communityDef == null && nullToAbsent
          ? const Value.absent()
          : Value(communityDef),
      communityPhy: communityPhy == null && nullToAbsent
          ? const Value.absent()
          : Value(communityPhy),
      communityRatingOverride: communityRatingOverride == null && nullToAbsent
          ? const Value.absent()
          : Value(communityRatingOverride),
      goldenBall: Value(goldenBall),
      monthlyStarCount: Value(monthlyStarCount),
    );
  }

  factory PlayerRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayerRow(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      icon: serializer.fromJson<String?>(json['icon']),
      rating: serializer.fromJson<double>(json['rating']),
      totalGames: serializer.fromJson<int>(json['totalGames']),
      games: serializer.fromJson<int?>(json['games']),
      wins: serializer.fromJson<int?>(json['wins']),
      draws: serializer.fromJson<int?>(json['draws']),
      losses: serializer.fromJson<int?>(json['losses']),
      goals: serializer.fromJson<int?>(json['goals']),
      assists: serializer.fromJson<int?>(json['assists']),
      yellowCards: serializer.fromJson<int?>(json['yellowCards']),
      redCards: serializer.fromJson<int?>(json['redCards']),
      ownGoals: serializer.fromJson<int?>(json['ownGoals']),
      cleanSheets: serializer.fromJson<int?>(json['cleanSheets']),
      hatTricks: serializer.fromJson<int?>(json['hatTricks']),
      totalTeamGoals: serializer.fromJson<int?>(json['totalTeamGoals']),
      biggestWinMargin: serializer.fromJson<int?>(json['biggestWinMargin']),
      biggestWinScore: serializer.fromJson<String?>(json['biggestWinScore']),
      biggestLossMargin: serializer.fromJson<int?>(json['biggestLossMargin']),
      biggestLossScore: serializer.fromJson<String?>(json['biggestLossScore']),
      currentUnbeaten: serializer.fromJson<int?>(json['currentUnbeaten']),
      maxUnbeaten: serializer.fromJson<int?>(json['maxUnbeaten']),
      advancedStats: serializer.fromJson<String?>(json['advancedStats']),
      manualBadges: serializer.fromJson<String?>(json['manualBadges']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      creatorId: serializer.fromJson<String?>(json['creatorId']),
      email: serializer.fromJson<String?>(json['email']),
      goalSoundUrl: serializer.fromJson<String?>(json['goalSoundUrl']),
      nameEffect: serializer.fromJson<String?>(json['nameEffect']),
      monthlyHighlight: serializer.fromJson<bool>(json['monthlyHighlight']),
      communityPac: serializer.fromJson<int?>(json['communityPac']),
      communitySho: serializer.fromJson<int?>(json['communitySho']),
      communityPas: serializer.fromJson<int?>(json['communityPas']),
      communityDri: serializer.fromJson<int?>(json['communityDri']),
      communityDef: serializer.fromJson<int?>(json['communityDef']),
      communityPhy: serializer.fromJson<int?>(json['communityPhy']),
      communityRatingOverride: serializer.fromJson<double?>(
        json['communityRatingOverride'],
      ),
      goldenBall: serializer.fromJson<bool>(json['goldenBall']),
      monthlyStarCount: serializer.fromJson<int>(json['monthlyStarCount']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'icon': serializer.toJson<String?>(icon),
      'rating': serializer.toJson<double>(rating),
      'totalGames': serializer.toJson<int>(totalGames),
      'games': serializer.toJson<int?>(games),
      'wins': serializer.toJson<int?>(wins),
      'draws': serializer.toJson<int?>(draws),
      'losses': serializer.toJson<int?>(losses),
      'goals': serializer.toJson<int?>(goals),
      'assists': serializer.toJson<int?>(assists),
      'yellowCards': serializer.toJson<int?>(yellowCards),
      'redCards': serializer.toJson<int?>(redCards),
      'ownGoals': serializer.toJson<int?>(ownGoals),
      'cleanSheets': serializer.toJson<int?>(cleanSheets),
      'hatTricks': serializer.toJson<int?>(hatTricks),
      'totalTeamGoals': serializer.toJson<int?>(totalTeamGoals),
      'biggestWinMargin': serializer.toJson<int?>(biggestWinMargin),
      'biggestWinScore': serializer.toJson<String?>(biggestWinScore),
      'biggestLossMargin': serializer.toJson<int?>(biggestLossMargin),
      'biggestLossScore': serializer.toJson<String?>(biggestLossScore),
      'currentUnbeaten': serializer.toJson<int?>(currentUnbeaten),
      'maxUnbeaten': serializer.toJson<int?>(maxUnbeaten),
      'advancedStats': serializer.toJson<String?>(advancedStats),
      'manualBadges': serializer.toJson<String?>(manualBadges),
      'createdAt': serializer.toJson<String>(createdAt),
      'creatorId': serializer.toJson<String?>(creatorId),
      'email': serializer.toJson<String?>(email),
      'goalSoundUrl': serializer.toJson<String?>(goalSoundUrl),
      'nameEffect': serializer.toJson<String?>(nameEffect),
      'monthlyHighlight': serializer.toJson<bool>(monthlyHighlight),
      'communityPac': serializer.toJson<int?>(communityPac),
      'communitySho': serializer.toJson<int?>(communitySho),
      'communityPas': serializer.toJson<int?>(communityPas),
      'communityDri': serializer.toJson<int?>(communityDri),
      'communityDef': serializer.toJson<int?>(communityDef),
      'communityPhy': serializer.toJson<int?>(communityPhy),
      'communityRatingOverride': serializer.toJson<double?>(
        communityRatingOverride,
      ),
      'goldenBall': serializer.toJson<bool>(goldenBall),
      'monthlyStarCount': serializer.toJson<int>(monthlyStarCount),
    };
  }

  PlayerRow copyWith({
    String? id,
    String? name,
    Value<String?> icon = const Value.absent(),
    double? rating,
    int? totalGames,
    Value<int?> games = const Value.absent(),
    Value<int?> wins = const Value.absent(),
    Value<int?> draws = const Value.absent(),
    Value<int?> losses = const Value.absent(),
    Value<int?> goals = const Value.absent(),
    Value<int?> assists = const Value.absent(),
    Value<int?> yellowCards = const Value.absent(),
    Value<int?> redCards = const Value.absent(),
    Value<int?> ownGoals = const Value.absent(),
    Value<int?> cleanSheets = const Value.absent(),
    Value<int?> hatTricks = const Value.absent(),
    Value<int?> totalTeamGoals = const Value.absent(),
    Value<int?> biggestWinMargin = const Value.absent(),
    Value<String?> biggestWinScore = const Value.absent(),
    Value<int?> biggestLossMargin = const Value.absent(),
    Value<String?> biggestLossScore = const Value.absent(),
    Value<int?> currentUnbeaten = const Value.absent(),
    Value<int?> maxUnbeaten = const Value.absent(),
    Value<String?> advancedStats = const Value.absent(),
    Value<String?> manualBadges = const Value.absent(),
    String? createdAt,
    Value<String?> creatorId = const Value.absent(),
    Value<String?> email = const Value.absent(),
    Value<String?> goalSoundUrl = const Value.absent(),
    Value<String?> nameEffect = const Value.absent(),
    bool? monthlyHighlight,
    Value<int?> communityPac = const Value.absent(),
    Value<int?> communitySho = const Value.absent(),
    Value<int?> communityPas = const Value.absent(),
    Value<int?> communityDri = const Value.absent(),
    Value<int?> communityDef = const Value.absent(),
    Value<int?> communityPhy = const Value.absent(),
    Value<double?> communityRatingOverride = const Value.absent(),
    bool? goldenBall,
    int? monthlyStarCount,
  }) => PlayerRow(
    id: id ?? this.id,
    name: name ?? this.name,
    icon: icon.present ? icon.value : this.icon,
    rating: rating ?? this.rating,
    totalGames: totalGames ?? this.totalGames,
    games: games.present ? games.value : this.games,
    wins: wins.present ? wins.value : this.wins,
    draws: draws.present ? draws.value : this.draws,
    losses: losses.present ? losses.value : this.losses,
    goals: goals.present ? goals.value : this.goals,
    assists: assists.present ? assists.value : this.assists,
    yellowCards: yellowCards.present ? yellowCards.value : this.yellowCards,
    redCards: redCards.present ? redCards.value : this.redCards,
    ownGoals: ownGoals.present ? ownGoals.value : this.ownGoals,
    cleanSheets: cleanSheets.present ? cleanSheets.value : this.cleanSheets,
    hatTricks: hatTricks.present ? hatTricks.value : this.hatTricks,
    totalTeamGoals: totalTeamGoals.present
        ? totalTeamGoals.value
        : this.totalTeamGoals,
    biggestWinMargin: biggestWinMargin.present
        ? biggestWinMargin.value
        : this.biggestWinMargin,
    biggestWinScore: biggestWinScore.present
        ? biggestWinScore.value
        : this.biggestWinScore,
    biggestLossMargin: biggestLossMargin.present
        ? biggestLossMargin.value
        : this.biggestLossMargin,
    biggestLossScore: biggestLossScore.present
        ? biggestLossScore.value
        : this.biggestLossScore,
    currentUnbeaten: currentUnbeaten.present
        ? currentUnbeaten.value
        : this.currentUnbeaten,
    maxUnbeaten: maxUnbeaten.present ? maxUnbeaten.value : this.maxUnbeaten,
    advancedStats: advancedStats.present
        ? advancedStats.value
        : this.advancedStats,
    manualBadges: manualBadges.present ? manualBadges.value : this.manualBadges,
    createdAt: createdAt ?? this.createdAt,
    creatorId: creatorId.present ? creatorId.value : this.creatorId,
    email: email.present ? email.value : this.email,
    goalSoundUrl: goalSoundUrl.present ? goalSoundUrl.value : this.goalSoundUrl,
    nameEffect: nameEffect.present ? nameEffect.value : this.nameEffect,
    monthlyHighlight: monthlyHighlight ?? this.monthlyHighlight,
    communityPac: communityPac.present ? communityPac.value : this.communityPac,
    communitySho: communitySho.present ? communitySho.value : this.communitySho,
    communityPas: communityPas.present ? communityPas.value : this.communityPas,
    communityDri: communityDri.present ? communityDri.value : this.communityDri,
    communityDef: communityDef.present ? communityDef.value : this.communityDef,
    communityPhy: communityPhy.present ? communityPhy.value : this.communityPhy,
    communityRatingOverride: communityRatingOverride.present
        ? communityRatingOverride.value
        : this.communityRatingOverride,
    goldenBall: goldenBall ?? this.goldenBall,
    monthlyStarCount: monthlyStarCount ?? this.monthlyStarCount,
  );
  PlayerRow copyWithCompanion(PlayersCompanion data) {
    return PlayerRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      icon: data.icon.present ? data.icon.value : this.icon,
      rating: data.rating.present ? data.rating.value : this.rating,
      totalGames: data.totalGames.present
          ? data.totalGames.value
          : this.totalGames,
      games: data.games.present ? data.games.value : this.games,
      wins: data.wins.present ? data.wins.value : this.wins,
      draws: data.draws.present ? data.draws.value : this.draws,
      losses: data.losses.present ? data.losses.value : this.losses,
      goals: data.goals.present ? data.goals.value : this.goals,
      assists: data.assists.present ? data.assists.value : this.assists,
      yellowCards: data.yellowCards.present
          ? data.yellowCards.value
          : this.yellowCards,
      redCards: data.redCards.present ? data.redCards.value : this.redCards,
      ownGoals: data.ownGoals.present ? data.ownGoals.value : this.ownGoals,
      cleanSheets: data.cleanSheets.present
          ? data.cleanSheets.value
          : this.cleanSheets,
      hatTricks: data.hatTricks.present ? data.hatTricks.value : this.hatTricks,
      totalTeamGoals: data.totalTeamGoals.present
          ? data.totalTeamGoals.value
          : this.totalTeamGoals,
      biggestWinMargin: data.biggestWinMargin.present
          ? data.biggestWinMargin.value
          : this.biggestWinMargin,
      biggestWinScore: data.biggestWinScore.present
          ? data.biggestWinScore.value
          : this.biggestWinScore,
      biggestLossMargin: data.biggestLossMargin.present
          ? data.biggestLossMargin.value
          : this.biggestLossMargin,
      biggestLossScore: data.biggestLossScore.present
          ? data.biggestLossScore.value
          : this.biggestLossScore,
      currentUnbeaten: data.currentUnbeaten.present
          ? data.currentUnbeaten.value
          : this.currentUnbeaten,
      maxUnbeaten: data.maxUnbeaten.present
          ? data.maxUnbeaten.value
          : this.maxUnbeaten,
      advancedStats: data.advancedStats.present
          ? data.advancedStats.value
          : this.advancedStats,
      manualBadges: data.manualBadges.present
          ? data.manualBadges.value
          : this.manualBadges,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      creatorId: data.creatorId.present ? data.creatorId.value : this.creatorId,
      email: data.email.present ? data.email.value : this.email,
      goalSoundUrl: data.goalSoundUrl.present
          ? data.goalSoundUrl.value
          : this.goalSoundUrl,
      nameEffect: data.nameEffect.present
          ? data.nameEffect.value
          : this.nameEffect,
      monthlyHighlight: data.monthlyHighlight.present
          ? data.monthlyHighlight.value
          : this.monthlyHighlight,
      communityPac: data.communityPac.present
          ? data.communityPac.value
          : this.communityPac,
      communitySho: data.communitySho.present
          ? data.communitySho.value
          : this.communitySho,
      communityPas: data.communityPas.present
          ? data.communityPas.value
          : this.communityPas,
      communityDri: data.communityDri.present
          ? data.communityDri.value
          : this.communityDri,
      communityDef: data.communityDef.present
          ? data.communityDef.value
          : this.communityDef,
      communityPhy: data.communityPhy.present
          ? data.communityPhy.value
          : this.communityPhy,
      communityRatingOverride: data.communityRatingOverride.present
          ? data.communityRatingOverride.value
          : this.communityRatingOverride,
      goldenBall: data.goldenBall.present
          ? data.goldenBall.value
          : this.goldenBall,
      monthlyStarCount: data.monthlyStarCount.present
          ? data.monthlyStarCount.value
          : this.monthlyStarCount,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayerRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('rating: $rating, ')
          ..write('totalGames: $totalGames, ')
          ..write('games: $games, ')
          ..write('wins: $wins, ')
          ..write('draws: $draws, ')
          ..write('losses: $losses, ')
          ..write('goals: $goals, ')
          ..write('assists: $assists, ')
          ..write('yellowCards: $yellowCards, ')
          ..write('redCards: $redCards, ')
          ..write('ownGoals: $ownGoals, ')
          ..write('cleanSheets: $cleanSheets, ')
          ..write('hatTricks: $hatTricks, ')
          ..write('totalTeamGoals: $totalTeamGoals, ')
          ..write('biggestWinMargin: $biggestWinMargin, ')
          ..write('biggestWinScore: $biggestWinScore, ')
          ..write('biggestLossMargin: $biggestLossMargin, ')
          ..write('biggestLossScore: $biggestLossScore, ')
          ..write('currentUnbeaten: $currentUnbeaten, ')
          ..write('maxUnbeaten: $maxUnbeaten, ')
          ..write('advancedStats: $advancedStats, ')
          ..write('manualBadges: $manualBadges, ')
          ..write('createdAt: $createdAt, ')
          ..write('creatorId: $creatorId, ')
          ..write('email: $email, ')
          ..write('goalSoundUrl: $goalSoundUrl, ')
          ..write('nameEffect: $nameEffect, ')
          ..write('monthlyHighlight: $monthlyHighlight, ')
          ..write('communityPac: $communityPac, ')
          ..write('communitySho: $communitySho, ')
          ..write('communityPas: $communityPas, ')
          ..write('communityDri: $communityDri, ')
          ..write('communityDef: $communityDef, ')
          ..write('communityPhy: $communityPhy, ')
          ..write('communityRatingOverride: $communityRatingOverride, ')
          ..write('goldenBall: $goldenBall, ')
          ..write('monthlyStarCount: $monthlyStarCount')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    icon,
    rating,
    totalGames,
    games,
    wins,
    draws,
    losses,
    goals,
    assists,
    yellowCards,
    redCards,
    ownGoals,
    cleanSheets,
    hatTricks,
    totalTeamGoals,
    biggestWinMargin,
    biggestWinScore,
    biggestLossMargin,
    biggestLossScore,
    currentUnbeaten,
    maxUnbeaten,
    advancedStats,
    manualBadges,
    createdAt,
    creatorId,
    email,
    goalSoundUrl,
    nameEffect,
    monthlyHighlight,
    communityPac,
    communitySho,
    communityPas,
    communityDri,
    communityDef,
    communityPhy,
    communityRatingOverride,
    goldenBall,
    monthlyStarCount,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayerRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.icon == this.icon &&
          other.rating == this.rating &&
          other.totalGames == this.totalGames &&
          other.games == this.games &&
          other.wins == this.wins &&
          other.draws == this.draws &&
          other.losses == this.losses &&
          other.goals == this.goals &&
          other.assists == this.assists &&
          other.yellowCards == this.yellowCards &&
          other.redCards == this.redCards &&
          other.ownGoals == this.ownGoals &&
          other.cleanSheets == this.cleanSheets &&
          other.hatTricks == this.hatTricks &&
          other.totalTeamGoals == this.totalTeamGoals &&
          other.biggestWinMargin == this.biggestWinMargin &&
          other.biggestWinScore == this.biggestWinScore &&
          other.biggestLossMargin == this.biggestLossMargin &&
          other.biggestLossScore == this.biggestLossScore &&
          other.currentUnbeaten == this.currentUnbeaten &&
          other.maxUnbeaten == this.maxUnbeaten &&
          other.advancedStats == this.advancedStats &&
          other.manualBadges == this.manualBadges &&
          other.createdAt == this.createdAt &&
          other.creatorId == this.creatorId &&
          other.email == this.email &&
          other.goalSoundUrl == this.goalSoundUrl &&
          other.nameEffect == this.nameEffect &&
          other.monthlyHighlight == this.monthlyHighlight &&
          other.communityPac == this.communityPac &&
          other.communitySho == this.communitySho &&
          other.communityPas == this.communityPas &&
          other.communityDri == this.communityDri &&
          other.communityDef == this.communityDef &&
          other.communityPhy == this.communityPhy &&
          other.communityRatingOverride == this.communityRatingOverride &&
          other.goldenBall == this.goldenBall &&
          other.monthlyStarCount == this.monthlyStarCount);
}

class PlayersCompanion extends UpdateCompanion<PlayerRow> {
  final Value<String> id;
  final Value<String> name;
  final Value<String?> icon;
  final Value<double> rating;
  final Value<int> totalGames;
  final Value<int?> games;
  final Value<int?> wins;
  final Value<int?> draws;
  final Value<int?> losses;
  final Value<int?> goals;
  final Value<int?> assists;
  final Value<int?> yellowCards;
  final Value<int?> redCards;
  final Value<int?> ownGoals;
  final Value<int?> cleanSheets;
  final Value<int?> hatTricks;
  final Value<int?> totalTeamGoals;
  final Value<int?> biggestWinMargin;
  final Value<String?> biggestWinScore;
  final Value<int?> biggestLossMargin;
  final Value<String?> biggestLossScore;
  final Value<int?> currentUnbeaten;
  final Value<int?> maxUnbeaten;
  final Value<String?> advancedStats;
  final Value<String?> manualBadges;
  final Value<String> createdAt;
  final Value<String?> creatorId;
  final Value<String?> email;
  final Value<String?> goalSoundUrl;
  final Value<String?> nameEffect;
  final Value<bool> monthlyHighlight;
  final Value<int?> communityPac;
  final Value<int?> communitySho;
  final Value<int?> communityPas;
  final Value<int?> communityDri;
  final Value<int?> communityDef;
  final Value<int?> communityPhy;
  final Value<double?> communityRatingOverride;
  final Value<bool> goldenBall;
  final Value<int> monthlyStarCount;
  final Value<int> rowid;
  const PlayersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.icon = const Value.absent(),
    this.rating = const Value.absent(),
    this.totalGames = const Value.absent(),
    this.games = const Value.absent(),
    this.wins = const Value.absent(),
    this.draws = const Value.absent(),
    this.losses = const Value.absent(),
    this.goals = const Value.absent(),
    this.assists = const Value.absent(),
    this.yellowCards = const Value.absent(),
    this.redCards = const Value.absent(),
    this.ownGoals = const Value.absent(),
    this.cleanSheets = const Value.absent(),
    this.hatTricks = const Value.absent(),
    this.totalTeamGoals = const Value.absent(),
    this.biggestWinMargin = const Value.absent(),
    this.biggestWinScore = const Value.absent(),
    this.biggestLossMargin = const Value.absent(),
    this.biggestLossScore = const Value.absent(),
    this.currentUnbeaten = const Value.absent(),
    this.maxUnbeaten = const Value.absent(),
    this.advancedStats = const Value.absent(),
    this.manualBadges = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.creatorId = const Value.absent(),
    this.email = const Value.absent(),
    this.goalSoundUrl = const Value.absent(),
    this.nameEffect = const Value.absent(),
    this.monthlyHighlight = const Value.absent(),
    this.communityPac = const Value.absent(),
    this.communitySho = const Value.absent(),
    this.communityPas = const Value.absent(),
    this.communityDri = const Value.absent(),
    this.communityDef = const Value.absent(),
    this.communityPhy = const Value.absent(),
    this.communityRatingOverride = const Value.absent(),
    this.goldenBall = const Value.absent(),
    this.monthlyStarCount = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlayersCompanion.insert({
    required String id,
    required String name,
    this.icon = const Value.absent(),
    this.rating = const Value.absent(),
    this.totalGames = const Value.absent(),
    this.games = const Value.absent(),
    this.wins = const Value.absent(),
    this.draws = const Value.absent(),
    this.losses = const Value.absent(),
    this.goals = const Value.absent(),
    this.assists = const Value.absent(),
    this.yellowCards = const Value.absent(),
    this.redCards = const Value.absent(),
    this.ownGoals = const Value.absent(),
    this.cleanSheets = const Value.absent(),
    this.hatTricks = const Value.absent(),
    this.totalTeamGoals = const Value.absent(),
    this.biggestWinMargin = const Value.absent(),
    this.biggestWinScore = const Value.absent(),
    this.biggestLossMargin = const Value.absent(),
    this.biggestLossScore = const Value.absent(),
    this.currentUnbeaten = const Value.absent(),
    this.maxUnbeaten = const Value.absent(),
    this.advancedStats = const Value.absent(),
    this.manualBadges = const Value.absent(),
    required String createdAt,
    this.creatorId = const Value.absent(),
    this.email = const Value.absent(),
    this.goalSoundUrl = const Value.absent(),
    this.nameEffect = const Value.absent(),
    this.monthlyHighlight = const Value.absent(),
    this.communityPac = const Value.absent(),
    this.communitySho = const Value.absent(),
    this.communityPas = const Value.absent(),
    this.communityDri = const Value.absent(),
    this.communityDef = const Value.absent(),
    this.communityPhy = const Value.absent(),
    this.communityRatingOverride = const Value.absent(),
    this.goldenBall = const Value.absent(),
    this.monthlyStarCount = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       createdAt = Value(createdAt);
  static Insertable<PlayerRow> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? icon,
    Expression<double>? rating,
    Expression<int>? totalGames,
    Expression<int>? games,
    Expression<int>? wins,
    Expression<int>? draws,
    Expression<int>? losses,
    Expression<int>? goals,
    Expression<int>? assists,
    Expression<int>? yellowCards,
    Expression<int>? redCards,
    Expression<int>? ownGoals,
    Expression<int>? cleanSheets,
    Expression<int>? hatTricks,
    Expression<int>? totalTeamGoals,
    Expression<int>? biggestWinMargin,
    Expression<String>? biggestWinScore,
    Expression<int>? biggestLossMargin,
    Expression<String>? biggestLossScore,
    Expression<int>? currentUnbeaten,
    Expression<int>? maxUnbeaten,
    Expression<String>? advancedStats,
    Expression<String>? manualBadges,
    Expression<String>? createdAt,
    Expression<String>? creatorId,
    Expression<String>? email,
    Expression<String>? goalSoundUrl,
    Expression<String>? nameEffect,
    Expression<bool>? monthlyHighlight,
    Expression<int>? communityPac,
    Expression<int>? communitySho,
    Expression<int>? communityPas,
    Expression<int>? communityDri,
    Expression<int>? communityDef,
    Expression<int>? communityPhy,
    Expression<double>? communityRatingOverride,
    Expression<bool>? goldenBall,
    Expression<int>? monthlyStarCount,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (icon != null) 'icon': icon,
      if (rating != null) 'rating': rating,
      if (totalGames != null) 'total_games': totalGames,
      if (games != null) 'games': games,
      if (wins != null) 'wins': wins,
      if (draws != null) 'draws': draws,
      if (losses != null) 'losses': losses,
      if (goals != null) 'goals': goals,
      if (assists != null) 'assists': assists,
      if (yellowCards != null) 'yellow_cards': yellowCards,
      if (redCards != null) 'red_cards': redCards,
      if (ownGoals != null) 'own_goals': ownGoals,
      if (cleanSheets != null) 'clean_sheets': cleanSheets,
      if (hatTricks != null) 'hat_tricks': hatTricks,
      if (totalTeamGoals != null) 'total_team_goals': totalTeamGoals,
      if (biggestWinMargin != null) 'biggest_win_margin': biggestWinMargin,
      if (biggestWinScore != null) 'biggest_win_score': biggestWinScore,
      if (biggestLossMargin != null) 'biggest_loss_margin': biggestLossMargin,
      if (biggestLossScore != null) 'biggest_loss_score': biggestLossScore,
      if (currentUnbeaten != null) 'current_unbeaten': currentUnbeaten,
      if (maxUnbeaten != null) 'max_unbeaten': maxUnbeaten,
      if (advancedStats != null) 'advanced_stats': advancedStats,
      if (manualBadges != null) 'manual_badges': manualBadges,
      if (createdAt != null) 'created_at': createdAt,
      if (creatorId != null) 'creator_id': creatorId,
      if (email != null) 'email': email,
      if (goalSoundUrl != null) 'goal_sound_url': goalSoundUrl,
      if (nameEffect != null) 'name_effect': nameEffect,
      if (monthlyHighlight != null) 'monthly_highlight': monthlyHighlight,
      if (communityPac != null) 'community_pac': communityPac,
      if (communitySho != null) 'community_sho': communitySho,
      if (communityPas != null) 'community_pas': communityPas,
      if (communityDri != null) 'community_dri': communityDri,
      if (communityDef != null) 'community_def': communityDef,
      if (communityPhy != null) 'community_phy': communityPhy,
      if (communityRatingOverride != null)
        'community_rating_override': communityRatingOverride,
      if (goldenBall != null) 'golden_ball': goldenBall,
      if (monthlyStarCount != null) 'monthly_star_count': monthlyStarCount,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlayersCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String?>? icon,
    Value<double>? rating,
    Value<int>? totalGames,
    Value<int?>? games,
    Value<int?>? wins,
    Value<int?>? draws,
    Value<int?>? losses,
    Value<int?>? goals,
    Value<int?>? assists,
    Value<int?>? yellowCards,
    Value<int?>? redCards,
    Value<int?>? ownGoals,
    Value<int?>? cleanSheets,
    Value<int?>? hatTricks,
    Value<int?>? totalTeamGoals,
    Value<int?>? biggestWinMargin,
    Value<String?>? biggestWinScore,
    Value<int?>? biggestLossMargin,
    Value<String?>? biggestLossScore,
    Value<int?>? currentUnbeaten,
    Value<int?>? maxUnbeaten,
    Value<String?>? advancedStats,
    Value<String?>? manualBadges,
    Value<String>? createdAt,
    Value<String?>? creatorId,
    Value<String?>? email,
    Value<String?>? goalSoundUrl,
    Value<String?>? nameEffect,
    Value<bool>? monthlyHighlight,
    Value<int?>? communityPac,
    Value<int?>? communitySho,
    Value<int?>? communityPas,
    Value<int?>? communityDri,
    Value<int?>? communityDef,
    Value<int?>? communityPhy,
    Value<double?>? communityRatingOverride,
    Value<bool>? goldenBall,
    Value<int>? monthlyStarCount,
    Value<int>? rowid,
  }) {
    return PlayersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      rating: rating ?? this.rating,
      totalGames: totalGames ?? this.totalGames,
      games: games ?? this.games,
      wins: wins ?? this.wins,
      draws: draws ?? this.draws,
      losses: losses ?? this.losses,
      goals: goals ?? this.goals,
      assists: assists ?? this.assists,
      yellowCards: yellowCards ?? this.yellowCards,
      redCards: redCards ?? this.redCards,
      ownGoals: ownGoals ?? this.ownGoals,
      cleanSheets: cleanSheets ?? this.cleanSheets,
      hatTricks: hatTricks ?? this.hatTricks,
      totalTeamGoals: totalTeamGoals ?? this.totalTeamGoals,
      biggestWinMargin: biggestWinMargin ?? this.biggestWinMargin,
      biggestWinScore: biggestWinScore ?? this.biggestWinScore,
      biggestLossMargin: biggestLossMargin ?? this.biggestLossMargin,
      biggestLossScore: biggestLossScore ?? this.biggestLossScore,
      currentUnbeaten: currentUnbeaten ?? this.currentUnbeaten,
      maxUnbeaten: maxUnbeaten ?? this.maxUnbeaten,
      advancedStats: advancedStats ?? this.advancedStats,
      manualBadges: manualBadges ?? this.manualBadges,
      createdAt: createdAt ?? this.createdAt,
      creatorId: creatorId ?? this.creatorId,
      email: email ?? this.email,
      goalSoundUrl: goalSoundUrl ?? this.goalSoundUrl,
      nameEffect: nameEffect ?? this.nameEffect,
      monthlyHighlight: monthlyHighlight ?? this.monthlyHighlight,
      communityPac: communityPac ?? this.communityPac,
      communitySho: communitySho ?? this.communitySho,
      communityPas: communityPas ?? this.communityPas,
      communityDri: communityDri ?? this.communityDri,
      communityDef: communityDef ?? this.communityDef,
      communityPhy: communityPhy ?? this.communityPhy,
      communityRatingOverride:
          communityRatingOverride ?? this.communityRatingOverride,
      goldenBall: goldenBall ?? this.goldenBall,
      monthlyStarCount: monthlyStarCount ?? this.monthlyStarCount,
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
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (rating.present) {
      map['rating'] = Variable<double>(rating.value);
    }
    if (totalGames.present) {
      map['total_games'] = Variable<int>(totalGames.value);
    }
    if (games.present) {
      map['games'] = Variable<int>(games.value);
    }
    if (wins.present) {
      map['wins'] = Variable<int>(wins.value);
    }
    if (draws.present) {
      map['draws'] = Variable<int>(draws.value);
    }
    if (losses.present) {
      map['losses'] = Variable<int>(losses.value);
    }
    if (goals.present) {
      map['goals'] = Variable<int>(goals.value);
    }
    if (assists.present) {
      map['assists'] = Variable<int>(assists.value);
    }
    if (yellowCards.present) {
      map['yellow_cards'] = Variable<int>(yellowCards.value);
    }
    if (redCards.present) {
      map['red_cards'] = Variable<int>(redCards.value);
    }
    if (ownGoals.present) {
      map['own_goals'] = Variable<int>(ownGoals.value);
    }
    if (cleanSheets.present) {
      map['clean_sheets'] = Variable<int>(cleanSheets.value);
    }
    if (hatTricks.present) {
      map['hat_tricks'] = Variable<int>(hatTricks.value);
    }
    if (totalTeamGoals.present) {
      map['total_team_goals'] = Variable<int>(totalTeamGoals.value);
    }
    if (biggestWinMargin.present) {
      map['biggest_win_margin'] = Variable<int>(biggestWinMargin.value);
    }
    if (biggestWinScore.present) {
      map['biggest_win_score'] = Variable<String>(biggestWinScore.value);
    }
    if (biggestLossMargin.present) {
      map['biggest_loss_margin'] = Variable<int>(biggestLossMargin.value);
    }
    if (biggestLossScore.present) {
      map['biggest_loss_score'] = Variable<String>(biggestLossScore.value);
    }
    if (currentUnbeaten.present) {
      map['current_unbeaten'] = Variable<int>(currentUnbeaten.value);
    }
    if (maxUnbeaten.present) {
      map['max_unbeaten'] = Variable<int>(maxUnbeaten.value);
    }
    if (advancedStats.present) {
      map['advanced_stats'] = Variable<String>(advancedStats.value);
    }
    if (manualBadges.present) {
      map['manual_badges'] = Variable<String>(manualBadges.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (creatorId.present) {
      map['creator_id'] = Variable<String>(creatorId.value);
    }
    if (email.present) {
      map['email'] = Variable<String>(email.value);
    }
    if (goalSoundUrl.present) {
      map['goal_sound_url'] = Variable<String>(goalSoundUrl.value);
    }
    if (nameEffect.present) {
      map['name_effect'] = Variable<String>(nameEffect.value);
    }
    if (monthlyHighlight.present) {
      map['monthly_highlight'] = Variable<bool>(monthlyHighlight.value);
    }
    if (communityPac.present) {
      map['community_pac'] = Variable<int>(communityPac.value);
    }
    if (communitySho.present) {
      map['community_sho'] = Variable<int>(communitySho.value);
    }
    if (communityPas.present) {
      map['community_pas'] = Variable<int>(communityPas.value);
    }
    if (communityDri.present) {
      map['community_dri'] = Variable<int>(communityDri.value);
    }
    if (communityDef.present) {
      map['community_def'] = Variable<int>(communityDef.value);
    }
    if (communityPhy.present) {
      map['community_phy'] = Variable<int>(communityPhy.value);
    }
    if (communityRatingOverride.present) {
      map['community_rating_override'] = Variable<double>(
        communityRatingOverride.value,
      );
    }
    if (goldenBall.present) {
      map['golden_ball'] = Variable<bool>(goldenBall.value);
    }
    if (monthlyStarCount.present) {
      map['monthly_star_count'] = Variable<int>(monthlyStarCount.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('icon: $icon, ')
          ..write('rating: $rating, ')
          ..write('totalGames: $totalGames, ')
          ..write('games: $games, ')
          ..write('wins: $wins, ')
          ..write('draws: $draws, ')
          ..write('losses: $losses, ')
          ..write('goals: $goals, ')
          ..write('assists: $assists, ')
          ..write('yellowCards: $yellowCards, ')
          ..write('redCards: $redCards, ')
          ..write('ownGoals: $ownGoals, ')
          ..write('cleanSheets: $cleanSheets, ')
          ..write('hatTricks: $hatTricks, ')
          ..write('totalTeamGoals: $totalTeamGoals, ')
          ..write('biggestWinMargin: $biggestWinMargin, ')
          ..write('biggestWinScore: $biggestWinScore, ')
          ..write('biggestLossMargin: $biggestLossMargin, ')
          ..write('biggestLossScore: $biggestLossScore, ')
          ..write('currentUnbeaten: $currentUnbeaten, ')
          ..write('maxUnbeaten: $maxUnbeaten, ')
          ..write('advancedStats: $advancedStats, ')
          ..write('manualBadges: $manualBadges, ')
          ..write('createdAt: $createdAt, ')
          ..write('creatorId: $creatorId, ')
          ..write('email: $email, ')
          ..write('goalSoundUrl: $goalSoundUrl, ')
          ..write('nameEffect: $nameEffect, ')
          ..write('monthlyHighlight: $monthlyHighlight, ')
          ..write('communityPac: $communityPac, ')
          ..write('communitySho: $communitySho, ')
          ..write('communityPas: $communityPas, ')
          ..write('communityDri: $communityDri, ')
          ..write('communityDef: $communityDef, ')
          ..write('communityPhy: $communityPhy, ')
          ..write('communityRatingOverride: $communityRatingOverride, ')
          ..write('goldenBall: $goldenBall, ')
          ..write('monthlyStarCount: $monthlyStarCount, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GroupMembersTable extends GroupMembers
    with TableInfo<$GroupMembersTable, GroupMemberRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GroupMembersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _playerIdMeta = const VerificationMeta(
    'playerId',
  );
  @override
  late final GeneratedColumn<String> playerId = GeneratedColumn<String>(
    'player_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES players (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('member'),
  );
  static const VerificationMeta _joinedAtMeta = const VerificationMeta(
    'joinedAt',
  );
  @override
  late final GeneratedColumn<String> joinedAt = GeneratedColumn<String>(
    'joined_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, groupId, playerId, role, joinedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'group_members';
  @override
  VerificationContext validateIntegrity(
    Insertable<GroupMemberRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('player_id')) {
      context.handle(
        _playerIdMeta,
        playerId.isAcceptableOrUnknown(data['player_id']!, _playerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playerIdMeta);
    }
    if (data.containsKey('role')) {
      context.handle(
        _roleMeta,
        role.isAcceptableOrUnknown(data['role']!, _roleMeta),
      );
    }
    if (data.containsKey('joined_at')) {
      context.handle(
        _joinedAtMeta,
        joinedAt.isAcceptableOrUnknown(data['joined_at']!, _joinedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_joinedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {groupId, playerId},
  ];
  @override
  GroupMemberRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GroupMemberRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      playerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}player_id'],
      )!,
      role: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}role'],
      )!,
      joinedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}joined_at'],
      )!,
    );
  }

  @override
  $GroupMembersTable createAlias(String alias) {
    return $GroupMembersTable(attachedDatabase, alias);
  }
}

class GroupMemberRow extends DataClass implements Insertable<GroupMemberRow> {
  final String id;
  final String groupId;
  final String playerId;
  final String role;
  final String joinedAt;
  const GroupMemberRow({
    required this.id,
    required this.groupId,
    required this.playerId,
    required this.role,
    required this.joinedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    map['player_id'] = Variable<String>(playerId);
    map['role'] = Variable<String>(role);
    map['joined_at'] = Variable<String>(joinedAt);
    return map;
  }

  GroupMembersCompanion toCompanion(bool nullToAbsent) {
    return GroupMembersCompanion(
      id: Value(id),
      groupId: Value(groupId),
      playerId: Value(playerId),
      role: Value(role),
      joinedAt: Value(joinedAt),
    );
  }

  factory GroupMemberRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GroupMemberRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      playerId: serializer.fromJson<String>(json['playerId']),
      role: serializer.fromJson<String>(json['role']),
      joinedAt: serializer.fromJson<String>(json['joinedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'playerId': serializer.toJson<String>(playerId),
      'role': serializer.toJson<String>(role),
      'joinedAt': serializer.toJson<String>(joinedAt),
    };
  }

  GroupMemberRow copyWith({
    String? id,
    String? groupId,
    String? playerId,
    String? role,
    String? joinedAt,
  }) => GroupMemberRow(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    playerId: playerId ?? this.playerId,
    role: role ?? this.role,
    joinedAt: joinedAt ?? this.joinedAt,
  );
  GroupMemberRow copyWithCompanion(GroupMembersCompanion data) {
    return GroupMemberRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      playerId: data.playerId.present ? data.playerId.value : this.playerId,
      role: data.role.present ? data.role.value : this.role,
      joinedAt: data.joinedAt.present ? data.joinedAt.value : this.joinedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GroupMemberRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('playerId: $playerId, ')
          ..write('role: $role, ')
          ..write('joinedAt: $joinedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, groupId, playerId, role, joinedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GroupMemberRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.playerId == this.playerId &&
          other.role == this.role &&
          other.joinedAt == this.joinedAt);
}

class GroupMembersCompanion extends UpdateCompanion<GroupMemberRow> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String> playerId;
  final Value<String> role;
  final Value<String> joinedAt;
  final Value<int> rowid;
  const GroupMembersCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.playerId = const Value.absent(),
    this.role = const Value.absent(),
    this.joinedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GroupMembersCompanion.insert({
    required String id,
    required String groupId,
    required String playerId,
    this.role = const Value.absent(),
    required String joinedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       playerId = Value(playerId),
       joinedAt = Value(joinedAt);
  static Insertable<GroupMemberRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? playerId,
    Expression<String>? role,
    Expression<String>? joinedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (playerId != null) 'player_id': playerId,
      if (role != null) 'role': role,
      if (joinedAt != null) 'joined_at': joinedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GroupMembersCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String>? playerId,
    Value<String>? role,
    Value<String>? joinedAt,
    Value<int>? rowid,
  }) {
    return GroupMembersCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      playerId: playerId ?? this.playerId,
      role: role ?? this.role,
      joinedAt: joinedAt ?? this.joinedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (playerId.present) {
      map['player_id'] = Variable<String>(playerId.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (joinedAt.present) {
      map['joined_at'] = Variable<String>(joinedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GroupMembersCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('playerId: $playerId, ')
          ..write('role: $role, ')
          ..write('joinedAt: $joinedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SeasonsTable extends Seasons with TableInfo<$SeasonsTable, SeasonRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SeasonsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _startDateMeta = const VerificationMeta(
    'startDate',
  );
  @override
  late final GeneratedColumn<String> startDate = GeneratedColumn<String>(
    'start_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _endDateMeta = const VerificationMeta(
    'endDate',
  );
  @override
  late final GeneratedColumn<String> endDate = GeneratedColumn<String>(
    'end_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isPreSeasonMeta = const VerificationMeta(
    'isPreSeason',
  );
  @override
  late final GeneratedColumn<bool> isPreSeason = GeneratedColumn<bool>(
    'is_pre_season',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_pre_season" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _parentSeasonIdMeta = const VerificationMeta(
    'parentSeasonId',
  );
  @override
  late final GeneratedColumn<String> parentSeasonId = GeneratedColumn<String>(
    'parent_season_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES seasons (id)',
    ),
  );
  static const VerificationMeta _isActiveMeta = const VerificationMeta(
    'isActive',
  );
  @override
  late final GeneratedColumn<bool> isActive = GeneratedColumn<bool>(
    'is_active',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_active" IN (0, 1))',
    ),
    defaultValue: const Constant(true),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    name,
    startDate,
    endDate,
    isPreSeason,
    parentSeasonId,
    isActive,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'seasons';
  @override
  VerificationContext validateIntegrity(
    Insertable<SeasonRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('start_date')) {
      context.handle(
        _startDateMeta,
        startDate.isAcceptableOrUnknown(data['start_date']!, _startDateMeta),
      );
    } else if (isInserting) {
      context.missing(_startDateMeta);
    }
    if (data.containsKey('end_date')) {
      context.handle(
        _endDateMeta,
        endDate.isAcceptableOrUnknown(data['end_date']!, _endDateMeta),
      );
    } else if (isInserting) {
      context.missing(_endDateMeta);
    }
    if (data.containsKey('is_pre_season')) {
      context.handle(
        _isPreSeasonMeta,
        isPreSeason.isAcceptableOrUnknown(
          data['is_pre_season']!,
          _isPreSeasonMeta,
        ),
      );
    }
    if (data.containsKey('parent_season_id')) {
      context.handle(
        _parentSeasonIdMeta,
        parentSeasonId.isAcceptableOrUnknown(
          data['parent_season_id']!,
          _parentSeasonIdMeta,
        ),
      );
    }
    if (data.containsKey('is_active')) {
      context.handle(
        _isActiveMeta,
        isActive.isAcceptableOrUnknown(data['is_active']!, _isActiveMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SeasonRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SeasonRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      startDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}start_date'],
      )!,
      endDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_date'],
      )!,
      isPreSeason: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_pre_season'],
      )!,
      parentSeasonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_season_id'],
      ),
      isActive: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_active'],
      )!,
    );
  }

  @override
  $SeasonsTable createAlias(String alias) {
    return $SeasonsTable(attachedDatabase, alias);
  }
}

class SeasonRow extends DataClass implements Insertable<SeasonRow> {
  final String id;
  final String groupId;
  final String name;
  final String startDate;
  final String endDate;
  final bool isPreSeason;
  final String? parentSeasonId;
  final bool isActive;
  const SeasonRow({
    required this.id,
    required this.groupId,
    required this.name,
    required this.startDate,
    required this.endDate,
    required this.isPreSeason,
    this.parentSeasonId,
    required this.isActive,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    map['name'] = Variable<String>(name);
    map['start_date'] = Variable<String>(startDate);
    map['end_date'] = Variable<String>(endDate);
    map['is_pre_season'] = Variable<bool>(isPreSeason);
    if (!nullToAbsent || parentSeasonId != null) {
      map['parent_season_id'] = Variable<String>(parentSeasonId);
    }
    map['is_active'] = Variable<bool>(isActive);
    return map;
  }

  SeasonsCompanion toCompanion(bool nullToAbsent) {
    return SeasonsCompanion(
      id: Value(id),
      groupId: Value(groupId),
      name: Value(name),
      startDate: Value(startDate),
      endDate: Value(endDate),
      isPreSeason: Value(isPreSeason),
      parentSeasonId: parentSeasonId == null && nullToAbsent
          ? const Value.absent()
          : Value(parentSeasonId),
      isActive: Value(isActive),
    );
  }

  factory SeasonRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SeasonRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      name: serializer.fromJson<String>(json['name']),
      startDate: serializer.fromJson<String>(json['startDate']),
      endDate: serializer.fromJson<String>(json['endDate']),
      isPreSeason: serializer.fromJson<bool>(json['isPreSeason']),
      parentSeasonId: serializer.fromJson<String?>(json['parentSeasonId']),
      isActive: serializer.fromJson<bool>(json['isActive']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'name': serializer.toJson<String>(name),
      'startDate': serializer.toJson<String>(startDate),
      'endDate': serializer.toJson<String>(endDate),
      'isPreSeason': serializer.toJson<bool>(isPreSeason),
      'parentSeasonId': serializer.toJson<String?>(parentSeasonId),
      'isActive': serializer.toJson<bool>(isActive),
    };
  }

  SeasonRow copyWith({
    String? id,
    String? groupId,
    String? name,
    String? startDate,
    String? endDate,
    bool? isPreSeason,
    Value<String?> parentSeasonId = const Value.absent(),
    bool? isActive,
  }) => SeasonRow(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    name: name ?? this.name,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    isPreSeason: isPreSeason ?? this.isPreSeason,
    parentSeasonId: parentSeasonId.present
        ? parentSeasonId.value
        : this.parentSeasonId,
    isActive: isActive ?? this.isActive,
  );
  SeasonRow copyWithCompanion(SeasonsCompanion data) {
    return SeasonRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      name: data.name.present ? data.name.value : this.name,
      startDate: data.startDate.present ? data.startDate.value : this.startDate,
      endDate: data.endDate.present ? data.endDate.value : this.endDate,
      isPreSeason: data.isPreSeason.present
          ? data.isPreSeason.value
          : this.isPreSeason,
      parentSeasonId: data.parentSeasonId.present
          ? data.parentSeasonId.value
          : this.parentSeasonId,
      isActive: data.isActive.present ? data.isActive.value : this.isActive,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SeasonRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('isPreSeason: $isPreSeason, ')
          ..write('parentSeasonId: $parentSeasonId, ')
          ..write('isActive: $isActive')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    name,
    startDate,
    endDate,
    isPreSeason,
    parentSeasonId,
    isActive,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SeasonRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.name == this.name &&
          other.startDate == this.startDate &&
          other.endDate == this.endDate &&
          other.isPreSeason == this.isPreSeason &&
          other.parentSeasonId == this.parentSeasonId &&
          other.isActive == this.isActive);
}

class SeasonsCompanion extends UpdateCompanion<SeasonRow> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String> name;
  final Value<String> startDate;
  final Value<String> endDate;
  final Value<bool> isPreSeason;
  final Value<String?> parentSeasonId;
  final Value<bool> isActive;
  final Value<int> rowid;
  const SeasonsCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.name = const Value.absent(),
    this.startDate = const Value.absent(),
    this.endDate = const Value.absent(),
    this.isPreSeason = const Value.absent(),
    this.parentSeasonId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SeasonsCompanion.insert({
    required String id,
    required String groupId,
    required String name,
    required String startDate,
    required String endDate,
    this.isPreSeason = const Value.absent(),
    this.parentSeasonId = const Value.absent(),
    this.isActive = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       name = Value(name),
       startDate = Value(startDate),
       endDate = Value(endDate);
  static Insertable<SeasonRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? name,
    Expression<String>? startDate,
    Expression<String>? endDate,
    Expression<bool>? isPreSeason,
    Expression<String>? parentSeasonId,
    Expression<bool>? isActive,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (name != null) 'name': name,
      if (startDate != null) 'start_date': startDate,
      if (endDate != null) 'end_date': endDate,
      if (isPreSeason != null) 'is_pre_season': isPreSeason,
      if (parentSeasonId != null) 'parent_season_id': parentSeasonId,
      if (isActive != null) 'is_active': isActive,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SeasonsCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String>? name,
    Value<String>? startDate,
    Value<String>? endDate,
    Value<bool>? isPreSeason,
    Value<String?>? parentSeasonId,
    Value<bool>? isActive,
    Value<int>? rowid,
  }) {
    return SeasonsCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      name: name ?? this.name,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isPreSeason: isPreSeason ?? this.isPreSeason,
      parentSeasonId: parentSeasonId ?? this.parentSeasonId,
      isActive: isActive ?? this.isActive,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (startDate.present) {
      map['start_date'] = Variable<String>(startDate.value);
    }
    if (endDate.present) {
      map['end_date'] = Variable<String>(endDate.value);
    }
    if (isPreSeason.present) {
      map['is_pre_season'] = Variable<bool>(isPreSeason.value);
    }
    if (parentSeasonId.present) {
      map['parent_season_id'] = Variable<String>(parentSeasonId.value);
    }
    if (isActive.present) {
      map['is_active'] = Variable<bool>(isActive.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SeasonsCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('name: $name, ')
          ..write('startDate: $startDate, ')
          ..write('endDate: $endDate, ')
          ..write('isPreSeason: $isPreSeason, ')
          ..write('parentSeasonId: $parentSeasonId, ')
          ..write('isActive: $isActive, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionsTable extends Sessions
    with TableInfo<$SessionsTable, SessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _seasonIdMeta = const VerificationMeta(
    'seasonId',
  );
  @override
  late final GeneratedColumn<String> seasonId = GeneratedColumn<String>(
    'season_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES seasons (id)',
    ),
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
  static const VerificationMeta _sessionDateMeta = const VerificationMeta(
    'sessionDate',
  );
  @override
  late final GeneratedColumn<String> sessionDate = GeneratedColumn<String>(
    'session_date',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<String> startedAt = GeneratedColumn<String>(
    'started_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _playerCountMeta = const VerificationMeta(
    'playerCount',
  );
  @override
  late final GeneratedColumn<int> playerCount = GeneratedColumn<int>(
    'player_count',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _matchDurationMinutesMeta =
      const VerificationMeta('matchDurationMinutes');
  @override
  late final GeneratedColumn<int> matchDurationMinutes = GeneratedColumn<int>(
    'match_duration_minutes',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _winLimitMeta = const VerificationMeta(
    'winLimit',
  );
  @override
  late final GeneratedColumn<int> winLimit = GeneratedColumn<int>(
    'win_limit',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _streakActionMeta = const VerificationMeta(
    'streakAction',
  );
  @override
  late final GeneratedColumn<String> streakAction = GeneratedColumn<String>(
    'streak_action',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _draftModeMeta = const VerificationMeta(
    'draftMode',
  );
  @override
  late final GeneratedColumn<bool> draftMode = GeneratedColumn<bool>(
    'draft_mode',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("draft_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isRunningMeta = const VerificationMeta(
    'isRunning',
  );
  @override
  late final GeneratedColumn<bool> isRunning = GeneratedColumn<bool>(
    'is_running',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_running" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _isOvertimeMeta = const VerificationMeta(
    'isOvertime',
  );
  @override
  late final GeneratedColumn<bool> isOvertime = GeneratedColumn<bool>(
    'is_overtime',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_overtime" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _secondsPlayedMeta = const VerificationMeta(
    'secondsPlayed',
  );
  @override
  late final GeneratedColumn<int> secondsPlayed = GeneratedColumn<int>(
    'seconds_played',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoreRedMeta = const VerificationMeta(
    'scoreRed',
  );
  @override
  late final GeneratedColumn<int> scoreRed = GeneratedColumn<int>(
    'score_red',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoreWhiteMeta = const VerificationMeta(
    'scoreWhite',
  );
  @override
  late final GeneratedColumn<int> scoreWhite = GeneratedColumn<int>(
    'score_white',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _redStreakMeta = const VerificationMeta(
    'redStreak',
  );
  @override
  late final GeneratedColumn<int> redStreak = GeneratedColumn<int>(
    'red_streak',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _whiteStreakMeta = const VerificationMeta(
    'whiteStreak',
  );
  @override
  late final GeneratedColumn<int> whiteStreak = GeneratedColumn<int>(
    'white_streak',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    seasonId,
    title,
    sessionDate,
    startedAt,
    status,
    playerCount,
    matchDurationMinutes,
    winLimit,
    streakAction,
    draftMode,
    isRunning,
    isOvertime,
    secondsPlayed,
    scoreRed,
    scoreWhite,
    redStreak,
    whiteStreak,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('season_id')) {
      context.handle(
        _seasonIdMeta,
        seasonId.isAcceptableOrUnknown(data['season_id']!, _seasonIdMeta),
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
    if (data.containsKey('session_date')) {
      context.handle(
        _sessionDateMeta,
        sessionDate.isAcceptableOrUnknown(
          data['session_date']!,
          _sessionDateMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sessionDateMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('player_count')) {
      context.handle(
        _playerCountMeta,
        playerCount.isAcceptableOrUnknown(
          data['player_count']!,
          _playerCountMeta,
        ),
      );
    }
    if (data.containsKey('match_duration_minutes')) {
      context.handle(
        _matchDurationMinutesMeta,
        matchDurationMinutes.isAcceptableOrUnknown(
          data['match_duration_minutes']!,
          _matchDurationMinutesMeta,
        ),
      );
    }
    if (data.containsKey('win_limit')) {
      context.handle(
        _winLimitMeta,
        winLimit.isAcceptableOrUnknown(data['win_limit']!, _winLimitMeta),
      );
    }
    if (data.containsKey('streak_action')) {
      context.handle(
        _streakActionMeta,
        streakAction.isAcceptableOrUnknown(
          data['streak_action']!,
          _streakActionMeta,
        ),
      );
    }
    if (data.containsKey('draft_mode')) {
      context.handle(
        _draftModeMeta,
        draftMode.isAcceptableOrUnknown(data['draft_mode']!, _draftModeMeta),
      );
    }
    if (data.containsKey('is_running')) {
      context.handle(
        _isRunningMeta,
        isRunning.isAcceptableOrUnknown(data['is_running']!, _isRunningMeta),
      );
    }
    if (data.containsKey('is_overtime')) {
      context.handle(
        _isOvertimeMeta,
        isOvertime.isAcceptableOrUnknown(data['is_overtime']!, _isOvertimeMeta),
      );
    }
    if (data.containsKey('seconds_played')) {
      context.handle(
        _secondsPlayedMeta,
        secondsPlayed.isAcceptableOrUnknown(
          data['seconds_played']!,
          _secondsPlayedMeta,
        ),
      );
    }
    if (data.containsKey('score_red')) {
      context.handle(
        _scoreRedMeta,
        scoreRed.isAcceptableOrUnknown(data['score_red']!, _scoreRedMeta),
      );
    }
    if (data.containsKey('score_white')) {
      context.handle(
        _scoreWhiteMeta,
        scoreWhite.isAcceptableOrUnknown(data['score_white']!, _scoreWhiteMeta),
      );
    }
    if (data.containsKey('red_streak')) {
      context.handle(
        _redStreakMeta,
        redStreak.isAcceptableOrUnknown(data['red_streak']!, _redStreakMeta),
      );
    }
    if (data.containsKey('white_streak')) {
      context.handle(
        _whiteStreakMeta,
        whiteStreak.isAcceptableOrUnknown(
          data['white_streak']!,
          _whiteStreakMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      seasonId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}season_id'],
      ),
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      sessionDate: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_date'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}started_at'],
      ),
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      ),
      playerCount: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}player_count'],
      ),
      matchDurationMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}match_duration_minutes'],
      ),
      winLimit: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}win_limit'],
      ),
      streakAction: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}streak_action'],
      ),
      draftMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}draft_mode'],
      ),
      isRunning: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_running'],
      ),
      isOvertime: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_overtime'],
      ),
      secondsPlayed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}seconds_played'],
      ),
      scoreRed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_red'],
      ),
      scoreWhite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_white'],
      ),
      redStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}red_streak'],
      ),
      whiteStreak: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}white_streak'],
      ),
    );
  }

  @override
  $SessionsTable createAlias(String alias) {
    return $SessionsTable(attachedDatabase, alias);
  }
}

class SessionRow extends DataClass implements Insertable<SessionRow> {
  final String id;
  final String groupId;
  final String? seasonId;
  final String title;
  final String sessionDate;
  final String? startedAt;
  final String? status;
  final int? playerCount;
  final int? matchDurationMinutes;
  final int? winLimit;
  final String? streakAction;
  final bool? draftMode;
  final bool? isRunning;
  final bool? isOvertime;
  final int? secondsPlayed;
  final int? scoreRed;
  final int? scoreWhite;
  final int? redStreak;
  final int? whiteStreak;
  const SessionRow({
    required this.id,
    required this.groupId,
    this.seasonId,
    required this.title,
    required this.sessionDate,
    this.startedAt,
    this.status,
    this.playerCount,
    this.matchDurationMinutes,
    this.winLimit,
    this.streakAction,
    this.draftMode,
    this.isRunning,
    this.isOvertime,
    this.secondsPlayed,
    this.scoreRed,
    this.scoreWhite,
    this.redStreak,
    this.whiteStreak,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    if (!nullToAbsent || seasonId != null) {
      map['season_id'] = Variable<String>(seasonId);
    }
    map['title'] = Variable<String>(title);
    map['session_date'] = Variable<String>(sessionDate);
    if (!nullToAbsent || startedAt != null) {
      map['started_at'] = Variable<String>(startedAt);
    }
    if (!nullToAbsent || status != null) {
      map['status'] = Variable<String>(status);
    }
    if (!nullToAbsent || playerCount != null) {
      map['player_count'] = Variable<int>(playerCount);
    }
    if (!nullToAbsent || matchDurationMinutes != null) {
      map['match_duration_minutes'] = Variable<int>(matchDurationMinutes);
    }
    if (!nullToAbsent || winLimit != null) {
      map['win_limit'] = Variable<int>(winLimit);
    }
    if (!nullToAbsent || streakAction != null) {
      map['streak_action'] = Variable<String>(streakAction);
    }
    if (!nullToAbsent || draftMode != null) {
      map['draft_mode'] = Variable<bool>(draftMode);
    }
    if (!nullToAbsent || isRunning != null) {
      map['is_running'] = Variable<bool>(isRunning);
    }
    if (!nullToAbsent || isOvertime != null) {
      map['is_overtime'] = Variable<bool>(isOvertime);
    }
    if (!nullToAbsent || secondsPlayed != null) {
      map['seconds_played'] = Variable<int>(secondsPlayed);
    }
    if (!nullToAbsent || scoreRed != null) {
      map['score_red'] = Variable<int>(scoreRed);
    }
    if (!nullToAbsent || scoreWhite != null) {
      map['score_white'] = Variable<int>(scoreWhite);
    }
    if (!nullToAbsent || redStreak != null) {
      map['red_streak'] = Variable<int>(redStreak);
    }
    if (!nullToAbsent || whiteStreak != null) {
      map['white_streak'] = Variable<int>(whiteStreak);
    }
    return map;
  }

  SessionsCompanion toCompanion(bool nullToAbsent) {
    return SessionsCompanion(
      id: Value(id),
      groupId: Value(groupId),
      seasonId: seasonId == null && nullToAbsent
          ? const Value.absent()
          : Value(seasonId),
      title: Value(title),
      sessionDate: Value(sessionDate),
      startedAt: startedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(startedAt),
      status: status == null && nullToAbsent
          ? const Value.absent()
          : Value(status),
      playerCount: playerCount == null && nullToAbsent
          ? const Value.absent()
          : Value(playerCount),
      matchDurationMinutes: matchDurationMinutes == null && nullToAbsent
          ? const Value.absent()
          : Value(matchDurationMinutes),
      winLimit: winLimit == null && nullToAbsent
          ? const Value.absent()
          : Value(winLimit),
      streakAction: streakAction == null && nullToAbsent
          ? const Value.absent()
          : Value(streakAction),
      draftMode: draftMode == null && nullToAbsent
          ? const Value.absent()
          : Value(draftMode),
      isRunning: isRunning == null && nullToAbsent
          ? const Value.absent()
          : Value(isRunning),
      isOvertime: isOvertime == null && nullToAbsent
          ? const Value.absent()
          : Value(isOvertime),
      secondsPlayed: secondsPlayed == null && nullToAbsent
          ? const Value.absent()
          : Value(secondsPlayed),
      scoreRed: scoreRed == null && nullToAbsent
          ? const Value.absent()
          : Value(scoreRed),
      scoreWhite: scoreWhite == null && nullToAbsent
          ? const Value.absent()
          : Value(scoreWhite),
      redStreak: redStreak == null && nullToAbsent
          ? const Value.absent()
          : Value(redStreak),
      whiteStreak: whiteStreak == null && nullToAbsent
          ? const Value.absent()
          : Value(whiteStreak),
    );
  }

  factory SessionRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      seasonId: serializer.fromJson<String?>(json['seasonId']),
      title: serializer.fromJson<String>(json['title']),
      sessionDate: serializer.fromJson<String>(json['sessionDate']),
      startedAt: serializer.fromJson<String?>(json['startedAt']),
      status: serializer.fromJson<String?>(json['status']),
      playerCount: serializer.fromJson<int?>(json['playerCount']),
      matchDurationMinutes: serializer.fromJson<int?>(
        json['matchDurationMinutes'],
      ),
      winLimit: serializer.fromJson<int?>(json['winLimit']),
      streakAction: serializer.fromJson<String?>(json['streakAction']),
      draftMode: serializer.fromJson<bool?>(json['draftMode']),
      isRunning: serializer.fromJson<bool?>(json['isRunning']),
      isOvertime: serializer.fromJson<bool?>(json['isOvertime']),
      secondsPlayed: serializer.fromJson<int?>(json['secondsPlayed']),
      scoreRed: serializer.fromJson<int?>(json['scoreRed']),
      scoreWhite: serializer.fromJson<int?>(json['scoreWhite']),
      redStreak: serializer.fromJson<int?>(json['redStreak']),
      whiteStreak: serializer.fromJson<int?>(json['whiteStreak']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'seasonId': serializer.toJson<String?>(seasonId),
      'title': serializer.toJson<String>(title),
      'sessionDate': serializer.toJson<String>(sessionDate),
      'startedAt': serializer.toJson<String?>(startedAt),
      'status': serializer.toJson<String?>(status),
      'playerCount': serializer.toJson<int?>(playerCount),
      'matchDurationMinutes': serializer.toJson<int?>(matchDurationMinutes),
      'winLimit': serializer.toJson<int?>(winLimit),
      'streakAction': serializer.toJson<String?>(streakAction),
      'draftMode': serializer.toJson<bool?>(draftMode),
      'isRunning': serializer.toJson<bool?>(isRunning),
      'isOvertime': serializer.toJson<bool?>(isOvertime),
      'secondsPlayed': serializer.toJson<int?>(secondsPlayed),
      'scoreRed': serializer.toJson<int?>(scoreRed),
      'scoreWhite': serializer.toJson<int?>(scoreWhite),
      'redStreak': serializer.toJson<int?>(redStreak),
      'whiteStreak': serializer.toJson<int?>(whiteStreak),
    };
  }

  SessionRow copyWith({
    String? id,
    String? groupId,
    Value<String?> seasonId = const Value.absent(),
    String? title,
    String? sessionDate,
    Value<String?> startedAt = const Value.absent(),
    Value<String?> status = const Value.absent(),
    Value<int?> playerCount = const Value.absent(),
    Value<int?> matchDurationMinutes = const Value.absent(),
    Value<int?> winLimit = const Value.absent(),
    Value<String?> streakAction = const Value.absent(),
    Value<bool?> draftMode = const Value.absent(),
    Value<bool?> isRunning = const Value.absent(),
    Value<bool?> isOvertime = const Value.absent(),
    Value<int?> secondsPlayed = const Value.absent(),
    Value<int?> scoreRed = const Value.absent(),
    Value<int?> scoreWhite = const Value.absent(),
    Value<int?> redStreak = const Value.absent(),
    Value<int?> whiteStreak = const Value.absent(),
  }) => SessionRow(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    seasonId: seasonId.present ? seasonId.value : this.seasonId,
    title: title ?? this.title,
    sessionDate: sessionDate ?? this.sessionDate,
    startedAt: startedAt.present ? startedAt.value : this.startedAt,
    status: status.present ? status.value : this.status,
    playerCount: playerCount.present ? playerCount.value : this.playerCount,
    matchDurationMinutes: matchDurationMinutes.present
        ? matchDurationMinutes.value
        : this.matchDurationMinutes,
    winLimit: winLimit.present ? winLimit.value : this.winLimit,
    streakAction: streakAction.present ? streakAction.value : this.streakAction,
    draftMode: draftMode.present ? draftMode.value : this.draftMode,
    isRunning: isRunning.present ? isRunning.value : this.isRunning,
    isOvertime: isOvertime.present ? isOvertime.value : this.isOvertime,
    secondsPlayed: secondsPlayed.present
        ? secondsPlayed.value
        : this.secondsPlayed,
    scoreRed: scoreRed.present ? scoreRed.value : this.scoreRed,
    scoreWhite: scoreWhite.present ? scoreWhite.value : this.scoreWhite,
    redStreak: redStreak.present ? redStreak.value : this.redStreak,
    whiteStreak: whiteStreak.present ? whiteStreak.value : this.whiteStreak,
  );
  SessionRow copyWithCompanion(SessionsCompanion data) {
    return SessionRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      seasonId: data.seasonId.present ? data.seasonId.value : this.seasonId,
      title: data.title.present ? data.title.value : this.title,
      sessionDate: data.sessionDate.present
          ? data.sessionDate.value
          : this.sessionDate,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      status: data.status.present ? data.status.value : this.status,
      playerCount: data.playerCount.present
          ? data.playerCount.value
          : this.playerCount,
      matchDurationMinutes: data.matchDurationMinutes.present
          ? data.matchDurationMinutes.value
          : this.matchDurationMinutes,
      winLimit: data.winLimit.present ? data.winLimit.value : this.winLimit,
      streakAction: data.streakAction.present
          ? data.streakAction.value
          : this.streakAction,
      draftMode: data.draftMode.present ? data.draftMode.value : this.draftMode,
      isRunning: data.isRunning.present ? data.isRunning.value : this.isRunning,
      isOvertime: data.isOvertime.present
          ? data.isOvertime.value
          : this.isOvertime,
      secondsPlayed: data.secondsPlayed.present
          ? data.secondsPlayed.value
          : this.secondsPlayed,
      scoreRed: data.scoreRed.present ? data.scoreRed.value : this.scoreRed,
      scoreWhite: data.scoreWhite.present
          ? data.scoreWhite.value
          : this.scoreWhite,
      redStreak: data.redStreak.present ? data.redStreak.value : this.redStreak,
      whiteStreak: data.whiteStreak.present
          ? data.whiteStreak.value
          : this.whiteStreak,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('seasonId: $seasonId, ')
          ..write('title: $title, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAt: $startedAt, ')
          ..write('status: $status, ')
          ..write('playerCount: $playerCount, ')
          ..write('matchDurationMinutes: $matchDurationMinutes, ')
          ..write('winLimit: $winLimit, ')
          ..write('streakAction: $streakAction, ')
          ..write('draftMode: $draftMode, ')
          ..write('isRunning: $isRunning, ')
          ..write('isOvertime: $isOvertime, ')
          ..write('secondsPlayed: $secondsPlayed, ')
          ..write('scoreRed: $scoreRed, ')
          ..write('scoreWhite: $scoreWhite, ')
          ..write('redStreak: $redStreak, ')
          ..write('whiteStreak: $whiteStreak')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    groupId,
    seasonId,
    title,
    sessionDate,
    startedAt,
    status,
    playerCount,
    matchDurationMinutes,
    winLimit,
    streakAction,
    draftMode,
    isRunning,
    isOvertime,
    secondsPlayed,
    scoreRed,
    scoreWhite,
    redStreak,
    whiteStreak,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.seasonId == this.seasonId &&
          other.title == this.title &&
          other.sessionDate == this.sessionDate &&
          other.startedAt == this.startedAt &&
          other.status == this.status &&
          other.playerCount == this.playerCount &&
          other.matchDurationMinutes == this.matchDurationMinutes &&
          other.winLimit == this.winLimit &&
          other.streakAction == this.streakAction &&
          other.draftMode == this.draftMode &&
          other.isRunning == this.isRunning &&
          other.isOvertime == this.isOvertime &&
          other.secondsPlayed == this.secondsPlayed &&
          other.scoreRed == this.scoreRed &&
          other.scoreWhite == this.scoreWhite &&
          other.redStreak == this.redStreak &&
          other.whiteStreak == this.whiteStreak);
}

class SessionsCompanion extends UpdateCompanion<SessionRow> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String?> seasonId;
  final Value<String> title;
  final Value<String> sessionDate;
  final Value<String?> startedAt;
  final Value<String?> status;
  final Value<int?> playerCount;
  final Value<int?> matchDurationMinutes;
  final Value<int?> winLimit;
  final Value<String?> streakAction;
  final Value<bool?> draftMode;
  final Value<bool?> isRunning;
  final Value<bool?> isOvertime;
  final Value<int?> secondsPlayed;
  final Value<int?> scoreRed;
  final Value<int?> scoreWhite;
  final Value<int?> redStreak;
  final Value<int?> whiteStreak;
  final Value<int> rowid;
  const SessionsCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.seasonId = const Value.absent(),
    this.title = const Value.absent(),
    this.sessionDate = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.playerCount = const Value.absent(),
    this.matchDurationMinutes = const Value.absent(),
    this.winLimit = const Value.absent(),
    this.streakAction = const Value.absent(),
    this.draftMode = const Value.absent(),
    this.isRunning = const Value.absent(),
    this.isOvertime = const Value.absent(),
    this.secondsPlayed = const Value.absent(),
    this.scoreRed = const Value.absent(),
    this.scoreWhite = const Value.absent(),
    this.redStreak = const Value.absent(),
    this.whiteStreak = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionsCompanion.insert({
    required String id,
    required String groupId,
    this.seasonId = const Value.absent(),
    required String title,
    required String sessionDate,
    this.startedAt = const Value.absent(),
    this.status = const Value.absent(),
    this.playerCount = const Value.absent(),
    this.matchDurationMinutes = const Value.absent(),
    this.winLimit = const Value.absent(),
    this.streakAction = const Value.absent(),
    this.draftMode = const Value.absent(),
    this.isRunning = const Value.absent(),
    this.isOvertime = const Value.absent(),
    this.secondsPlayed = const Value.absent(),
    this.scoreRed = const Value.absent(),
    this.scoreWhite = const Value.absent(),
    this.redStreak = const Value.absent(),
    this.whiteStreak = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       title = Value(title),
       sessionDate = Value(sessionDate);
  static Insertable<SessionRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? seasonId,
    Expression<String>? title,
    Expression<String>? sessionDate,
    Expression<String>? startedAt,
    Expression<String>? status,
    Expression<int>? playerCount,
    Expression<int>? matchDurationMinutes,
    Expression<int>? winLimit,
    Expression<String>? streakAction,
    Expression<bool>? draftMode,
    Expression<bool>? isRunning,
    Expression<bool>? isOvertime,
    Expression<int>? secondsPlayed,
    Expression<int>? scoreRed,
    Expression<int>? scoreWhite,
    Expression<int>? redStreak,
    Expression<int>? whiteStreak,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (seasonId != null) 'season_id': seasonId,
      if (title != null) 'title': title,
      if (sessionDate != null) 'session_date': sessionDate,
      if (startedAt != null) 'started_at': startedAt,
      if (status != null) 'status': status,
      if (playerCount != null) 'player_count': playerCount,
      if (matchDurationMinutes != null)
        'match_duration_minutes': matchDurationMinutes,
      if (winLimit != null) 'win_limit': winLimit,
      if (streakAction != null) 'streak_action': streakAction,
      if (draftMode != null) 'draft_mode': draftMode,
      if (isRunning != null) 'is_running': isRunning,
      if (isOvertime != null) 'is_overtime': isOvertime,
      if (secondsPlayed != null) 'seconds_played': secondsPlayed,
      if (scoreRed != null) 'score_red': scoreRed,
      if (scoreWhite != null) 'score_white': scoreWhite,
      if (redStreak != null) 'red_streak': redStreak,
      if (whiteStreak != null) 'white_streak': whiteStreak,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionsCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String?>? seasonId,
    Value<String>? title,
    Value<String>? sessionDate,
    Value<String?>? startedAt,
    Value<String?>? status,
    Value<int?>? playerCount,
    Value<int?>? matchDurationMinutes,
    Value<int?>? winLimit,
    Value<String?>? streakAction,
    Value<bool?>? draftMode,
    Value<bool?>? isRunning,
    Value<bool?>? isOvertime,
    Value<int?>? secondsPlayed,
    Value<int?>? scoreRed,
    Value<int?>? scoreWhite,
    Value<int?>? redStreak,
    Value<int?>? whiteStreak,
    Value<int>? rowid,
  }) {
    return SessionsCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      seasonId: seasonId ?? this.seasonId,
      title: title ?? this.title,
      sessionDate: sessionDate ?? this.sessionDate,
      startedAt: startedAt ?? this.startedAt,
      status: status ?? this.status,
      playerCount: playerCount ?? this.playerCount,
      matchDurationMinutes: matchDurationMinutes ?? this.matchDurationMinutes,
      winLimit: winLimit ?? this.winLimit,
      streakAction: streakAction ?? this.streakAction,
      draftMode: draftMode ?? this.draftMode,
      isRunning: isRunning ?? this.isRunning,
      isOvertime: isOvertime ?? this.isOvertime,
      secondsPlayed: secondsPlayed ?? this.secondsPlayed,
      scoreRed: scoreRed ?? this.scoreRed,
      scoreWhite: scoreWhite ?? this.scoreWhite,
      redStreak: redStreak ?? this.redStreak,
      whiteStreak: whiteStreak ?? this.whiteStreak,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (seasonId.present) {
      map['season_id'] = Variable<String>(seasonId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (sessionDate.present) {
      map['session_date'] = Variable<String>(sessionDate.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<String>(startedAt.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (playerCount.present) {
      map['player_count'] = Variable<int>(playerCount.value);
    }
    if (matchDurationMinutes.present) {
      map['match_duration_minutes'] = Variable<int>(matchDurationMinutes.value);
    }
    if (winLimit.present) {
      map['win_limit'] = Variable<int>(winLimit.value);
    }
    if (streakAction.present) {
      map['streak_action'] = Variable<String>(streakAction.value);
    }
    if (draftMode.present) {
      map['draft_mode'] = Variable<bool>(draftMode.value);
    }
    if (isRunning.present) {
      map['is_running'] = Variable<bool>(isRunning.value);
    }
    if (isOvertime.present) {
      map['is_overtime'] = Variable<bool>(isOvertime.value);
    }
    if (secondsPlayed.present) {
      map['seconds_played'] = Variable<int>(secondsPlayed.value);
    }
    if (scoreRed.present) {
      map['score_red'] = Variable<int>(scoreRed.value);
    }
    if (scoreWhite.present) {
      map['score_white'] = Variable<int>(scoreWhite.value);
    }
    if (redStreak.present) {
      map['red_streak'] = Variable<int>(redStreak.value);
    }
    if (whiteStreak.present) {
      map['white_streak'] = Variable<int>(whiteStreak.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionsCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('seasonId: $seasonId, ')
          ..write('title: $title, ')
          ..write('sessionDate: $sessionDate, ')
          ..write('startedAt: $startedAt, ')
          ..write('status: $status, ')
          ..write('playerCount: $playerCount, ')
          ..write('matchDurationMinutes: $matchDurationMinutes, ')
          ..write('winLimit: $winLimit, ')
          ..write('streakAction: $streakAction, ')
          ..write('draftMode: $draftMode, ')
          ..write('isRunning: $isRunning, ')
          ..write('isOvertime: $isOvertime, ')
          ..write('secondsPlayed: $secondsPlayed, ')
          ..write('scoreRed: $scoreRed, ')
          ..write('scoreWhite: $scoreWhite, ')
          ..write('redStreak: $redStreak, ')
          ..write('whiteStreak: $whiteStreak, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionArrivalsTable extends SessionArrivals
    with TableInfo<$SessionArrivalsTable, SessionArrivalRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionArrivalsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _playerIdMeta = const VerificationMeta(
    'playerId',
  );
  @override
  late final GeneratedColumn<String> playerId = GeneratedColumn<String>(
    'player_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES players (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _arrivalOrderMeta = const VerificationMeta(
    'arrivalOrder',
  );
  @override
  late final GeneratedColumn<int> arrivalOrder = GeneratedColumn<int>(
    'arrival_order',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _desistiuMeta = const VerificationMeta(
    'desistiu',
  );
  @override
  late final GeneratedColumn<bool> desistiu = GeneratedColumn<bool>(
    'desistiu',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("desistiu" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _teamMeta = const VerificationMeta('team');
  @override
  late final GeneratedColumn<String> team = GeneratedColumn<String>(
    'team',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isGoalkeeperMeta = const VerificationMeta(
    'isGoalkeeper',
  );
  @override
  late final GeneratedColumn<bool> isGoalkeeper = GeneratedColumn<bool>(
    'is_goalkeeper',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_goalkeeper" IN (0, 1))',
    ),
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    playerId,
    arrivalOrder,
    desistiu,
    team,
    isGoalkeeper,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_arrivals';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionArrivalRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('player_id')) {
      context.handle(
        _playerIdMeta,
        playerId.isAcceptableOrUnknown(data['player_id']!, _playerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playerIdMeta);
    }
    if (data.containsKey('arrival_order')) {
      context.handle(
        _arrivalOrderMeta,
        arrivalOrder.isAcceptableOrUnknown(
          data['arrival_order']!,
          _arrivalOrderMeta,
        ),
      );
    }
    if (data.containsKey('desistiu')) {
      context.handle(
        _desistiuMeta,
        desistiu.isAcceptableOrUnknown(data['desistiu']!, _desistiuMeta),
      );
    }
    if (data.containsKey('team')) {
      context.handle(
        _teamMeta,
        team.isAcceptableOrUnknown(data['team']!, _teamMeta),
      );
    }
    if (data.containsKey('is_goalkeeper')) {
      context.handle(
        _isGoalkeeperMeta,
        isGoalkeeper.isAcceptableOrUnknown(
          data['is_goalkeeper']!,
          _isGoalkeeperMeta,
        ),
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
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
    {sessionId, playerId},
  ];
  @override
  SessionArrivalRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionArrivalRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      playerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}player_id'],
      )!,
      arrivalOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}arrival_order'],
      )!,
      desistiu: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}desistiu'],
      )!,
      team: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team'],
      ),
      isGoalkeeper: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_goalkeeper'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SessionArrivalsTable createAlias(String alias) {
    return $SessionArrivalsTable(attachedDatabase, alias);
  }
}

class SessionArrivalRow extends DataClass
    implements Insertable<SessionArrivalRow> {
  final String id;
  final String sessionId;
  final String playerId;
  final int arrivalOrder;
  final bool desistiu;
  final String? team;
  final bool? isGoalkeeper;
  final String updatedAt;
  const SessionArrivalRow({
    required this.id,
    required this.sessionId,
    required this.playerId,
    required this.arrivalOrder,
    required this.desistiu,
    this.team,
    this.isGoalkeeper,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['player_id'] = Variable<String>(playerId);
    map['arrival_order'] = Variable<int>(arrivalOrder);
    map['desistiu'] = Variable<bool>(desistiu);
    if (!nullToAbsent || team != null) {
      map['team'] = Variable<String>(team);
    }
    if (!nullToAbsent || isGoalkeeper != null) {
      map['is_goalkeeper'] = Variable<bool>(isGoalkeeper);
    }
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SessionArrivalsCompanion toCompanion(bool nullToAbsent) {
    return SessionArrivalsCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      playerId: Value(playerId),
      arrivalOrder: Value(arrivalOrder),
      desistiu: Value(desistiu),
      team: team == null && nullToAbsent ? const Value.absent() : Value(team),
      isGoalkeeper: isGoalkeeper == null && nullToAbsent
          ? const Value.absent()
          : Value(isGoalkeeper),
      updatedAt: Value(updatedAt),
    );
  }

  factory SessionArrivalRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionArrivalRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      playerId: serializer.fromJson<String>(json['playerId']),
      arrivalOrder: serializer.fromJson<int>(json['arrivalOrder']),
      desistiu: serializer.fromJson<bool>(json['desistiu']),
      team: serializer.fromJson<String?>(json['team']),
      isGoalkeeper: serializer.fromJson<bool?>(json['isGoalkeeper']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'playerId': serializer.toJson<String>(playerId),
      'arrivalOrder': serializer.toJson<int>(arrivalOrder),
      'desistiu': serializer.toJson<bool>(desistiu),
      'team': serializer.toJson<String?>(team),
      'isGoalkeeper': serializer.toJson<bool?>(isGoalkeeper),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SessionArrivalRow copyWith({
    String? id,
    String? sessionId,
    String? playerId,
    int? arrivalOrder,
    bool? desistiu,
    Value<String?> team = const Value.absent(),
    Value<bool?> isGoalkeeper = const Value.absent(),
    String? updatedAt,
  }) => SessionArrivalRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    playerId: playerId ?? this.playerId,
    arrivalOrder: arrivalOrder ?? this.arrivalOrder,
    desistiu: desistiu ?? this.desistiu,
    team: team.present ? team.value : this.team,
    isGoalkeeper: isGoalkeeper.present ? isGoalkeeper.value : this.isGoalkeeper,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SessionArrivalRow copyWithCompanion(SessionArrivalsCompanion data) {
    return SessionArrivalRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      playerId: data.playerId.present ? data.playerId.value : this.playerId,
      arrivalOrder: data.arrivalOrder.present
          ? data.arrivalOrder.value
          : this.arrivalOrder,
      desistiu: data.desistiu.present ? data.desistiu.value : this.desistiu,
      team: data.team.present ? data.team.value : this.team,
      isGoalkeeper: data.isGoalkeeper.present
          ? data.isGoalkeeper.value
          : this.isGoalkeeper,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionArrivalRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('playerId: $playerId, ')
          ..write('arrivalOrder: $arrivalOrder, ')
          ..write('desistiu: $desistiu, ')
          ..write('team: $team, ')
          ..write('isGoalkeeper: $isGoalkeeper, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    playerId,
    arrivalOrder,
    desistiu,
    team,
    isGoalkeeper,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionArrivalRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.playerId == this.playerId &&
          other.arrivalOrder == this.arrivalOrder &&
          other.desistiu == this.desistiu &&
          other.team == this.team &&
          other.isGoalkeeper == this.isGoalkeeper &&
          other.updatedAt == this.updatedAt);
}

class SessionArrivalsCompanion extends UpdateCompanion<SessionArrivalRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> playerId;
  final Value<int> arrivalOrder;
  final Value<bool> desistiu;
  final Value<String?> team;
  final Value<bool?> isGoalkeeper;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SessionArrivalsCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.playerId = const Value.absent(),
    this.arrivalOrder = const Value.absent(),
    this.desistiu = const Value.absent(),
    this.team = const Value.absent(),
    this.isGoalkeeper = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionArrivalsCompanion.insert({
    required String id,
    required String sessionId,
    required String playerId,
    this.arrivalOrder = const Value.absent(),
    this.desistiu = const Value.absent(),
    this.team = const Value.absent(),
    this.isGoalkeeper = const Value.absent(),
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       playerId = Value(playerId),
       updatedAt = Value(updatedAt);
  static Insertable<SessionArrivalRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? playerId,
    Expression<int>? arrivalOrder,
    Expression<bool>? desistiu,
    Expression<String>? team,
    Expression<bool>? isGoalkeeper,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (playerId != null) 'player_id': playerId,
      if (arrivalOrder != null) 'arrival_order': arrivalOrder,
      if (desistiu != null) 'desistiu': desistiu,
      if (team != null) 'team': team,
      if (isGoalkeeper != null) 'is_goalkeeper': isGoalkeeper,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionArrivalsCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? playerId,
    Value<int>? arrivalOrder,
    Value<bool>? desistiu,
    Value<String?>? team,
    Value<bool?>? isGoalkeeper,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SessionArrivalsCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      playerId: playerId ?? this.playerId,
      arrivalOrder: arrivalOrder ?? this.arrivalOrder,
      desistiu: desistiu ?? this.desistiu,
      team: team ?? this.team,
      isGoalkeeper: isGoalkeeper ?? this.isGoalkeeper,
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
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (playerId.present) {
      map['player_id'] = Variable<String>(playerId.value);
    }
    if (arrivalOrder.present) {
      map['arrival_order'] = Variable<int>(arrivalOrder.value);
    }
    if (desistiu.present) {
      map['desistiu'] = Variable<bool>(desistiu.value);
    }
    if (team.present) {
      map['team'] = Variable<String>(team.value);
    }
    if (isGoalkeeper.present) {
      map['is_goalkeeper'] = Variable<bool>(isGoalkeeper.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionArrivalsCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('playerId: $playerId, ')
          ..write('arrivalOrder: $arrivalOrder, ')
          ..write('desistiu: $desistiu, ')
          ..write('team: $team, ')
          ..write('isGoalkeeper: $isGoalkeeper, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MatchesTable extends Matches with TableInfo<$MatchesTable, MatchRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MatchesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _playedAtMeta = const VerificationMeta(
    'playedAt',
  );
  @override
  late final GeneratedColumn<String> playedAt = GeneratedColumn<String>(
    'played_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationSecondsMeta = const VerificationMeta(
    'durationSeconds',
  );
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
    'duration_seconds',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scoreRedMeta = const VerificationMeta(
    'scoreRed',
  );
  @override
  late final GeneratedColumn<int> scoreRed = GeneratedColumn<int>(
    'score_red',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _scoreWhiteMeta = const VerificationMeta(
    'scoreWhite',
  );
  @override
  late final GeneratedColumn<int> scoreWhite = GeneratedColumn<int>(
    'score_white',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _extrasMeta = const VerificationMeta('extras');
  @override
  late final GeneratedColumn<String> extras = GeneratedColumn<String>(
    'extras',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    groupId,
    playedAt,
    durationSeconds,
    scoreRed,
    scoreWhite,
    extras,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'matches';
  @override
  VerificationContext validateIntegrity(
    Insertable<MatchRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('played_at')) {
      context.handle(
        _playedAtMeta,
        playedAt.isAcceptableOrUnknown(data['played_at']!, _playedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_playedAtMeta);
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
        _durationSecondsMeta,
        durationSeconds.isAcceptableOrUnknown(
          data['duration_seconds']!,
          _durationSecondsMeta,
        ),
      );
    }
    if (data.containsKey('score_red')) {
      context.handle(
        _scoreRedMeta,
        scoreRed.isAcceptableOrUnknown(data['score_red']!, _scoreRedMeta),
      );
    }
    if (data.containsKey('score_white')) {
      context.handle(
        _scoreWhiteMeta,
        scoreWhite.isAcceptableOrUnknown(data['score_white']!, _scoreWhiteMeta),
      );
    }
    if (data.containsKey('extras')) {
      context.handle(
        _extrasMeta,
        extras.isAcceptableOrUnknown(data['extras']!, _extrasMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MatchRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MatchRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      playedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}played_at'],
      )!,
      durationSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_seconds'],
      ),
      scoreRed: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_red'],
      )!,
      scoreWhite: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}score_white'],
      )!,
      extras: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}extras'],
      ),
    );
  }

  @override
  $MatchesTable createAlias(String alias) {
    return $MatchesTable(attachedDatabase, alias);
  }
}

class MatchRow extends DataClass implements Insertable<MatchRow> {
  final String id;
  final String sessionId;
  final String groupId;
  final String playedAt;
  final int? durationSeconds;
  final int scoreRed;
  final int scoreWhite;
  final String? extras;
  const MatchRow({
    required this.id,
    required this.sessionId,
    required this.groupId,
    required this.playedAt,
    this.durationSeconds,
    required this.scoreRed,
    required this.scoreWhite,
    this.extras,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['group_id'] = Variable<String>(groupId);
    map['played_at'] = Variable<String>(playedAt);
    if (!nullToAbsent || durationSeconds != null) {
      map['duration_seconds'] = Variable<int>(durationSeconds);
    }
    map['score_red'] = Variable<int>(scoreRed);
    map['score_white'] = Variable<int>(scoreWhite);
    if (!nullToAbsent || extras != null) {
      map['extras'] = Variable<String>(extras);
    }
    return map;
  }

  MatchesCompanion toCompanion(bool nullToAbsent) {
    return MatchesCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      groupId: Value(groupId),
      playedAt: Value(playedAt),
      durationSeconds: durationSeconds == null && nullToAbsent
          ? const Value.absent()
          : Value(durationSeconds),
      scoreRed: Value(scoreRed),
      scoreWhite: Value(scoreWhite),
      extras: extras == null && nullToAbsent
          ? const Value.absent()
          : Value(extras),
    );
  }

  factory MatchRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MatchRow(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      groupId: serializer.fromJson<String>(json['groupId']),
      playedAt: serializer.fromJson<String>(json['playedAt']),
      durationSeconds: serializer.fromJson<int?>(json['durationSeconds']),
      scoreRed: serializer.fromJson<int>(json['scoreRed']),
      scoreWhite: serializer.fromJson<int>(json['scoreWhite']),
      extras: serializer.fromJson<String?>(json['extras']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'groupId': serializer.toJson<String>(groupId),
      'playedAt': serializer.toJson<String>(playedAt),
      'durationSeconds': serializer.toJson<int?>(durationSeconds),
      'scoreRed': serializer.toJson<int>(scoreRed),
      'scoreWhite': serializer.toJson<int>(scoreWhite),
      'extras': serializer.toJson<String?>(extras),
    };
  }

  MatchRow copyWith({
    String? id,
    String? sessionId,
    String? groupId,
    String? playedAt,
    Value<int?> durationSeconds = const Value.absent(),
    int? scoreRed,
    int? scoreWhite,
    Value<String?> extras = const Value.absent(),
  }) => MatchRow(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    groupId: groupId ?? this.groupId,
    playedAt: playedAt ?? this.playedAt,
    durationSeconds: durationSeconds.present
        ? durationSeconds.value
        : this.durationSeconds,
    scoreRed: scoreRed ?? this.scoreRed,
    scoreWhite: scoreWhite ?? this.scoreWhite,
    extras: extras.present ? extras.value : this.extras,
  );
  MatchRow copyWithCompanion(MatchesCompanion data) {
    return MatchRow(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      playedAt: data.playedAt.present ? data.playedAt.value : this.playedAt,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      scoreRed: data.scoreRed.present ? data.scoreRed.value : this.scoreRed,
      scoreWhite: data.scoreWhite.present
          ? data.scoreWhite.value
          : this.scoreWhite,
      extras: data.extras.present ? data.extras.value : this.extras,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MatchRow(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('groupId: $groupId, ')
          ..write('playedAt: $playedAt, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('scoreRed: $scoreRed, ')
          ..write('scoreWhite: $scoreWhite, ')
          ..write('extras: $extras')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    groupId,
    playedAt,
    durationSeconds,
    scoreRed,
    scoreWhite,
    extras,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MatchRow &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.groupId == this.groupId &&
          other.playedAt == this.playedAt &&
          other.durationSeconds == this.durationSeconds &&
          other.scoreRed == this.scoreRed &&
          other.scoreWhite == this.scoreWhite &&
          other.extras == this.extras);
}

class MatchesCompanion extends UpdateCompanion<MatchRow> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> groupId;
  final Value<String> playedAt;
  final Value<int?> durationSeconds;
  final Value<int> scoreRed;
  final Value<int> scoreWhite;
  final Value<String?> extras;
  final Value<int> rowid;
  const MatchesCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.groupId = const Value.absent(),
    this.playedAt = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.scoreRed = const Value.absent(),
    this.scoreWhite = const Value.absent(),
    this.extras = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MatchesCompanion.insert({
    required String id,
    required String sessionId,
    required String groupId,
    required String playedAt,
    this.durationSeconds = const Value.absent(),
    this.scoreRed = const Value.absent(),
    this.scoreWhite = const Value.absent(),
    this.extras = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       groupId = Value(groupId),
       playedAt = Value(playedAt);
  static Insertable<MatchRow> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? groupId,
    Expression<String>? playedAt,
    Expression<int>? durationSeconds,
    Expression<int>? scoreRed,
    Expression<int>? scoreWhite,
    Expression<String>? extras,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (groupId != null) 'group_id': groupId,
      if (playedAt != null) 'played_at': playedAt,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (scoreRed != null) 'score_red': scoreRed,
      if (scoreWhite != null) 'score_white': scoreWhite,
      if (extras != null) 'extras': extras,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MatchesCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? groupId,
    Value<String>? playedAt,
    Value<int?>? durationSeconds,
    Value<int>? scoreRed,
    Value<int>? scoreWhite,
    Value<String?>? extras,
    Value<int>? rowid,
  }) {
    return MatchesCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      groupId: groupId ?? this.groupId,
      playedAt: playedAt ?? this.playedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      scoreRed: scoreRed ?? this.scoreRed,
      scoreWhite: scoreWhite ?? this.scoreWhite,
      extras: extras ?? this.extras,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (playedAt.present) {
      map['played_at'] = Variable<String>(playedAt.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (scoreRed.present) {
      map['score_red'] = Variable<int>(scoreRed.value);
    }
    if (scoreWhite.present) {
      map['score_white'] = Variable<int>(scoreWhite.value);
    }
    if (extras.present) {
      map['extras'] = Variable<String>(extras.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MatchesCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('groupId: $groupId, ')
          ..write('playedAt: $playedAt, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('scoreRed: $scoreRed, ')
          ..write('scoreWhite: $scoreWhite, ')
          ..write('extras: $extras, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MatchLineupsTable extends MatchLineups
    with TableInfo<$MatchLineupsTable, MatchLineupRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MatchLineupsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchIdMeta = const VerificationMeta(
    'matchId',
  );
  @override
  late final GeneratedColumn<String> matchId = GeneratedColumn<String>(
    'match_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES matches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _playerIdMeta = const VerificationMeta(
    'playerId',
  );
  @override
  late final GeneratedColumn<String> playerId = GeneratedColumn<String>(
    'player_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES players (id)',
    ),
  );
  static const VerificationMeta _teamMeta = const VerificationMeta('team');
  @override
  late final GeneratedColumn<String> team = GeneratedColumn<String>(
    'team',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isGoalkeeperMeta = const VerificationMeta(
    'isGoalkeeper',
  );
  @override
  late final GeneratedColumn<bool> isGoalkeeper = GeneratedColumn<bool>(
    'is_goalkeeper',
    aliasedName,
    true,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_goalkeeper" IN (0, 1))',
    ),
  );
  static const VerificationMeta _ratingSnapshotMeta = const VerificationMeta(
    'ratingSnapshot',
  );
  @override
  late final GeneratedColumn<double> ratingSnapshot = GeneratedColumn<double>(
    'rating_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _totalGamesSnapshotMeta =
      const VerificationMeta('totalGamesSnapshot');
  @override
  late final GeneratedColumn<int> totalGamesSnapshot = GeneratedColumn<int>(
    'total_games_snapshot',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    matchId,
    playerId,
    team,
    isGoalkeeper,
    ratingSnapshot,
    totalGamesSnapshot,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'match_lineups';
  @override
  VerificationContext validateIntegrity(
    Insertable<MatchLineupRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('match_id')) {
      context.handle(
        _matchIdMeta,
        matchId.isAcceptableOrUnknown(data['match_id']!, _matchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_matchIdMeta);
    }
    if (data.containsKey('player_id')) {
      context.handle(
        _playerIdMeta,
        playerId.isAcceptableOrUnknown(data['player_id']!, _playerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playerIdMeta);
    }
    if (data.containsKey('team')) {
      context.handle(
        _teamMeta,
        team.isAcceptableOrUnknown(data['team']!, _teamMeta),
      );
    } else if (isInserting) {
      context.missing(_teamMeta);
    }
    if (data.containsKey('is_goalkeeper')) {
      context.handle(
        _isGoalkeeperMeta,
        isGoalkeeper.isAcceptableOrUnknown(
          data['is_goalkeeper']!,
          _isGoalkeeperMeta,
        ),
      );
    }
    if (data.containsKey('rating_snapshot')) {
      context.handle(
        _ratingSnapshotMeta,
        ratingSnapshot.isAcceptableOrUnknown(
          data['rating_snapshot']!,
          _ratingSnapshotMeta,
        ),
      );
    }
    if (data.containsKey('total_games_snapshot')) {
      context.handle(
        _totalGamesSnapshotMeta,
        totalGamesSnapshot.isAcceptableOrUnknown(
          data['total_games_snapshot']!,
          _totalGamesSnapshotMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MatchLineupRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MatchLineupRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      matchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_id'],
      )!,
      playerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}player_id'],
      )!,
      team: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team'],
      )!,
      isGoalkeeper: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_goalkeeper'],
      ),
      ratingSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}rating_snapshot'],
      ),
      totalGamesSnapshot: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_games_snapshot'],
      ),
    );
  }

  @override
  $MatchLineupsTable createAlias(String alias) {
    return $MatchLineupsTable(attachedDatabase, alias);
  }
}

class MatchLineupRow extends DataClass implements Insertable<MatchLineupRow> {
  final String id;
  final String matchId;
  final String playerId;
  final String team;
  final bool? isGoalkeeper;
  final double? ratingSnapshot;
  final int? totalGamesSnapshot;
  const MatchLineupRow({
    required this.id,
    required this.matchId,
    required this.playerId,
    required this.team,
    this.isGoalkeeper,
    this.ratingSnapshot,
    this.totalGamesSnapshot,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['match_id'] = Variable<String>(matchId);
    map['player_id'] = Variable<String>(playerId);
    map['team'] = Variable<String>(team);
    if (!nullToAbsent || isGoalkeeper != null) {
      map['is_goalkeeper'] = Variable<bool>(isGoalkeeper);
    }
    if (!nullToAbsent || ratingSnapshot != null) {
      map['rating_snapshot'] = Variable<double>(ratingSnapshot);
    }
    if (!nullToAbsent || totalGamesSnapshot != null) {
      map['total_games_snapshot'] = Variable<int>(totalGamesSnapshot);
    }
    return map;
  }

  MatchLineupsCompanion toCompanion(bool nullToAbsent) {
    return MatchLineupsCompanion(
      id: Value(id),
      matchId: Value(matchId),
      playerId: Value(playerId),
      team: Value(team),
      isGoalkeeper: isGoalkeeper == null && nullToAbsent
          ? const Value.absent()
          : Value(isGoalkeeper),
      ratingSnapshot: ratingSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(ratingSnapshot),
      totalGamesSnapshot: totalGamesSnapshot == null && nullToAbsent
          ? const Value.absent()
          : Value(totalGamesSnapshot),
    );
  }

  factory MatchLineupRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MatchLineupRow(
      id: serializer.fromJson<String>(json['id']),
      matchId: serializer.fromJson<String>(json['matchId']),
      playerId: serializer.fromJson<String>(json['playerId']),
      team: serializer.fromJson<String>(json['team']),
      isGoalkeeper: serializer.fromJson<bool?>(json['isGoalkeeper']),
      ratingSnapshot: serializer.fromJson<double?>(json['ratingSnapshot']),
      totalGamesSnapshot: serializer.fromJson<int?>(json['totalGamesSnapshot']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'matchId': serializer.toJson<String>(matchId),
      'playerId': serializer.toJson<String>(playerId),
      'team': serializer.toJson<String>(team),
      'isGoalkeeper': serializer.toJson<bool?>(isGoalkeeper),
      'ratingSnapshot': serializer.toJson<double?>(ratingSnapshot),
      'totalGamesSnapshot': serializer.toJson<int?>(totalGamesSnapshot),
    };
  }

  MatchLineupRow copyWith({
    String? id,
    String? matchId,
    String? playerId,
    String? team,
    Value<bool?> isGoalkeeper = const Value.absent(),
    Value<double?> ratingSnapshot = const Value.absent(),
    Value<int?> totalGamesSnapshot = const Value.absent(),
  }) => MatchLineupRow(
    id: id ?? this.id,
    matchId: matchId ?? this.matchId,
    playerId: playerId ?? this.playerId,
    team: team ?? this.team,
    isGoalkeeper: isGoalkeeper.present ? isGoalkeeper.value : this.isGoalkeeper,
    ratingSnapshot: ratingSnapshot.present
        ? ratingSnapshot.value
        : this.ratingSnapshot,
    totalGamesSnapshot: totalGamesSnapshot.present
        ? totalGamesSnapshot.value
        : this.totalGamesSnapshot,
  );
  MatchLineupRow copyWithCompanion(MatchLineupsCompanion data) {
    return MatchLineupRow(
      id: data.id.present ? data.id.value : this.id,
      matchId: data.matchId.present ? data.matchId.value : this.matchId,
      playerId: data.playerId.present ? data.playerId.value : this.playerId,
      team: data.team.present ? data.team.value : this.team,
      isGoalkeeper: data.isGoalkeeper.present
          ? data.isGoalkeeper.value
          : this.isGoalkeeper,
      ratingSnapshot: data.ratingSnapshot.present
          ? data.ratingSnapshot.value
          : this.ratingSnapshot,
      totalGamesSnapshot: data.totalGamesSnapshot.present
          ? data.totalGamesSnapshot.value
          : this.totalGamesSnapshot,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MatchLineupRow(')
          ..write('id: $id, ')
          ..write('matchId: $matchId, ')
          ..write('playerId: $playerId, ')
          ..write('team: $team, ')
          ..write('isGoalkeeper: $isGoalkeeper, ')
          ..write('ratingSnapshot: $ratingSnapshot, ')
          ..write('totalGamesSnapshot: $totalGamesSnapshot')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    matchId,
    playerId,
    team,
    isGoalkeeper,
    ratingSnapshot,
    totalGamesSnapshot,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MatchLineupRow &&
          other.id == this.id &&
          other.matchId == this.matchId &&
          other.playerId == this.playerId &&
          other.team == this.team &&
          other.isGoalkeeper == this.isGoalkeeper &&
          other.ratingSnapshot == this.ratingSnapshot &&
          other.totalGamesSnapshot == this.totalGamesSnapshot);
}

class MatchLineupsCompanion extends UpdateCompanion<MatchLineupRow> {
  final Value<String> id;
  final Value<String> matchId;
  final Value<String> playerId;
  final Value<String> team;
  final Value<bool?> isGoalkeeper;
  final Value<double?> ratingSnapshot;
  final Value<int?> totalGamesSnapshot;
  final Value<int> rowid;
  const MatchLineupsCompanion({
    this.id = const Value.absent(),
    this.matchId = const Value.absent(),
    this.playerId = const Value.absent(),
    this.team = const Value.absent(),
    this.isGoalkeeper = const Value.absent(),
    this.ratingSnapshot = const Value.absent(),
    this.totalGamesSnapshot = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MatchLineupsCompanion.insert({
    required String id,
    required String matchId,
    required String playerId,
    required String team,
    this.isGoalkeeper = const Value.absent(),
    this.ratingSnapshot = const Value.absent(),
    this.totalGamesSnapshot = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       matchId = Value(matchId),
       playerId = Value(playerId),
       team = Value(team);
  static Insertable<MatchLineupRow> custom({
    Expression<String>? id,
    Expression<String>? matchId,
    Expression<String>? playerId,
    Expression<String>? team,
    Expression<bool>? isGoalkeeper,
    Expression<double>? ratingSnapshot,
    Expression<int>? totalGamesSnapshot,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (matchId != null) 'match_id': matchId,
      if (playerId != null) 'player_id': playerId,
      if (team != null) 'team': team,
      if (isGoalkeeper != null) 'is_goalkeeper': isGoalkeeper,
      if (ratingSnapshot != null) 'rating_snapshot': ratingSnapshot,
      if (totalGamesSnapshot != null)
        'total_games_snapshot': totalGamesSnapshot,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MatchLineupsCompanion copyWith({
    Value<String>? id,
    Value<String>? matchId,
    Value<String>? playerId,
    Value<String>? team,
    Value<bool?>? isGoalkeeper,
    Value<double?>? ratingSnapshot,
    Value<int?>? totalGamesSnapshot,
    Value<int>? rowid,
  }) {
    return MatchLineupsCompanion(
      id: id ?? this.id,
      matchId: matchId ?? this.matchId,
      playerId: playerId ?? this.playerId,
      team: team ?? this.team,
      isGoalkeeper: isGoalkeeper ?? this.isGoalkeeper,
      ratingSnapshot: ratingSnapshot ?? this.ratingSnapshot,
      totalGamesSnapshot: totalGamesSnapshot ?? this.totalGamesSnapshot,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (matchId.present) {
      map['match_id'] = Variable<String>(matchId.value);
    }
    if (playerId.present) {
      map['player_id'] = Variable<String>(playerId.value);
    }
    if (team.present) {
      map['team'] = Variable<String>(team.value);
    }
    if (isGoalkeeper.present) {
      map['is_goalkeeper'] = Variable<bool>(isGoalkeeper.value);
    }
    if (ratingSnapshot.present) {
      map['rating_snapshot'] = Variable<double>(ratingSnapshot.value);
    }
    if (totalGamesSnapshot.present) {
      map['total_games_snapshot'] = Variable<int>(totalGamesSnapshot.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MatchLineupsCompanion(')
          ..write('id: $id, ')
          ..write('matchId: $matchId, ')
          ..write('playerId: $playerId, ')
          ..write('team: $team, ')
          ..write('isGoalkeeper: $isGoalkeeper, ')
          ..write('ratingSnapshot: $ratingSnapshot, ')
          ..write('totalGamesSnapshot: $totalGamesSnapshot, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MatchEventsTable extends MatchEvents
    with TableInfo<$MatchEventsTable, MatchEventRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MatchEventsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _matchIdMeta = const VerificationMeta(
    'matchId',
  );
  @override
  late final GeneratedColumn<String> matchId = GeneratedColumn<String>(
    'match_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES matches (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _eventTypeMeta = const VerificationMeta(
    'eventType',
  );
  @override
  late final GeneratedColumn<String> eventType = GeneratedColumn<String>(
    'event_type',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _playerIdMeta = const VerificationMeta(
    'playerId',
  );
  @override
  late final GeneratedColumn<String> playerId = GeneratedColumn<String>(
    'player_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES players (id)',
    ),
  );
  static const VerificationMeta _assistPlayerIdMeta = const VerificationMeta(
    'assistPlayerId',
  );
  @override
  late final GeneratedColumn<String> assistPlayerId = GeneratedColumn<String>(
    'assist_player_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES players (id)',
    ),
  );
  static const VerificationMeta _teamMeta = const VerificationMeta('team');
  @override
  late final GeneratedColumn<String> team = GeneratedColumn<String>(
    'team',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _eventTimeMeta = const VerificationMeta(
    'eventTime',
  );
  @override
  late final GeneratedColumn<String> eventTime = GeneratedColumn<String>(
    'event_time',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    matchId,
    eventType,
    playerId,
    assistPlayerId,
    team,
    eventTime,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'match_events';
  @override
  VerificationContext validateIntegrity(
    Insertable<MatchEventRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('match_id')) {
      context.handle(
        _matchIdMeta,
        matchId.isAcceptableOrUnknown(data['match_id']!, _matchIdMeta),
      );
    } else if (isInserting) {
      context.missing(_matchIdMeta);
    }
    if (data.containsKey('event_type')) {
      context.handle(
        _eventTypeMeta,
        eventType.isAcceptableOrUnknown(data['event_type']!, _eventTypeMeta),
      );
    } else if (isInserting) {
      context.missing(_eventTypeMeta);
    }
    if (data.containsKey('player_id')) {
      context.handle(
        _playerIdMeta,
        playerId.isAcceptableOrUnknown(data['player_id']!, _playerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_playerIdMeta);
    }
    if (data.containsKey('assist_player_id')) {
      context.handle(
        _assistPlayerIdMeta,
        assistPlayerId.isAcceptableOrUnknown(
          data['assist_player_id']!,
          _assistPlayerIdMeta,
        ),
      );
    }
    if (data.containsKey('team')) {
      context.handle(
        _teamMeta,
        team.isAcceptableOrUnknown(data['team']!, _teamMeta),
      );
    }
    if (data.containsKey('event_time')) {
      context.handle(
        _eventTimeMeta,
        eventTime.isAcceptableOrUnknown(data['event_time']!, _eventTimeMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  MatchEventRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MatchEventRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      matchId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}match_id'],
      )!,
      eventType: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_type'],
      )!,
      playerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}player_id'],
      )!,
      assistPlayerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}assist_player_id'],
      ),
      team: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}team'],
      ),
      eventTime: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}event_time'],
      ),
    );
  }

  @override
  $MatchEventsTable createAlias(String alias) {
    return $MatchEventsTable(attachedDatabase, alias);
  }
}

class MatchEventRow extends DataClass implements Insertable<MatchEventRow> {
  final String id;
  final String matchId;
  final String eventType;
  final String playerId;
  final String? assistPlayerId;
  final String? team;
  final String? eventTime;
  const MatchEventRow({
    required this.id,
    required this.matchId,
    required this.eventType,
    required this.playerId,
    this.assistPlayerId,
    this.team,
    this.eventTime,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['match_id'] = Variable<String>(matchId);
    map['event_type'] = Variable<String>(eventType);
    map['player_id'] = Variable<String>(playerId);
    if (!nullToAbsent || assistPlayerId != null) {
      map['assist_player_id'] = Variable<String>(assistPlayerId);
    }
    if (!nullToAbsent || team != null) {
      map['team'] = Variable<String>(team);
    }
    if (!nullToAbsent || eventTime != null) {
      map['event_time'] = Variable<String>(eventTime);
    }
    return map;
  }

  MatchEventsCompanion toCompanion(bool nullToAbsent) {
    return MatchEventsCompanion(
      id: Value(id),
      matchId: Value(matchId),
      eventType: Value(eventType),
      playerId: Value(playerId),
      assistPlayerId: assistPlayerId == null && nullToAbsent
          ? const Value.absent()
          : Value(assistPlayerId),
      team: team == null && nullToAbsent ? const Value.absent() : Value(team),
      eventTime: eventTime == null && nullToAbsent
          ? const Value.absent()
          : Value(eventTime),
    );
  }

  factory MatchEventRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MatchEventRow(
      id: serializer.fromJson<String>(json['id']),
      matchId: serializer.fromJson<String>(json['matchId']),
      eventType: serializer.fromJson<String>(json['eventType']),
      playerId: serializer.fromJson<String>(json['playerId']),
      assistPlayerId: serializer.fromJson<String?>(json['assistPlayerId']),
      team: serializer.fromJson<String?>(json['team']),
      eventTime: serializer.fromJson<String?>(json['eventTime']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'matchId': serializer.toJson<String>(matchId),
      'eventType': serializer.toJson<String>(eventType),
      'playerId': serializer.toJson<String>(playerId),
      'assistPlayerId': serializer.toJson<String?>(assistPlayerId),
      'team': serializer.toJson<String?>(team),
      'eventTime': serializer.toJson<String?>(eventTime),
    };
  }

  MatchEventRow copyWith({
    String? id,
    String? matchId,
    String? eventType,
    String? playerId,
    Value<String?> assistPlayerId = const Value.absent(),
    Value<String?> team = const Value.absent(),
    Value<String?> eventTime = const Value.absent(),
  }) => MatchEventRow(
    id: id ?? this.id,
    matchId: matchId ?? this.matchId,
    eventType: eventType ?? this.eventType,
    playerId: playerId ?? this.playerId,
    assistPlayerId: assistPlayerId.present
        ? assistPlayerId.value
        : this.assistPlayerId,
    team: team.present ? team.value : this.team,
    eventTime: eventTime.present ? eventTime.value : this.eventTime,
  );
  MatchEventRow copyWithCompanion(MatchEventsCompanion data) {
    return MatchEventRow(
      id: data.id.present ? data.id.value : this.id,
      matchId: data.matchId.present ? data.matchId.value : this.matchId,
      eventType: data.eventType.present ? data.eventType.value : this.eventType,
      playerId: data.playerId.present ? data.playerId.value : this.playerId,
      assistPlayerId: data.assistPlayerId.present
          ? data.assistPlayerId.value
          : this.assistPlayerId,
      team: data.team.present ? data.team.value : this.team,
      eventTime: data.eventTime.present ? data.eventTime.value : this.eventTime,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MatchEventRow(')
          ..write('id: $id, ')
          ..write('matchId: $matchId, ')
          ..write('eventType: $eventType, ')
          ..write('playerId: $playerId, ')
          ..write('assistPlayerId: $assistPlayerId, ')
          ..write('team: $team, ')
          ..write('eventTime: $eventTime')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    matchId,
    eventType,
    playerId,
    assistPlayerId,
    team,
    eventTime,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MatchEventRow &&
          other.id == this.id &&
          other.matchId == this.matchId &&
          other.eventType == this.eventType &&
          other.playerId == this.playerId &&
          other.assistPlayerId == this.assistPlayerId &&
          other.team == this.team &&
          other.eventTime == this.eventTime);
}

class MatchEventsCompanion extends UpdateCompanion<MatchEventRow> {
  final Value<String> id;
  final Value<String> matchId;
  final Value<String> eventType;
  final Value<String> playerId;
  final Value<String?> assistPlayerId;
  final Value<String?> team;
  final Value<String?> eventTime;
  final Value<int> rowid;
  const MatchEventsCompanion({
    this.id = const Value.absent(),
    this.matchId = const Value.absent(),
    this.eventType = const Value.absent(),
    this.playerId = const Value.absent(),
    this.assistPlayerId = const Value.absent(),
    this.team = const Value.absent(),
    this.eventTime = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MatchEventsCompanion.insert({
    required String id,
    required String matchId,
    required String eventType,
    required String playerId,
    this.assistPlayerId = const Value.absent(),
    this.team = const Value.absent(),
    this.eventTime = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       matchId = Value(matchId),
       eventType = Value(eventType),
       playerId = Value(playerId);
  static Insertable<MatchEventRow> custom({
    Expression<String>? id,
    Expression<String>? matchId,
    Expression<String>? eventType,
    Expression<String>? playerId,
    Expression<String>? assistPlayerId,
    Expression<String>? team,
    Expression<String>? eventTime,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (matchId != null) 'match_id': matchId,
      if (eventType != null) 'event_type': eventType,
      if (playerId != null) 'player_id': playerId,
      if (assistPlayerId != null) 'assist_player_id': assistPlayerId,
      if (team != null) 'team': team,
      if (eventTime != null) 'event_time': eventTime,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MatchEventsCompanion copyWith({
    Value<String>? id,
    Value<String>? matchId,
    Value<String>? eventType,
    Value<String>? playerId,
    Value<String?>? assistPlayerId,
    Value<String?>? team,
    Value<String?>? eventTime,
    Value<int>? rowid,
  }) {
    return MatchEventsCompanion(
      id: id ?? this.id,
      matchId: matchId ?? this.matchId,
      eventType: eventType ?? this.eventType,
      playerId: playerId ?? this.playerId,
      assistPlayerId: assistPlayerId ?? this.assistPlayerId,
      team: team ?? this.team,
      eventTime: eventTime ?? this.eventTime,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (matchId.present) {
      map['match_id'] = Variable<String>(matchId.value);
    }
    if (eventType.present) {
      map['event_type'] = Variable<String>(eventType.value);
    }
    if (playerId.present) {
      map['player_id'] = Variable<String>(playerId.value);
    }
    if (assistPlayerId.present) {
      map['assist_player_id'] = Variable<String>(assistPlayerId.value);
    }
    if (team.present) {
      map['team'] = Variable<String>(team.value);
    }
    if (eventTime.present) {
      map['event_time'] = Variable<String>(eventTime.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MatchEventsCompanion(')
          ..write('id: $id, ')
          ..write('matchId: $matchId, ')
          ..write('eventType: $eventType, ')
          ..write('playerId: $playerId, ')
          ..write('assistPlayerId: $assistPlayerId, ')
          ..write('team: $team, ')
          ..write('eventTime: $eventTime, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomBadgesTable extends CustomBadges
    with TableInfo<$CustomBadgesTable, CustomBadgeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomBadgesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES "groups" (id) ON DELETE CASCADE',
    ),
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
  static const VerificationMeta _descMeta = const VerificationMeta('desc');
  @override
  late final GeneratedColumn<String> desc = GeneratedColumn<String>(
    'desc',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant(''),
  );
  static const VerificationMeta _iconMeta = const VerificationMeta('icon');
  @override
  late final GeneratedColumn<String> icon = GeneratedColumn<String>(
    'icon',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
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
  @override
  List<GeneratedColumn> get $columns => [
    id,
    groupId,
    title,
    desc,
    icon,
    createdAt,
    sortOrder,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'custom_badges';
  @override
  VerificationContext validateIntegrity(
    Insertable<CustomBadgeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('desc')) {
      context.handle(
        _descMeta,
        desc.isAcceptableOrUnknown(data['desc']!, _descMeta),
      );
    }
    if (data.containsKey('icon')) {
      context.handle(
        _iconMeta,
        icon.isAcceptableOrUnknown(data['icon']!, _iconMeta),
      );
    } else if (isInserting) {
      context.missing(_iconMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('sort_order')) {
      context.handle(
        _sortOrderMeta,
        sortOrder.isAcceptableOrUnknown(data['sort_order']!, _sortOrderMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomBadgeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomBadgeRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      desc: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}desc'],
      )!,
      icon: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}icon'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      ),
      sortOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}sort_order'],
      )!,
    );
  }

  @override
  $CustomBadgesTable createAlias(String alias) {
    return $CustomBadgesTable(attachedDatabase, alias);
  }
}

class CustomBadgeRow extends DataClass implements Insertable<CustomBadgeRow> {
  final String id;
  final String groupId;
  final String title;
  final String desc;
  final String icon;
  final String? createdAt;
  final int sortOrder;
  const CustomBadgeRow({
    required this.id,
    required this.groupId,
    required this.title,
    required this.desc,
    required this.icon,
    this.createdAt,
    required this.sortOrder,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['group_id'] = Variable<String>(groupId);
    map['title'] = Variable<String>(title);
    map['desc'] = Variable<String>(desc);
    map['icon'] = Variable<String>(icon);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<String>(createdAt);
    }
    map['sort_order'] = Variable<int>(sortOrder);
    return map;
  }

  CustomBadgesCompanion toCompanion(bool nullToAbsent) {
    return CustomBadgesCompanion(
      id: Value(id),
      groupId: Value(groupId),
      title: Value(title),
      desc: Value(desc),
      icon: Value(icon),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      sortOrder: Value(sortOrder),
    );
  }

  factory CustomBadgeRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomBadgeRow(
      id: serializer.fromJson<String>(json['id']),
      groupId: serializer.fromJson<String>(json['groupId']),
      title: serializer.fromJson<String>(json['title']),
      desc: serializer.fromJson<String>(json['desc']),
      icon: serializer.fromJson<String>(json['icon']),
      createdAt: serializer.fromJson<String?>(json['createdAt']),
      sortOrder: serializer.fromJson<int>(json['sortOrder']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'groupId': serializer.toJson<String>(groupId),
      'title': serializer.toJson<String>(title),
      'desc': serializer.toJson<String>(desc),
      'icon': serializer.toJson<String>(icon),
      'createdAt': serializer.toJson<String?>(createdAt),
      'sortOrder': serializer.toJson<int>(sortOrder),
    };
  }

  CustomBadgeRow copyWith({
    String? id,
    String? groupId,
    String? title,
    String? desc,
    String? icon,
    Value<String?> createdAt = const Value.absent(),
    int? sortOrder,
  }) => CustomBadgeRow(
    id: id ?? this.id,
    groupId: groupId ?? this.groupId,
    title: title ?? this.title,
    desc: desc ?? this.desc,
    icon: icon ?? this.icon,
    createdAt: createdAt.present ? createdAt.value : this.createdAt,
    sortOrder: sortOrder ?? this.sortOrder,
  );
  CustomBadgeRow copyWithCompanion(CustomBadgesCompanion data) {
    return CustomBadgeRow(
      id: data.id.present ? data.id.value : this.id,
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      title: data.title.present ? data.title.value : this.title,
      desc: data.desc.present ? data.desc.value : this.desc,
      icon: data.icon.present ? data.icon.value : this.icon,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sortOrder: data.sortOrder.present ? data.sortOrder.value : this.sortOrder,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomBadgeRow(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('title: $title, ')
          ..write('desc: $desc, ')
          ..write('icon: $icon, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortOrder: $sortOrder')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, groupId, title, desc, icon, createdAt, sortOrder);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomBadgeRow &&
          other.id == this.id &&
          other.groupId == this.groupId &&
          other.title == this.title &&
          other.desc == this.desc &&
          other.icon == this.icon &&
          other.createdAt == this.createdAt &&
          other.sortOrder == this.sortOrder);
}

class CustomBadgesCompanion extends UpdateCompanion<CustomBadgeRow> {
  final Value<String> id;
  final Value<String> groupId;
  final Value<String> title;
  final Value<String> desc;
  final Value<String> icon;
  final Value<String?> createdAt;
  final Value<int> sortOrder;
  final Value<int> rowid;
  const CustomBadgesCompanion({
    this.id = const Value.absent(),
    this.groupId = const Value.absent(),
    this.title = const Value.absent(),
    this.desc = const Value.absent(),
    this.icon = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CustomBadgesCompanion.insert({
    required String id,
    required String groupId,
    required String title,
    this.desc = const Value.absent(),
    required String icon,
    this.createdAt = const Value.absent(),
    this.sortOrder = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       groupId = Value(groupId),
       title = Value(title),
       icon = Value(icon);
  static Insertable<CustomBadgeRow> custom({
    Expression<String>? id,
    Expression<String>? groupId,
    Expression<String>? title,
    Expression<String>? desc,
    Expression<String>? icon,
    Expression<String>? createdAt,
    Expression<int>? sortOrder,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (groupId != null) 'group_id': groupId,
      if (title != null) 'title': title,
      if (desc != null) 'desc': desc,
      if (icon != null) 'icon': icon,
      if (createdAt != null) 'created_at': createdAt,
      if (sortOrder != null) 'sort_order': sortOrder,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CustomBadgesCompanion copyWith({
    Value<String>? id,
    Value<String>? groupId,
    Value<String>? title,
    Value<String>? desc,
    Value<String>? icon,
    Value<String?>? createdAt,
    Value<int>? sortOrder,
    Value<int>? rowid,
  }) {
    return CustomBadgesCompanion(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      desc: desc ?? this.desc,
      icon: icon ?? this.icon,
      createdAt: createdAt ?? this.createdAt,
      sortOrder: sortOrder ?? this.sortOrder,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (desc.present) {
      map['desc'] = Variable<String>(desc.value);
    }
    if (icon.present) {
      map['icon'] = Variable<String>(icon.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (sortOrder.present) {
      map['sort_order'] = Variable<int>(sortOrder.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomBadgesCompanion(')
          ..write('id: $id, ')
          ..write('groupId: $groupId, ')
          ..write('title: $title, ')
          ..write('desc: $desc, ')
          ..write('icon: $icon, ')
          ..write('createdAt: $createdAt, ')
          ..write('sortOrder: $sortOrder, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlayerPhotosTable extends PlayerPhotos
    with TableInfo<$PlayerPhotosTable, PlayerPhotoRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayerPhotosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<Uint8List> bytes = GeneratedColumn<Uint8List>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.blob,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, bytes, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'player_photos';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayerPhotoRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    } else if (isInserting) {
      context.missing(_bytesMeta);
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
  PlayerPhotoRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayerPhotoRow(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.blob,
        data['${effectivePrefix}bytes'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $PlayerPhotosTable createAlias(String alias) {
    return $PlayerPhotosTable(attachedDatabase, alias);
  }
}

class PlayerPhotoRow extends DataClass implements Insertable<PlayerPhotoRow> {
  final String id;
  final Uint8List bytes;
  final String createdAt;
  const PlayerPhotoRow({
    required this.id,
    required this.bytes,
    required this.createdAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['bytes'] = Variable<Uint8List>(bytes);
    map['created_at'] = Variable<String>(createdAt);
    return map;
  }

  PlayerPhotosCompanion toCompanion(bool nullToAbsent) {
    return PlayerPhotosCompanion(
      id: Value(id),
      bytes: Value(bytes),
      createdAt: Value(createdAt),
    );
  }

  factory PlayerPhotoRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayerPhotoRow(
      id: serializer.fromJson<String>(json['id']),
      bytes: serializer.fromJson<Uint8List>(json['bytes']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'bytes': serializer.toJson<Uint8List>(bytes),
      'createdAt': serializer.toJson<String>(createdAt),
    };
  }

  PlayerPhotoRow copyWith({String? id, Uint8List? bytes, String? createdAt}) =>
      PlayerPhotoRow(
        id: id ?? this.id,
        bytes: bytes ?? this.bytes,
        createdAt: createdAt ?? this.createdAt,
      );
  PlayerPhotoRow copyWithCompanion(PlayerPhotosCompanion data) {
    return PlayerPhotoRow(
      id: data.id.present ? data.id.value : this.id,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayerPhotoRow(')
          ..write('id: $id, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, $driftBlobEquality.hash(bytes), createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayerPhotoRow &&
          other.id == this.id &&
          $driftBlobEquality.equals(other.bytes, this.bytes) &&
          other.createdAt == this.createdAt);
}

class PlayerPhotosCompanion extends UpdateCompanion<PlayerPhotoRow> {
  final Value<String> id;
  final Value<Uint8List> bytes;
  final Value<String> createdAt;
  final Value<int> rowid;
  const PlayerPhotosCompanion({
    this.id = const Value.absent(),
    this.bytes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlayerPhotosCompanion.insert({
    required String id,
    required Uint8List bytes,
    required String createdAt,
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       bytes = Value(bytes),
       createdAt = Value(createdAt);
  static Insertable<PlayerPhotoRow> custom({
    Expression<String>? id,
    Expression<Uint8List>? bytes,
    Expression<String>? createdAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (bytes != null) 'bytes': bytes,
      if (createdAt != null) 'created_at': createdAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlayerPhotosCompanion copyWith({
    Value<String>? id,
    Value<Uint8List>? bytes,
    Value<String>? createdAt,
    Value<int>? rowid,
  }) {
    return PlayerPhotosCompanion(
      id: id ?? this.id,
      bytes: bytes ?? this.bytes,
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
    if (bytes.present) {
      map['bytes'] = Variable<Uint8List>(bytes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayerPhotosCompanion(')
          ..write('id: $id, ')
          ..write('bytes: $bytes, ')
          ..write('createdAt: $createdAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionPaymentsTable extends SessionPayments
    with TableInfo<$SessionPaymentsTable, SessionPaymentRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionPaymentsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _dataJsonMeta = const VerificationMeta(
    'dataJson',
  );
  @override
  late final GeneratedColumn<String> dataJson = GeneratedColumn<String>(
    'data_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, dataJson, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_payments';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionPaymentRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('data_json')) {
      context.handle(
        _dataJsonMeta,
        dataJson.isAcceptableOrUnknown(data['data_json']!, _dataJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_dataJsonMeta);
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
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionPaymentRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionPaymentRow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      dataJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}data_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SessionPaymentsTable createAlias(String alias) {
    return $SessionPaymentsTable(attachedDatabase, alias);
  }
}

class SessionPaymentRow extends DataClass
    implements Insertable<SessionPaymentRow> {
  final String sessionId;
  final String dataJson;
  final String updatedAt;
  const SessionPaymentRow({
    required this.sessionId,
    required this.dataJson,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['data_json'] = Variable<String>(dataJson);
    map['updated_at'] = Variable<String>(updatedAt);
    return map;
  }

  SessionPaymentsCompanion toCompanion(bool nullToAbsent) {
    return SessionPaymentsCompanion(
      sessionId: Value(sessionId),
      dataJson: Value(dataJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SessionPaymentRow.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionPaymentRow(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      dataJson: serializer.fromJson<String>(json['dataJson']),
      updatedAt: serializer.fromJson<String>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'dataJson': serializer.toJson<String>(dataJson),
      'updatedAt': serializer.toJson<String>(updatedAt),
    };
  }

  SessionPaymentRow copyWith({
    String? sessionId,
    String? dataJson,
    String? updatedAt,
  }) => SessionPaymentRow(
    sessionId: sessionId ?? this.sessionId,
    dataJson: dataJson ?? this.dataJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SessionPaymentRow copyWithCompanion(SessionPaymentsCompanion data) {
    return SessionPaymentRow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      dataJson: data.dataJson.present ? data.dataJson.value : this.dataJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionPaymentRow(')
          ..write('sessionId: $sessionId, ')
          ..write('dataJson: $dataJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, dataJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionPaymentRow &&
          other.sessionId == this.sessionId &&
          other.dataJson == this.dataJson &&
          other.updatedAt == this.updatedAt);
}

class SessionPaymentsCompanion extends UpdateCompanion<SessionPaymentRow> {
  final Value<String> sessionId;
  final Value<String> dataJson;
  final Value<String> updatedAt;
  final Value<int> rowid;
  const SessionPaymentsCompanion({
    this.sessionId = const Value.absent(),
    this.dataJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionPaymentsCompanion.insert({
    required String sessionId,
    required String dataJson,
    required String updatedAt,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       dataJson = Value(dataJson),
       updatedAt = Value(updatedAt);
  static Insertable<SessionPaymentRow> custom({
    Expression<String>? sessionId,
    Expression<String>? dataJson,
    Expression<String>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (dataJson != null) 'data_json': dataJson,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionPaymentsCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? dataJson,
    Value<String>? updatedAt,
    Value<int>? rowid,
  }) {
    return SessionPaymentsCompanion(
      sessionId: sessionId ?? this.sessionId,
      dataJson: dataJson ?? this.dataJson,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (dataJson.present) {
      map['data_json'] = Variable<String>(dataJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionPaymentsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('dataJson: $dataJson, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GroupsTable groups = $GroupsTable(this);
  late final $PlayersTable players = $PlayersTable(this);
  late final $GroupMembersTable groupMembers = $GroupMembersTable(this);
  late final $SeasonsTable seasons = $SeasonsTable(this);
  late final $SessionsTable sessions = $SessionsTable(this);
  late final $SessionArrivalsTable sessionArrivals = $SessionArrivalsTable(
    this,
  );
  late final $MatchesTable matches = $MatchesTable(this);
  late final $MatchLineupsTable matchLineups = $MatchLineupsTable(this);
  late final $MatchEventsTable matchEvents = $MatchEventsTable(this);
  late final $CustomBadgesTable customBadges = $CustomBadgesTable(this);
  late final $PlayerPhotosTable playerPhotos = $PlayerPhotosTable(this);
  late final $SessionPaymentsTable sessionPayments = $SessionPaymentsTable(
    this,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    groups,
    players,
    groupMembers,
    seasons,
    sessions,
    sessionArrivals,
    matches,
    matchLineups,
    matchEvents,
    customBadges,
    playerPhotos,
    sessionPayments,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('group_members', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'players',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('group_members', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('seasons', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_arrivals', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'players',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_arrivals', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('matches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('matches', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'matches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('match_lineups', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'matches',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('match_events', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'groups',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('custom_badges', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_payments', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$GroupsTableCreateCompanionBuilder =
    GroupsCompanion Function({
      required String id,
      required String name,
      Value<String?> syncCode,
      required String createdAt,
      Value<bool> requireGk,
      Value<bool> showTacticalPitch,
      Value<String?> creatorId,
      Value<String?> inviteCode,
      Value<int> rowid,
    });
typedef $$GroupsTableUpdateCompanionBuilder =
    GroupsCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> syncCode,
      Value<String> createdAt,
      Value<bool> requireGk,
      Value<bool> showTacticalPitch,
      Value<String?> creatorId,
      Value<String?> inviteCode,
      Value<int> rowid,
    });

final class $$GroupsTableReferences
    extends BaseReferences<_$AppDatabase, $GroupsTable, GroupRow> {
  $$GroupsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$GroupMembersTable, List<GroupMemberRow>>
  _groupMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.groupMembers,
    aliasName: 'groups__id__group_members__group_id',
  );

  $$GroupMembersTableProcessedTableManager get groupMembersRefs {
    final manager = $$GroupMembersTableTableManager(
      $_db,
      $_db.groupMembers,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_groupMembersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SeasonsTable, List<SeasonRow>> _seasonsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.seasons,
    aliasName: 'groups__id__seasons__group_id',
  );

  $$SeasonsTableProcessedTableManager get seasonsRefs {
    final manager = $$SeasonsTableTableManager(
      $_db,
      $_db.seasons,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_seasonsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionsTable, List<SessionRow>>
  _sessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessions,
    aliasName: 'groups__id__sessions__group_id',
  );

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MatchesTable, List<MatchRow>> _matchesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.matches,
    aliasName: 'groups__id__matches__group_id',
  );

  $$MatchesTableProcessedTableManager get matchesRefs {
    final manager = $$MatchesTableTableManager(
      $_db,
      $_db.matches,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$CustomBadgesTable, List<CustomBadgeRow>>
  _customBadgesRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.customBadges,
    aliasName: 'groups__id__custom_badges__group_id',
  );

  $$CustomBadgesTableProcessedTableManager get customBadgesRefs {
    final manager = $$CustomBadgesTableTableManager(
      $_db,
      $_db.customBadges,
    ).filter((f) => f.groupId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_customBadgesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GroupsTableFilterComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableFilterComposer({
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

  ColumnFilters<String> get syncCode => $composableBuilder(
    column: $table.syncCode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get requireGk => $composableBuilder(
    column: $table.requireGk,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get showTacticalPitch => $composableBuilder(
    column: $table.showTacticalPitch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> groupMembersRefs(
    Expression<bool> Function($$GroupMembersTableFilterComposer f) f,
  ) {
    final $$GroupMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupMembers,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupMembersTableFilterComposer(
            $db: $db,
            $table: $db.groupMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> seasonsRefs(
    Expression<bool> Function($$SeasonsTableFilterComposer f) f,
  ) {
    final $$SeasonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableFilterComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionsRefs(
    Expression<bool> Function($$SessionsTableFilterComposer f) f,
  ) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchesRefs(
    Expression<bool> Function($$MatchesTableFilterComposer f) f,
  ) {
    final $$MatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableFilterComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> customBadgesRefs(
    Expression<bool> Function($$CustomBadgesTableFilterComposer f) f,
  ) {
    final $$CustomBadgesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customBadges,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomBadgesTableFilterComposer(
            $db: $db,
            $table: $db.customBadges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroupsTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableOrderingComposer({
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

  ColumnOrderings<String> get syncCode => $composableBuilder(
    column: $table.syncCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get requireGk => $composableBuilder(
    column: $table.requireGk,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get showTacticalPitch => $composableBuilder(
    column: $table.showTacticalPitch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GroupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupsTable> {
  $$GroupsTableAnnotationComposer({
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

  GeneratedColumn<String> get syncCode =>
      $composableBuilder(column: $table.syncCode, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<bool> get requireGk =>
      $composableBuilder(column: $table.requireGk, builder: (column) => column);

  GeneratedColumn<bool> get showTacticalPitch => $composableBuilder(
    column: $table.showTacticalPitch,
    builder: (column) => column,
  );

  GeneratedColumn<String> get creatorId =>
      $composableBuilder(column: $table.creatorId, builder: (column) => column);

  GeneratedColumn<String> get inviteCode => $composableBuilder(
    column: $table.inviteCode,
    builder: (column) => column,
  );

  Expression<T> groupMembersRefs<T extends Object>(
    Expression<T> Function($$GroupMembersTableAnnotationComposer a) f,
  ) {
    final $$GroupMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupMembers,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.groupMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> seasonsRefs<T extends Object>(
    Expression<T> Function($$SeasonsTableAnnotationComposer a) f,
  ) {
    final $$SeasonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableAnnotationComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionsRefs<T extends Object>(
    Expression<T> Function($$SessionsTableAnnotationComposer a) f,
  ) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchesRefs<T extends Object>(
    Expression<T> Function($$MatchesTableAnnotationComposer a) f,
  ) {
    final $$MatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> customBadgesRefs<T extends Object>(
    Expression<T> Function($$CustomBadgesTableAnnotationComposer a) f,
  ) {
    final $$CustomBadgesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.customBadges,
      getReferencedColumn: (t) => t.groupId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$CustomBadgesTableAnnotationComposer(
            $db: $db,
            $table: $db.customBadges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GroupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroupsTable,
          GroupRow,
          $$GroupsTableFilterComposer,
          $$GroupsTableOrderingComposer,
          $$GroupsTableAnnotationComposer,
          $$GroupsTableCreateCompanionBuilder,
          $$GroupsTableUpdateCompanionBuilder,
          (GroupRow, $$GroupsTableReferences),
          GroupRow,
          PrefetchHooks Function({
            bool groupMembersRefs,
            bool seasonsRefs,
            bool sessionsRefs,
            bool matchesRefs,
            bool customBadgesRefs,
          })
        > {
  $$GroupsTableTableManager(_$AppDatabase db, $GroupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> syncCode = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<bool> requireGk = const Value.absent(),
                Value<bool> showTacticalPitch = const Value.absent(),
                Value<String?> creatorId = const Value.absent(),
                Value<String?> inviteCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupsCompanion(
                id: id,
                name: name,
                syncCode: syncCode,
                createdAt: createdAt,
                requireGk: requireGk,
                showTacticalPitch: showTacticalPitch,
                creatorId: creatorId,
                inviteCode: inviteCode,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> syncCode = const Value.absent(),
                required String createdAt,
                Value<bool> requireGk = const Value.absent(),
                Value<bool> showTacticalPitch = const Value.absent(),
                Value<String?> creatorId = const Value.absent(),
                Value<String?> inviteCode = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupsCompanion.insert(
                id: id,
                name: name,
                syncCode: syncCode,
                createdAt: createdAt,
                requireGk: requireGk,
                showTacticalPitch: showTacticalPitch,
                creatorId: creatorId,
                inviteCode: inviteCode,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupsTable, GroupRow>(table),
                  $$GroupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groupMembersRefs = false,
                seasonsRefs = false,
                sessionsRefs = false,
                matchesRefs = false,
                customBadgesRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groupMembersRefs) db.groupMembers,
                    if (seasonsRefs) db.seasons,
                    if (sessionsRefs) db.sessions,
                    if (matchesRefs) db.matches,
                    if (customBadgesRefs) db.customBadges,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groupMembersRefs)
                        await $_getPrefetchedDataByColumns<
                          GroupRow,
                          $GroupsTable,
                          GroupMemberRow,
                          $GroupMembersTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._groupMembersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).groupMembersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (seasonsRefs)
                        await $_getPrefetchedDataByColumns<
                          GroupRow,
                          $GroupsTable,
                          SeasonRow,
                          $SeasonsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._seasonsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).seasonsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (sessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          GroupRow,
                          $GroupsTable,
                          SessionRow,
                          $SessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._sessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (matchesRefs)
                        await $_getPrefetchedDataByColumns<
                          GroupRow,
                          $GroupsTable,
                          MatchRow,
                          $MatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._matchesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).matchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                      if (customBadgesRefs)
                        await $_getPrefetchedDataByColumns<
                          GroupRow,
                          $GroupsTable,
                          CustomBadgeRow,
                          $CustomBadgesTable
                        >(
                          currentTable: table,
                          referencedTable: $$GroupsTableReferences
                              ._customBadgesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$GroupsTableReferences(
                                db,
                                table,
                                p0,
                              ).customBadgesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'group_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$GroupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroupsTable,
      GroupRow,
      $$GroupsTableFilterComposer,
      $$GroupsTableOrderingComposer,
      $$GroupsTableAnnotationComposer,
      $$GroupsTableCreateCompanionBuilder,
      $$GroupsTableUpdateCompanionBuilder,
      (GroupRow, $$GroupsTableReferences),
      GroupRow,
      PrefetchHooks Function({
        bool groupMembersRefs,
        bool seasonsRefs,
        bool sessionsRefs,
        bool matchesRefs,
        bool customBadgesRefs,
      })
    >;
typedef $$PlayersTableCreateCompanionBuilder =
    PlayersCompanion Function({
      required String id,
      required String name,
      Value<String?> icon,
      Value<double> rating,
      Value<int> totalGames,
      Value<int?> games,
      Value<int?> wins,
      Value<int?> draws,
      Value<int?> losses,
      Value<int?> goals,
      Value<int?> assists,
      Value<int?> yellowCards,
      Value<int?> redCards,
      Value<int?> ownGoals,
      Value<int?> cleanSheets,
      Value<int?> hatTricks,
      Value<int?> totalTeamGoals,
      Value<int?> biggestWinMargin,
      Value<String?> biggestWinScore,
      Value<int?> biggestLossMargin,
      Value<String?> biggestLossScore,
      Value<int?> currentUnbeaten,
      Value<int?> maxUnbeaten,
      Value<String?> advancedStats,
      Value<String?> manualBadges,
      required String createdAt,
      Value<String?> creatorId,
      Value<String?> email,
      Value<String?> goalSoundUrl,
      Value<String?> nameEffect,
      Value<bool> monthlyHighlight,
      Value<int?> communityPac,
      Value<int?> communitySho,
      Value<int?> communityPas,
      Value<int?> communityDri,
      Value<int?> communityDef,
      Value<int?> communityPhy,
      Value<double?> communityRatingOverride,
      Value<bool> goldenBall,
      Value<int> monthlyStarCount,
      Value<int> rowid,
    });
typedef $$PlayersTableUpdateCompanionBuilder =
    PlayersCompanion Function({
      Value<String> id,
      Value<String> name,
      Value<String?> icon,
      Value<double> rating,
      Value<int> totalGames,
      Value<int?> games,
      Value<int?> wins,
      Value<int?> draws,
      Value<int?> losses,
      Value<int?> goals,
      Value<int?> assists,
      Value<int?> yellowCards,
      Value<int?> redCards,
      Value<int?> ownGoals,
      Value<int?> cleanSheets,
      Value<int?> hatTricks,
      Value<int?> totalTeamGoals,
      Value<int?> biggestWinMargin,
      Value<String?> biggestWinScore,
      Value<int?> biggestLossMargin,
      Value<String?> biggestLossScore,
      Value<int?> currentUnbeaten,
      Value<int?> maxUnbeaten,
      Value<String?> advancedStats,
      Value<String?> manualBadges,
      Value<String> createdAt,
      Value<String?> creatorId,
      Value<String?> email,
      Value<String?> goalSoundUrl,
      Value<String?> nameEffect,
      Value<bool> monthlyHighlight,
      Value<int?> communityPac,
      Value<int?> communitySho,
      Value<int?> communityPas,
      Value<int?> communityDri,
      Value<int?> communityDef,
      Value<int?> communityPhy,
      Value<double?> communityRatingOverride,
      Value<bool> goldenBall,
      Value<int> monthlyStarCount,
      Value<int> rowid,
    });

final class $$PlayersTableReferences
    extends BaseReferences<_$AppDatabase, $PlayersTable, PlayerRow> {
  $$PlayersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$GroupMembersTable, List<GroupMemberRow>>
  _groupMembersRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.groupMembers,
    aliasName: 'players__id__group_members__player_id',
  );

  $$GroupMembersTableProcessedTableManager get groupMembersRefs {
    final manager = $$GroupMembersTableTableManager(
      $_db,
      $_db.groupMembers,
    ).filter((f) => f.playerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_groupMembersRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionArrivalsTable, List<SessionArrivalRow>>
  _sessionArrivalsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionArrivals,
    aliasName: 'players__id__session_arrivals__player_id',
  );

  $$SessionArrivalsTableProcessedTableManager get sessionArrivalsRefs {
    final manager = $$SessionArrivalsTableTableManager(
      $_db,
      $_db.sessionArrivals,
    ).filter((f) => f.playerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sessionArrivalsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MatchLineupsTable, List<MatchLineupRow>>
  _matchLineupsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.matchLineups,
    aliasName: 'players__id__match_lineups__player_id',
  );

  $$MatchLineupsTableProcessedTableManager get matchLineupsRefs {
    final manager = $$MatchLineupsTableTableManager(
      $_db,
      $_db.matchLineups,
    ).filter((f) => f.playerId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchLineupsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$PlayersTableFilterComposer
    extends Composer<_$AppDatabase, $PlayersTable> {
  $$PlayersTableFilterComposer({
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

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalGames => $composableBuilder(
    column: $table.totalGames,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get games => $composableBuilder(
    column: $table.games,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get wins => $composableBuilder(
    column: $table.wins,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get draws => $composableBuilder(
    column: $table.draws,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get losses => $composableBuilder(
    column: $table.losses,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get goals => $composableBuilder(
    column: $table.goals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get assists => $composableBuilder(
    column: $table.assists,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get yellowCards => $composableBuilder(
    column: $table.yellowCards,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get redCards => $composableBuilder(
    column: $table.redCards,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get ownGoals => $composableBuilder(
    column: $table.ownGoals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get cleanSheets => $composableBuilder(
    column: $table.cleanSheets,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get hatTricks => $composableBuilder(
    column: $table.hatTricks,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalTeamGoals => $composableBuilder(
    column: $table.totalTeamGoals,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get biggestWinMargin => $composableBuilder(
    column: $table.biggestWinMargin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get biggestWinScore => $composableBuilder(
    column: $table.biggestWinScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get biggestLossMargin => $composableBuilder(
    column: $table.biggestLossMargin,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get biggestLossScore => $composableBuilder(
    column: $table.biggestLossScore,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get currentUnbeaten => $composableBuilder(
    column: $table.currentUnbeaten,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get maxUnbeaten => $composableBuilder(
    column: $table.maxUnbeaten,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get advancedStats => $composableBuilder(
    column: $table.advancedStats,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get manualBadges => $composableBuilder(
    column: $table.manualBadges,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get goalSoundUrl => $composableBuilder(
    column: $table.goalSoundUrl,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get nameEffect => $composableBuilder(
    column: $table.nameEffect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get monthlyHighlight => $composableBuilder(
    column: $table.monthlyHighlight,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communityPac => $composableBuilder(
    column: $table.communityPac,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communitySho => $composableBuilder(
    column: $table.communitySho,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communityPas => $composableBuilder(
    column: $table.communityPas,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communityDri => $composableBuilder(
    column: $table.communityDri,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communityDef => $composableBuilder(
    column: $table.communityDef,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get communityPhy => $composableBuilder(
    column: $table.communityPhy,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get communityRatingOverride => $composableBuilder(
    column: $table.communityRatingOverride,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get goldenBall => $composableBuilder(
    column: $table.goldenBall,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get monthlyStarCount => $composableBuilder(
    column: $table.monthlyStarCount,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> groupMembersRefs(
    Expression<bool> Function($$GroupMembersTableFilterComposer f) f,
  ) {
    final $$GroupMembersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupMembers,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupMembersTableFilterComposer(
            $db: $db,
            $table: $db.groupMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionArrivalsRefs(
    Expression<bool> Function($$SessionArrivalsTableFilterComposer f) f,
  ) {
    final $$SessionArrivalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionArrivals,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionArrivalsTableFilterComposer(
            $db: $db,
            $table: $db.sessionArrivals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchLineupsRefs(
    Expression<bool> Function($$MatchLineupsTableFilterComposer f) f,
  ) {
    final $$MatchLineupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchLineups,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchLineupsTableFilterComposer(
            $db: $db,
            $table: $db.matchLineups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlayersTableOrderingComposer
    extends Composer<_$AppDatabase, $PlayersTable> {
  $$PlayersTableOrderingComposer({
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

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get rating => $composableBuilder(
    column: $table.rating,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalGames => $composableBuilder(
    column: $table.totalGames,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get games => $composableBuilder(
    column: $table.games,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get wins => $composableBuilder(
    column: $table.wins,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get draws => $composableBuilder(
    column: $table.draws,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get losses => $composableBuilder(
    column: $table.losses,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get goals => $composableBuilder(
    column: $table.goals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get assists => $composableBuilder(
    column: $table.assists,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get yellowCards => $composableBuilder(
    column: $table.yellowCards,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get redCards => $composableBuilder(
    column: $table.redCards,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get ownGoals => $composableBuilder(
    column: $table.ownGoals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get cleanSheets => $composableBuilder(
    column: $table.cleanSheets,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get hatTricks => $composableBuilder(
    column: $table.hatTricks,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalTeamGoals => $composableBuilder(
    column: $table.totalTeamGoals,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get biggestWinMargin => $composableBuilder(
    column: $table.biggestWinMargin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get biggestWinScore => $composableBuilder(
    column: $table.biggestWinScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get biggestLossMargin => $composableBuilder(
    column: $table.biggestLossMargin,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get biggestLossScore => $composableBuilder(
    column: $table.biggestLossScore,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get currentUnbeaten => $composableBuilder(
    column: $table.currentUnbeaten,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get maxUnbeaten => $composableBuilder(
    column: $table.maxUnbeaten,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get advancedStats => $composableBuilder(
    column: $table.advancedStats,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get manualBadges => $composableBuilder(
    column: $table.manualBadges,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get creatorId => $composableBuilder(
    column: $table.creatorId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get email => $composableBuilder(
    column: $table.email,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get goalSoundUrl => $composableBuilder(
    column: $table.goalSoundUrl,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get nameEffect => $composableBuilder(
    column: $table.nameEffect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get monthlyHighlight => $composableBuilder(
    column: $table.monthlyHighlight,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communityPac => $composableBuilder(
    column: $table.communityPac,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communitySho => $composableBuilder(
    column: $table.communitySho,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communityPas => $composableBuilder(
    column: $table.communityPas,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communityDri => $composableBuilder(
    column: $table.communityDri,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communityDef => $composableBuilder(
    column: $table.communityDef,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get communityPhy => $composableBuilder(
    column: $table.communityPhy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get communityRatingOverride => $composableBuilder(
    column: $table.communityRatingOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get goldenBall => $composableBuilder(
    column: $table.goldenBall,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get monthlyStarCount => $composableBuilder(
    column: $table.monthlyStarCount,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlayersTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlayersTable> {
  $$PlayersTableAnnotationComposer({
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

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<double> get rating =>
      $composableBuilder(column: $table.rating, builder: (column) => column);

  GeneratedColumn<int> get totalGames => $composableBuilder(
    column: $table.totalGames,
    builder: (column) => column,
  );

  GeneratedColumn<int> get games =>
      $composableBuilder(column: $table.games, builder: (column) => column);

  GeneratedColumn<int> get wins =>
      $composableBuilder(column: $table.wins, builder: (column) => column);

  GeneratedColumn<int> get draws =>
      $composableBuilder(column: $table.draws, builder: (column) => column);

  GeneratedColumn<int> get losses =>
      $composableBuilder(column: $table.losses, builder: (column) => column);

  GeneratedColumn<int> get goals =>
      $composableBuilder(column: $table.goals, builder: (column) => column);

  GeneratedColumn<int> get assists =>
      $composableBuilder(column: $table.assists, builder: (column) => column);

  GeneratedColumn<int> get yellowCards => $composableBuilder(
    column: $table.yellowCards,
    builder: (column) => column,
  );

  GeneratedColumn<int> get redCards =>
      $composableBuilder(column: $table.redCards, builder: (column) => column);

  GeneratedColumn<int> get ownGoals =>
      $composableBuilder(column: $table.ownGoals, builder: (column) => column);

  GeneratedColumn<int> get cleanSheets => $composableBuilder(
    column: $table.cleanSheets,
    builder: (column) => column,
  );

  GeneratedColumn<int> get hatTricks =>
      $composableBuilder(column: $table.hatTricks, builder: (column) => column);

  GeneratedColumn<int> get totalTeamGoals => $composableBuilder(
    column: $table.totalTeamGoals,
    builder: (column) => column,
  );

  GeneratedColumn<int> get biggestWinMargin => $composableBuilder(
    column: $table.biggestWinMargin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get biggestWinScore => $composableBuilder(
    column: $table.biggestWinScore,
    builder: (column) => column,
  );

  GeneratedColumn<int> get biggestLossMargin => $composableBuilder(
    column: $table.biggestLossMargin,
    builder: (column) => column,
  );

  GeneratedColumn<String> get biggestLossScore => $composableBuilder(
    column: $table.biggestLossScore,
    builder: (column) => column,
  );

  GeneratedColumn<int> get currentUnbeaten => $composableBuilder(
    column: $table.currentUnbeaten,
    builder: (column) => column,
  );

  GeneratedColumn<int> get maxUnbeaten => $composableBuilder(
    column: $table.maxUnbeaten,
    builder: (column) => column,
  );

  GeneratedColumn<String> get advancedStats => $composableBuilder(
    column: $table.advancedStats,
    builder: (column) => column,
  );

  GeneratedColumn<String> get manualBadges => $composableBuilder(
    column: $table.manualBadges,
    builder: (column) => column,
  );

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get creatorId =>
      $composableBuilder(column: $table.creatorId, builder: (column) => column);

  GeneratedColumn<String> get email =>
      $composableBuilder(column: $table.email, builder: (column) => column);

  GeneratedColumn<String> get goalSoundUrl => $composableBuilder(
    column: $table.goalSoundUrl,
    builder: (column) => column,
  );

  GeneratedColumn<String> get nameEffect => $composableBuilder(
    column: $table.nameEffect,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get monthlyHighlight => $composableBuilder(
    column: $table.monthlyHighlight,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communityPac => $composableBuilder(
    column: $table.communityPac,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communitySho => $composableBuilder(
    column: $table.communitySho,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communityPas => $composableBuilder(
    column: $table.communityPas,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communityDri => $composableBuilder(
    column: $table.communityDri,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communityDef => $composableBuilder(
    column: $table.communityDef,
    builder: (column) => column,
  );

  GeneratedColumn<int> get communityPhy => $composableBuilder(
    column: $table.communityPhy,
    builder: (column) => column,
  );

  GeneratedColumn<double> get communityRatingOverride => $composableBuilder(
    column: $table.communityRatingOverride,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get goldenBall => $composableBuilder(
    column: $table.goldenBall,
    builder: (column) => column,
  );

  GeneratedColumn<int> get monthlyStarCount => $composableBuilder(
    column: $table.monthlyStarCount,
    builder: (column) => column,
  );

  Expression<T> groupMembersRefs<T extends Object>(
    Expression<T> Function($$GroupMembersTableAnnotationComposer a) f,
  ) {
    final $$GroupMembersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.groupMembers,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupMembersTableAnnotationComposer(
            $db: $db,
            $table: $db.groupMembers,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionArrivalsRefs<T extends Object>(
    Expression<T> Function($$SessionArrivalsTableAnnotationComposer a) f,
  ) {
    final $$SessionArrivalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionArrivals,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionArrivalsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionArrivals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchLineupsRefs<T extends Object>(
    Expression<T> Function($$MatchLineupsTableAnnotationComposer a) f,
  ) {
    final $$MatchLineupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchLineups,
      getReferencedColumn: (t) => t.playerId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchLineupsTableAnnotationComposer(
            $db: $db,
            $table: $db.matchLineups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlayersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayersTable,
          PlayerRow,
          $$PlayersTableFilterComposer,
          $$PlayersTableOrderingComposer,
          $$PlayersTableAnnotationComposer,
          $$PlayersTableCreateCompanionBuilder,
          $$PlayersTableUpdateCompanionBuilder,
          (PlayerRow, $$PlayersTableReferences),
          PlayerRow,
          PrefetchHooks Function({
            bool groupMembersRefs,
            bool sessionArrivalsRefs,
            bool matchLineupsRefs,
          })
        > {
  $$PlayersTableTableManager(_$AppDatabase db, $PlayersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlayersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlayersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> icon = const Value.absent(),
                Value<double> rating = const Value.absent(),
                Value<int> totalGames = const Value.absent(),
                Value<int?> games = const Value.absent(),
                Value<int?> wins = const Value.absent(),
                Value<int?> draws = const Value.absent(),
                Value<int?> losses = const Value.absent(),
                Value<int?> goals = const Value.absent(),
                Value<int?> assists = const Value.absent(),
                Value<int?> yellowCards = const Value.absent(),
                Value<int?> redCards = const Value.absent(),
                Value<int?> ownGoals = const Value.absent(),
                Value<int?> cleanSheets = const Value.absent(),
                Value<int?> hatTricks = const Value.absent(),
                Value<int?> totalTeamGoals = const Value.absent(),
                Value<int?> biggestWinMargin = const Value.absent(),
                Value<String?> biggestWinScore = const Value.absent(),
                Value<int?> biggestLossMargin = const Value.absent(),
                Value<String?> biggestLossScore = const Value.absent(),
                Value<int?> currentUnbeaten = const Value.absent(),
                Value<int?> maxUnbeaten = const Value.absent(),
                Value<String?> advancedStats = const Value.absent(),
                Value<String?> manualBadges = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<String?> creatorId = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> goalSoundUrl = const Value.absent(),
                Value<String?> nameEffect = const Value.absent(),
                Value<bool> monthlyHighlight = const Value.absent(),
                Value<int?> communityPac = const Value.absent(),
                Value<int?> communitySho = const Value.absent(),
                Value<int?> communityPas = const Value.absent(),
                Value<int?> communityDri = const Value.absent(),
                Value<int?> communityDef = const Value.absent(),
                Value<int?> communityPhy = const Value.absent(),
                Value<double?> communityRatingOverride = const Value.absent(),
                Value<bool> goldenBall = const Value.absent(),
                Value<int> monthlyStarCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlayersCompanion(
                id: id,
                name: name,
                icon: icon,
                rating: rating,
                totalGames: totalGames,
                games: games,
                wins: wins,
                draws: draws,
                losses: losses,
                goals: goals,
                assists: assists,
                yellowCards: yellowCards,
                redCards: redCards,
                ownGoals: ownGoals,
                cleanSheets: cleanSheets,
                hatTricks: hatTricks,
                totalTeamGoals: totalTeamGoals,
                biggestWinMargin: biggestWinMargin,
                biggestWinScore: biggestWinScore,
                biggestLossMargin: biggestLossMargin,
                biggestLossScore: biggestLossScore,
                currentUnbeaten: currentUnbeaten,
                maxUnbeaten: maxUnbeaten,
                advancedStats: advancedStats,
                manualBadges: manualBadges,
                createdAt: createdAt,
                creatorId: creatorId,
                email: email,
                goalSoundUrl: goalSoundUrl,
                nameEffect: nameEffect,
                monthlyHighlight: monthlyHighlight,
                communityPac: communityPac,
                communitySho: communitySho,
                communityPas: communityPas,
                communityDri: communityDri,
                communityDef: communityDef,
                communityPhy: communityPhy,
                communityRatingOverride: communityRatingOverride,
                goldenBall: goldenBall,
                monthlyStarCount: monthlyStarCount,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                Value<String?> icon = const Value.absent(),
                Value<double> rating = const Value.absent(),
                Value<int> totalGames = const Value.absent(),
                Value<int?> games = const Value.absent(),
                Value<int?> wins = const Value.absent(),
                Value<int?> draws = const Value.absent(),
                Value<int?> losses = const Value.absent(),
                Value<int?> goals = const Value.absent(),
                Value<int?> assists = const Value.absent(),
                Value<int?> yellowCards = const Value.absent(),
                Value<int?> redCards = const Value.absent(),
                Value<int?> ownGoals = const Value.absent(),
                Value<int?> cleanSheets = const Value.absent(),
                Value<int?> hatTricks = const Value.absent(),
                Value<int?> totalTeamGoals = const Value.absent(),
                Value<int?> biggestWinMargin = const Value.absent(),
                Value<String?> biggestWinScore = const Value.absent(),
                Value<int?> biggestLossMargin = const Value.absent(),
                Value<String?> biggestLossScore = const Value.absent(),
                Value<int?> currentUnbeaten = const Value.absent(),
                Value<int?> maxUnbeaten = const Value.absent(),
                Value<String?> advancedStats = const Value.absent(),
                Value<String?> manualBadges = const Value.absent(),
                required String createdAt,
                Value<String?> creatorId = const Value.absent(),
                Value<String?> email = const Value.absent(),
                Value<String?> goalSoundUrl = const Value.absent(),
                Value<String?> nameEffect = const Value.absent(),
                Value<bool> monthlyHighlight = const Value.absent(),
                Value<int?> communityPac = const Value.absent(),
                Value<int?> communitySho = const Value.absent(),
                Value<int?> communityPas = const Value.absent(),
                Value<int?> communityDri = const Value.absent(),
                Value<int?> communityDef = const Value.absent(),
                Value<int?> communityPhy = const Value.absent(),
                Value<double?> communityRatingOverride = const Value.absent(),
                Value<bool> goldenBall = const Value.absent(),
                Value<int> monthlyStarCount = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlayersCompanion.insert(
                id: id,
                name: name,
                icon: icon,
                rating: rating,
                totalGames: totalGames,
                games: games,
                wins: wins,
                draws: draws,
                losses: losses,
                goals: goals,
                assists: assists,
                yellowCards: yellowCards,
                redCards: redCards,
                ownGoals: ownGoals,
                cleanSheets: cleanSheets,
                hatTricks: hatTricks,
                totalTeamGoals: totalTeamGoals,
                biggestWinMargin: biggestWinMargin,
                biggestWinScore: biggestWinScore,
                biggestLossMargin: biggestLossMargin,
                biggestLossScore: biggestLossScore,
                currentUnbeaten: currentUnbeaten,
                maxUnbeaten: maxUnbeaten,
                advancedStats: advancedStats,
                manualBadges: manualBadges,
                createdAt: createdAt,
                creatorId: creatorId,
                email: email,
                goalSoundUrl: goalSoundUrl,
                nameEffect: nameEffect,
                monthlyHighlight: monthlyHighlight,
                communityPac: communityPac,
                communitySho: communitySho,
                communityPas: communityPas,
                communityDri: communityDri,
                communityDef: communityDef,
                communityPhy: communityPhy,
                communityRatingOverride: communityRatingOverride,
                goldenBall: goldenBall,
                monthlyStarCount: monthlyStarCount,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlayersTable, PlayerRow>(table),
                  $$PlayersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groupMembersRefs = false,
                sessionArrivalsRefs = false,
                matchLineupsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (groupMembersRefs) db.groupMembers,
                    if (sessionArrivalsRefs) db.sessionArrivals,
                    if (matchLineupsRefs) db.matchLineups,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (groupMembersRefs)
                        await $_getPrefetchedDataByColumns<
                          PlayerRow,
                          $PlayersTable,
                          GroupMemberRow,
                          $GroupMembersTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlayersTableReferences
                              ._groupMembersRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlayersTableReferences(
                                db,
                                table,
                                p0,
                              ).groupMembersRefs,
                          currentColumn: 'id',
                          referencedColumn: 'player_id',
                          typedResults: items,
                        ),
                      if (sessionArrivalsRefs)
                        await $_getPrefetchedDataByColumns<
                          PlayerRow,
                          $PlayersTable,
                          SessionArrivalRow,
                          $SessionArrivalsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlayersTableReferences
                              ._sessionArrivalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlayersTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionArrivalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'player_id',
                          typedResults: items,
                        ),
                      if (matchLineupsRefs)
                        await $_getPrefetchedDataByColumns<
                          PlayerRow,
                          $PlayersTable,
                          MatchLineupRow,
                          $MatchLineupsTable
                        >(
                          currentTable: table,
                          referencedTable: $$PlayersTableReferences
                              ._matchLineupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$PlayersTableReferences(
                                db,
                                table,
                                p0,
                              ).matchLineupsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'player_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$PlayersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayersTable,
      PlayerRow,
      $$PlayersTableFilterComposer,
      $$PlayersTableOrderingComposer,
      $$PlayersTableAnnotationComposer,
      $$PlayersTableCreateCompanionBuilder,
      $$PlayersTableUpdateCompanionBuilder,
      (PlayerRow, $$PlayersTableReferences),
      PlayerRow,
      PrefetchHooks Function({
        bool groupMembersRefs,
        bool sessionArrivalsRefs,
        bool matchLineupsRefs,
      })
    >;
typedef $$GroupMembersTableCreateCompanionBuilder =
    GroupMembersCompanion Function({
      required String id,
      required String groupId,
      required String playerId,
      Value<String> role,
      required String joinedAt,
      Value<int> rowid,
    });
typedef $$GroupMembersTableUpdateCompanionBuilder =
    GroupMembersCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String> playerId,
      Value<String> role,
      Value<String> joinedAt,
      Value<int> rowid,
    });

final class $$GroupMembersTableReferences
    extends BaseReferences<_$AppDatabase, $GroupMembersTable, GroupMemberRow> {
  $$GroupMembersTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GroupsTable _groupIdTable(_$AppDatabase db) =>
      db.groups.createAlias('group_members__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PlayersTable _playerIdTable(_$AppDatabase db) =>
      db.players.createAlias('group_members__player_id__players__id');

  $$PlayersTableProcessedTableManager get playerId {
    final $_column = $_itemColumn<String>('player_id')!;

    final manager = $$PlayersTableTableManager(
      $_db,
      $_db.players,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GroupMembersTableFilterComposer
    extends Composer<_$AppDatabase, $GroupMembersTable> {
  $$GroupMembersTableFilterComposer({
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

  ColumnFilters<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableFilterComposer get playerId {
    final $$PlayersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableFilterComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupMembersTableOrderingComposer
    extends Composer<_$AppDatabase, $GroupMembersTable> {
  $$GroupMembersTableOrderingComposer({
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

  ColumnOrderings<String> get role => $composableBuilder(
    column: $table.role,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get joinedAt => $composableBuilder(
    column: $table.joinedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableOrderingComposer get playerId {
    final $$PlayersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableOrderingComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupMembersTableAnnotationComposer
    extends Composer<_$AppDatabase, $GroupMembersTable> {
  $$GroupMembersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get joinedAt =>
      $composableBuilder(column: $table.joinedAt, builder: (column) => column);

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableAnnotationComposer get playerId {
    final $$PlayersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableAnnotationComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GroupMembersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GroupMembersTable,
          GroupMemberRow,
          $$GroupMembersTableFilterComposer,
          $$GroupMembersTableOrderingComposer,
          $$GroupMembersTableAnnotationComposer,
          $$GroupMembersTableCreateCompanionBuilder,
          $$GroupMembersTableUpdateCompanionBuilder,
          (GroupMemberRow, $$GroupMembersTableReferences),
          GroupMemberRow,
          PrefetchHooks Function({bool groupId, bool playerId})
        > {
  $$GroupMembersTableTableManager(_$AppDatabase db, $GroupMembersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GroupMembersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GroupMembersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GroupMembersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> playerId = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> joinedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GroupMembersCompanion(
                id: id,
                groupId: groupId,
                playerId: playerId,
                role: role,
                joinedAt: joinedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                required String playerId,
                Value<String> role = const Value.absent(),
                required String joinedAt,
                Value<int> rowid = const Value.absent(),
              }) => GroupMembersCompanion.insert(
                id: id,
                groupId: groupId,
                playerId: playerId,
                role: role,
                joinedAt: joinedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GroupMembersTable, GroupMemberRow>(table),
                  $$GroupMembersTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false, playerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.groupId,
                                referencedTable: $$GroupMembersTableReferences
                                    ._groupIdTable(db),
                                referencedColumn: $$GroupMembersTableReferences
                                    ._groupIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (playerId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playerId,
                                referencedTable: $$GroupMembersTableReferences
                                    ._playerIdTable(db),
                                referencedColumn: $$GroupMembersTableReferences
                                    ._playerIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GroupMembersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GroupMembersTable,
      GroupMemberRow,
      $$GroupMembersTableFilterComposer,
      $$GroupMembersTableOrderingComposer,
      $$GroupMembersTableAnnotationComposer,
      $$GroupMembersTableCreateCompanionBuilder,
      $$GroupMembersTableUpdateCompanionBuilder,
      (GroupMemberRow, $$GroupMembersTableReferences),
      GroupMemberRow,
      PrefetchHooks Function({bool groupId, bool playerId})
    >;
typedef $$SeasonsTableCreateCompanionBuilder =
    SeasonsCompanion Function({
      required String id,
      required String groupId,
      required String name,
      required String startDate,
      required String endDate,
      Value<bool> isPreSeason,
      Value<String?> parentSeasonId,
      Value<bool> isActive,
      Value<int> rowid,
    });
typedef $$SeasonsTableUpdateCompanionBuilder =
    SeasonsCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String> name,
      Value<String> startDate,
      Value<String> endDate,
      Value<bool> isPreSeason,
      Value<String?> parentSeasonId,
      Value<bool> isActive,
      Value<int> rowid,
    });

final class $$SeasonsTableReferences
    extends BaseReferences<_$AppDatabase, $SeasonsTable, SeasonRow> {
  $$SeasonsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GroupsTable _groupIdTable(_$AppDatabase db) =>
      db.groups.createAlias('seasons__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SeasonsTable _parentSeasonIdTable(_$AppDatabase db) =>
      db.seasons.createAlias('seasons__parent_season_id__seasons__id');

  $$SeasonsTableProcessedTableManager? get parentSeasonId {
    final $_column = $_itemColumn<String>('parent_season_id');
    if ($_column == null) return null;
    final manager = $$SeasonsTableTableManager(
      $_db,
      $_db.seasons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentSeasonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SessionsTable, List<SessionRow>>
  _sessionsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessions,
    aliasName: 'seasons__id__sessions__season_id',
  );

  $$SessionsTableProcessedTableManager get sessionsRefs {
    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.seasonId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SeasonsTableFilterComposer
    extends Composer<_$AppDatabase, $SeasonsTable> {
  $$SeasonsTableFilterComposer({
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

  ColumnFilters<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isPreSeason => $composableBuilder(
    column: $table.isPreSeason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnFilters(column),
  );

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableFilterComposer get parentSeasonId {
    final $$SeasonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSeasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableFilterComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionsRefs(
    Expression<bool> Function($$SessionsTableFilterComposer f) f,
  ) {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.seasonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SeasonsTableOrderingComposer
    extends Composer<_$AppDatabase, $SeasonsTable> {
  $$SeasonsTableOrderingComposer({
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

  ColumnOrderings<String> get startDate => $composableBuilder(
    column: $table.startDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get endDate => $composableBuilder(
    column: $table.endDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isPreSeason => $composableBuilder(
    column: $table.isPreSeason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isActive => $composableBuilder(
    column: $table.isActive,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableOrderingComposer get parentSeasonId {
    final $$SeasonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSeasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableOrderingComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SeasonsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SeasonsTable> {
  $$SeasonsTableAnnotationComposer({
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

  GeneratedColumn<String> get startDate =>
      $composableBuilder(column: $table.startDate, builder: (column) => column);

  GeneratedColumn<String> get endDate =>
      $composableBuilder(column: $table.endDate, builder: (column) => column);

  GeneratedColumn<bool> get isPreSeason => $composableBuilder(
    column: $table.isPreSeason,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isActive =>
      $composableBuilder(column: $table.isActive, builder: (column) => column);

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableAnnotationComposer get parentSeasonId {
    final $$SeasonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSeasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableAnnotationComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionsRefs<T extends Object>(
    Expression<T> Function($$SessionsTableAnnotationComposer a) f,
  ) {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.seasonId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SeasonsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SeasonsTable,
          SeasonRow,
          $$SeasonsTableFilterComposer,
          $$SeasonsTableOrderingComposer,
          $$SeasonsTableAnnotationComposer,
          $$SeasonsTableCreateCompanionBuilder,
          $$SeasonsTableUpdateCompanionBuilder,
          (SeasonRow, $$SeasonsTableReferences),
          SeasonRow,
          PrefetchHooks Function({
            bool groupId,
            bool parentSeasonId,
            bool sessionsRefs,
          })
        > {
  $$SeasonsTableTableManager(_$AppDatabase db, $SeasonsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SeasonsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SeasonsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SeasonsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> startDate = const Value.absent(),
                Value<String> endDate = const Value.absent(),
                Value<bool> isPreSeason = const Value.absent(),
                Value<String?> parentSeasonId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeasonsCompanion(
                id: id,
                groupId: groupId,
                name: name,
                startDate: startDate,
                endDate: endDate,
                isPreSeason: isPreSeason,
                parentSeasonId: parentSeasonId,
                isActive: isActive,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                required String name,
                required String startDate,
                required String endDate,
                Value<bool> isPreSeason = const Value.absent(),
                Value<String?> parentSeasonId = const Value.absent(),
                Value<bool> isActive = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SeasonsCompanion.insert(
                id: id,
                groupId: groupId,
                name: name,
                startDate: startDate,
                endDate: endDate,
                isPreSeason: isPreSeason,
                parentSeasonId: parentSeasonId,
                isActive: isActive,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SeasonsTable, SeasonRow>(table),
                  $$SeasonsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groupId = false,
                parentSeasonId = false,
                sessionsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [if (sessionsRefs) db.sessions],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (groupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.groupId,
                                    referencedTable: $$SeasonsTableReferences
                                        ._groupIdTable(db),
                                    referencedColumn: $$SeasonsTableReferences
                                        ._groupIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (parentSeasonId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.parentSeasonId,
                                    referencedTable: $$SeasonsTableReferences
                                        ._parentSeasonIdTable(db),
                                    referencedColumn: $$SeasonsTableReferences
                                        ._parentSeasonIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionsRefs)
                        await $_getPrefetchedDataByColumns<
                          SeasonRow,
                          $SeasonsTable,
                          SessionRow,
                          $SessionsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SeasonsTableReferences
                              ._sessionsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SeasonsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'season_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SeasonsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SeasonsTable,
      SeasonRow,
      $$SeasonsTableFilterComposer,
      $$SeasonsTableOrderingComposer,
      $$SeasonsTableAnnotationComposer,
      $$SeasonsTableCreateCompanionBuilder,
      $$SeasonsTableUpdateCompanionBuilder,
      (SeasonRow, $$SeasonsTableReferences),
      SeasonRow,
      PrefetchHooks Function({
        bool groupId,
        bool parentSeasonId,
        bool sessionsRefs,
      })
    >;
typedef $$SessionsTableCreateCompanionBuilder =
    SessionsCompanion Function({
      required String id,
      required String groupId,
      Value<String?> seasonId,
      required String title,
      required String sessionDate,
      Value<String?> startedAt,
      Value<String?> status,
      Value<int?> playerCount,
      Value<int?> matchDurationMinutes,
      Value<int?> winLimit,
      Value<String?> streakAction,
      Value<bool?> draftMode,
      Value<bool?> isRunning,
      Value<bool?> isOvertime,
      Value<int?> secondsPlayed,
      Value<int?> scoreRed,
      Value<int?> scoreWhite,
      Value<int?> redStreak,
      Value<int?> whiteStreak,
      Value<int> rowid,
    });
typedef $$SessionsTableUpdateCompanionBuilder =
    SessionsCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String?> seasonId,
      Value<String> title,
      Value<String> sessionDate,
      Value<String?> startedAt,
      Value<String?> status,
      Value<int?> playerCount,
      Value<int?> matchDurationMinutes,
      Value<int?> winLimit,
      Value<String?> streakAction,
      Value<bool?> draftMode,
      Value<bool?> isRunning,
      Value<bool?> isOvertime,
      Value<int?> secondsPlayed,
      Value<int?> scoreRed,
      Value<int?> scoreWhite,
      Value<int?> redStreak,
      Value<int?> whiteStreak,
      Value<int> rowid,
    });

final class $$SessionsTableReferences
    extends BaseReferences<_$AppDatabase, $SessionsTable, SessionRow> {
  $$SessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GroupsTable _groupIdTable(_$AppDatabase db) =>
      db.groups.createAlias('sessions__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SeasonsTable _seasonIdTable(_$AppDatabase db) =>
      db.seasons.createAlias('sessions__season_id__seasons__id');

  $$SeasonsTableProcessedTableManager? get seasonId {
    final $_column = $_itemColumn<String>('season_id');
    if ($_column == null) return null;
    final manager = $$SeasonsTableTableManager(
      $_db,
      $_db.seasons,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_seasonIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SessionArrivalsTable, List<SessionArrivalRow>>
  _sessionArrivalsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionArrivals,
    aliasName: 'sessions__id__session_arrivals__session_id',
  );

  $$SessionArrivalsTableProcessedTableManager get sessionArrivalsRefs {
    final manager = $$SessionArrivalsTableTableManager(
      $_db,
      $_db.sessionArrivals,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sessionArrivalsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MatchesTable, List<MatchRow>> _matchesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.matches,
    aliasName: 'sessions__id__matches__session_id',
  );

  $$MatchesTableProcessedTableManager get matchesRefs {
    final manager = $$MatchesTableTableManager(
      $_db,
      $_db.matches,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchesRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionPaymentsTable, List<SessionPaymentRow>>
  _sessionPaymentsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionPayments,
    aliasName: 'sessions__id__session_payments__session_id',
  );

  $$SessionPaymentsTableProcessedTableManager get sessionPaymentsRefs {
    final manager = $$SessionPaymentsTableTableManager(
      $_db,
      $_db.sessionPayments,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sessionPaymentsRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get matchDurationMinutes => $composableBuilder(
    column: $table.matchDurationMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get winLimit => $composableBuilder(
    column: $table.winLimit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get streakAction => $composableBuilder(
    column: $table.streakAction,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get draftMode => $composableBuilder(
    column: $table.draftMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isRunning => $composableBuilder(
    column: $table.isRunning,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isOvertime => $composableBuilder(
    column: $table.isOvertime,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get secondsPlayed => $composableBuilder(
    column: $table.secondsPlayed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreRed => $composableBuilder(
    column: $table.scoreRed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get redStreak => $composableBuilder(
    column: $table.redStreak,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get whiteStreak => $composableBuilder(
    column: $table.whiteStreak,
    builder: (column) => ColumnFilters(column),
  );

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableFilterComposer get seasonId {
    final $$SeasonsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableFilterComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionArrivalsRefs(
    Expression<bool> Function($$SessionArrivalsTableFilterComposer f) f,
  ) {
    final $$SessionArrivalsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionArrivals,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionArrivalsTableFilterComposer(
            $db: $db,
            $table: $db.sessionArrivals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchesRefs(
    Expression<bool> Function($$MatchesTableFilterComposer f) f,
  ) {
    final $$MatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableFilterComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionPaymentsRefs(
    Expression<bool> Function($$SessionPaymentsTableFilterComposer f) f,
  ) {
    final $$SessionPaymentsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionPayments,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionPaymentsTableFilterComposer(
            $db: $db,
            $table: $db.sessionPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get matchDurationMinutes => $composableBuilder(
    column: $table.matchDurationMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get winLimit => $composableBuilder(
    column: $table.winLimit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get streakAction => $composableBuilder(
    column: $table.streakAction,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get draftMode => $composableBuilder(
    column: $table.draftMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isRunning => $composableBuilder(
    column: $table.isRunning,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isOvertime => $composableBuilder(
    column: $table.isOvertime,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get secondsPlayed => $composableBuilder(
    column: $table.secondsPlayed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreRed => $composableBuilder(
    column: $table.scoreRed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get redStreak => $composableBuilder(
    column: $table.redStreak,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get whiteStreak => $composableBuilder(
    column: $table.whiteStreak,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableOrderingComposer get seasonId {
    final $$SeasonsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableOrderingComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionsTable> {
  $$SessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get sessionDate => $composableBuilder(
    column: $table.sessionDate,
    builder: (column) => column,
  );

  GeneratedColumn<String> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get playerCount => $composableBuilder(
    column: $table.playerCount,
    builder: (column) => column,
  );

  GeneratedColumn<int> get matchDurationMinutes => $composableBuilder(
    column: $table.matchDurationMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get winLimit =>
      $composableBuilder(column: $table.winLimit, builder: (column) => column);

  GeneratedColumn<String> get streakAction => $composableBuilder(
    column: $table.streakAction,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get draftMode =>
      $composableBuilder(column: $table.draftMode, builder: (column) => column);

  GeneratedColumn<bool> get isRunning =>
      $composableBuilder(column: $table.isRunning, builder: (column) => column);

  GeneratedColumn<bool> get isOvertime => $composableBuilder(
    column: $table.isOvertime,
    builder: (column) => column,
  );

  GeneratedColumn<int> get secondsPlayed => $composableBuilder(
    column: $table.secondsPlayed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scoreRed =>
      $composableBuilder(column: $table.scoreRed, builder: (column) => column);

  GeneratedColumn<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => column,
  );

  GeneratedColumn<int> get redStreak =>
      $composableBuilder(column: $table.redStreak, builder: (column) => column);

  GeneratedColumn<int> get whiteStreak => $composableBuilder(
    column: $table.whiteStreak,
    builder: (column) => column,
  );

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SeasonsTableAnnotationComposer get seasonId {
    final $$SeasonsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.seasonId,
      referencedTable: $db.seasons,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SeasonsTableAnnotationComposer(
            $db: $db,
            $table: $db.seasons,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionArrivalsRefs<T extends Object>(
    Expression<T> Function($$SessionArrivalsTableAnnotationComposer a) f,
  ) {
    final $$SessionArrivalsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionArrivals,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionArrivalsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionArrivals,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchesRefs<T extends Object>(
    Expression<T> Function($$MatchesTableAnnotationComposer a) f,
  ) {
    final $$MatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionPaymentsRefs<T extends Object>(
    Expression<T> Function($$SessionPaymentsTableAnnotationComposer a) f,
  ) {
    final $$SessionPaymentsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionPayments,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionPaymentsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionPayments,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionsTable,
          SessionRow,
          $$SessionsTableFilterComposer,
          $$SessionsTableOrderingComposer,
          $$SessionsTableAnnotationComposer,
          $$SessionsTableCreateCompanionBuilder,
          $$SessionsTableUpdateCompanionBuilder,
          (SessionRow, $$SessionsTableReferences),
          SessionRow,
          PrefetchHooks Function({
            bool groupId,
            bool seasonId,
            bool sessionArrivalsRefs,
            bool matchesRefs,
            bool sessionPaymentsRefs,
          })
        > {
  $$SessionsTableTableManager(_$AppDatabase db, $SessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String?> seasonId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> sessionDate = const Value.absent(),
                Value<String?> startedAt = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> playerCount = const Value.absent(),
                Value<int?> matchDurationMinutes = const Value.absent(),
                Value<int?> winLimit = const Value.absent(),
                Value<String?> streakAction = const Value.absent(),
                Value<bool?> draftMode = const Value.absent(),
                Value<bool?> isRunning = const Value.absent(),
                Value<bool?> isOvertime = const Value.absent(),
                Value<int?> secondsPlayed = const Value.absent(),
                Value<int?> scoreRed = const Value.absent(),
                Value<int?> scoreWhite = const Value.absent(),
                Value<int?> redStreak = const Value.absent(),
                Value<int?> whiteStreak = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion(
                id: id,
                groupId: groupId,
                seasonId: seasonId,
                title: title,
                sessionDate: sessionDate,
                startedAt: startedAt,
                status: status,
                playerCount: playerCount,
                matchDurationMinutes: matchDurationMinutes,
                winLimit: winLimit,
                streakAction: streakAction,
                draftMode: draftMode,
                isRunning: isRunning,
                isOvertime: isOvertime,
                secondsPlayed: secondsPlayed,
                scoreRed: scoreRed,
                scoreWhite: scoreWhite,
                redStreak: redStreak,
                whiteStreak: whiteStreak,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                Value<String?> seasonId = const Value.absent(),
                required String title,
                required String sessionDate,
                Value<String?> startedAt = const Value.absent(),
                Value<String?> status = const Value.absent(),
                Value<int?> playerCount = const Value.absent(),
                Value<int?> matchDurationMinutes = const Value.absent(),
                Value<int?> winLimit = const Value.absent(),
                Value<String?> streakAction = const Value.absent(),
                Value<bool?> draftMode = const Value.absent(),
                Value<bool?> isRunning = const Value.absent(),
                Value<bool?> isOvertime = const Value.absent(),
                Value<int?> secondsPlayed = const Value.absent(),
                Value<int?> scoreRed = const Value.absent(),
                Value<int?> scoreWhite = const Value.absent(),
                Value<int?> redStreak = const Value.absent(),
                Value<int?> whiteStreak = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionsCompanion.insert(
                id: id,
                groupId: groupId,
                seasonId: seasonId,
                title: title,
                sessionDate: sessionDate,
                startedAt: startedAt,
                status: status,
                playerCount: playerCount,
                matchDurationMinutes: matchDurationMinutes,
                winLimit: winLimit,
                streakAction: streakAction,
                draftMode: draftMode,
                isRunning: isRunning,
                isOvertime: isOvertime,
                secondsPlayed: secondsPlayed,
                scoreRed: scoreRed,
                scoreWhite: scoreWhite,
                redStreak: redStreak,
                whiteStreak: whiteStreak,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionsTable, SessionRow>(table),
                  $$SessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                groupId = false,
                seasonId = false,
                sessionArrivalsRefs = false,
                matchesRefs = false,
                sessionPaymentsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionArrivalsRefs) db.sessionArrivals,
                    if (matchesRefs) db.matches,
                    if (sessionPaymentsRefs) db.sessionPayments,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (groupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.groupId,
                                    referencedTable: $$SessionsTableReferences
                                        ._groupIdTable(db),
                                    referencedColumn: $$SessionsTableReferences
                                        ._groupIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (seasonId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.seasonId,
                                    referencedTable: $$SessionsTableReferences
                                        ._seasonIdTable(db),
                                    referencedColumn: $$SessionsTableReferences
                                        ._seasonIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionArrivalsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          SessionArrivalRow,
                          $SessionArrivalsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._sessionArrivalsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionArrivalsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (matchesRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          MatchRow,
                          $MatchesTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._matchesRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).matchesRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sessionPaymentsRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionRow,
                          $SessionsTable,
                          SessionPaymentRow,
                          $SessionPaymentsTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionsTableReferences
                              ._sessionPaymentsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$SessionsTableReferences(
                                db,
                                table,
                                p0,
                              ).sessionPaymentsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionsTable,
      SessionRow,
      $$SessionsTableFilterComposer,
      $$SessionsTableOrderingComposer,
      $$SessionsTableAnnotationComposer,
      $$SessionsTableCreateCompanionBuilder,
      $$SessionsTableUpdateCompanionBuilder,
      (SessionRow, $$SessionsTableReferences),
      SessionRow,
      PrefetchHooks Function({
        bool groupId,
        bool seasonId,
        bool sessionArrivalsRefs,
        bool matchesRefs,
        bool sessionPaymentsRefs,
      })
    >;
typedef $$SessionArrivalsTableCreateCompanionBuilder =
    SessionArrivalsCompanion Function({
      required String id,
      required String sessionId,
      required String playerId,
      Value<int> arrivalOrder,
      Value<bool> desistiu,
      Value<String?> team,
      Value<bool?> isGoalkeeper,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SessionArrivalsTableUpdateCompanionBuilder =
    SessionArrivalsCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> playerId,
      Value<int> arrivalOrder,
      Value<bool> desistiu,
      Value<String?> team,
      Value<bool?> isGoalkeeper,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$SessionArrivalsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SessionArrivalsTable,
          SessionArrivalRow
        > {
  $$SessionArrivalsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('session_arrivals__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PlayersTable _playerIdTable(_$AppDatabase db) =>
      db.players.createAlias('session_arrivals__player_id__players__id');

  $$PlayersTableProcessedTableManager get playerId {
    final $_column = $_itemColumn<String>('player_id')!;

    final manager = $$PlayersTableTableManager(
      $_db,
      $_db.players,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionArrivalsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionArrivalsTable> {
  $$SessionArrivalsTableFilterComposer({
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

  ColumnFilters<int> get arrivalOrder => $composableBuilder(
    column: $table.arrivalOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get desistiu => $composableBuilder(
    column: $table.desistiu,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableFilterComposer get playerId {
    final $$PlayersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableFilterComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionArrivalsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionArrivalsTable> {
  $$SessionArrivalsTableOrderingComposer({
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

  ColumnOrderings<int> get arrivalOrder => $composableBuilder(
    column: $table.arrivalOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get desistiu => $composableBuilder(
    column: $table.desistiu,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableOrderingComposer get playerId {
    final $$PlayersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableOrderingComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionArrivalsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionArrivalsTable> {
  $$SessionArrivalsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get arrivalOrder => $composableBuilder(
    column: $table.arrivalOrder,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get desistiu =>
      $composableBuilder(column: $table.desistiu, builder: (column) => column);

  GeneratedColumn<String> get team =>
      $composableBuilder(column: $table.team, builder: (column) => column);

  GeneratedColumn<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => column,
  );

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableAnnotationComposer get playerId {
    final $$PlayersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableAnnotationComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionArrivalsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionArrivalsTable,
          SessionArrivalRow,
          $$SessionArrivalsTableFilterComposer,
          $$SessionArrivalsTableOrderingComposer,
          $$SessionArrivalsTableAnnotationComposer,
          $$SessionArrivalsTableCreateCompanionBuilder,
          $$SessionArrivalsTableUpdateCompanionBuilder,
          (SessionArrivalRow, $$SessionArrivalsTableReferences),
          SessionArrivalRow,
          PrefetchHooks Function({bool sessionId, bool playerId})
        > {
  $$SessionArrivalsTableTableManager(
    _$AppDatabase db,
    $SessionArrivalsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionArrivalsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionArrivalsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionArrivalsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> playerId = const Value.absent(),
                Value<int> arrivalOrder = const Value.absent(),
                Value<bool> desistiu = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<bool?> isGoalkeeper = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionArrivalsCompanion(
                id: id,
                sessionId: sessionId,
                playerId: playerId,
                arrivalOrder: arrivalOrder,
                desistiu: desistiu,
                team: team,
                isGoalkeeper: isGoalkeeper,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String playerId,
                Value<int> arrivalOrder = const Value.absent(),
                Value<bool> desistiu = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<bool?> isGoalkeeper = const Value.absent(),
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SessionArrivalsCompanion.insert(
                id: id,
                sessionId: sessionId,
                playerId: playerId,
                arrivalOrder: arrivalOrder,
                desistiu: desistiu,
                team: team,
                isGoalkeeper: isGoalkeeper,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionArrivalsTable, SessionArrivalRow>(table),
                  $$SessionArrivalsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false, playerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable:
                                    $$SessionArrivalsTableReferences
                                        ._sessionIdTable(db),
                                referencedColumn:
                                    $$SessionArrivalsTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }
                    if (playerId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playerId,
                                referencedTable:
                                    $$SessionArrivalsTableReferences
                                        ._playerIdTable(db),
                                referencedColumn:
                                    $$SessionArrivalsTableReferences
                                        ._playerIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionArrivalsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionArrivalsTable,
      SessionArrivalRow,
      $$SessionArrivalsTableFilterComposer,
      $$SessionArrivalsTableOrderingComposer,
      $$SessionArrivalsTableAnnotationComposer,
      $$SessionArrivalsTableCreateCompanionBuilder,
      $$SessionArrivalsTableUpdateCompanionBuilder,
      (SessionArrivalRow, $$SessionArrivalsTableReferences),
      SessionArrivalRow,
      PrefetchHooks Function({bool sessionId, bool playerId})
    >;
typedef $$MatchesTableCreateCompanionBuilder =
    MatchesCompanion Function({
      required String id,
      required String sessionId,
      required String groupId,
      required String playedAt,
      Value<int?> durationSeconds,
      Value<int> scoreRed,
      Value<int> scoreWhite,
      Value<String?> extras,
      Value<int> rowid,
    });
typedef $$MatchesTableUpdateCompanionBuilder =
    MatchesCompanion Function({
      Value<String> id,
      Value<String> sessionId,
      Value<String> groupId,
      Value<String> playedAt,
      Value<int?> durationSeconds,
      Value<int> scoreRed,
      Value<int> scoreWhite,
      Value<String?> extras,
      Value<int> rowid,
    });

final class $$MatchesTableReferences
    extends BaseReferences<_$AppDatabase, $MatchesTable, MatchRow> {
  $$MatchesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('matches__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $GroupsTable _groupIdTable(_$AppDatabase db) =>
      db.groups.createAlias('matches__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$MatchLineupsTable, List<MatchLineupRow>>
  _matchLineupsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.matchLineups,
    aliasName: 'matches__id__match_lineups__match_id',
  );

  $$MatchLineupsTableProcessedTableManager get matchLineupsRefs {
    final manager = $$MatchLineupsTableTableManager(
      $_db,
      $_db.matchLineups,
    ).filter((f) => f.matchId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchLineupsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$MatchEventsTable, List<MatchEventRow>>
  _matchEventsRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.matchEvents,
    aliasName: 'matches__id__match_events__match_id',
  );

  $$MatchEventsTableProcessedTableManager get matchEventsRefs {
    final manager = $$MatchEventsTableTableManager(
      $_db,
      $_db.matchEvents,
    ).filter((f) => f.matchId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_matchEventsRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$MatchesTableFilterComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableFilterComposer({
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

  ColumnFilters<String> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreRed => $composableBuilder(
    column: $table.scoreRed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get extras => $composableBuilder(
    column: $table.extras,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> matchLineupsRefs(
    Expression<bool> Function($$MatchLineupsTableFilterComposer f) f,
  ) {
    final $$MatchLineupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchLineups,
      getReferencedColumn: (t) => t.matchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchLineupsTableFilterComposer(
            $db: $db,
            $table: $db.matchLineups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> matchEventsRefs(
    Expression<bool> Function($$MatchEventsTableFilterComposer f) f,
  ) {
    final $$MatchEventsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchEvents,
      getReferencedColumn: (t) => t.matchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchEventsTableFilterComposer(
            $db: $db,
            $table: $db.matchEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MatchesTableOrderingComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableOrderingComposer({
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

  ColumnOrderings<String> get playedAt => $composableBuilder(
    column: $table.playedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreRed => $composableBuilder(
    column: $table.scoreRed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get extras => $composableBuilder(
    column: $table.extras,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchesTableAnnotationComposer
    extends Composer<_$AppDatabase, $MatchesTable> {
  $$MatchesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get playedAt =>
      $composableBuilder(column: $table.playedAt, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scoreRed =>
      $composableBuilder(column: $table.scoreRed, builder: (column) => column);

  GeneratedColumn<int> get scoreWhite => $composableBuilder(
    column: $table.scoreWhite,
    builder: (column) => column,
  );

  GeneratedColumn<String> get extras =>
      $composableBuilder(column: $table.extras, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> matchLineupsRefs<T extends Object>(
    Expression<T> Function($$MatchLineupsTableAnnotationComposer a) f,
  ) {
    final $$MatchLineupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchLineups,
      getReferencedColumn: (t) => t.matchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchLineupsTableAnnotationComposer(
            $db: $db,
            $table: $db.matchLineups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> matchEventsRefs<T extends Object>(
    Expression<T> Function($$MatchEventsTableAnnotationComposer a) f,
  ) {
    final $$MatchEventsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.matchEvents,
      getReferencedColumn: (t) => t.matchId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchEventsTableAnnotationComposer(
            $db: $db,
            $table: $db.matchEvents,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$MatchesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MatchesTable,
          MatchRow,
          $$MatchesTableFilterComposer,
          $$MatchesTableOrderingComposer,
          $$MatchesTableAnnotationComposer,
          $$MatchesTableCreateCompanionBuilder,
          $$MatchesTableUpdateCompanionBuilder,
          (MatchRow, $$MatchesTableReferences),
          MatchRow,
          PrefetchHooks Function({
            bool sessionId,
            bool groupId,
            bool matchLineupsRefs,
            bool matchEventsRefs,
          })
        > {
  $$MatchesTableTableManager(_$AppDatabase db, $MatchesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MatchesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MatchesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MatchesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> playedAt = const Value.absent(),
                Value<int?> durationSeconds = const Value.absent(),
                Value<int> scoreRed = const Value.absent(),
                Value<int> scoreWhite = const Value.absent(),
                Value<String?> extras = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchesCompanion(
                id: id,
                sessionId: sessionId,
                groupId: groupId,
                playedAt: playedAt,
                durationSeconds: durationSeconds,
                scoreRed: scoreRed,
                scoreWhite: scoreWhite,
                extras: extras,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String groupId,
                required String playedAt,
                Value<int?> durationSeconds = const Value.absent(),
                Value<int> scoreRed = const Value.absent(),
                Value<int> scoreWhite = const Value.absent(),
                Value<String?> extras = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchesCompanion.insert(
                id: id,
                sessionId: sessionId,
                groupId: groupId,
                playedAt: playedAt,
                durationSeconds: durationSeconds,
                scoreRed: scoreRed,
                scoreWhite: scoreWhite,
                extras: extras,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MatchesTable, MatchRow>(table),
                  $$MatchesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionId = false,
                groupId = false,
                matchLineupsRefs = false,
                matchEventsRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (matchLineupsRefs) db.matchLineups,
                    if (matchEventsRefs) db.matchEvents,
                  ],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (sessionId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.sessionId,
                                    referencedTable: $$MatchesTableReferences
                                        ._sessionIdTable(db),
                                    referencedColumn: $$MatchesTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }
                        if (groupId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.groupId,
                                    referencedTable: $$MatchesTableReferences
                                        ._groupIdTable(db),
                                    referencedColumn: $$MatchesTableReferences
                                        ._groupIdTable(db)
                                        .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (matchLineupsRefs)
                        await $_getPrefetchedDataByColumns<
                          MatchRow,
                          $MatchesTable,
                          MatchLineupRow,
                          $MatchLineupsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MatchesTableReferences
                              ._matchLineupsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).matchLineupsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'match_id',
                          typedResults: items,
                        ),
                      if (matchEventsRefs)
                        await $_getPrefetchedDataByColumns<
                          MatchRow,
                          $MatchesTable,
                          MatchEventRow,
                          $MatchEventsTable
                        >(
                          currentTable: table,
                          referencedTable: $$MatchesTableReferences
                              ._matchEventsRefsTable(db),
                          managerFromTypedResult: (p0) =>
                              $$MatchesTableReferences(
                                db,
                                table,
                                p0,
                              ).matchEventsRefs,
                          currentColumn: 'id',
                          referencedColumn: 'match_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$MatchesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MatchesTable,
      MatchRow,
      $$MatchesTableFilterComposer,
      $$MatchesTableOrderingComposer,
      $$MatchesTableAnnotationComposer,
      $$MatchesTableCreateCompanionBuilder,
      $$MatchesTableUpdateCompanionBuilder,
      (MatchRow, $$MatchesTableReferences),
      MatchRow,
      PrefetchHooks Function({
        bool sessionId,
        bool groupId,
        bool matchLineupsRefs,
        bool matchEventsRefs,
      })
    >;
typedef $$MatchLineupsTableCreateCompanionBuilder =
    MatchLineupsCompanion Function({
      required String id,
      required String matchId,
      required String playerId,
      required String team,
      Value<bool?> isGoalkeeper,
      Value<double?> ratingSnapshot,
      Value<int?> totalGamesSnapshot,
      Value<int> rowid,
    });
typedef $$MatchLineupsTableUpdateCompanionBuilder =
    MatchLineupsCompanion Function({
      Value<String> id,
      Value<String> matchId,
      Value<String> playerId,
      Value<String> team,
      Value<bool?> isGoalkeeper,
      Value<double?> ratingSnapshot,
      Value<int?> totalGamesSnapshot,
      Value<int> rowid,
    });

final class $$MatchLineupsTableReferences
    extends BaseReferences<_$AppDatabase, $MatchLineupsTable, MatchLineupRow> {
  $$MatchLineupsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MatchesTable _matchIdTable(_$AppDatabase db) =>
      db.matches.createAlias('match_lineups__match_id__matches__id');

  $$MatchesTableProcessedTableManager get matchId {
    final $_column = $_itemColumn<String>('match_id')!;

    final manager = $$MatchesTableTableManager(
      $_db,
      $_db.matches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_matchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PlayersTable _playerIdTable(_$AppDatabase db) =>
      db.players.createAlias('match_lineups__player_id__players__id');

  $$PlayersTableProcessedTableManager get playerId {
    final $_column = $_itemColumn<String>('player_id')!;

    final manager = $$PlayersTableTableManager(
      $_db,
      $_db.players,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MatchLineupsTableFilterComposer
    extends Composer<_$AppDatabase, $MatchLineupsTable> {
  $$MatchLineupsTableFilterComposer({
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

  ColumnFilters<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get ratingSnapshot => $composableBuilder(
    column: $table.ratingSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get totalGamesSnapshot => $composableBuilder(
    column: $table.totalGamesSnapshot,
    builder: (column) => ColumnFilters(column),
  );

  $$MatchesTableFilterComposer get matchId {
    final $$MatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableFilterComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableFilterComposer get playerId {
    final $$PlayersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableFilterComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchLineupsTableOrderingComposer
    extends Composer<_$AppDatabase, $MatchLineupsTable> {
  $$MatchLineupsTableOrderingComposer({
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

  ColumnOrderings<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get ratingSnapshot => $composableBuilder(
    column: $table.ratingSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get totalGamesSnapshot => $composableBuilder(
    column: $table.totalGamesSnapshot,
    builder: (column) => ColumnOrderings(column),
  );

  $$MatchesTableOrderingComposer get matchId {
    final $$MatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableOrderingComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableOrderingComposer get playerId {
    final $$PlayersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableOrderingComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchLineupsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MatchLineupsTable> {
  $$MatchLineupsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get team =>
      $composableBuilder(column: $table.team, builder: (column) => column);

  GeneratedColumn<bool> get isGoalkeeper => $composableBuilder(
    column: $table.isGoalkeeper,
    builder: (column) => column,
  );

  GeneratedColumn<double> get ratingSnapshot => $composableBuilder(
    column: $table.ratingSnapshot,
    builder: (column) => column,
  );

  GeneratedColumn<int> get totalGamesSnapshot => $composableBuilder(
    column: $table.totalGamesSnapshot,
    builder: (column) => column,
  );

  $$MatchesTableAnnotationComposer get matchId {
    final $$MatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableAnnotationComposer get playerId {
    final $$PlayersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableAnnotationComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchLineupsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MatchLineupsTable,
          MatchLineupRow,
          $$MatchLineupsTableFilterComposer,
          $$MatchLineupsTableOrderingComposer,
          $$MatchLineupsTableAnnotationComposer,
          $$MatchLineupsTableCreateCompanionBuilder,
          $$MatchLineupsTableUpdateCompanionBuilder,
          (MatchLineupRow, $$MatchLineupsTableReferences),
          MatchLineupRow,
          PrefetchHooks Function({bool matchId, bool playerId})
        > {
  $$MatchLineupsTableTableManager(_$AppDatabase db, $MatchLineupsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MatchLineupsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MatchLineupsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MatchLineupsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> matchId = const Value.absent(),
                Value<String> playerId = const Value.absent(),
                Value<String> team = const Value.absent(),
                Value<bool?> isGoalkeeper = const Value.absent(),
                Value<double?> ratingSnapshot = const Value.absent(),
                Value<int?> totalGamesSnapshot = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchLineupsCompanion(
                id: id,
                matchId: matchId,
                playerId: playerId,
                team: team,
                isGoalkeeper: isGoalkeeper,
                ratingSnapshot: ratingSnapshot,
                totalGamesSnapshot: totalGamesSnapshot,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String matchId,
                required String playerId,
                required String team,
                Value<bool?> isGoalkeeper = const Value.absent(),
                Value<double?> ratingSnapshot = const Value.absent(),
                Value<int?> totalGamesSnapshot = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchLineupsCompanion.insert(
                id: id,
                matchId: matchId,
                playerId: playerId,
                team: team,
                isGoalkeeper: isGoalkeeper,
                ratingSnapshot: ratingSnapshot,
                totalGamesSnapshot: totalGamesSnapshot,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MatchLineupsTable, MatchLineupRow>(table),
                  $$MatchLineupsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({matchId = false, playerId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (matchId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.matchId,
                                referencedTable: $$MatchLineupsTableReferences
                                    ._matchIdTable(db),
                                referencedColumn: $$MatchLineupsTableReferences
                                    ._matchIdTable(db)
                                    .id,
                              )
                              as T;
                    }
                    if (playerId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.playerId,
                                referencedTable: $$MatchLineupsTableReferences
                                    ._playerIdTable(db),
                                referencedColumn: $$MatchLineupsTableReferences
                                    ._playerIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$MatchLineupsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MatchLineupsTable,
      MatchLineupRow,
      $$MatchLineupsTableFilterComposer,
      $$MatchLineupsTableOrderingComposer,
      $$MatchLineupsTableAnnotationComposer,
      $$MatchLineupsTableCreateCompanionBuilder,
      $$MatchLineupsTableUpdateCompanionBuilder,
      (MatchLineupRow, $$MatchLineupsTableReferences),
      MatchLineupRow,
      PrefetchHooks Function({bool matchId, bool playerId})
    >;
typedef $$MatchEventsTableCreateCompanionBuilder =
    MatchEventsCompanion Function({
      required String id,
      required String matchId,
      required String eventType,
      required String playerId,
      Value<String?> assistPlayerId,
      Value<String?> team,
      Value<String?> eventTime,
      Value<int> rowid,
    });
typedef $$MatchEventsTableUpdateCompanionBuilder =
    MatchEventsCompanion Function({
      Value<String> id,
      Value<String> matchId,
      Value<String> eventType,
      Value<String> playerId,
      Value<String?> assistPlayerId,
      Value<String?> team,
      Value<String?> eventTime,
      Value<int> rowid,
    });

final class $$MatchEventsTableReferences
    extends BaseReferences<_$AppDatabase, $MatchEventsTable, MatchEventRow> {
  $$MatchEventsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $MatchesTable _matchIdTable(_$AppDatabase db) =>
      db.matches.createAlias('match_events__match_id__matches__id');

  $$MatchesTableProcessedTableManager get matchId {
    final $_column = $_itemColumn<String>('match_id')!;

    final manager = $$MatchesTableTableManager(
      $_db,
      $_db.matches,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_matchIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PlayersTable _playerIdTable(_$AppDatabase db) =>
      db.players.createAlias('match_events__player_id__players__id');

  $$PlayersTableProcessedTableManager get playerId {
    final $_column = $_itemColumn<String>('player_id')!;

    final manager = $$PlayersTableTableManager(
      $_db,
      $_db.players,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_playerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $PlayersTable _assistPlayerIdTable(_$AppDatabase db) =>
      db.players.createAlias('match_events__assist_player_id__players__id');

  $$PlayersTableProcessedTableManager? get assistPlayerId {
    final $_column = $_itemColumn<String>('assist_player_id');
    if ($_column == null) return null;
    final manager = $$PlayersTableTableManager(
      $_db,
      $_db.players,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_assistPlayerIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$MatchEventsTableFilterComposer
    extends Composer<_$AppDatabase, $MatchEventsTable> {
  $$MatchEventsTableFilterComposer({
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

  ColumnFilters<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get eventTime => $composableBuilder(
    column: $table.eventTime,
    builder: (column) => ColumnFilters(column),
  );

  $$MatchesTableFilterComposer get matchId {
    final $$MatchesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableFilterComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableFilterComposer get playerId {
    final $$PlayersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableFilterComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableFilterComposer get assistPlayerId {
    final $$PlayersTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.assistPlayerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableFilterComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchEventsTableOrderingComposer
    extends Composer<_$AppDatabase, $MatchEventsTable> {
  $$MatchEventsTableOrderingComposer({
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

  ColumnOrderings<String> get eventType => $composableBuilder(
    column: $table.eventType,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get team => $composableBuilder(
    column: $table.team,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get eventTime => $composableBuilder(
    column: $table.eventTime,
    builder: (column) => ColumnOrderings(column),
  );

  $$MatchesTableOrderingComposer get matchId {
    final $$MatchesTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableOrderingComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableOrderingComposer get playerId {
    final $$PlayersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableOrderingComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableOrderingComposer get assistPlayerId {
    final $$PlayersTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.assistPlayerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableOrderingComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchEventsTableAnnotationComposer
    extends Composer<_$AppDatabase, $MatchEventsTable> {
  $$MatchEventsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get eventType =>
      $composableBuilder(column: $table.eventType, builder: (column) => column);

  GeneratedColumn<String> get team =>
      $composableBuilder(column: $table.team, builder: (column) => column);

  GeneratedColumn<String> get eventTime =>
      $composableBuilder(column: $table.eventTime, builder: (column) => column);

  $$MatchesTableAnnotationComposer get matchId {
    final $$MatchesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.matchId,
      referencedTable: $db.matches,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$MatchesTableAnnotationComposer(
            $db: $db,
            $table: $db.matches,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableAnnotationComposer get playerId {
    final $$PlayersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.playerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableAnnotationComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$PlayersTableAnnotationComposer get assistPlayerId {
    final $$PlayersTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.assistPlayerId,
      referencedTable: $db.players,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$PlayersTableAnnotationComposer(
            $db: $db,
            $table: $db.players,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$MatchEventsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MatchEventsTable,
          MatchEventRow,
          $$MatchEventsTableFilterComposer,
          $$MatchEventsTableOrderingComposer,
          $$MatchEventsTableAnnotationComposer,
          $$MatchEventsTableCreateCompanionBuilder,
          $$MatchEventsTableUpdateCompanionBuilder,
          (MatchEventRow, $$MatchEventsTableReferences),
          MatchEventRow,
          PrefetchHooks Function({
            bool matchId,
            bool playerId,
            bool assistPlayerId,
          })
        > {
  $$MatchEventsTableTableManager(_$AppDatabase db, $MatchEventsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$MatchEventsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$MatchEventsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MatchEventsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> matchId = const Value.absent(),
                Value<String> eventType = const Value.absent(),
                Value<String> playerId = const Value.absent(),
                Value<String?> assistPlayerId = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<String?> eventTime = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchEventsCompanion(
                id: id,
                matchId: matchId,
                eventType: eventType,
                playerId: playerId,
                assistPlayerId: assistPlayerId,
                team: team,
                eventTime: eventTime,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String matchId,
                required String eventType,
                required String playerId,
                Value<String?> assistPlayerId = const Value.absent(),
                Value<String?> team = const Value.absent(),
                Value<String?> eventTime = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MatchEventsCompanion.insert(
                id: id,
                matchId: matchId,
                eventType: eventType,
                playerId: playerId,
                assistPlayerId: assistPlayerId,
                team: team,
                eventTime: eventTime,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MatchEventsTable, MatchEventRow>(table),
                  $$MatchEventsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({matchId = false, playerId = false, assistPlayerId = false}) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [],
                  addJoins:
                      <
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
                          dynamic
                        >
                      >(state) {
                        if (matchId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.matchId,
                                    referencedTable:
                                        $$MatchEventsTableReferences
                                            ._matchIdTable(db),
                                    referencedColumn:
                                        $$MatchEventsTableReferences
                                            ._matchIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (playerId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.playerId,
                                    referencedTable:
                                        $$MatchEventsTableReferences
                                            ._playerIdTable(db),
                                    referencedColumn:
                                        $$MatchEventsTableReferences
                                            ._playerIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }
                        if (assistPlayerId) {
                          state =
                              state.withJoin(
                                    currentTable: table,
                                    currentColumn: table.assistPlayerId,
                                    referencedTable:
                                        $$MatchEventsTableReferences
                                            ._assistPlayerIdTable(db),
                                    referencedColumn:
                                        $$MatchEventsTableReferences
                                            ._assistPlayerIdTable(db)
                                            .id,
                                  )
                                  as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [];
                  },
                );
              },
        ),
      );
}

typedef $$MatchEventsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MatchEventsTable,
      MatchEventRow,
      $$MatchEventsTableFilterComposer,
      $$MatchEventsTableOrderingComposer,
      $$MatchEventsTableAnnotationComposer,
      $$MatchEventsTableCreateCompanionBuilder,
      $$MatchEventsTableUpdateCompanionBuilder,
      (MatchEventRow, $$MatchEventsTableReferences),
      MatchEventRow,
      PrefetchHooks Function({bool matchId, bool playerId, bool assistPlayerId})
    >;
typedef $$CustomBadgesTableCreateCompanionBuilder =
    CustomBadgesCompanion Function({
      required String id,
      required String groupId,
      required String title,
      Value<String> desc,
      required String icon,
      Value<String?> createdAt,
      Value<int> sortOrder,
      Value<int> rowid,
    });
typedef $$CustomBadgesTableUpdateCompanionBuilder =
    CustomBadgesCompanion Function({
      Value<String> id,
      Value<String> groupId,
      Value<String> title,
      Value<String> desc,
      Value<String> icon,
      Value<String?> createdAt,
      Value<int> sortOrder,
      Value<int> rowid,
    });

final class $$CustomBadgesTableReferences
    extends BaseReferences<_$AppDatabase, $CustomBadgesTable, CustomBadgeRow> {
  $$CustomBadgesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $GroupsTable _groupIdTable(_$AppDatabase db) =>
      db.groups.createAlias('custom_badges__group_id__groups__id');

  $$GroupsTableProcessedTableManager get groupId {
    final $_column = $_itemColumn<String>('group_id')!;

    final manager = $$GroupsTableTableManager(
      $_db,
      $_db.groups,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_groupIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$CustomBadgesTableFilterComposer
    extends Composer<_$AppDatabase, $CustomBadgesTable> {
  $$CustomBadgesTableFilterComposer({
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

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get desc => $composableBuilder(
    column: $table.desc,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnFilters(column),
  );

  $$GroupsTableFilterComposer get groupId {
    final $$GroupsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableFilterComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomBadgesTableOrderingComposer
    extends Composer<_$AppDatabase, $CustomBadgesTable> {
  $$CustomBadgesTableOrderingComposer({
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

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get desc => $composableBuilder(
    column: $table.desc,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get icon => $composableBuilder(
    column: $table.icon,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sortOrder => $composableBuilder(
    column: $table.sortOrder,
    builder: (column) => ColumnOrderings(column),
  );

  $$GroupsTableOrderingComposer get groupId {
    final $$GroupsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableOrderingComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomBadgesTableAnnotationComposer
    extends Composer<_$AppDatabase, $CustomBadgesTable> {
  $$CustomBadgesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title =>
      $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get desc =>
      $composableBuilder(column: $table.desc, builder: (column) => column);

  GeneratedColumn<String> get icon =>
      $composableBuilder(column: $table.icon, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get sortOrder =>
      $composableBuilder(column: $table.sortOrder, builder: (column) => column);

  $$GroupsTableAnnotationComposer get groupId {
    final $$GroupsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.groupId,
      referencedTable: $db.groups,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GroupsTableAnnotationComposer(
            $db: $db,
            $table: $db.groups,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$CustomBadgesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CustomBadgesTable,
          CustomBadgeRow,
          $$CustomBadgesTableFilterComposer,
          $$CustomBadgesTableOrderingComposer,
          $$CustomBadgesTableAnnotationComposer,
          $$CustomBadgesTableCreateCompanionBuilder,
          $$CustomBadgesTableUpdateCompanionBuilder,
          (CustomBadgeRow, $$CustomBadgesTableReferences),
          CustomBadgeRow,
          PrefetchHooks Function({bool groupId})
        > {
  $$CustomBadgesTableTableManager(_$AppDatabase db, $CustomBadgesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomBadgesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomBadgesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomBadgesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> groupId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> desc = const Value.absent(),
                Value<String> icon = const Value.absent(),
                Value<String?> createdAt = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomBadgesCompanion(
                id: id,
                groupId: groupId,
                title: title,
                desc: desc,
                icon: icon,
                createdAt: createdAt,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String groupId,
                required String title,
                Value<String> desc = const Value.absent(),
                required String icon,
                Value<String?> createdAt = const Value.absent(),
                Value<int> sortOrder = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CustomBadgesCompanion.insert(
                id: id,
                groupId: groupId,
                title: title,
                desc: desc,
                icon: icon,
                createdAt: createdAt,
                sortOrder: sortOrder,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CustomBadgesTable, CustomBadgeRow>(table),
                  $$CustomBadgesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({groupId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (groupId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.groupId,
                                referencedTable: $$CustomBadgesTableReferences
                                    ._groupIdTable(db),
                                referencedColumn: $$CustomBadgesTableReferences
                                    ._groupIdTable(db)
                                    .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$CustomBadgesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CustomBadgesTable,
      CustomBadgeRow,
      $$CustomBadgesTableFilterComposer,
      $$CustomBadgesTableOrderingComposer,
      $$CustomBadgesTableAnnotationComposer,
      $$CustomBadgesTableCreateCompanionBuilder,
      $$CustomBadgesTableUpdateCompanionBuilder,
      (CustomBadgeRow, $$CustomBadgesTableReferences),
      CustomBadgeRow,
      PrefetchHooks Function({bool groupId})
    >;
typedef $$PlayerPhotosTableCreateCompanionBuilder =
    PlayerPhotosCompanion Function({
      required String id,
      required Uint8List bytes,
      required String createdAt,
      Value<int> rowid,
    });
typedef $$PlayerPhotosTableUpdateCompanionBuilder =
    PlayerPhotosCompanion Function({
      Value<String> id,
      Value<Uint8List> bytes,
      Value<String> createdAt,
      Value<int> rowid,
    });

class $$PlayerPhotosTableFilterComposer
    extends Composer<_$AppDatabase, $PlayerPhotosTable> {
  $$PlayerPhotosTableFilterComposer({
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

  ColumnFilters<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PlayerPhotosTableOrderingComposer
    extends Composer<_$AppDatabase, $PlayerPhotosTable> {
  $$PlayerPhotosTableOrderingComposer({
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

  ColumnOrderings<Uint8List> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PlayerPhotosTableAnnotationComposer
    extends Composer<_$AppDatabase, $PlayerPhotosTable> {
  $$PlayerPhotosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<Uint8List> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);
}

class $$PlayerPhotosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayerPhotosTable,
          PlayerPhotoRow,
          $$PlayerPhotosTableFilterComposer,
          $$PlayerPhotosTableOrderingComposer,
          $$PlayerPhotosTableAnnotationComposer,
          $$PlayerPhotosTableCreateCompanionBuilder,
          $$PlayerPhotosTableUpdateCompanionBuilder,
          (
            PlayerPhotoRow,
            BaseReferences<_$AppDatabase, $PlayerPhotosTable, PlayerPhotoRow>,
          ),
          PlayerPhotoRow,
          PrefetchHooks Function()
        > {
  $$PlayerPhotosTableTableManager(_$AppDatabase db, $PlayerPhotosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PlayerPhotosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PlayerPhotosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayerPhotosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<Uint8List> bytes = const Value.absent(),
                Value<String> createdAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlayerPhotosCompanion(
                id: id,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required Uint8List bytes,
                required String createdAt,
                Value<int> rowid = const Value.absent(),
              }) => PlayerPhotosCompanion.insert(
                id: id,
                bytes: bytes,
                createdAt: createdAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlayerPhotosTable, PlayerPhotoRow>(table),
                  BaseReferences<
                    _$AppDatabase,
                    $PlayerPhotosTable,
                    PlayerPhotoRow
                  >(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PlayerPhotosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayerPhotosTable,
      PlayerPhotoRow,
      $$PlayerPhotosTableFilterComposer,
      $$PlayerPhotosTableOrderingComposer,
      $$PlayerPhotosTableAnnotationComposer,
      $$PlayerPhotosTableCreateCompanionBuilder,
      $$PlayerPhotosTableUpdateCompanionBuilder,
      (
        PlayerPhotoRow,
        BaseReferences<_$AppDatabase, $PlayerPhotosTable, PlayerPhotoRow>,
      ),
      PlayerPhotoRow,
      PrefetchHooks Function()
    >;
typedef $$SessionPaymentsTableCreateCompanionBuilder =
    SessionPaymentsCompanion Function({
      required String sessionId,
      required String dataJson,
      required String updatedAt,
      Value<int> rowid,
    });
typedef $$SessionPaymentsTableUpdateCompanionBuilder =
    SessionPaymentsCompanion Function({
      Value<String> sessionId,
      Value<String> dataJson,
      Value<String> updatedAt,
      Value<int> rowid,
    });

final class $$SessionPaymentsTableReferences
    extends
        BaseReferences<
          _$AppDatabase,
          $SessionPaymentsTable,
          SessionPaymentRow
        > {
  $$SessionPaymentsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.sessions.createAlias('session_payments__session_id__sessions__id');

  $$SessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionsTableTableManager(
      $_db,
      $_db.sessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionPaymentsTableFilterComposer
    extends Composer<_$AppDatabase, $SessionPaymentsTable> {
  $$SessionPaymentsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dataJson => $composableBuilder(
    column: $table.dataJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionsTableFilterComposer get sessionId {
    final $$SessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableFilterComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionPaymentsTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionPaymentsTable> {
  $$SessionPaymentsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dataJson => $composableBuilder(
    column: $table.dataJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionsTableOrderingComposer get sessionId {
    final $$SessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableOrderingComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionPaymentsTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionPaymentsTable> {
  $$SessionPaymentsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dataJson =>
      $composableBuilder(column: $table.dataJson, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$SessionsTableAnnotationComposer get sessionId {
    final $$SessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessions,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.sessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionPaymentsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionPaymentsTable,
          SessionPaymentRow,
          $$SessionPaymentsTableFilterComposer,
          $$SessionPaymentsTableOrderingComposer,
          $$SessionPaymentsTableAnnotationComposer,
          $$SessionPaymentsTableCreateCompanionBuilder,
          $$SessionPaymentsTableUpdateCompanionBuilder,
          (SessionPaymentRow, $$SessionPaymentsTableReferences),
          SessionPaymentRow,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionPaymentsTableTableManager(
    _$AppDatabase db,
    $SessionPaymentsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SessionPaymentsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SessionPaymentsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionPaymentsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> dataJson = const Value.absent(),
                Value<String> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionPaymentsCompanion(
                sessionId: sessionId,
                dataJson: dataJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String dataJson,
                required String updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SessionPaymentsCompanion.insert(
                sessionId: sessionId,
                dataJson: dataJson,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionPaymentsTable, SessionPaymentRow>(table),
                  $$SessionPaymentsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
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
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state =
                          state.withJoin(
                                currentTable: table,
                                currentColumn: table.sessionId,
                                referencedTable:
                                    $$SessionPaymentsTableReferences
                                        ._sessionIdTable(db),
                                referencedColumn:
                                    $$SessionPaymentsTableReferences
                                        ._sessionIdTable(db)
                                        .id,
                              )
                              as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionPaymentsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionPaymentsTable,
      SessionPaymentRow,
      $$SessionPaymentsTableFilterComposer,
      $$SessionPaymentsTableOrderingComposer,
      $$SessionPaymentsTableAnnotationComposer,
      $$SessionPaymentsTableCreateCompanionBuilder,
      $$SessionPaymentsTableUpdateCompanionBuilder,
      (SessionPaymentRow, $$SessionPaymentsTableReferences),
      SessionPaymentRow,
      PrefetchHooks Function({bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GroupsTableTableManager get groups =>
      $$GroupsTableTableManager(_db, _db.groups);
  $$PlayersTableTableManager get players =>
      $$PlayersTableTableManager(_db, _db.players);
  $$GroupMembersTableTableManager get groupMembers =>
      $$GroupMembersTableTableManager(_db, _db.groupMembers);
  $$SeasonsTableTableManager get seasons =>
      $$SeasonsTableTableManager(_db, _db.seasons);
  $$SessionsTableTableManager get sessions =>
      $$SessionsTableTableManager(_db, _db.sessions);
  $$SessionArrivalsTableTableManager get sessionArrivals =>
      $$SessionArrivalsTableTableManager(_db, _db.sessionArrivals);
  $$MatchesTableTableManager get matches =>
      $$MatchesTableTableManager(_db, _db.matches);
  $$MatchLineupsTableTableManager get matchLineups =>
      $$MatchLineupsTableTableManager(_db, _db.matchLineups);
  $$MatchEventsTableTableManager get matchEvents =>
      $$MatchEventsTableTableManager(_db, _db.matchEvents);
  $$CustomBadgesTableTableManager get customBadges =>
      $$CustomBadgesTableTableManager(_db, _db.customBadges);
  $$PlayerPhotosTableTableManager get playerPhotos =>
      $$PlayerPhotosTableTableManager(_db, _db.playerPhotos);
  $$SessionPaymentsTableTableManager get sessionPayments =>
      $$SessionPaymentsTableTableManager(_db, _db.sessionPayments);
}
