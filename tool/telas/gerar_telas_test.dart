// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:convert';
import 'dart:io';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/domain/repositories/custom_badges_repository.dart';
import 'package:app_do_fut/domain/repositories/groups_repository.dart';
import 'package:app_do_fut/domain/repositories/match_history_store.dart';
import 'package:app_do_fut/domain/repositories/matches_repository.dart';
import 'package:app_do_fut/domain/repositories/membership_repository.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/domain/repositories/players_repository.dart';
import 'package:app_do_fut/domain/repositories/seasons_repository.dart';
import 'package:app_do_fut/domain/repositories/session_arrivals_repository.dart';
import 'package:app_do_fut/domain/repositories/sessions_repository.dart';
import 'package:app_do_fut/domain/repositories/share_link_repository.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/domain/services/backup_service.dart';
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
import 'package:app_do_fut/screens/backup_screen.dart';
import 'package:app_do_fut/screens/edit_match_screen.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/history_screen.dart';
import 'package:app_do_fut/screens/join_group_screen.dart';
import 'package:app_do_fut/screens/manage_badges_screen.dart';
import 'package:app_do_fut/screens/manage_formations_screen.dart';
import 'package:app_do_fut/screens/manage_join_requests_screen.dart';
import 'package:app_do_fut/screens/manage_members_screen.dart';
import 'package:app_do_fut/screens/manage_seasons_screen.dart';
import 'package:app_do_fut/screens/match/arrival_dialogs.dart';
import 'package:app_do_fut/screens/match/in_game_options_sheet.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/screens/player_comparison_screen.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/screens/share_link_screen.dart';
import 'package:app_do_fut/screens/tournament_dashboard_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ---------------------------------------------------------------------------
// Gerador de capturas de tela (Onda 1B)
// Uso: flutter test --update-goldens tool/telas/gerar_telas_test.dart
// Salva em: docs/design/telas/antes/ (relativo a tool/telas/ => ../../docs/design/telas/antes/)
// ---------------------------------------------------------------------------

const _goldenDir = String.fromEnvironment('TELAS_DIR', defaultValue: 'antes');
const _goldenPrefix = '../../docs/design/telas/$_goldenDir';
const _groupId = 'group-demo-1';
const _sessionId = 'session-demo-1';
const _sessionIdOld = 'session-demo-0';
const _seasonId = 'season-demo-2026';

// ---- Carregamento de fontes locais + MaterialIcons -------------------------

