import 'package:flutter/foundation.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/domain/repositories/conflicts_repository.dart';
import 'package:app_do_fut/domain/repositories/custom_badges_repository.dart';
import 'package:app_do_fut/domain/repositories/player_photos_repository.dart';
import 'package:app_do_fut/domain/repositories/groups_repository.dart';
import 'package:app_do_fut/domain/repositories/match_history_store.dart';
import 'package:app_do_fut/domain/repositories/matches_repository.dart';
import 'package:app_do_fut/domain/repositories/membership_repository.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/domain/repositories/players_repository.dart';
import 'package:app_do_fut/domain/repositories/seasons_repository.dart';
import 'package:app_do_fut/domain/repositories/session_arrivals_repository.dart';
import 'package:app_do_fut/domain/repositories/session_payments_repository.dart';
import 'package:app_do_fut/domain/repositories/sessions_repository.dart';
import 'package:app_do_fut/domain/repositories/share_link_repository.dart';
import 'package:app_do_fut/domain/repositories/voting_repository.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/domain/services/live_queue_service.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/domain/services/permission_service.dart';
import 'package:app_do_fut/models/action_log_entry.dart';
import 'package:app_do_fut/models/group_member_model.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_badge_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/season_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';

class StubAuthService implements AuthService {
  String? userId;
  String? userEmail;
  bool googleLinked;

  StubAuthService({
    this.userId = 'test-user',
    this.userEmail = 'test@example.com',
    this.googleLinked = false,
  });

  @override
  String? get currentUserId => userId;

  @override
  String? get currentUserEmail => userEmail;

  @override
  bool get isSignedIn => userId != null;

  @override
  bool get hasGoogleIdentity => googleLinked;

  @override
  Stream<bool> get signedInChanges => Stream.value(isSignedIn);

  @override
  Stream<void> get authStateUpdates => const Stream<void>.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signUp(String email, String password) async {}

  @override
  Future<void> signInWithGoogle({String? redirectTo}) async {}

  @override
  Future<void> linkGoogleIdentity({String? redirectTo}) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> signOut() async {}
}

class StubPermissionService implements PermissionService {
  bool adminResult;
  final Map<String, bool>? adminByGroup;
  final bool Function(String groupId)? isAdminCallback;

  StubPermissionService({
    this.adminResult = true,
    this.adminByGroup,
    this.isAdminCallback,
  });

  @override
  Future<bool> isAdmin(String groupId) async {
    if (adminByGroup != null && adminByGroup!.containsKey(groupId)) {
      return adminByGroup![groupId]!;
    }
    if (isAdminCallback != null) {
      return isAdminCallback!(groupId);
    }
    return adminResult;
  }

  @override
  Future<void> requireAdmin(String groupId, [String? message]) async {
    final ok = await isAdmin(groupId);
    if (!ok) {
      throw Exception(message ?? 'Acesso negado: requer privilégio de administrador.');
    }
  }
}

class StubPlayersRepository implements PlayersRepository {
  List<PlayerModel> players;
  List<PlayerModel>? cachedPlayers;
  PlayerModel Function(PlayerModel)? onUpdatePlayer;
  bool shouldThrow;

  StubPlayersRepository({
    this.players = const [],
    this.cachedPlayers,
    this.onUpdatePlayer,
    this.shouldThrow = false,
  });

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      cachedPlayers;

  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async {
    if (shouldThrow) throw Exception('Network error');
    return players;
  }

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) async {
    if (shouldThrow) throw Exception('Network error');
    final p = PlayerModel(id: 'ghost-${name.toLowerCase()}', name: name, icon: avatarUrl);
    players = [...players, p];
    return p;
  }

  @override
  Future<PlayerModel?> getPlayerById(String playerId) async {
    if (shouldThrow) throw Exception('Network error');
    try {
      return players.firstWhere((p) => p.id == playerId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<PlayerModel> updatePlayer(PlayerModel player, {String? groupId}) async {
    if (shouldThrow) throw Exception('Network error');
    if (onUpdatePlayer != null) {
      return onUpdatePlayer!(player);
    }
    players = players.map((p) => p.id == player.id ? player : p).toList();
    return player;
  }

  @override
  Future<void> removePlayerFromGroup({
    required String groupId,
    required String playerId,
  }) async {
    if (shouldThrow) throw Exception('Network error');
    players = players.where((p) => p.id != playerId).toList();
  }

  @override
  Future<PlayerModel> setAdvancedStat({
    required String groupId,
    required String playerId,
    required Map<String, dynamic> patch,
  }) async => throw UnimplementedError();

  @override
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) async => throw UnimplementedError();

  @override
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) async => throw UnimplementedError();

  @override
  Future<PlayerModel> setMonthlyHighlight({
    required String groupId,
    required String playerId,
    required bool value,
  }) async => throw UnimplementedError();

  @override
  Future<PlayerModel> setNameEffect({
    required String groupId,
    required String playerId,
    required String? effect,
  }) async => throw UnimplementedError();

  @override
  Future<PlayerModel> setPlayerIcon({
    required String playerId,
    required String? iconPath,
  }) async => throw UnimplementedError();
}

