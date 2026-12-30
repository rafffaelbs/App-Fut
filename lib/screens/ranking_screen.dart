import 'package:collection/collection.dart';
import 'dart:convert';
import 'package:app_do_fut/constants/app_colors.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:screenshot/screenshot.dart';
import '../utils/share_helper.dart';
import '../utils/player_identity.dart';
import '../utils/rating_calculator.dart';
import '../theme/app_theme.dart';
import '../widgets/shared/ranking_player_bits.dart';
import '../widgets/shared/stars_badge.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../utils/team_stats_calculator.dart';
import '../utils/tactical_formation.dart';

class RankingScreen extends StatefulWidget {
  final String groupId;
  final String tournamentId;

  const RankingScreen({
    super.key,
    required this.groupId,
    required this.tournamentId,
  });

  @override
  State<RankingScreen> createState() => _RankingScreenState();
}

class _RankingScreenState extends State<RankingScreen> {
  List<Map<String, dynamic>> leaderboard = [];
  List<Map<String, dynamic>> gkLeaderboard = [];
  int _selectedTab = 0; // 0: Linha, 1: Goleiros, 2: Melhor Time
  TeamStats? _bestTeam;
  Map<String, String> _playerNames = {};
  Map<String, String?> _playerIcons = {};
  bool isLoading = true;
  String? _errorMessage;
  bool _showingCachedData = false;
  int _loadGeneration = 0;
  bool _isSharingScreenshot = false;

  String _sortColumn = 'ga';
  bool _sortDescending = true;

  final ScreenshotController _screenshotController = ScreenshotController();

  // Opções do dropdown de ordenação do pódio
  static const List<Map<String, String>> _sortOptions = [
    {'value': 'ga', 'label': 'G+A'},
    {'value': 'nota', 'label': 'Nota'},
    {'value': 'goals', 'label': 'Gols'},
    {'value': 'assists', 'label': 'Assistências'},
    {'value': 'wins', 'label': 'Vitórias'},
    {'value': 'games', 'label': 'Jogos'},
  ];

  String _gkSortColumn = 'nota';
  bool _gkSortDescending = true;

  static const List<Map<String, String>> _gkSortOptions = [
    {'value': 'nota', 'label': 'Nota'},
    {'value': 'games', 'label': 'Jogos'},
    {'value': 'clean_sheets', 'label': 'Clean Sheets'},
    {'value': 'conceded', 'label': 'Gols Sofridos'},
    {'value': 'goals', 'label': 'Gols'},
    {'value': 'assists', 'label': 'Assistências'},
  ];

  @override
  void initState() {
    super.initState();
    _calculateRankings();
  }

  // ─────────────────────────────────────────────────────────────
  // LÓGICA DE NEGÓCIO
  // ─────────────────────────────────────────────────────────────

  void _ingestPlayers(
    List<PlayerModel> groupPlayers,
    Map<String, String?> iconMap,
    Map<String, String> nameToIdMap,
    Map<String, String> idToNameMap,
    Map<String, Map<String, dynamic>> playerMetaMap,
  ) {
    for (final p in groupPlayers) {
      iconMap[p.id] = p.avatarUrl;
      playerMetaMap[p.id] = {
        'name_effect': p.nameEffectFull ?? p.nameEffect,
        'monthly_highlight': p.monthlyHighlight,
        'manual_badges': p.manualBadges.map((b) => b.toMap()).toList(),
        'advanced_stats': p.advancedStats,
        'craque_mes_count': p.craqueDoMesCount,
      };
      if (p.name.isNotEmpty) {
        nameToIdMap[p.name] = p.id;
        idToNameMap[p.id] = p.name;
      }
    }
  }

  void _ingestSnapshotPlayers(
    SharedPreferences prefs,
    Map<String, String?> iconMap,
    Map<String, String> nameToIdMap,
    Map<String, String> idToNameMap,
    Map<String, Map<String, dynamic>> playerMetaMap,
  ) {
    final String? dbData = prefs.getString('players_${widget.groupId}');
    if (dbData == null) return;
    final List<dynamic> dbPlayers = jsonDecode(dbData);
    for (final p in dbPlayers) {
      final String pid = playerIdFromObject(p as Map<String, dynamic>);
      final String name = (p['name'] ?? '').toString();
      if (pid.isNotEmpty) {
        iconMap[pid] = p['icon'] as String?;
        playerMetaMap.putIfAbsent(pid, () => {
          'name_effect': p['name_effect'],
          'monthly_highlight': p['monthly_highlight'] == true,
          'manual_badges': p['manual_badges'] ?? [],
          'advanced_stats': p['advanced_stats'] ?? {},
          'craque_mes_count': p['craque_mes_count'] ?? 1,
        });
        if (name.isNotEmpty) {
          nameToIdMap[name] = pid;
          idToNameMap[pid] = name;
        }
      }
    }
  }

  List<dynamic> _matchModelsToHistory(
    List<MatchModel> matchList,
    Map<String, String> idToNameMap,
    Map<String, String?> iconMap,
  ) {
    return matchList.map((p) => {
      'id': p.id,
      'date': p.startTime?.toIso8601String() ?? p.timestamp.toIso8601String(),
      'scoreRed': p.teamAScore,
      'scoreWhite': p.teamBScore,
      'players': {
        'red': p.lineups.where((l) => l.isTeamA && !l.isGoalkeeper).map((l) => {
          'id': l.playerId,
          'name': l.player?.name ?? idToNameMap[l.playerId] ?? l.playerId,
          'icon': l.player?.avatarUrl ?? iconMap[l.playerId],
        }).toList(),
        'white': p.lineups.where((l) => l.isTeamB && !l.isGoalkeeper).map((l) => {
          'id': l.playerId,
          'name': l.player?.name ?? idToNameMap[l.playerId] ?? l.playerId,
          'icon': l.player?.avatarUrl ?? iconMap[l.playerId],
        }).toList(),
        'gk_red': p.lineups.where((l) => l.isTeamA && l.isGoalkeeper).map((l) => {
          'id': l.playerId,
          'name': l.player?.name ?? idToNameMap[l.playerId] ?? l.playerId,
          'icon': l.player?.avatarUrl ?? iconMap[l.playerId],
        }).firstOrNull,
        'gk_white': p.lineups.where((l) => l.isTeamB && l.isGoalkeeper).map((l) => {
          'id': l.playerId,
          'name': l.player?.name ?? idToNameMap[l.playerId] ?? l.playerId,
          'icon': l.player?.avatarUrl ?? iconMap[l.playerId],
        }).firstOrNull,
      },
      'events': p.events.map((ev) => {
        'player': ev.playerId,
        'playerId': ev.playerId,
        'assist': ev.assistPlayerId ?? '',
        'assistId': ev.assistPlayerId ?? '',
        'type': ev.eventType,
        'team': ev.team ?? '',
        'time': ev.minute ?? '',
      }).toList(),
    }).toList();
  }