Future<void> _loadFontsAndIcons() async {
  Future<void> loadFamily(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final path in files) {
      final f = File(path);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  await loadFamily('Inter', [
    'assets/fonts/Inter-Regular.otf',
    'assets/fonts/Inter-SemiBold.otf',
  ]);
  await loadFamily('Oswald', [
    'assets/fonts/Oswald-Regular.ttf',
    'assets/fonts/Oswald-Medium.ttf',
    'assets/fonts/Oswald-SemiBold.ttf',
    'assets/fonts/Oswald-Bold.ttf',
  ]);
  await loadFamily('Barlow Condensed', [
    'assets/fonts/BarlowCondensed-Regular.ttf',
    'assets/fonts/BarlowCondensed-SemiBold.ttf',
    'assets/fonts/BarlowCondensed-Bold.ttf',
    'assets/fonts/BarlowCondensed-BoldItalic.ttf',
  ]);
  await loadFamily('Plus Jakarta Sans', [
    'assets/fonts/PlusJakartaSans-Regular.ttf',
    'assets/fonts/PlusJakartaSans-Medium.ttf',
    'assets/fonts/PlusJakartaSans-SemiBold.ttf',
    'assets/fonts/PlusJakartaSans-Bold.ttf',
  ]);
  await loadFamily('Archivo Black', [
    'assets/fonts/ArchivoBlack-Regular.ttf',
  ]);
  await loadFamily('Space Grotesk', [
    'assets/fonts/SpaceGrotesk-Regular.ttf',
    'assets/fonts/SpaceGrotesk-Medium.ttf',
    'assets/fonts/SpaceGrotesk-SemiBold.ttf',
    'assets/fonts/SpaceGrotesk-Bold.ttf',
  ]);
  await loadFamily('Baloo 2', [
    'assets/fonts/Baloo2-SemiBold.ttf',
    'assets/fonts/Baloo2-Bold.ttf',
    'assets/fonts/Baloo2-ExtraBold.ttf',
  ]);
  await loadFamily('Nunito Sans', [
    'assets/fonts/NunitoSans-Regular.ttf',
    'assets/fonts/NunitoSans-SemiBold.ttf',
    'assets/fonts/NunitoSans-Bold.ttf',
  ]);
  await loadFamily('Source Serif 4', [
    'assets/fonts/SourceSerif4-Regular.ttf',
    'assets/fonts/SourceSerif4-SemiBold.ttf',
    'assets/fonts/SourceSerif4-Black.ttf',
  ]);

  // MaterialIcons do SDK Flutter para evitar quadrados no lugar de ícones
  final materialIconPath = _findMaterialIconsFont();
  if (materialIconPath != null) {
    await loadFamily('MaterialIcons', [materialIconPath]);
  }
}

String? _findMaterialIconsFont() {
  final candidates = <String>[];
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    candidates.add(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  // Tenta localizar via executável dart/flutter no PATH
  final exe = File(Platform.resolvedExecutable).parent;
  var dir = exe;
  for (var i = 0; i < 8; i++) {
    final candidate =
        '${dir.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';
    candidates.add(candidate);
    final candidate2 =
        '${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf';
    candidates.add(candidate2);
    if (dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  return null;
}

// ---- Dados fictícios -------------------------------------------------------

class _DemoData {
  static final now = DateTime(2026, 12, 20, 19, 30);

  static final List<PlayerModel> players = [
    const PlayerModel(
      id: 'p1',
      name: 'Gabriel Silva',
      rating: 8.6,
      totalGames: 24,
      monthlyHighlight: true,
      nameEffect: 'gold',
      communityPac: 84,
      communitySho: 86,
      communityPas: 82,
      communityDri: 85,
      communityDef: 64,
      communityPhy: 76,
    ),
    const PlayerModel(
      id: 'p2',
      name: 'Lucas Mendes',
      rating: 8.2,
      totalGames: 22,
      communityPac: 80,
      communitySho: 79,
      communityPas: 88,
      communityDri: 83,
      communityDef: 70,
      communityPhy: 74,
    ),
    const PlayerModel(
      id: 'p3',
      name: 'Rafael Costa',
      rating: 7.9,
      totalGames: 20,
      communityPac: 76,
      communitySho: 72,
      communityPas: 78,
      communityDri: 74,
      communityDef: 84,
      communityPhy: 82,
    ),
    const PlayerModel(id: 'p4', name: 'Matheus Rocha', rating: 7.5, totalGames: 19),
    const PlayerModel(id: 'p5', name: 'Bruno Almeida', rating: 7.3, totalGames: 18),
    const PlayerModel(id: 'p6', name: 'Diego Ferreira', rating: 7.6, totalGames: 18),
    const PlayerModel(id: 'p7', name: 'Thiago Pereira', rating: 7.1, totalGames: 17),
    const PlayerModel(id: 'p8', name: 'Felipe Santos', rating: 6.9, totalGames: 16),
    const PlayerModel(id: 'p9', name: 'André Oliveira', rating: 6.7, totalGames: 15),
    const PlayerModel(id: 'p10', name: 'Caio Ribeiro', rating: 6.8, totalGames: 14),
    const PlayerModel(id: 'p11', name: 'Vinícius Lima', rating: 6.5, totalGames: 12),
    const PlayerModel(id: 'p12', name: 'João Pedro', rating: 6.6, totalGames: 11),
  ];

  static final List<SeasonModel> seasons = [
    SeasonModel(
      id: _seasonId,
      groupId: _groupId,
      name: 'Temporada 2026',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: true,
    ),
    SeasonModel(
      id: 'season-demo-2025',
      groupId: _groupId,
      name: 'Temporada 2025',
      startDate: DateTime(2025, 1, 1),
      endDate: DateTime(2025, 12, 31),
      isActive: false,
    ),
  ];

  static final List<SessionModel> sessions = [
    SessionModel(
      id: _sessionId,
      groupId: _groupId,
      seasonId: _seasonId,
      title: 'Pelada de Quinta #18',
      sessionDate: now,
      status: SessionModel.statusInProgress,
      playerCount: 5,
      durationMinutes: 8,
    ),
    SessionModel(
      id: _sessionIdOld,
      groupId: _groupId,
      seasonId: _seasonId,
      title: 'Pelada de Quinta #17',
      sessionDate: now.subtract(const Duration(days: 7)),
      status: SessionModel.statusFinished,
      playerCount: 5,
      durationMinutes: 8,
    ),
  ];

  static final List<MatchModel> matches = [
    _buildMatch(
      id: 'm1',
      sessionId: _sessionId,
      time: now.subtract(const Duration(minutes: 45)),
      scoreA: 3,
      scoreB: 1,
      teamA: ['p1', 'p2', 'p3', 'p4', 'p6'],
      teamB: ['p5', 'p7', 'p8', 'p9', 'p12'],
      gkA: 'p6',
      gkB: 'p12',
      events: [
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
          minute: "2'",
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p4',
          assistPlayerId: 'p1',
          eventType: 'goal',
          team: 'red',
          minute: "4'",
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p7',
          assistPlayerId: 'p5',
          eventType: 'goal',
          team: 'white',
          minute: "5'",
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p2',
          eventType: 'goal',
          team: 'red',
          minute: "7'",
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p8',
          eventType: 'yellow_card',
          team: 'white',
          minute: "6'",
        ),
      ],
    ),
    _buildMatch(
      id: 'm2',
      sessionId: _sessionId,
      time: now.subtract(const Duration(minutes: 30)),
      scoreA: 2,
      scoreB: 2,
      teamA: ['p1', 'p2', 'p3', 'p4', 'p6'],
      teamB: ['p7', 'p8', 'p10', 'p11', 'p12'],
      gkA: 'p6',
      gkB: 'p12',
      events: [
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p1',
          assistPlayerId: 'p3',
          eventType: 'goal',
          team: 'red',
          minute: "1'",
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p10',
          assistPlayerId: 'p11',
          eventType: 'goal',
          team: 'white',
          minute: "3'",
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p4',
          eventType: 'goal',
          team: 'red',
          minute: "6'",
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p7',
          assistPlayerId: 'p8',
          eventType: 'goal',
          team: 'white',
          minute: "8'",
        ),
      ],
    ),
    _buildMatch(
      id: 'm3',
      sessionId: _sessionIdOld,
      time: now.subtract(const Duration(days: 7)),
      scoreA: 4,
      scoreB: 0,
      teamA: ['p1', 'p2', 'p5', 'p10', 'p6'],
      teamB: ['p3', 'p4', 'p8', 'p9', 'p12'],
      gkA: 'p6',
      gkB: 'p12',
      events: [
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
          minute: "2'",
        ),
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p1',
          assistPlayerId: 'p5',
          eventType: 'goal',
          team: 'red',
          minute: "4'",
        ),
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p10',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
          minute: "6'",
        ),
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p2',
          eventType: 'goal',
          team: 'red',
          minute: "7'",
        ),
      ],
    ),
  ];

  static MatchModel _buildMatch({
    required String id,
    required String sessionId,
    required DateTime time,
    required int scoreA,
    required int scoreB,
    required List<String> teamA,
    required List<String> teamB,
    required String gkA,
    required String gkB,
    required List<MatchEventModel> events,
  }) {
    return MatchModel(
      id: id,
      sessionId: sessionId,
      startTime: time,
      endTime: time.add(const Duration(minutes: 8)),
      teamAScore: scoreA,
      teamBScore: scoreB,
      lineups: [
        for (final pid in teamA)
          MatchLineupModel(
            matchId: id,
            playerId: pid,
            team: MatchLineupModel.teamA,
            isGoalkeeper: pid == gkA,
          ),
        for (final pid in teamB)
          MatchLineupModel(
            matchId: id,
            playerId: pid,
            team: MatchLineupModel.teamB,
            isGoalkeeper: pid == gkB,
          ),
      ],
      events: events,
    );
  }

  static final List<GroupMemberModel> members = [
    GroupMemberModel(
      id: 'mem-1',
      groupId: _groupId,
      playerId: 'p1',
      role: 'admin',
      joinedAt: now.subtract(const Duration(days: 120)),
      player: players[0],
    ),
    GroupMemberModel(
      id: 'mem-2',
      groupId: _groupId,
      playerId: 'p2',
      role: 'member',
      joinedAt: now.subtract(const Duration(days: 110)),
      player: players[1],
    ),
    GroupMemberModel(
      id: 'mem-3',
      groupId: _groupId,
      playerId: 'p3',
      role: 'member',
      joinedAt: now.subtract(const Duration(days: 90)),
      player: players[2],
    ),
    GroupMemberModel(
      id: 'mem-4',
      groupId: _groupId,
      playerId: 'p4',
      role: 'member',
      joinedAt: now.subtract(const Duration(days: 60)),
      player: players[3],
    ),
  ];

  static Map<String, Object> matchInitialPrefs() {
    Map<String, dynamic> toMap(PlayerModel p) => {
          'id': p.id,
          'name': p.name,
          'icon': p.icon,
          'overall': 78,
        };
    final present = players.map(toMap).toList();
    final red = players.sublist(0, 5).map(toMap).toList();
    final white = players.sublist(5, 10).map(toMap).toList();
    final events = [
      {
        'type': 'goal',
        'team': 'red',
        'player': 'Gabriel Silva',
        'player_id': 'p1',
        'assist': 'Lucas Mendes',
        'assist_id': 'p2',
        'time': "02:15",
      },
      {
        'type': 'goal',
        'team': 'white',
        'player': 'Thiago Pereira',
        'player_id': 'p7',
        'time': "04:40",
      },
    ];
    return {
      'present_players_$_sessionId': jsonEncode(present),
      'team_red_$_sessionId': jsonEncode(red),
      'team_white_$_sessionId': jsonEncode(white),
      'score_red_$_sessionId': 2,
      'score_white_$_sessionId': 1,
      'seconds_played_$_sessionId': 312,
      'is_running_$_sessionId': false,
      'red_streak_$_sessionId': 1,
      'white_streak_$_sessionId': 0,
      'active_gk_red_$_sessionId': jsonEncode(red.last),
      'active_gk_white_$_sessionId': jsonEncode(white.first),
      'match_events_$_sessionId': jsonEncode(events),
      'coringa_enabled_$_sessionId': true,
      'coringa_max_per_team_$_sessionId': 1,
    };
  }
}