class StubMatchHistoryStore implements MatchHistoryStore {
  @override
  Future<void> appendToSession(String sessionId, Map<String, dynamic> record) async {}

  @override
  Future<bool> hasSession(String sessionId) async => true;

  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) async => [];

  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {}
}

class StubMatchOutbox implements MatchOutbox {
  @override
  Future<void> enqueue(Map<String, dynamic> job) async {}

  @override
  Future<void> flush() async {}

  @override
  Future<void> refreshCounts() async {}

  @override
  ValueListenable<String?> get lastError => ValueNotifier(null);

  @override
  ValueListenable<int> get pending => ValueNotifier(0);

  @override
  ValueListenable<int> get failed => ValueNotifier(0);

  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => [];

  @override
  Future<void> retryFailed(String matchId) async {}

  @override
  Future<void> discardFailed(String matchId) async {}

  @override
  Future<void> removeByMatchId(String matchId) async {}
}

class StubCustomBadgesRepository implements CustomBadgesRepository {
  @override
  Future<List<Map<String, dynamic>>> getCustomBadges(String groupId) async => [];

  @override
  Future<bool> hasCustomBadges(String groupId) async => false;

  @override
  Future<void> saveCustomBadges(String groupId, List<Map<String, dynamic>> badges) async {}
}

class StubGroupsRepository implements GroupsRepository {
  final List<GroupModel> groups;

  StubGroupsRepository({this.groups = const []});

  @override
  bool get lastLoadFromCache => false;

  @override
  Future<GroupModel> createGroup({required String name, String? adminPlayerName}) async => throw UnimplementedError();

  @override
  Future<void> deleteGroup(String groupId) async {}

  @override
  Future<List<GroupModel>> getMyGroups() async => groups;

  @override
  Future<GroupModel> updateGroup(GroupModel group) async => group;

  @override
  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  }) async {
    return GroupModel(
      id: groupId,
      name: '',
      teamStyleLeft: left,
      teamStyleRight: right,
    );
  }
}

class StubMembershipRepository implements MembershipRepository {
  @override
  Future<void> approveRequest(String requestId, {String? existingPlayerId}) async {}

  @override
  Future<void> demoteToMember({required String groupId, required String playerId}) async {}

  @override
  Future<GroupModel?> findGroupByCode(String code) async => null;

  @override
  Future<List<GroupMemberModel>> getMembers(String groupId) async => [];

  @override
  Future<GroupMemberModel?> getMyMembership(String groupId) async => null;

  @override
  Future<List<Map<String, dynamic>>> listPendingRequests(String groupId) async => [];

  @override
  Future<void> promoteToAdmin({required String groupId, required String playerId}) async {}

  @override
  Future<void> rejectRequest(String requestId) async {}

  @override
  Future<void> requestToJoin({required String inviteCode, required String desiredName}) async {}
}

class StubSeasonsRepository implements SeasonsRepository {
  @override
  Future<SeasonModel> createSeason({required String groupId, required String name, DateTime? startDate, DateTime? endDate, bool isActive = true}) async => throw UnimplementedError();

  @override
  Future<void> deleteSeason({required String groupId, required String seasonId}) async {}

  @override
  Future<SeasonModel?> getCurrentSeason(String groupId) async => null;

  @override
  Future<List<SeasonModel>?> getCachedSeasons(String groupId) async => null;

  @override
  Future<List<SeasonModel>> getSeasons(String groupId) async => [];

  @override
  Future<SeasonModel> updateSeason(SeasonModel season) async => season;
}

class StubSessionsRepository implements SessionsRepository {
  final List<SessionModel> sessions;
  StubSessionsRepository({this.sessions = const []});

  @override
  Future<SessionModel> createSession(SessionModel session) async => session;

  @override
  Future<void> deleteSession(String sessionId) async {}

  @override
  Future<SessionModel?> getCachedSession(String sessionId) async => null;

  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) async =>
      null;

  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async => null;

  @override
  Future<SessionModel?> getSessionById(String sessionId) async => null;

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async => sessions;

  @override
  Future<void> updateRuntimeState(String sessionId, {bool? isRunning, int? secondsPlayed, int? scoreRed, int? scoreWhite, int? redStreak, int? whiteStreak, bool? isOvertime, DateTime? startedAt, String? status}) async {}

  @override
  Future<SessionModel> updateSession(SessionModel session) async => session;

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {}

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async => null;
}