  Future<void> _calculateRankings() async {
    final generation = ++_loadGeneration;
    final hadExistingData = leaderboard.isNotEmpty || gkLeaderboard.isNotEmpty;
    if (!hadExistingData) {
      setState(() {
        isLoading = true;
        _errorMessage = null;
      });
    }

    final Map<String, String?> iconMap = {};
    final Map<String, String> nameToIdMap = {};
    final Map<String, String> idToNameMap = {};
    final Map<String, Map<String, dynamic>> playerMetaMap = {};
    final prefs = await SharedPreferences.getInstance();
    if (generation != _loadGeneration || !mounted) return;

    bool hasCache = hadExistingData;

    // 1. Fase cache-first: mostra imediatamente o que está em cache (sem rede).
    try {
      if (widget.groupId.isNotEmpty) {
        final cachedPlayers = await AppServices.instance.players
            .getCachedPlayersByGroup(widget.groupId);
        if (cachedPlayers != null) {
          _ingestPlayers(
            cachedPlayers,
            iconMap,
            nameToIdMap,
            idToNameMap,
            playerMetaMap,
          );
        }
      }
      if (nameToIdMap.isEmpty) {
        _ingestSnapshotPlayers(
          prefs,
          iconMap,
          nameToIdMap,
          idToNameMap,
          playerMetaMap,
        );
      }

      final cachedMatches = await AppServices.instance.matches
          .getCachedMatchesBySession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;

      if (cachedMatches != null) {
        hasCache = true;
        final cachedHistory = cachedMatches.isNotEmpty
            ? _matchModelsToHistory(cachedMatches, idToNameMap, iconMap)
            : <dynamic>[];
        if (cachedMatches.isNotEmpty) {
          _bestTeam = TeamStatsCalculator.computeBestSessionTeam(cachedMatches);
          _playerNames = Map<String, String>.from(idToNameMap);
          _playerIcons = Map<String, String?>.from(iconMap);
        }
        _applyComputedRankings(
          cachedHistory,
          iconMap: iconMap,
          nameToIdMap: nameToIdMap,
          idToNameMap: idToNameMap,
          playerMetaMap: playerMetaMap,
          showingCachedData: false,
        );
      } else if (await AppServices.instance.matchHistory
          .hasSession(widget.tournamentId)) {
        final localHistory = await AppServices.instance.matchHistory
            .readSession(widget.tournamentId);
        if (generation != _loadGeneration || !mounted) return;
        if (localHistory.isNotEmpty) {
          hasCache = true;
          _applyComputedRankings(
            localHistory,
            iconMap: iconMap,
            nameToIdMap: nameToIdMap,
            idToNameMap: idToNameMap,
            playerMetaMap: playerMetaMap,
            showingCachedData: false,
          );
        }
      }
    } catch (_) {}

    // 2. Fase de atualização normal (rede / banco local / snapshot).
    try {
      if (widget.groupId.isNotEmpty) {
        final groupPlayers = await AppServices.instance.players
            .getPlayersByGroup(widget.groupId);
        if (generation != _loadGeneration || !mounted) return;
        _ingestPlayers(
          groupPlayers,
          iconMap,
          nameToIdMap,
          idToNameMap,
          playerMetaMap,
        );
      }
    } catch (_) {}

    if (nameToIdMap.isEmpty) {
      _ingestSnapshotPlayers(
        prefs,
        iconMap,
        nameToIdMap,
        idToNameMap,
        playerMetaMap,
      );
    }

    List<dynamic> history = [];
    bool fromCache = false;
    try {
      final matchList = await AppServices.instance.matches
          .getMatchesBySession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;
      fromCache = AppServices.instance.matches.lastLoadFromCache;
      if (matchList.isNotEmpty) {
        _bestTeam = TeamStatsCalculator.computeBestSessionTeam(matchList);
        _playerNames = Map<String, String>.from(idToNameMap);
        _playerIcons = Map<String, String?>.from(iconMap);
        history = _matchModelsToHistory(matchList, idToNameMap, iconMap);
      } else {
        _bestTeam = null;
      }
    } catch (_) {
      if (generation != _loadGeneration || !mounted) return;
      if (hasCache || leaderboard.isNotEmpty || gkLeaderboard.isNotEmpty) {
        setState(() {
          isLoading = false;
          _errorMessage = null;
          _showingCachedData = true;
        });
        return;
      }
      final localHistory = await AppServices.instance.matchHistory
          .readSession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;
      if (localHistory.isNotEmpty) {
        _applyComputedRankings(
          localHistory,
          iconMap: iconMap,
          nameToIdMap: nameToIdMap,
          idToNameMap: idToNameMap,
          playerMetaMap: playerMetaMap,
          showingCachedData: true,
        );
        return;
      }
      setState(() {
        isLoading = false;
        _showingCachedData = false;
        _errorMessage =
            'Não foi possível carregar o ranking. Verifique sua conexão.';
      });
      return;
    }

    if (history.isEmpty) {
      history = await AppServices.instance.matchHistory
          .readSession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;
    }

    _applyComputedRankings(
      history,
      iconMap: iconMap,
      nameToIdMap: nameToIdMap,
      idToNameMap: idToNameMap,
      playerMetaMap: playerMetaMap,
      showingCachedData: fromCache,
    );
  }