// ---- Repositórios fake (zero Supabase, zero disco real) --------------------

class _FakeAuthService implements AuthService {
  @override
  String? get currentUserId => 'user-admin';
  @override
  String? get currentUserEmail => 'organizador@pelada.demo';
  @override
  bool get isSignedIn => true;
  @override
  bool get hasGoogleIdentity => false;
  @override
  Stream<bool> get signedInChanges => Stream.value(true);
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

class _FakePermissionService implements PermissionService {
  final bool admin;
  _FakePermissionService({this.admin = true});
  @override
  Future<bool> isAdmin(String groupId) async => admin;
  @override
  Future<void> requireAdmin(String groupId, [String? message]) async {}
}

class _FakeGroupsRepo implements GroupsRepository {
  @override
  bool get lastLoadFromCache => false;
  @override
  Future<List<GroupModel>> getMyGroups() async => [
        GroupModel(
          id: _groupId,
          name: 'Fut de Quinta',
          creatorId: 'user-admin',
          inviteCode: 'FUT2026',
          createdAt: _DemoData.now,
        ),
      ];
  @override
  Future<GroupModel> createGroup({required String name, String? adminPlayerName}) async =>
      throw UnimplementedError();
  @override
  Future<GroupModel> updateGroup(GroupModel group) async => group;
  @override
  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  }) async =>
      GroupModel(
        id: groupId,
        name: 'Fut de Quinta',
        teamStyleLeft: left,
        teamStyleRight: right,
      );
  @override
  Future<void> deleteGroup(String groupId) async {}
}

