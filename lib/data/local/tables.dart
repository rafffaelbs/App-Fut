import 'package:drift/drift.dart';

/// Tabela local `groups` (espelho do Supabase, sem FKs para `auth.users`).
@DataClassName('GroupRow')
class Groups extends Table {
  @override
  String get tableName => 'groups';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get syncCode => text().nullable()();
  TextColumn get createdAt => text()();
  BoolColumn get requireGk => boolean().withDefault(const Constant(false))();
  BoolColumn get showTacticalPitch =>
      boolean().withDefault(const Constant(true))();
  TextColumn get creatorId => text().nullable()();
  TextColumn get inviteCode => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `players` (espelho do Supabase; campos jsonb guardados como TEXT JSON).
@DataClassName('PlayerRow')
class Players extends Table {
  @override
  String get tableName => 'players';

  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text().nullable()();
  RealColumn get rating => real().withDefault(const Constant(6.5))();
  IntColumn get totalGames => integer().withDefault(const Constant(0))();
  IntColumn get games => integer().nullable()();
  IntColumn get wins => integer().nullable()();
  IntColumn get draws => integer().nullable()();
  IntColumn get losses => integer().nullable()();
  IntColumn get goals => integer().nullable()();
  IntColumn get assists => integer().nullable()();
  IntColumn get yellowCards => integer().nullable()();
  IntColumn get redCards => integer().nullable()();
  IntColumn get ownGoals => integer().nullable()();
  IntColumn get cleanSheets => integer().nullable()();
  IntColumn get hatTricks => integer().nullable()();
  IntColumn get totalTeamGoals => integer().nullable()();
  IntColumn get biggestWinMargin => integer().nullable()();
  TextColumn get biggestWinScore => text().nullable()();
  IntColumn get biggestLossMargin => integer().nullable()();
  TextColumn get biggestLossScore => text().nullable()();
  IntColumn get currentUnbeaten => integer().nullable()();
  IntColumn get maxUnbeaten => integer().nullable()();
  TextColumn get advancedStats => text().nullable()();
  TextColumn get manualBadges => text().nullable()();
  TextColumn get createdAt => text()();
  TextColumn get creatorId => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get goalSoundUrl => text().nullable()();
  TextColumn get nameEffect => text().nullable()();
  BoolColumn get monthlyHighlight =>
      boolean().withDefault(const Constant(false))();
  IntColumn get communityPac => integer().nullable()();
  IntColumn get communitySho => integer().nullable()();
  IntColumn get communityPas => integer().nullable()();
  IntColumn get communityDri => integer().nullable()();
  IntColumn get communityDef => integer().nullable()();
  IntColumn get communityPhy => integer().nullable()();
  RealColumn get communityRatingOverride => real().nullable()();
  BoolColumn get goldenBall => boolean().withDefault(const Constant(false))();
  IntColumn get monthlyStarCount => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (name_effect IS NULL OR name_effect IN ('diamond', 'gold', 'fire', 'silver', 'bronze'))",
    'CHECK (community_pac IS NULL OR (community_pac >= 0 AND community_pac <= 100))',
    'CHECK (community_sho IS NULL OR (community_sho >= 0 AND community_sho <= 100))',
    'CHECK (community_pas IS NULL OR (community_pas >= 0 AND community_pas <= 100))',
    'CHECK (community_dri IS NULL OR (community_dri >= 0 AND community_dri <= 100))',
    'CHECK (community_def IS NULL OR (community_def >= 0 AND community_def <= 100))',
    'CHECK (community_phy IS NULL OR (community_phy >= 0 AND community_phy <= 100))',
    'CHECK (community_rating_override IS NULL OR (community_rating_override >= 0 AND community_rating_override <= 100))',
    'CHECK (monthly_star_count >= 0 AND monthly_star_count <= 6)',
  ];
}