class StubMatchesRepository implements MatchesRepository {
  final List<MatchModel> _matches;
  final List<MatchModel>? cachedMatches;
  final bool _lastLoadFromCache;

  StubMatchesRepository({
    List<MatchModel> matches = const [],
    this.cachedMatches,
    bool lastLoadFromCache = false,
  })  : _matches = matches,
        _lastLoadFromCache = lastLoadFromCache;

  @override
  bool get lastLoadFromCache => _lastLoadFromCache;

  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async =>
      cachedMatches;

  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      cachedMatches;

  @override
  Future<void> deleteMatch(String matchId) async {}

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async => _matches;

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async => _matches;

  @override
  Future<void> savePendingMatch({required String matchId, required Map<String, dynamic> match, required List<Map<String, dynamic>> lineups, required List<Map<String, dynamic>> events, bool isRetry = false}) async {}

  @override
  Future<MatchModel> updatePartialMatch({required String matchId, required int teamAScore, required int teamBScore, required List<MatchEventModel> events, List<MatchLineupModel>? lineups}) async => throw UnimplementedError();
}

class StubSessionArrivalsRepository implements SessionArrivalsRepository {
  @override
  Future<List<Map<String, dynamic>>> getArrivals(String sessionId) async => [];

  @override
  Future<Map<String, List<String>>> getPlayerIdsBySessions(List<String> sessionIds) async => {};

  @override
  Future<void> replaceArrivals(String sessionId, List<Map<String, dynamic>> players) async {}
}

class StubActionLogsRepository implements ActionLogsRepository {
  final List<Map<String, dynamic>> logged = [];
  List<ActionLogEntry> entriesToReturn = const [];
  bool throwOnLog = false;
  bool throwOnGetLogs = false;

  @override
  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  }) async {
    if (throwOnLog) throw Exception('log error');
    logged.add({
      'group_id': groupId,
      'action': action,
      'target_player_id': targetPlayerId,
      'details': details,
    });
  }

  @override
  Future<List<ActionLogEntry>> getLogs(
    String groupId, {
    int limit = 50,
    int offset = 0,
    String? actorId,
    String? action,
  }) async {
    if (throwOnGetLogs) throw Exception('network error');
    var list = entriesToReturn;
    if (actorId != null) {
      list = list.where((e) => e.actorId == actorId).toList();
    }
    if (action != null) {
      list = list.where((e) => e.action == action).toList();
    }
    if (offset >= list.length) return const [];
    final end = (offset + limit).clamp(0, list.length);
    return list.sublist(offset, end);
  }
}

class StubPlayerAccountRepository implements PlayerAccountRepository {
  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => [];

  @override
  Future<List<PlayerModel>> getMyPlayers() async => [];
}

AppServices setupTestAppServices({
  GroupsRepository? groups,
  MembershipRepository? members,
  PlayersRepository? players,
  MatchesRepository? matches,
  SessionsRepository? sessions,
  PermissionService? permissions,
  AuthService? auth,
  AppFeatures? features,
  MatchOutbox? outbox,
  PlayerAccountRepository? playerAccounts,
  ShareLinkRepository? shareLinks,
  LiveQueueService? liveQueue,
  ActionLogsRepository? actionLogs,
  ConflictsRepository? conflicts,
  PlayerPhotosRepository? playerPhotos,
  SessionPaymentsRepository? sessionPayments,
  MatchHistoryStore? matchHistory,
  SeasonsRepository? seasons,
  VotingRepository? voting,
}) {
  final services = AppServices(
    features: features ?? AppFeatures.personal(),
    groups: groups ?? StubGroupsRepository(),
    members: members ?? StubMembershipRepository(),
    seasons: seasons ?? StubSeasonsRepository(),
    players: players ?? StubPlayersRepository(),
    playerAccounts: playerAccounts ?? StubPlayerAccountRepository(),
    sessions: sessions ?? StubSessionsRepository(),
    matches: matches ?? StubMatchesRepository(),
    sessionArrivals: StubSessionArrivalsRepository(),
    actionLogs: actionLogs ?? StubActionLogsRepository(),
    auth: auth ?? StubAuthService(),
    permissions: permissions ?? StubPermissionService(),
    outbox: outbox ?? StubMatchOutbox(),
    matchHistory: matchHistory ?? StubMatchHistoryStore(),
    customBadges: StubCustomBadgesRepository(),
    shareLinks: shareLinks,
    liveQueue: liveQueue,
    conflicts: conflicts,
    playerPhotos: playerPhotos,
    sessionPayments: sessionPayments,
    voting: voting,
  );
  AppServices.instance = services;
  return services;
}