class _FakeSeasonsRepo implements SeasonsRepository {
  @override
  Future<List<SeasonModel>> getSeasons(String groupId) async => _DemoData.seasons;
  @override
  Future<List<SeasonModel>?> getCachedSeasons(String groupId) async =>
      _DemoData.seasons;
  @override
  Future<SeasonModel?> getCurrentSeason(String groupId) async =>
      _DemoData.seasons.first;
  @override
  Future<SeasonModel> createSeason({
    required String groupId,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = true,
  }) async =>
      _DemoData.seasons.first;
  @override
  Future<SeasonModel> updateSeason(SeasonModel season) async => season;
  @override
  Future<void> deleteSeason({
    required String groupId,
    required String seasonId,
  }) async {}
}

class _FakeSessionsRepo implements SessionsRepository {
  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async =>
      _DemoData.sessions;
  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) async =>
      _DemoData.sessions;
  @override
  Future<SessionModel?> getSessionById(String sessionId) async =>
      _DemoData.sessions.firstWhere(
        (s) => s.id == sessionId,
        orElse: () => _DemoData.sessions.first,
      );
  @override
  Future<SessionModel?> getCachedSession(String sessionId) async =>
      getSessionById(sessionId);
  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async => null;
  @override
  Future<SessionModel> createSession(SessionModel session) async => session;
  @override
  Future<SessionModel> updateSession(SessionModel session) async => session;
  @override
  Future<void> updateRuntimeState(
    String sessionId, {
    bool? isRunning,
    int? secondsPlayed,
    int? scoreRed,
    int? scoreWhite,
    int? redStreak,
    int? whiteStreak,
    bool? isOvertime,
    DateTime? startedAt,
    String? status,
  }) async {}
  @override
  Future<void> deleteSession(String sessionId) async {}
  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {}
  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async => null;
}

class _FakePlayersRepo implements PlayersRepository {
  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async =>
      _DemoData.players;
  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      _DemoData.players;
  @override
  Future<PlayerModel?> getPlayerById(String playerId) async {
    for (final p in _DemoData.players) {
      if (p.id == playerId) return p;
    }
    return _DemoData.players.first;
  }

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) async =>
      PlayerModel(id: 'ghost-1', name: name);
  @override
  Future<PlayerModel> updatePlayer(PlayerModel player, {String? groupId}) async =>
      player;
  @override
  Future<void> removePlayerFromGroup({
    required String groupId,
    required String playerId,
  }) async {}
  @override
  Future<PlayerModel> setAdvancedStat({
    required String groupId,
    required String playerId,
    required Map<String, dynamic> patch,
  }) async =>
      _DemoData.players.first;
  @override
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) async =>
      _DemoData.players.first;
  @override
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) async =>
      _DemoData.players.first;
  @override
  Future<PlayerModel> setMonthlyHighlight({
    required String groupId,
    required String playerId,
    required bool value,
  }) async =>
      _DemoData.players.first;
  @override
  Future<PlayerModel> setNameEffect({
    required String groupId,
    required String playerId,
    required String? effect,
  }) async =>
      _DemoData.players.first;
  @override
  Future<PlayerModel> setPlayerIcon({
    required String playerId,
    required String? iconPath,
  }) async =>
      _DemoData.players.first;
}

class _FakeMatchesRepo implements MatchesRepository {
  @override
  bool get lastLoadFromCache => false;
  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async =>
      _DemoData.matches;
  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      _DemoData.matches;
  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async =>
      _DemoData.matches.where((m) => m.sessionId == sessionId).toList();
  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async =>
      getMatchesBySession(sessionId);
  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {}
  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) async =>
      _DemoData.matches.first;
  @override
  Future<void> deleteMatch(String matchId) async {}
}

class _FakeMembershipRepo implements MembershipRepository {
  @override
  Future<List<GroupMemberModel>> getMembers(String groupId) async =>
      _DemoData.members;
  @override
  Future<GroupMemberModel?> getMyMembership(String groupId) async =>
      _DemoData.members.first;
  @override
  Future<List<Map<String, dynamic>>> listPendingRequests(String groupId) async => [
        {
          'id': 'req-1',
          'desired_name': 'Pedro Henrique',
          'created_at': _DemoData.now.toIso8601String(),
          'user_email': 'pedro@demo.com',
        },
        {
          'id': 'req-2',
          'desired_name': 'Gustavo Lima',
          'created_at': _DemoData.now.subtract(const Duration(hours: 3)).toIso8601String(),
          'user_email': 'gustavo@demo.com',
        },
      ];
  @override
  Future<GroupModel?> findGroupByCode(String code) async => null;
  @override
  Future<void> requestToJoin({
    required String inviteCode,
    required String desiredName,
  }) async {}
  @override
  Future<void> approveRequest(String requestId, {String? existingPlayerId}) async {}
  @override
  Future<void> rejectRequest(String requestId) async {}
  @override
  Future<void> promoteToAdmin({
    required String groupId,
    required String playerId,
  }) async {}
  @override
  Future<void> demoteToMember({
    required String groupId,
    required String playerId,
  }) async {}
}

class _FakeArrivalsRepo implements SessionArrivalsRepository {
  @override
  Future<List<Map<String, dynamic>>> getArrivals(String sessionId) async => [];
  @override
  Future<Map<String, List<String>>> getPlayerIdsBySessions(
    List<String> sessionIds,
  ) async =>
      {
        _sessionId: _DemoData.players.map((p) => p.id).toList(),
        _sessionIdOld: _DemoData.players.take(10).map((p) => p.id).toList(),
      };
  @override
  Future<void> replaceArrivals(
    String sessionId,
    List<Map<String, dynamic>> players,
  ) async {}
}