  void _applyComputedRankings(
    List<dynamic> history, {
    required Map<String, String?> iconMap,
    required Map<String, String> nameToIdMap,
    required Map<String, String> idToNameMap,
    required Map<String, Map<String, dynamic>> playerMetaMap,
    required bool showingCachedData,
  }) {
    if (history.isEmpty) {
      if (mounted) {
        setState(() {
          leaderboard = [];
          gkLeaderboard = [];
          isLoading = false;
          _errorMessage = null;
          _showingCachedData = showingCachedData;
        });
      }
      return;
    }
    final Map<String, Map<String, dynamic>> stats = {};
    final Map<String, Map<String, dynamic>> gkStats = {};

    for (final match in history) {
      final int scoreRed = match['scoreRed'] ?? 0;
      final int scoreWhite = match['scoreWhite'] ?? 0;
      final int redStatus = scoreRed > scoreWhite
          ? 1
          : (scoreRed == scoreWhite ? 0 : -1);
      final int whiteStatus = scoreWhite > scoreRed
          ? 1
          : (scoreRed == scoreWhite ? 0 : -1);

      final Map<String, String> eventPlayerNames = {};
      final Map<String, Map<String, int>> matchPlayerEvents = {};
      if (match['events'] != null) {
        for (final ev in match['events']) {
          String pid = eventPlayerId(ev, 'player');
          String astId = eventPlayerId(ev, 'assist');
          final String type = ev['type'];

          if (pid.isNotEmpty && ev['player'] != null) {
            eventPlayerNames[pid] = ev['player'].toString();
          }
          if (astId.isNotEmpty && ev['assist'] != null) {
            eventPlayerNames[astId] = ev['assist'].toString();
          }

          // Event normalization (if the ID is the name, try to find the real ID)
          if (nameToIdMap.containsKey(pid)) pid = nameToIdMap[pid]!;
          if (nameToIdMap.containsKey(astId)) astId = nameToIdMap[astId]!;

          if (pid.isNotEmpty) {
            matchPlayerEvents.putIfAbsent(
              pid,
              () => {'g': 0, 'a': 0, 'og': 0, 'yc': 0, 'rc': 0},
            );
            if (type == 'goal')
              matchPlayerEvents[pid]!['g'] = matchPlayerEvents[pid]!['g']! + 1;
            if (type == 'own_goal')
              matchPlayerEvents[pid]!['og'] =
                  matchPlayerEvents[pid]!['og']! + 1;
            if (type == 'yellow_card')
              matchPlayerEvents[pid]!['yc'] =
                  matchPlayerEvents[pid]!['yc']! + 1;
            if (type == 'red_card')
              matchPlayerEvents[pid]!['rc'] =
                  matchPlayerEvents[pid]!['rc']! + 1;
          }
          if (astId.isNotEmpty) {
            matchPlayerEvents.putIfAbsent(
              astId,
              () => {'g': 0, 'a': 0, 'og': 0, 'yc': 0, 'rc': 0},
            );
            if (type == 'goal')
              matchPlayerEvents[astId]!['a'] =
                  matchPlayerEvents[astId]!['a']! + 1;
          }
        }
      }

      final Set<String> processed = {};

      void processPlayer(
        dynamic playerObj,
        int status,
        int scored,
        int conceded, {
        bool isGk = false,
      }) {
        if (playerObj == null) return;
        String playerId = playerIdFromObject(playerObj);
        final String playerName = (playerObj['name'] ?? '').toString();

        // Normalization: if the ID in the history equals the name, check if this player now has a real ID
        if (playerId == playerName && nameToIdMap.containsKey(playerName)) {
          playerId = nameToIdMap[playerName]!;
        }

        if (playerId.isEmpty || processed.contains(playerId)) return;
        processed.add(playerId);

        stats.putIfAbsent(
          playerId,
          () => {
            'id': playerId,
            'name': playerName,
            'goals': 0,
            'assists': 0,
            'games': 0,
            'wins': 0,
            'draws': 0,
            'losses': 0,
            'ratings': <double>[],
          },
        );
        if (playerName.isNotEmpty) stats[playerId]!['name'] = playerName;

        final int g = matchPlayerEvents[playerId]?['g'] ?? 0;
        final int a = matchPlayerEvents[playerId]?['a'] ?? 0;
        final int og = matchPlayerEvents[playerId]?['og'] ?? 0;
        final int yc = matchPlayerEvents[playerId]?['yc'] ?? 0;
        final int rc = matchPlayerEvents[playerId]?['rc'] ?? 0;

        stats[playerId]!['goals'] = (stats[playerId]!['goals'] as int) + g;
        stats[playerId]!['assists'] = (stats[playerId]!['assists'] as int) + a;

        if (!isGk) {
          stats[playerId]!['games'] = (stats[playerId]!['games'] as int) + 1;
          if (status == 1)
            stats[playerId]!['wins'] = (stats[playerId]!['wins'] as int) + 1;
          else if (status == -1)
            stats[playerId]!['losses'] =
                (stats[playerId]!['losses'] as int) + 1;
          else
            stats[playerId]!['draws'] = (stats[playerId]!['draws'] as int) + 1;

          final double matchRating = calculateMatchRating(
            status: status,
            goals: g,
            assists: a,
            ownGoals: og,
            teamGoals: scored,
            conceded: conceded,
            yellow: yc,
            red: rc,
            teamWinStreak: 0,
          );
          (stats[playerId]!['ratings'] as List<double>).add(matchRating);
        } else {
          gkStats.putIfAbsent(
            playerId,
            () => {
              'id': playerId,
              'name': playerName,
              'gk_games': 0,
              'gk_wins': 0,
              'gk_draws': 0,
              'gk_losses': 0,
              'gk_conceded': 0,
              'gk_clean_sheets': 0,
              'gk_goals': 0,
              'gk_assists': 0,
              'gk_ratings': <double>[],
            },
          );
          if (playerName.isNotEmpty) gkStats[playerId]!['name'] = playerName;

          gkStats[playerId]!['gk_games'] =
              (gkStats[playerId]!['gk_games'] as int) + 1;
          gkStats[playerId]!['gk_conceded'] =
              (gkStats[playerId]!['gk_conceded'] as int) + conceded;
          if (conceded == 0) {
            gkStats[playerId]!['gk_clean_sheets'] =
                (gkStats[playerId]!['gk_clean_sheets'] as int) + 1;
          }
          gkStats[playerId]!['gk_goals'] =
              (gkStats[playerId]!['gk_goals'] as int) + g;
          gkStats[playerId]!['gk_assists'] =
              (gkStats[playerId]!['gk_assists'] as int) + a;
          if (status == 1)
            gkStats[playerId]!['gk_wins'] =
                (gkStats[playerId]!['gk_wins'] as int) + 1;
          else if (status == -1)
            gkStats[playerId]!['gk_losses'] =
                (gkStats[playerId]!['gk_losses'] as int) + 1;
          else
            gkStats[playerId]!['gk_draws'] =
                (gkStats[playerId]!['gk_draws'] as int) + 1;

          final double gkRating = calculateGkMatchRating(
            status: status,
            goals: g,
            assists: a,
            conceded: conceded,
            yellow: yc,
            red: rc,
            teamWinStreak: 0,
          );
          (gkStats[playerId]!['gk_ratings'] as List<double>).add(gkRating);
        }
      }

      if (match['players']['red'] != null) {
        for (final p in match['players']['red'])
          processPlayer(p, redStatus, scoreRed, scoreWhite);
      }
      if (match['players']['white'] != null) {
        for (final p in match['players']['white'])
          processPlayer(p, whiteStatus, scoreWhite, scoreRed);
      }
      if (match['players']['gk_red'] != null) {
        processPlayer(
          match['players']['gk_red'],
          redStatus,
          scoreRed,
          scoreWhite,
          isGk: true,
        );
      }
      if (match['players']['gk_white'] != null) {
        processPlayer(
          match['players']['gk_white'],
          whiteStatus,
          scoreWhite,
          scoreRed,
          isGk: true,
        );
      }

      // Process players who have events but weren't in the official lineup
      for (final playerId in matchPlayerEvents.keys) {
        if (!processed.contains(playerId)) {
          final events = matchPlayerEvents[playerId]!;
          final String playerName =
              idToNameMap[playerId] ??
              eventPlayerNames[playerId] ??
              'Desconhecido';

          stats.putIfAbsent(
            playerId,
            () => {
              'id': playerId,
              'name': playerName,
              'goals': 0,
              'assists': 0,
              'games': 0,
              'wins': 0,
              'draws': 0,
              'losses': 0,
              'ratings': <double>[],
            },
          );
          if (playerName != 'Desconhecido')
            stats[playerId]!['name'] = playerName;

          stats[playerId]!['games'] = (stats[playerId]!['games'] as int) + 1;

          final int g = events['g'] ?? 0;
          final int a = events['a'] ?? 0;

          stats[playerId]!['goals'] = (stats[playerId]!['goals'] as int) + g;
          stats[playerId]!['assists'] =
              (stats[playerId]!['assists'] as int) + a;

          // Do not calculate or add a matchRating here to preserve their current Nota
        }
      }
    }

    final List<Map<String, dynamic>> sortedList = [];
    stats.forEach((id, data) {
      final int games = data['games'] as int;
      final int g = data['goals'] as int;
      final int a = data['assists'] as int;

      if (games > 0) {
        final meta = playerMetaMap[id] ?? playerMetaMap[nameToIdMap[id]] ?? {};
        sortedList.add({
          'id': id,
          'name': data['name'],
          'icon': iconMap[id], // ← ícone do banco de jogadores
          'name_effect': meta['name_effect'],
          'monthly_highlight': meta['monthly_highlight'] == true,
          'manual_badges': meta['manual_badges'] ?? [],
          'advanced_stats': meta['advanced_stats'] ?? {},
          'craque_mes_count': meta['craque_mes_count'] ?? 1,
          'goals': g,
          'assists': a,
          'ga': g + a,
          'games': games,
          'wins': data['wins'],
          'draws': data['draws'],
          'losses': data['losses'],
          // Ranking da pelada usa média simples
          'nota': calculateFinalRating(
            ratings: data['ratings'] as List<double>,
            useEMA: false,
          ),
        });
      }
    });

    _applySorting(sortedList);

    final List<Map<String, dynamic>> sortedGkList = [];
    gkStats.forEach((id, data) {
      final int games = data['gk_games'] as int;
      if (games > 0) {
        final meta = playerMetaMap[id] ?? playerMetaMap[nameToIdMap[id]] ?? {};
        sortedGkList.add({
          'id': id,
          'name': data['name'],
          'icon': iconMap[id],
          'name_effect': meta['name_effect'],
          'monthly_highlight': meta['monthly_highlight'] == true,
          'manual_badges': meta['manual_badges'] ?? [],
          'advanced_stats': meta['advanced_stats'] ?? {},
          'craque_mes_count': meta['craque_mes_count'] ?? 1,
          'games': games,
          'conceded': data['gk_conceded'],
          'clean_sheets': data['gk_clean_sheets'],
          'goals': data['gk_goals'],
          'assists': data['gk_assists'],
          'wins': data['gk_wins'],
          'draws': data['gk_draws'],
          'losses': data['gk_losses'],
          'nota': calculateFinalRating(
            ratings: data['gk_ratings'] as List<double>,
            useEMA: false,
          ),
        });
      }
    });
    _applyGkSorting(sortedGkList);

    if (mounted) {
      setState(() {
        leaderboard = sortedList;
        gkLeaderboard = sortedGkList;
        isLoading = false;
        _errorMessage = null;
        _showingCachedData = showingCachedData;
      });
    }
  }