/// Tabela local `group_members` (espelho do Supabase).
@DataClassName('GroupMemberRow')
class GroupMembers extends Table {
  @override
  String get tableName => 'group_members';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(Groups, #id, onDelete: KeyAction.cascade)();
  TextColumn get playerId =>
      text().references(Players, #id, onDelete: KeyAction.cascade)();
  TextColumn get role => text().withDefault(const Constant('member'))();
  TextColumn get joinedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {groupId, playerId},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK (role IN ('admin', 'member'))",
  ];
}

/// Tabela local `seasons` (espelho do Supabase).
@DataClassName('SeasonRow')
class Seasons extends Table {
  @override
  String get tableName => 'seasons';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(Groups, #id, onDelete: KeyAction.cascade)();
  TextColumn get name => text()();
  TextColumn get startDate => text()();
  TextColumn get endDate => text()();
  BoolColumn get isPreSeason => boolean().withDefault(const Constant(false))();
  TextColumn get parentSeasonId => text().nullable().references(Seasons, #id)();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `sessions` (espelho do Supabase).
@DataClassName('SessionRow')
class Sessions extends Table {
  @override
  String get tableName => 'sessions';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(Groups, #id, onDelete: KeyAction.cascade)();
  TextColumn get seasonId => text().nullable().references(Seasons, #id)();
  TextColumn get title => text()();
  TextColumn get sessionDate => text()();
  TextColumn get startedAt => text().nullable()();
  TextColumn get status => text().nullable()();
  IntColumn get playerCount => integer().nullable()();
  IntColumn get matchDurationMinutes => integer().nullable()();
  IntColumn get winLimit => integer().nullable()();
  TextColumn get streakAction => text().nullable()();
  BoolColumn get draftMode =>
      boolean().nullable().withDefault(const Constant(false))();
  BoolColumn get isRunning =>
      boolean().nullable().withDefault(const Constant(false))();
  BoolColumn get isOvertime =>
      boolean().nullable().withDefault(const Constant(false))();
  IntColumn get secondsPlayed =>
      integer().nullable().withDefault(const Constant(0))();
  IntColumn get scoreRed =>
      integer().nullable().withDefault(const Constant(0))();
  IntColumn get scoreWhite =>
      integer().nullable().withDefault(const Constant(0))();
  IntColumn get redStreak =>
      integer().nullable().withDefault(const Constant(0))();
  IntColumn get whiteStreak =>
      integer().nullable().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `session_arrivals` (espelho do Supabase).
@DataClassName('SessionArrivalRow')
class SessionArrivals extends Table {
  @override
  String get tableName => 'session_arrivals';

  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get playerId =>
      text().references(Players, #id, onDelete: KeyAction.cascade)();
  IntColumn get arrivalOrder => integer().withDefault(const Constant(0))();
  BoolColumn get desistiu => boolean().withDefault(const Constant(false))();
  TextColumn get team => text().nullable()();
  BoolColumn get isGoalkeeper => boolean().nullable()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {sessionId, playerId},
  ];

  @override
  List<String> get customConstraints => [
    "CHECK (team IS NULL OR team IN ('red', 'white'))",
  ];
}

/// Tabela local `matches` (espelho do Supabase).
@DataClassName('MatchRow')
class Matches extends Table {
  @override
  String get tableName => 'matches';

  TextColumn get id => text()();
  TextColumn get sessionId =>
      text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get groupId =>
      text().references(Groups, #id, onDelete: KeyAction.cascade)();
  TextColumn get playedAt => text()();
  IntColumn get durationSeconds => integer().nullable()();
  IntColumn get scoreRed => integer().withDefault(const Constant(0))();
  IntColumn get scoreWhite => integer().withDefault(const Constant(0))();
  TextColumn get extras => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `match_lineups` (espelho do Supabase).
@DataClassName('MatchLineupRow')
class MatchLineups extends Table {
  @override
  String get tableName => 'match_lineups';

  TextColumn get id => text()();
  TextColumn get matchId =>
      text().references(Matches, #id, onDelete: KeyAction.cascade)();
  TextColumn get playerId => text().references(Players, #id)();
  TextColumn get team => text()();
  BoolColumn get isGoalkeeper => boolean().nullable()();
  RealColumn get ratingSnapshot => real().nullable()();
  IntColumn get totalGamesSnapshot => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (team IN ('red', 'white'))",
  ];
}

/// Tabela local `match_events` (espelho do Supabase).
@DataClassName('MatchEventRow')
class MatchEvents extends Table {
  @override
  String get tableName => 'match_events';

  TextColumn get id => text()();
  TextColumn get matchId =>
      text().references(Matches, #id, onDelete: KeyAction.cascade)();
  TextColumn get eventType => text()();
  TextColumn get playerId => text().references(Players, #id)();
  TextColumn get assistPlayerId => text().nullable().references(Players, #id)();
  TextColumn get team => text().nullable()();
  TextColumn get eventTime => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK (event_type IN ('goal', 'own_goal', 'yellow_card', 'red_card'))",
    "CHECK (team IS NULL OR team IN ('red', 'white'))",
  ];
}

/// Tabela local `custom_badges` (somente local; substitui SharedPreferences no app público).
@DataClassName('CustomBadgeRow')
class CustomBadges extends Table {
  @override
  String get tableName => 'custom_badges';

  TextColumn get id => text()();
  TextColumn get groupId =>
      text().references(Groups, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();
  TextColumn get desc => text().withDefault(const Constant(''))();
  TextColumn get icon => text()();
  TextColumn get createdAt => text().nullable()();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `player_photos` (SH3 — fotos próprias dos jogadores no Peladex).
/// Entra automaticamente no backup `.db`. Sem limite de 50 fotos.
@DataClassName('PlayerPhotoRow')
class PlayerPhotos extends Table {
  @override
  String get tableName => 'player_photos';

  TextColumn get id => text()();
  BlobColumn get bytes => blob()();
  TextColumn get createdAt => text()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Tabela local `session_payments` (Bloco 5 Item 5 — controle de pagamento
/// com Pix no Peladex). Entra automaticamente no backup `.db`.
@DataClassName('SessionPaymentRow')
class SessionPayments extends Table {
  @override
  String get tableName => 'session_payments';

  TextColumn get sessionId =>
      text().references(Sessions, #id, onDelete: KeyAction.cascade)();
  TextColumn get dataJson => text()();
  TextColumn get updatedAt => text()();

  @override
  Set<Column> get primaryKey => {sessionId};
}