class _FakeMatchOutbox implements MatchOutbox {
  @override
  ValueListenable<int> get pending => ValueNotifier(0);
  @override
  ValueListenable<int> get failed => ValueNotifier(0);
  @override
  ValueListenable<String?> get lastError => ValueNotifier(null);
  @override
  Future<void> enqueue(Map<String, dynamic> job) async {}
  @override
  Future<void> flush() async {}
  @override
  Future<void> refreshCounts() async {}
  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => [];
  @override
  Future<void> retryFailed(String matchId) async {}
  @override
  Future<void> discardFailed(String matchId) async {}
  @override
  Future<void> removeByMatchId(String matchId) async {}
}

class _FakeMatchHistoryStore implements MatchHistoryStore {
  @override
  Future<void> appendToSession(String sessionId, Map<String, dynamic> record) async {}
  @override
  Future<bool> hasSession(String sessionId) async => false;
  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) async => [];
  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {}
}

class _FakeCustomBadgesRepo implements CustomBadgesRepository {
  @override
  Future<List<Map<String, dynamic>>> getCustomBadges(String groupId) async => [];
  @override
  Future<bool> hasCustomBadges(String groupId) async => false;
  @override
  Future<void> saveCustomBadges(
    String groupId,
    List<Map<String, dynamic>> badges,
  ) async {}
}

class _FakeActionLogsRepo implements ActionLogsRepository {
  @override
  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  }) async {}

  @override
  Future<List<ActionLogEntry>> getLogs(
    String groupId, {
    int limit = 50,
    int offset = 0,
    String? actorId,
    String? action,
  }) async =>
      const [];
}

class _FakePlayerAccountRepo implements PlayerAccountRepository {
  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => [];
  @override
  Future<List<PlayerModel>> getMyPlayers() async => [_DemoData.players.first];
}

class _FakeShareLinkRepo implements ShareLinkRepository {
  @override
  Future<String?> getToken(String groupId) async =>
      'demo-token-0123456789abcdef0123456789abcdef';
  @override
  Future<String> rotate(String groupId) async =>
      'demo-token-rotated-0123456789abcdef0123456789';
  @override
  Future<void> revoke(String groupId) async {}
}

class _FakeBackupService implements BackupService {
  @override
  Future<String> exportBackup({String? destinationPath}) async =>
      '/tmp/peladex_demo.db';
  @override
  Future<BackupValidationResult> validateBackup(String path) async =>
      const BackupValidationResult(isValid: true, schemaVersion: 1);
  @override
  Future<BackupImportResult> importBackup(String sourcePath) async =>
      const BackupImportResult(
        safetyBackupPath: '/tmp/safety.db',
        importedSchemaVersion: 1,
      );
}

// ---- Harness de captura ----------------------------------------------------

Future<void> _setupServices({
  AppFeatures features = const AppFeatures.personal(),
  bool isAdmin = true,
  Map<String, Object> extraPrefs = const {},
  AppThemeSelection selection = AppThemeSelection.personalDefault,
}) async {
  SharedPreferences.setMockInitialValues({
    ..._DemoData.matchInitialPrefs(),
    ...extraPrefs,
  });
  DashboardStore.instance.reset();
  GroupBootstrap.instance.clearMemorySnapshots();
  ThemeManager.instance.resetForTest(defaultSelection: selection);
  await ThemeManager.instance.init(defaultSelection: selection);

  AppServices.instance = AppServices(
    features: features,
    groups: _FakeGroupsRepo(),
    members: _FakeMembershipRepo(),
    seasons: _FakeSeasonsRepo(),
    players: _FakePlayersRepo(),
    playerAccounts: _FakePlayerAccountRepo(),
    sessions: _FakeSessionsRepo(),
    matches: _FakeMatchesRepo(),
    sessionArrivals: _FakeArrivalsRepo(),
    actionLogs: _FakeActionLogsRepo(),
    auth: _FakeAuthService(),
    permissions: _FakePermissionService(admin: isAdmin),
    outbox: _FakeMatchOutbox(),
    matchHistory: _FakeMatchHistoryStore(),
    customBadges: _FakeCustomBadgesRepo(),
    shareLinks: features.isReadOnly ? null : _FakeShareLinkRepo(),
    backup: features.hasDbExportImport ? _FakeBackupService() : null,
  );
}