  /// Valor e rótulo em destaque do goleiro, conforme o "Ordenar por".
  (String, String, String) _gkMetric(Map<String, dynamic> p) {
    switch (_gkSortColumn) {
      case 'nota':
        return ((p['nota'] as num).toStringAsFixed(1), 'Nota', 'Nota');
      case 'games':
        return ('${p['games']}', 'Jogos', 'Jgs');
      case 'conceded':
        return ('${p['conceded']}', 'Gols sofridos', 'GS');
      case 'goals':
        return ('${p['goals']}', 'Gols', 'Gols');
      case 'assists':
        return ('${p['assists']}', 'Assistências', 'Ast');
      case 'clean_sheets':
      default:
        return ('${p['clean_sheets']}', 'Jogos sem sofrer gol', 'CS');
    }
  }

  /// Linha de detalhes do goleiro: tudo que NÃO é o critério em destaque.
  String _gkDetail(Map<String, dynamic> p) {
    final parts = <String>[
      if (_gkSortColumn != 'clean_sheets')
        '${p['clean_sheets'] ?? 0} sem sofrer',
      if (_gkSortColumn != 'conceded') '${p['conceded'] ?? 0} sofridos',
      if (_gkSortColumn != 'goals') '⚽ ${p['goals'] ?? 0}',
      if (_gkSortColumn != 'assists') '👟 ${p['assists'] ?? 0}',
    ];
    return parts.join(' · ');
  }

  static String _jogosLabel(int n) => '$n ${n == 1 ? 'jogo' : 'jogos'}';