Future<void> _captureWidget(
  WidgetTester tester, {
  required String filename,
  required Widget child,
  AppThemeSelection selection = AppThemeSelection.personalDefault,
  Future<void> Function(WidgetTester tester)? afterPump,
  int realWaitMs = 350,
}) async {
  // 390x844 @ 2x => 780x1688 px
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(selection),
      home: child,
    ),
  );

  // Deixa compute() / Future assíncronos concluírem
  await tester.runAsync(() => Future.delayed(Duration(milliseconds: realWaitMs)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));

  if (afterPump != null) {
    await afterPump(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('$_goldenPrefix/$filename'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('pt_BR', null);
    await _loadFontsAndIcons();
    // Silencia canais nativos de audioplayers (incluindo EventChannels) em testes headless
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const audioGlobal = MethodChannel('xyz.luan/audioplayers.global');
    const audioGlobalEvents =
        MethodChannel('xyz.luan/audioplayers.global/events');
    const audioMain = MethodChannel('xyz.luan/audioplayers');
    messenger.setMockMethodCallHandler(audioGlobal, (_) async => null);
    messenger.setMockMethodCallHandler(audioGlobalEvents, (_) async => null);
    messenger.setMockMethodCallHandler(audioMain, (call) async {
      final args = call.arguments;
      if (args is Map && args['playerId'] is String) {
        final evChannel =
            MethodChannel('xyz.luan/audioplayers/events/${args['playerId']}');
        messenger.setMockMethodCallHandler(evChannel, (_) async => null);
      }
      return null;
    });
  });

  // =========================================================================
  // LOTE 1: início, sessões, painel da pelada, jogadores, 3 abas da partida
  // =========================================================================
  group('Lote 1', () {
    testWidgets('lote1_01_inicio', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_01_inicio.png',
        child: const GroupDashboardScreen(
          groupId: _groupId,
          groupName: 'Fut de Quinta',
        ),
        realWaitMs: 500,
      );
    });

    testWidgets('lote1_02_sessoes', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_02_sessoes.png',
        child: const Scaffold(body: SafeArea(child: SessionsScreen(groupId: _groupId))),
      );
    });

    testWidgets('lote1_03_painel_pelada', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_03_painel_pelada.png',
        child: const TournamentDashboardScreen(
          groupId: _groupId,
          tournamentId: _sessionId,
          tournamentName: 'Pelada de Quinta #18',
          totalPlayers: 5,
        ),
      );
    });

    testWidgets('lote1_04_jogadores', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_04_jogadores.png',
        child: const Scaffold(body: SafeArea(child: PlayersScreen(groupId: _groupId))),
      );
    });

    testWidgets('lote1_05_partida_aba_jogo', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_05_partida_aba_jogo.png',
        child: const MatchScreen(
          tournamentName: 'Pelada de Quinta #18',
          tournamentId: _sessionId,
          totalPlayers: 5,
          groupId: _groupId,
        ),
        afterPump: (t) async {
          final tab = find.text('PARTIDA');
          if (tab.evaluate().isNotEmpty) {
            await t.tap(tab.first);
            await t.pumpAndSettle(const Duration(milliseconds: 200));
          }
        },
      );
    });

    testWidgets('lote1_06_partida_aba_proximos', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_06_partida_aba_proximos.png',
        child: const MatchScreen(
          tournamentName: 'Pelada de Quinta #18',
          tournamentId: _sessionId,
          totalPlayers: 5,
          groupId: _groupId,
        ),
        afterPump: (t) async {
          final tab = find.text('PRÓXIMOS');
          if (tab.evaluate().isNotEmpty) {
            await t.tap(tab.first);
            await t.pumpAndSettle(const Duration(milliseconds: 200));
          }
        },
      );
    });

    testWidgets('lote1_07_partida_aba_chegada', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote1_07_partida_aba_chegada.png',
        child: const MatchScreen(
          tournamentName: 'Pelada de Quinta #18',
          tournamentId: _sessionId,
          totalPlayers: 5,
          groupId: _groupId,
        ),
        afterPump: (t) async {
          final tab = find.text('CHEGADA');
          if (tab.evaluate().isNotEmpty) {
            await t.tap(tab.first);
            await t.pumpAndSettle(const Duration(milliseconds: 200));
          }
        },
      );
    });
  });

  // =========================================================================
  // LOTE 2: estatísticas, estatísticas de times, ranking, perfil, comparação
  // =========================================================================
  group('Lote 2', () {
    testWidgets('lote2_01_estatisticas', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote2_01_estatisticas.png',
        child: const SeasonStatsScreen(groupId: _groupId),
        realWaitMs: 500,
      );
    });

    testWidgets('lote2_02_estatisticas_times', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote2_02_estatisticas_times.png',
        child: const SeasonStatsScreen(groupId: _groupId),
        realWaitMs: 500,
        afterPump: (t) async {
          final timesTab = find.text('Times');
          if (timesTab.evaluate().isNotEmpty) {
            await t.tap(timesTab.first);
            await t.pumpAndSettle(const Duration(milliseconds: 200));
          }
        },
      );
    });

    testWidgets('lote2_03_ranking', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote2_03_ranking.png',
        child: const RankingScreen(
          groupId: _groupId,
          tournamentId: _sessionId,
        ),
        realWaitMs: 500,
      );
    });

    testWidgets('lote2_04_perfil', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote2_04_perfil.png',
        child: const PlayerDetailScreen(
          groupId: _groupId,
          playerId: 'p1',
          initialPlayerName: 'Gabriel Silva',
        ),
        realWaitMs: 500,
      );
    });

    testWidgets('lote2_05_comparacao', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote2_05_comparacao.png',
        child: const PlayerComparisonScreen(
          groupId: _groupId,
          player1Id: 'p1',
          player2Id: 'p2',
        ),
        realWaitMs: 500,
      );
    });
  });

  // =========================================================================
  // LOTE 3: histórico, editar partida, janelas da partida
  // =========================================================================
  group('Lote 3', () {
    testWidgets('lote3_01_historico', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote3_01_historico.png',
        child: const HistoryScreen(
          tournamentId: _sessionId,
          groupId: _groupId,
        ),
      );
    });

    testWidgets('lote3_02_editar_partida', (tester) async {
      await _setupServices();
      const sampleHistoryMatch = HistoryMatch(
        id: 'm1',
        number: 1,
        playedAt: null,
        durationLabel: '08:00',
        scoreRed: 3,
        scoreWhite: 1,
        red: [
          HistoryPlayer(id: 'p6', name: 'Diego Ferreira', isGoalkeeper: true),
          HistoryPlayer(id: 'p1', name: 'Gabriel Silva'),
          HistoryPlayer(id: 'p2', name: 'Lucas Mendes'),
          HistoryPlayer(id: 'p3', name: 'Rafael Costa'),
          HistoryPlayer(id: 'p4', name: 'Matheus Rocha'),
        ],
        white: [
          HistoryPlayer(id: 'p12', name: 'João Pedro', isGoalkeeper: true),
          HistoryPlayer(id: 'p5', name: 'Bruno Almeida'),
          HistoryPlayer(id: 'p7', name: 'Thiago Pereira'),
          HistoryPlayer(id: 'p8', name: 'Felipe Santos'),
          HistoryPlayer(id: 'p9', name: 'André Oliveira'),
        ],
        events: [
          HistoryEvent(
            type: 'goal',
            team: 'red',
            playerId: 'p1',
            playerName: 'Gabriel Silva',
            assistId: 'p2',
            assistName: 'Lucas Mendes',
            minute: '02:00',
          ),
          HistoryEvent(
            type: 'goal',
            team: 'red',
            playerId: 'p4',
            playerName: 'Matheus Rocha',
            assistId: 'p1',
            assistName: 'Gabriel Silva',
            minute: '04:00',
          ),
          HistoryEvent(
            type: 'goal',
            team: 'white',
            playerId: 'p7',
            playerName: 'Thiago Pereira',
            minute: '05:00',
          ),
          HistoryEvent(
            type: 'yellow_card',
            team: 'white',
            playerId: 'p8',
            playerName: 'Felipe Santos',
            minute: '06:00',
          ),
        ],
      );
      await _captureWidget(
        tester,
        filename: 'lote3_02_editar_partida.png',
        child: const EditMatchScreen(
          tournamentId: _sessionId,
          groupId: _groupId,
          match: sampleHistoryMatch,
        ),
      );
    });

    testWidgets('lote3_03_janela_opcoes_jogador', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote3_03_janela_opcoes_jogador.png',
        child: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showInGameOptionsSheet(
                    context: ctx,
                    player: {'id': 'p1', 'name': 'Gabriel Silva'},
                    isGk: false,
                    isLinePlayer: true,
                    onGoal: () {},
                    onOwnGoal: () {},
                    onYellowCard: () {},
                    onRedCard: () {},
                    onSwapGoalkeeper: () {},
                    onSubstitute: () {},
                    coringaEnabled: true,
                    isCoringaPlayer: false,
                    onActivateCoringaAfterMatch: () {},
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
        afterPump: (t) async {
          await t.tap(find.text('Abrir'));
          await t.pumpAndSettle();
        },
      );
    });

    testWidgets('lote3_04_janela_substituir', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote3_04_janela_substituir.png',
        child: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showSubstitutePlayerSheet(
                    context: ctx,
                    outgoing: {'id': 'p4', 'name': 'Matheus Rocha'},
                    candidates: [
                      {'id': 'p11', 'name': 'Vinícius Lima'},
                      {'id': 'p12', 'name': 'João Pedro'},
                    ],
                    onSelectIncoming: (_) {},
                    onRemoveOnly: () {},
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
        afterPump: (t) async {
          await t.tap(find.text('Abrir'));
          await t.pumpAndSettle();
        },
      );
    });

    testWidgets('lote3_05_janela_config_partida', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote3_05_janela_config_partida.png',
        child: Builder(
          builder: (ctx) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  showMatchSettingsSheet(
                    context: ctx,
                    showTacticalPitch: true,
                    pitchHorizontal: false,
                    pitchUseChips: false,
                    requireGk: true,
                    confirmTimerEnabled: true,
                    queueBalanceEnabled: true,
                    coringaEnabled: true,
                    coringaMaxPerTeam: 1,
                    onSetShowTacticalPitch: (_) async {},
                    onSetPitchHorizontal: (_) {},
                    onSetPitchUseChips: (_) {},
                    onSetRequireGk: (_) {},
                    onSetConfirmTimerEnabled: (_) {},
                    onSetQueueBalanceEnabled: (_) {},
                    onSetCoringaConfig: (_, _) async {},
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
        afterPump: (t) async {
          await t.tap(find.text('Abrir'));
          await t.pumpAndSettle();
        },
      );
    });

    testWidgets('lote3_06_janela_fim_partida', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote3_06_janela_fim_partida.png',
        child: Scaffold(
          body: Center(
            child: MatchFinishConfirmationDialog(
              scoreRed: 3,
              scoreWhite: 1,
              resultTitle: 'Vitória do Vermelho',
              resultColor: const Color(0xFFEF4444),
              defaultAction: const MatchExitAction(
                type: MatchExitType.removeWhite,
                title: 'Branco sai (entra fila)',
                badgeText: 'Padrão',
                description: 'Vermelho continua em campo; Branco vai para o fim da fila.',
                leavingSummary: 'Sai: Bruno Almeida, Thiago Pereira',
                stayingSummary: 'Fica: Gabriel Silva, Lucas Mendes',
                leavers: [
                  {'id': 'p5', 'name': 'Bruno Almeida'},
                  {'id': 'p7', 'name': 'Thiago Pereira'},
                ],
                entering: [
                  {'id': 'p11', 'name': 'Vinícius Lima'},
                  {'id': 'p12', 'name': 'João Pedro'},
                ],
              ),
              manualOptions: const [
                MatchExitAction(
                  type: MatchExitType.removeBoth,
                  title: 'Os dois saem',
                  badgeText: 'Manual',
                  description: 'Os dois times vão para a fila.',
                  leavingSummary: 'Saem ambos os times',
                  stayingSummary: 'Ninguém fica',
                  leavers: [],
                  entering: [],
                ),
                MatchExitAction(
                  type: MatchExitType.removeRed,
                  title: 'Vermelho sai',
                  badgeText: 'Manual',
                  description: 'Branco continua; Vermelho vai para a fila.',
                  leavingSummary: 'Sai: Vermelho',
                  stayingSummary: 'Fica: Branco',
                  leavers: [],
                  entering: [],
                ),
              ],
              timerEnabled: false,
              showCoringasRestOption: true,
              onConfirm: (_) {},
              onConfirmFull: (_, _, _) {},
            ),
          ),
        ),
      );
    });
  });

  // =========================================================================
  // LOTE 4: configurações, backup, admin, entrar no grupo, compartilhar, site
  // =========================================================================
  group('Lote 4', () {
    testWidgets('lote4_01_configuracoes', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_01_configuracoes.png',
        child: const SettingsScreen(groupId: _groupId, isAdmin: true),
      );
    });

    testWidgets('lote4_02_backup', (tester) async {
      await _setupServices(
        features: const AppFeatures.public(),
        selection: AppThemeSelection.publicDefault,
      );
      await _captureWidget(
        tester,
        filename: 'lote4_02_backup.png',
        selection: AppThemeSelection.publicDefault,
        child: const BackupScreen(),
      );
    });

    testWidgets('lote4_03_admin_membros', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_03_admin_membros.png',
        child: const ManageMembersScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_04_admin_temporadas', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_04_admin_temporadas.png',
        child: const ManageSeasonsScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_05_admin_pedidos', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_05_admin_pedidos.png',
        child: const ManageJoinRequestsScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_06_admin_insignias', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_06_admin_insignias.png',
        child: const ManageBadgesScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_07_admin_formacoes', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_07_admin_formacoes.png',
        child: const ManageFormationsScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_08_entrar_grupo', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_08_entrar_grupo.png',
        child: const JoinGroupScreen(defaultName: 'Gabriel Silva'),
      );
    });

    testWidgets('lote4_09_compartilhar', (tester) async {
      await _setupServices();
      await _captureWidget(
        tester,
        filename: 'lote4_09_compartilhar.png',
        child: const ShareLinkScreen(groupId: _groupId),
      );
    });

    testWidgets('lote4_10_site_web', (tester) async {
      await _setupServices(
        features: const AppFeatures.webReadonly(),
        isAdmin: false,
        selection: AppThemeSelection.webFixed,
      );
      await _captureWidget(
        tester,
        filename: 'lote4_10_site_web.png',
        selection: AppThemeSelection.webFixed,
        child: const GroupDashboardScreen(
          groupId: _groupId,
          groupName: 'Fut de Quinta',
        ),
        realWaitMs: 500,
      );
    });
  });

  // =========================================================================
  // ESTILOS: partida, ranking e perfil nos 4 estilos (claro e escuro)
  //        + partida nas 3 cores
  // =========================================================================
  group('Estilos', () {
    for (final style in AppStyle.values) {
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        final modeLabel = mode == ThemeMode.dark ? 'escuro' : 'claro';
        final sel = AppThemeSelection(
          style: style,
          color: AppThemeColor.azul,
          mode: mode,
        );

        testWidgets('estilo_${style.id}_${modeLabel}_partida', (tester) async {
          await _setupServices(selection: sel);
          await _captureWidget(
            tester,
            filename: 'estilo_${style.id}_${modeLabel}_partida.png',
            selection: sel,
            child: const MatchScreen(
              tournamentName: 'Pelada de Quinta #18',
              tournamentId: _sessionId,
              totalPlayers: 5,
              groupId: _groupId,
            ),
            afterPump: (t) async {
              final tab = find.text('PARTIDA');
              if (tab.evaluate().isNotEmpty) {
                await t.tap(tab.first);
                await t.pumpAndSettle(const Duration(milliseconds: 200));
              }
            },
          );
        });

        testWidgets('estilo_${style.id}_${modeLabel}_ranking', (tester) async {
          await _setupServices(selection: sel);
          await _captureWidget(
            tester,
            filename: 'estilo_${style.id}_${modeLabel}_ranking.png',
            selection: sel,
            child: const RankingScreen(
              groupId: _groupId,
              tournamentId: _sessionId,
            ),
            realWaitMs: 500,
          );
        });

        testWidgets('estilo_${style.id}_${modeLabel}_perfil', (tester) async {
          await _setupServices(selection: sel);
          await _captureWidget(
            tester,
            filename: 'estilo_${style.id}_${modeLabel}_perfil.png',
            selection: sel,
            child: const PlayerDetailScreen(
              groupId: _groupId,
              playerId: 'p1',
              initialPlayerName: 'Gabriel Silva',
            ),
            realWaitMs: 500,
          );
        });
      }
    }

    for (final color in AppThemeColor.values) {
      final sel = AppThemeSelection(
        style: AppStyle.estadio,
        color: color,
        mode: ThemeMode.dark,
      );
      testWidgets('cor_${color.id}_partida', (tester) async {
        await _setupServices(selection: sel);
        await _captureWidget(
          tester,
          filename: 'cor_${color.id}_partida.png',
          selection: sel,
          child: const MatchScreen(
            tournamentName: 'Pelada de Quinta #18',
            tournamentId: _sessionId,
            totalPlayers: 5,
            groupId: _groupId,
          ),
          afterPump: (t) async {
            final tab = find.text('PARTIDA');
            if (tab.evaluate().isNotEmpty) {
              await t.tap(tab.first);
              await t.pumpAndSettle(const Duration(milliseconds: 200));
            }
          },
        );
      });
    }
  });
}