  void _applyGkSorting(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      int cmp = 0;
      switch (_gkSortColumn) {
        case 'nota':
          cmp = (a['nota'] as num).compareTo(b['nota'] as num);
          break;
        case 'games':
          cmp = (a['games'] as num).compareTo(b['games'] as num);
          break;
        case 'clean_sheets':
          cmp = (a['clean_sheets'] as num).compareTo(b['clean_sheets'] as num);
          break;
        case 'conceded':
          // Menos gols sofridos é melhor
          cmp = (b['conceded'] as num).compareTo(a['conceded'] as num);
          break;
        case 'goals':
          cmp = (a['goals'] as num).compareTo(b['goals'] as num);
          break;
        case 'assists':
          cmp = (a['assists'] as num).compareTo(b['assists'] as num);
          break;
        default:
          cmp = (a[_gkSortColumn] as num).compareTo(b[_gkSortColumn] as num);
      }

      if (cmp == 0 && _gkSortColumn != 'nota')
        cmp = (a['nota'] as num).compareTo(b['nota'] as num);
      if (cmp == 0 && _gkSortColumn != 'clean_sheets')
        cmp = (a['clean_sheets'] as num).compareTo(b['clean_sheets'] as num);

      return _gkSortDescending ? -cmp : cmp;
    });
  }

  void _onGkSortChanged(String? newValue) {
    if (newValue == null) return;
    setState(() {
      if (_gkSortColumn == newValue) {
        _gkSortDescending = !_gkSortDescending;
      } else {
        _gkSortColumn = newValue;
        _gkSortDescending = true;
      }
      _applyGkSorting(gkLeaderboard);
    });
  }

  void _applySorting(List<Map<String, dynamic>> list) {
    list.sort((a, b) {
      int cmp = 0;

      switch (_sortColumn) {
        case 'ga':
          cmp = (a['ga'] as num).compareTo(b['ga'] as num);
          break;
        case 'goals':
          cmp = (a['goals'] as num).compareTo(b['goals'] as num);
          break;
        case 'nota':
          cmp = (a['nota'] as num).compareTo(b['nota'] as num);
          break;
        case 'assists':
          cmp = (a['assists'] as num).compareTo(b['assists'] as num);
          break;
        case 'wins':
          cmp = (a['wins'] as num).compareTo(b['wins'] as num);
          break;
        case 'games':
          cmp = (a['games'] as num).compareTo(b['games'] as num);
          break;
        default:
          cmp = (a[_sortColumn] as num).compareTo(b[_sortColumn] as num);
      }

      if (cmp == 0 && _sortColumn != 'ga')
        cmp = (a['ga'] as num).compareTo(b['ga'] as num);
      if (cmp == 0 && _sortColumn != 'goals')
        cmp = (a['goals'] as num).compareTo(b['goals'] as num);
      if (cmp == 0 && _sortColumn != 'nota')
        cmp = (a['nota'] as num).compareTo(b['nota'] as num);

      return _sortDescending ? -cmp : cmp;
    });
  }

  void _onSortChanged(String? newColumn) {
    if (newColumn == null) return;
    setState(() {
      _sortColumn = newColumn;
      _sortDescending = true;
      final copy = List<Map<String, dynamic>>.from(leaderboard);
      _applySorting(copy);
      leaderboard = copy;
    });
  }


  // ─────────────────────────────────────────────────────────────
  // SCREENSHOT / SHARE
  // ─────────────────────────────────────────────────────────────

  Future<void> _shareRanking() async {
    if (kIsWeb) return;
    setState(() => _isSharingScreenshot = true);
    await Future.delayed(const Duration(milliseconds: 80));

    try {
      final image = await _screenshotController.capture(pixelRatio: 2.5);
      if (image == null) return;

      await shareRankingImage(image);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao compartilhar: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharingScreenshot = false);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // MODAL "VER TODOS" — tabela completa com sort nas colunas
  // ─────────────────────────────────────────────────────────────

  void _showFullRankingModal() {
    // Cópia independente com sua própria ordenação
    String modalSort = _sortColumn;
    bool modalDesc = _sortDescending;
    List<Map<String, dynamic>> modalList = List<Map<String, dynamic>>.from(
      leaderboard,
    );

    void applyModalSort(StateSetter setModal) {
      modalList.sort((a, b) {
        int cmp = 0;
        switch (modalSort) {
          case 'ga':
            cmp = (a['ga'] as num).compareTo(b['ga'] as num);
            break;
          case 'goals':
            cmp = (a['goals'] as num).compareTo(b['goals'] as num);
            break;
          case 'nota':
            cmp = (a['nota'] as num).compareTo(b['nota'] as num);
            break;
          case 'assists':
            cmp = (a['assists'] as num).compareTo(b['assists'] as num);
            break;
          case 'wins':
            cmp = (a['wins'] as num).compareTo(b['wins'] as num);
            break;
          case 'games':
            cmp = (a['games'] as num).compareTo(b['games'] as num);
            break;
          default:
            cmp = (a[modalSort] as num).compareTo(b[modalSort] as num);
        }
        if (cmp == 0 && modalSort != 'ga')
          cmp = (a['ga'] as num).compareTo(b['ga'] as num);
        if (cmp == 0 && modalSort != 'goals')
          cmp = (a['goals'] as num).compareTo(b['goals'] as num);
        if (cmp == 0 && modalSort != 'nota')
          cmp = (a['nota'] as num).compareTo(b['nota'] as num);
        return modalDesc ? -cmp : cmp;
      });
      setModal(() {});
    }

    Widget colHeader(
      String label,
      String col,
      double width,
      StateSetter setModal,
    ) {
      final bool active = modalSort == col;
      return GestureDetector(
        onTap: () {
          if (modalSort == col) {
            modalDesc = !modalDesc;
          } else {
            modalSort = col;
            modalDesc = true;
          }
          applyModalSort(setModal);
        },
        child: SizedBox(
          width: width,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: active ? Colors.white : Colors.white54,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
              Icon(
                active
                    ? (modalDesc
                          ? Icons.arrow_downward_rounded
                          : Icons.arrow_upward_rounded)
                    : Icons.unfold_more_rounded,
                size: 10,
                color: active ? Colors.white70 : Colors.white24,
              ),
            ],
          ),
        ),
      );
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.deepBlue,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModal) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.88,
              minChildSize: 0.5,
              maxChildSize: 0.95,
              builder: (_, scrollCtrl) {
                return Column(
                  children: [
                    // Handle + título
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 16,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.headerBlue,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 40,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Ranking Completo',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Cabeçalho das colunas
                    Container(
                      color: AppColors.headerBlue.withValues(alpha: 0.7),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: Row(
                        children: [
                          const SizedBox(width: 28), // posição
                          const SizedBox(width: 32), // avatar
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Jogador',
                              style: const TextStyle(
                                color: Colors.white38,
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          colHeader('Nota', 'nota', 40, setModal),
                          const SizedBox(width: 8),
                          colHeader('G+A', 'ga', 40, setModal),
                          const SizedBox(width: 8),
                          colHeader('G', 'goals', 22, setModal),
                          const SizedBox(width: 2),
                          colHeader('A', 'assists', 22, setModal),
                          const SizedBox(width: 6),
                          colHeader('V', 'wins', 22, setModal),
                          const SizedBox(width: 4),
                          const Text(
                            '/',
                            style: TextStyle(
                              color: Colors.white12,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(width: 4),
                          colHeader('E', 'draws', 22, setModal),
                          const SizedBox(width: 4),
                          const Text(
                            '/',
                            style: TextStyle(
                              color: Colors.white12,
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(width: 4),
                          colHeader('D', 'losses', 22, setModal),
                          const SizedBox(width: 8),
                          colHeader('Jgs', 'games', 28, setModal),
                        ],
                      ),
                    ),
                    const Divider(color: Colors.white12, height: 1),
                    // Lista
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        padding: const EdgeInsets.only(bottom: 24),
                        itemCount: modalList.length,
                        itemBuilder: (_, i) {
                          final player = modalList[i];
                          final double nota = player['nota'] as double;
                          return GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PlayerDetailScreen(
                                  groupId: widget.groupId,
                                  tournamentId: widget.tournamentId,
                                  playerId: player['id'].toString(),
                                  initialPlayerName: player['name'],
                                ),
                              ),
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: i.isOdd
                                    ? Colors.white.withValues(alpha: 0.03)
                                    : Colors.transparent,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 28,
                                    child: Text(
                                      '${i + 1}',
                                      style: const TextStyle(
                                        color: Colors.white30,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  RankAvatar(player: player, size: 32),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: RankName(player: player, style: const TextStyle(fontSize: 13)),
                                  ),
                                  // Nota
                                  SizedBox(width: 48, child: Center(child: RatingPill(rating: nota, fontSize: 12))),
                                  const SizedBox(width: 8),
                                  // G+A
                                  SizedBox(
                                    width: 40,
                                    child: Text(
                                      '${player['ga']}',
                                      style: const TextStyle(
                                        color: AppColors.highlightGreen,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // G
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${player['goals']}',
                                      style: const TextStyle(
                                        color: Colors.greenAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  // A
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${player['assists']}',
                                      style: const TextStyle(
                                        color: Colors.lightBlueAccent,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  // V/E/D
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${player['wins']}',
                                      style: const TextStyle(
                                        color: Colors.greenAccent,
                                        fontSize: 11,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Text(
                                    '/',
                                    style: const TextStyle(
                                      color: Colors.white24,
                                      fontSize: 11,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${player['draws']}',
                                      style: const TextStyle(
                                        color: Colors.orangeAccent,
                                        fontSize: 11,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  Text(
                                    '/',
                                    style: const TextStyle(
                                      color: Colors.white24,
                                      fontSize: 11,
                                    ),
                                  ),
                                  SizedBox(
                                    width: 22,
                                    child: Text(
                                      '${player['losses']}',
                                      style: const TextStyle(
                                        color: Colors.redAccent,
                                        fontSize: 11,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  // Jogos
                                  SizedBox(
                                    width: 28,
                                    child: Text(
                                      '${player['games']}',
                                      style: const TextStyle(
                                        color: Colors.white38,
                                        fontSize: 11,
                                      ),
                                      textAlign: TextAlign.right,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _showFullGkRankingModal() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.9,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (context, scrollController) {
            return StatefulBuilder(
              builder: (ctx, setModalState) {
                void sort(String column) {
                  setModalState(() {
                    if (_gkSortColumn == column) {
                      _gkSortDescending = !_gkSortDescending;
                    } else {
                      _gkSortColumn = column;
                      _gkSortDescending = true;
                    }
                    _applyGkSorting(gkLeaderboard);
                  });
                  setState(() {});
                }

                return Container(
                  decoration: const BoxDecoration(
                    color: AppColors.deepBlue,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Handle
                      Container(
                        margin: const EdgeInsets.symmetric(vertical: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white24,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      // Header
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 8,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Ranking Completo (Goleiros)',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(
                                Icons.close,
                                color: Colors.white54,
                              ),
                            ),
                          ],
                        ),
                      ),
                      // Table Header
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.headerBlue.withValues(alpha: 0.5),
                          border: const Border(
                            bottom: BorderSide(color: Colors.white10),
                          ),
                        ),
                        child: Row(
                          children: [
                            const SizedBox(
                              width: 30,
                              child: Text(
                                'Pos',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            const SizedBox(width: 32), // Espaço avatar
                            const Expanded(
                              child: Text(
                                'Jogador',
                                style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                            _gkSortHeader(
                              'Nota',
                              'nota',
                              Colors.greenAccent,
                              sort,
                            ),
                            const SizedBox(width: 8),
                            _gkSortHeader(
                              'CS',
                              'clean_sheets',
                              Colors.blueAccent,
                              sort,
                            ),
                            const SizedBox(width: 8),
                            _gkSortHeader(
                              'GS',
                              'conceded',
                              Colors.redAccent,
                              sort,
                            ),
                            const SizedBox(width: 8),
                            _gkSortHeader('Jgs', 'games', Colors.white54, sort),
                            const SizedBox(width: 8),
                            _gkSortHeader('G', 'goals', Colors.white54, sort),
                            const SizedBox(width: 8),
                            _gkSortHeader('A', 'assists', Colors.white54, sort),
                          ],
                        ),
                      ),
                      // List
                      Expanded(
                        child: ListView.separated(
                          controller: scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: gkLeaderboard.length,
                          separatorBuilder: (c, i) =>
                              const Divider(color: Colors.white10, height: 1),
                          itemBuilder: (c, i) {
                            final player = gkLeaderboard[i];
                            return ListTile(
                              dense: true,
                              leading: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 24,
                                    child: Text(
                                      '${i + 1}',
                                      style: TextStyle(
                                        color: i < 3
                                            ? AppColors.accentBlue
                                            : Colors.white38,
                                        fontWeight: i < 3
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                  RankAvatar(player: player, size: 28),
                                ],
                              ),
                              title: RankName(player: player, style: const TextStyle(fontSize: 13)),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Nota
                                  SizedBox(width: 48, child: Center(child: RatingPill(rating: player['nota'] as double, fontSize: 12))),
                                  for (final col in const [
                                    ['clean_sheets', Colors.blueAccent],
                                    ['conceded', Colors.redAccent],
                                    ['games', Colors.white38],
                                    ['goals', Colors.white38],
                                    ['assists', Colors.white38],
                                  ]) ...[
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      width: 25,
                                      child: Text(
                                        '${player[col[0] as String] ?? 0}',
                                        style: TextStyle(
                                          color: _gkSortColumn == col[0]
                                              ? Colors.white
                                              : col[1] as Color,
                                          fontWeight: _gkSortColumn == col[0]
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          fontSize: 11,
                                        ),
                                        textAlign: TextAlign.center,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _gkSortHeader(
    String label,
    String column,
    Color color,
    Function(String) onSort,
  ) {
    final bool active = _gkSortColumn == column;
    return GestureDetector(
      onTap: () => onSort(column),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : color,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
          const SizedBox(width: 2),
          Icon(
            active
                ? (_gkSortDescending
                      ? Icons.arrow_drop_down
                      : Icons.arrow_drop_up)
                : Icons.unfold_more,
            size: 14,
            color: active ? Colors.white : color.withValues(alpha: 0.5),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // WIDGETS AUXILIARES
  // ─────────────────────────────────────────────────────────────


  // ─── Pódio (Top 3) ───────────────────────────────────────────

  Widget _buildPodium(List<Map<String, dynamic>> top) => _podiumRow(top);

  Widget _buildGkPodium(List<Map<String, dynamic>> list) =>
      list.isEmpty ? const SizedBox.shrink() : _podiumRow(list, isGk: true);

  Widget _podiumRow(List<Map<String, dynamic>> list, {bool isGk = false}) {
    Map<String, dynamic>? at(int i) => list.length > i ? list[i] : null;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _podiumSlot(at(1), 2, 72, AppColors.tierSilver, isGk)),
        Expanded(child: _podiumSlot(at(0), 1, 104, AppColors.tierGold, isGk)),
        Expanded(child: _podiumSlot(at(2), 3, 52, AppColors.tierBronzeAccent, isGk)),
      ],
    );
  }

  void _openPlayer(Map<String, dynamic> player) => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PlayerDetailScreen(
            groupId: widget.groupId,
            tournamentId: widget.tournamentId,
            playerId: player['id'].toString(),
            initialPlayerName: player['name'],
          ),
        ),
      );

  Widget _podiumSlot(
    Map<String, dynamic>? player,
    int position,
    double barHeight,
    Color medal,
    bool isGk,
  ) {
    if (player == null) return const SizedBox.shrink();

    final bool first = position == 1;
    final double nota = player['nota'] as double;
    final cosmetic = cosmeticOfMap(player);
    final String metric = isGk
        ? _gkMetric(player).$1
        : '${(player['goals'] as int) + (player['assists'] as int)}';
    final String metricLabel = isGk ? _gkMetric(player).$2 : 'G+A';

    return GestureDetector(
      onTap: () => _openPlayer(player),
      onLongPress: () => showPlayerCardPeek(context, player),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          RankAvatar(player: player, size: first ? 56 : 44, glow: true),
          if (cosmetic.stars > 0) ...[
            const SizedBox(height: 2),
            StarsBadge(stars: cosmetic.stars, compact: true, size: 12),
          ],
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: RankName(
              player: player,
              showStars: false,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: first ? 14 : 12),
            ),
          ),
          const SizedBox(height: 6),
          Text(metric, style: AppTheme.number(fontSize: 20)),
          Text(
            metricLabel,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
          if (!isGk) ...[
            const SizedBox(height: 4),
            GoalsAssistsText(
              goals: player['goals'] as int,
              assists: player['assists'] as int,
            ),
          ] else ...[
            const SizedBox(height: 4),
            Text(
              _gkDetail(player),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
            ),
          ],
          const SizedBox(height: 6),
          RatingPill(rating: nota, fontSize: first ? 15 : 13),
          const SizedBox(height: 6),
          Text(
            _jogosLabel(player['games'] as int),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
          ),
          WdlText(
            wins: player['wins'] as int,
            draws: player['draws'] as int,
            losses: player['losses'] as int,
            fontSize: 10,
          ),
          const SizedBox(height: 6),
          Container(
            height: barHeight,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [medal.withValues(alpha: 0.2), medal.withValues(alpha: 0)],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
              border: Border(top: BorderSide(color: medal, width: 2)),
            ),
            alignment: Alignment.topCenter,
            padding: const EdgeInsets.only(top: 8),
            child: Text('$position', style: AppTheme.number(fontSize: 22, color: medal)),
          ),
        ],
      ),
    );
  }

  // ─── 4º ao 8º lugar ─────────────────────────

  Widget _buildTop4To8(List<Map<String, dynamic>> items, {bool isGk = false}) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      children: List.generate(items.length, (i) {
        final player = items[i];
        final int games = player['games'] as int;
        final String metric = isGk
            ? _gkMetric(player).$1
            : '${(player['goals'] as int) + (player['assists'] as int)}';
        final String metricLabel = isGk ? _gkMetric(player).$3 : 'G+A';

        return GestureDetector(
          onTap: () => _openPlayer(player),
          onLongPress: () => showPlayerCardPeek(context, player),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.headerBlue,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: Text(
                    '${i + 4}',
                    style: AppTheme.number(fontSize: 14, color: AppColors.textDim),
                  ),
                ),
                RankAvatar(player: player, size: 40),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      RankName(player: player),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!isGk)
                            Text(
                              '⚽ ${player['goals']} · 👟 ${player['assists']} · ',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            )
                          else
                            Text(
                              '${_gkDetail(player)} · ',
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                          Text(
                            '$games ${games == 1 ? 'jogo' : 'jogos'} · ',
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          WdlText(
                            wins: player['wins'] as int,
                            draws: player['draws'] as int,
                            losses: player['losses'] as int,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(metric, style: AppTheme.number(fontSize: 20)),
                    Text(
                      metricLabel,
                      style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(width: 10),
                RatingPill(rating: player['nota'] as double),
              ],
            ),
          ),
        );
      }),
    );
  }

  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      appBar: AppBar(
        backgroundColor: AppColors.headerBlue,
        iconTheme: const IconThemeData(color: AppColors.textWhite),
        title: const Text(
          'Ranking da Pelada',
          style: TextStyle(color: AppColors.textWhite),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          if (!kIsWeb && !isLoading && leaderboard.isNotEmpty)
            _isSharingScreenshot
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                  )
                : IconButton(
                    icon: const Icon(
                      Icons.share_rounded,
                      color: AppColors.textWhite,
                    ),
                    tooltip: 'Compartilhar ranking',
                    onPressed: _shareRanking,
                  ),
        ],
      ),
      body: Column(
        children: [
          // ── Linha / Goleiros / Melhor Time toggle ────────────
          Container(
            color: AppColors.headerBlue,
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedTab = 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _selectedTab == 0
                                ? AppColors.accentBlue
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Linha',
                        style: TextStyle(
                          color: _selectedTab == 0
                                ? AppColors.textWhite
                                : Colors.white54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedTab = 1),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _selectedTab == 1
                                ? AppColors.accentBlue
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Goleiros',
                        style: TextStyle(
                          color: _selectedTab == 1
                                ? AppColors.textWhite
                                : Colors.white54,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _selectedTab = 2),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: _selectedTab == 2
                                ? AppColors.accentBlue
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.emoji_events,
                            size: 15,
                            color: _selectedTab == 2 ? Colors.amber : Colors.white54,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Melhor Time',
                            style: TextStyle(
                              color: _selectedTab == 2
                                    ? AppColors.textWhite
                                    : Colors.white54,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (_showingCachedData && !isLoading) _buildOfflineNotice(),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorView()
                    : _selectedTab == 0
                        ? _buildFieldRankingView()
                        : _selectedTab == 1
                            ? _buildGkRankingView()
                            : _buildBestTeamView(),
          ),
        ],
      ),
    );
  }

  Widget _buildOfflineNotice() {
    return Container(
      width: double.infinity,
      color: AppColors.headerBlue.withValues(alpha: 0.7),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, color: Colors.white54, size: 14),
          SizedBox(width: 6),
          Flexible(
            child: Text(
              'Sem conexão. Mostrando dados salvos.',
              style: TextStyle(color: Colors.white60, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Colors.white38, size: 40),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54),
            ),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _calculateRankings,
              child: const Text(
                'Tentar novamente',
                style: TextStyle(color: AppColors.accentBlue),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFieldRankingView() {
    if (leaderboard.isEmpty) {
      return const Center(
        child: Text(
          'Sem jogadores registrados.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return Screenshot(
      controller: _screenshotController,
      child: Container(
        color: AppColors.deepBlue,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.headerBlue.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Text(
                      'Ordenar por',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _sortColumn,
                          dropdownColor: AppColors.headerBlue,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.white54,
                          ),
                          isDense: true,
                          items: _sortOptions
                              .map(
                                (opt) => DropdownMenuItem<String>(
                                  value: opt['value'],
                                  child: Text(opt['label']!),
                                ),
                              )
                              .toList(),
                          onChanged: _onSortChanged,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Como a nota é calculada',
                      child: InkWell(
                        onTap: _showFieldRatingInfoDialog,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white38,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
                child: _buildPodium(leaderboard.take(3).toList()),
              ),
              const SizedBox(height: 20),
              const Divider(
                color: Colors.white12,
                height: 1,
                indent: 12,
                endIndent: 12,
              ),
              const SizedBox(height: 8),
              if (leaderboard.length > 3)
                _buildTop4To8(
                  leaderboard.sublist(3, leaderboard.length.clamp(3, 8)),
                ),
              if (leaderboard.length > 8) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(
                      Icons.format_list_numbered_rounded,
                      size: 18,
                    ),
                    label: Text(
                      'Ver todos (${leaderboard.length} jogadores)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: _showFullRankingModal,
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  void _showFieldRatingInfoDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.deepBlue,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppColors.headerBlue,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.calculate_rounded, color: Colors.amber, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Como a Nota é Calculada',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Fórmula do Jogador de Linha',
                            style: TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white38, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _infoSection(
                        '📊 Nota Base',
                        'Toda partida começa com nota base de 6.5.',
                        Colors.white70,
                      ),
                      const SizedBox(height: 14),
                      _infoSection(
                        '🏆 Resultado',
                        'Vitória: +1.5\nEmpate: 0\nDerrota: −1.5',
                        Colors.greenAccent,
                      ),
                      const SizedBox(height: 14),
                      _infoSection(
                        '⚽ Gols e Assistências',
                        'Gol marcado: +0.9\nAssistência: +0.8\nGol Contra: −1.0\nHat-trick (3+ gols): +0.5 bônus\nPlaymaker (3+ assists): +0.5 bônus',
                        AppColors.highlightGreen,
                      ),
                      const SizedBox(height: 14),
                      _infoSection(
                        '🛡️ Defesa',
                        'Bônus se o time marcou pelo menos 1 gol: +0.3\nCada gol sofrido pelo time: −0.3\nBônus de Clean Sheet (vitória/empate): +0.5',
                        Colors.blueAccent,
                      ),
                      const SizedBox(height: 14),
                      _infoSection(
                        '📊 Diferença de Gols',
                        'Cada gol de diferença: +0.1 (vitória) ou −0.1 (derrota)',
                        Colors.purpleAccent,
                      ),
                      const SizedBox(height: 14),
                      _infoSection(
                        '🟨 Disciplina',
                        'Cartão Amarelo: −1.0\nCartão Vermelho: −2.0',
                        Colors.orangeAccent,
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.headerBlue,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '💡 Exemplo',
                              style: TextStyle(
                                color: Colors.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Jogador venceu, fez 1 gol, time marcou 2 e sofreu 1:',
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            _exampleRow('Base', '6.5'),
                            _exampleRow('Vitória', '+1.5'),
                            _exampleRow('1 Gol', '+0.9'),
                            _exampleRow('Bônus Time Marcou', '+0.3'),
                            _exampleRow('1 Gol Sofrido', '−0.3'),
                            _exampleRow('Diferença (2−1=1)', '+0.1'),
                            const Divider(color: Colors.white12, height: 16),
                            _exampleRow('Nota Final', '9.0', highlight: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '* A nota final é limitada entre 0.0 e 10.0.',
                        style: TextStyle(color: Colors.white24, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showGkRatingInfoDialog() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.deepBlue,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                decoration: const BoxDecoration(
                  color: AppColors.headerBlue,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(20),
                    topRight: Radius.circular(20),
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.amber.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.calculate_rounded, color: Colors.amber, size: 20),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Como a Nota é Calculada',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            'Fórmula do Goleiro',
                            style: TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white38, size: 20),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
              ),
              // Content
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Base
                      _infoSection(
                        '📊 Nota Base',
                        'Toda partida começa com nota base de 6.5.',
                        Colors.white70,
                      ),
                      const SizedBox(height: 14),
                      // Result
                      _infoSection(
                        '🏆 Resultado',
                        'Vitória: +1.5\nEmpate: 0\nDerrota: −1.5',
                        Colors.greenAccent,
                      ),
                      const SizedBox(height: 14),
                      // Clean Sheet
                      _infoSection(
                        '🧤 Clean Sheet (Sem Tomar Gol)',
                        'Ganhou ou empatou sem tomar gol: +1.5\n(Bônus maior que o de jogadores de linha)',
                        Colors.cyanAccent,
                      ),
                      const SizedBox(height: 14),
                      // Gols Sofridos
                      _infoSection(
                        '🥅 Gols Sofridos',
                        'Cada gol sofrido: −0.5\n(Penalidade maior que jogadores de linha: −0.3)',
                        Colors.redAccent,
                      ),
                      const SizedBox(height: 14),
                      // Gols / Assists
                      _infoSection(
                        '⚽ Gols e Assistências',
                        'Gol marcado: +0.9\nAssistência: +0.8',
                        AppColors.highlightGreen,
                      ),
                      const SizedBox(height: 14),
                      // Disciplina
                      _infoSection(
                        '🟨 Disciplina',
                        'Cartão Amarelo: −1.0\nCartão Vermelho: −2.0',
                        Colors.orangeAccent,
                      ),
                      const SizedBox(height: 20),
                      // Example
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.headerBlue,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '💡 Exemplo',
                              style: TextStyle(
                                color: Colors.amber,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Goleiro ganhou, tomou 1 gol:',
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            _exampleRow('Base', '6.5'),
                            _exampleRow('Vitória', '+1.5'),
                            _exampleRow('1 Gol Sofrido', '−0.5'),
                            const Divider(color: Colors.white12, height: 16),
                            _exampleRow('Nota Final', '7.5', highlight: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: Colors.cyanAccent.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.2)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              '🌟 Clean Sheet (sem tomar gol, vitória):',
                              style: TextStyle(color: Colors.white70, fontSize: 12),
                            ),
                            const SizedBox(height: 4),
                            _exampleRow('Base', '6.5'),
                            _exampleRow('Vitória', '+1.5'),
                            _exampleRow('Clean Sheet', '+1.5'),
                            const Divider(color: Colors.white12, height: 16),
                            _exampleRow('Nota Final', '9.5', highlight: true),
                          ],
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '* A nota final é limitada entre 0.0 e 10.0.',
                        style: TextStyle(color: Colors.white24, fontSize: 10),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoSection(String title, String body, Color color) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 3,
          height: 44,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                body,
                style: const TextStyle(color: Colors.white60, fontSize: 12, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _exampleRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: highlight ? Colors.white : Colors.white54,
              fontSize: 12,
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: highlight ? Colors.amber : Colors.white70,
              fontSize: 12,
              fontWeight: highlight ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildGkRankingView() {
    if (gkLeaderboard.isEmpty) {
      return const Center(
        child: Text(
          'Sem goleiros registrados.',
          style: TextStyle(color: Colors.white54),
        ),
      );
    }

    final top4to8 = gkLeaderboard.skip(3).take(5).toList();

    return Screenshot(
      controller: _screenshotController,
      child: Container(
        color: AppColors.deepBlue,
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: AppColors.headerBlue.withValues(alpha: 0.6),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Text(
                      'Ordenar por',
                      style: TextStyle(color: Colors.white54, fontSize: 12),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _gkSortColumn,
                          dropdownColor: AppColors.headerBlue,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                          ),
                          icon: const Icon(
                            Icons.arrow_drop_down,
                            color: Colors.white54,
                          ),
                          isDense: true,
                          items: _gkSortOptions
                              .map(
                                (opt) => DropdownMenuItem<String>(
                                  value: opt['value'],
                                  child: Text(opt['label']!),
                                ),
                              )
                              .toList(),
                          onChanged: _onGkSortChanged,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Tooltip(
                      message: 'Como a nota é calculada',
                      child: InkWell(
                        onTap: _showGkRatingInfoDialog,
                        borderRadius: BorderRadius.circular(20),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.info_outline_rounded,
                            color: Colors.white38,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 24, 12, 0),
                child: _buildGkPodium(gkLeaderboard.take(3).toList()),
              ),
              const SizedBox(height: 20),
              const Divider(
                color: Colors.white12,
                height: 1,
                indent: 12,
                endIndent: 12,
              ),
              const SizedBox(height: 8),
              if (gkLeaderboard.length > 3) _buildTop4To8(top4to8, isGk: true),
              if (gkLeaderboard.length > 3) ...[
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white24),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    icon: const Icon(
                      Icons.format_list_numbered_rounded,
                      size: 18,
                    ),
                    label: Text(
                      'Ver todos (${gkLeaderboard.length} goleiros)',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    onPressed: _showFullGkRankingModal,
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBestTeamView() {
    if (_bestTeam == null || _bestTeam!.matches == 0) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('🏆', style: TextStyle(fontSize: 40)),
              SizedBox(height: 12),
              Text(
                'Nenhum time completou partidas suficientes',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'As estatísticas do melhor time serão exibidas assim que as partidas forem concluídas.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    final team = _bestTeam!;
    final lineCount = team.playerIds.length > 1 ? team.playerIds.length - 1 : 1;
    final formation = formationRows(lineCount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Card Principal
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.amber.withValues(alpha: 0.6), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.amber.withValues(alpha: 0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.amber.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: const Text('🏆', style: TextStyle(fontSize: 26)),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Melhor Time da Pelada',
                          style: TextStyle(
                            color: Colors.amber,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'A formação de linha mais vitoriosa do dia',
                          style: TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(color: Colors.white10),
              const SizedBox(height: 12),

              // Lista de Jogadores do Time Campeão
              const Text(
                'ESCALAÇÃO CAMPEÃ',
                style: TextStyle(
                  color: Colors.white60,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final pid in team.playerIds)
                    _buildBestTeamPlayerChip(pid, team.playerGoals[pid] ?? 0),
                ],
              ),
              const SizedBox(height: 20),

              // Métricas da Pelada
              Row(
                children: [
                  Expanded(
                    child: _buildMetricMiniCard(
                      label: 'Vitórias',
                      value: '${team.wins}',
                      sub: 'em ${team.matches} jogos (${team.winRate.toStringAsFixed(0)}%)',
                      color: AppColors.highlightGreen,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricMiniCard(
                      label: 'Gols Pró',
                      value: '${team.goalsFor}',
                      sub: '${team.goalsForAvg.toStringAsFixed(1)} por partida',
                      color: AppColors.accentBlue,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _buildMetricMiniCard(
                      label: 'Saldo de Gols',
                      value: '${team.goalDiff >= 0 ? '+' : ''}${team.goalDiff}',
                      sub: '${team.goalsAgainst} sofridos',
                      color: team.goalDiff >= 0 ? AppColors.highlightGreen : Colors.redAccent,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _buildMetricMiniCard(
                      label: 'Clean Sheets',
                      value: '${team.cleanSheets}',
                      sub: 'jogos sem sofrer gol',
                      color: Colors.amber,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Mini Campinho Tático
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF1E3A6E)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.stadium, color: AppColors.highlightGreen, size: 18),
                      SizedBox(width: 8),
                      Text(
                        'Campinho Tático do Dia',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    formationRowsLabel(formation),
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                height: 180,
                decoration: BoxDecoration(
                  color: const Color(0xFF184E28),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white24),
                ),
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final pid in team.playerIds)
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: AppColors.deepBlue,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.amber, width: 1.5),
                              ),
                              clipBehavior: Clip.antiAlias,
                              alignment: Alignment.center,
                              child: _buildAvatarImage(pid, size: 38),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              constraints: const BoxConstraints(maxWidth: 60),
                              child: Text(
                                _playerNames[pid] ?? pid,
                                style: const TextStyle(color: Colors.white, fontSize: 10),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarImage(String pid, {double size = 38}) {
    final icon = _playerIcons[pid];
    final initial = (_playerNames[pid] ?? pid).isNotEmpty
        ? (_playerNames[pid] ?? pid).substring(0, 1).toUpperCase()
        : '?';

    if (icon != null && icon.isNotEmpty) {
      if (icon.startsWith('http://') || icon.startsWith('https://')) {
        return Image.network(
          icon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackInitial(initial),
        );
      } else {
        return Image.asset(
          icon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _buildFallbackInitial(initial),
        );
      }
    }
    return _buildFallbackInitial(initial);
  }

  Widget _buildFallbackInitial(String initial) {
    return Text(
      initial,
      style: const TextStyle(
        color: Colors.white,
        fontWeight: FontWeight.bold,
        fontSize: 13,
      ),
    );
  }

  Widget _buildBestTeamPlayerChip(String pid, int goals) {
    final name = _playerNames[pid] ?? pid;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF1E3A6E)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.amber, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: _buildAvatarImage(pid, size: 20),
          ),
          const SizedBox(width: 6),
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          if (goals > 0) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '⚽ $goals',
                style: const TextStyle(
                  color: Colors.amber,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetricMiniCard({
    required String label,
    required String value,
    required String sub,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFF1E3A6E)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white60, fontSize: 11)),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(sub, style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ],
      ),
    );
  }
}
