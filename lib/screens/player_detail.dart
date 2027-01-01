import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:collection/collection.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/season_model.dart';
import '../models/player_badge_model.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/utils/badge_utils.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/constants.dart';
import '../utils/player_identity.dart';
import '../utils/player_session_summary.dart';
import '../widgets/player/player_audio_picker_dialog.dart';
import '../widgets/player/player_badge_dialogs.dart';
import '../widgets/player/player_badges_section.dart';
import '../widgets/player/player_community_dialog.dart';
import '../widgets/player/player_compare_dialog.dart';
import '../widgets/player/player_evolution_chart.dart';
import '../widgets/player/player_name_dialog.dart';
import '../widgets/player/player_overall_section.dart';
import '../widgets/player/player_radar_chart.dart';
import '../utils/overall_calculator.dart';
import '../utils/share_helper.dart';
import '../utils/concurrent_edit_guard.dart';
import '../utils/rating_calculator.dart';
import '../utils/stats_calculator.dart';
import '../utils/group_history_mapper.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/player_stat_distribution.dart';
import '../widgets/player/fifa_card.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_page_header.dart';
import '../widgets/shared/app_period_filter.dart';
import '../widgets/shared/app_sheet_drag_handle.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/icon_picker_modal.dart';
import '../widgets/stats/player_stat_distribution_card.dart';
import '../services/group_bootstrap.dart';
import 'year_retrospective_screen.dart';

class PlayerDetailScreen extends StatefulWidget {
  final String groupId;
  final String playerId;
  final String? initialPlayerName;
  final String? playerIcon;
  final String? tournamentId;

  const PlayerDetailScreen({
    super.key,
    required this.groupId,
    required this.playerId,
    this.initialPlayerName,
    this.playerIcon,
    this.tournamentId,
  });

  @override
  State<PlayerDetailScreen> createState() => _PlayerDetailScreenState();
}

class _PlayerDetailScreenState extends State<PlayerDetailScreen> {
  bool isLoading = true;
  int? rankPosition;
  int totalPlayers = 0;
  String playerName = '';
  String? resolvedIcon;
  String? _pendingIcon;
  final GlobalKey _cardShareKey = GlobalKey();
  bool _sharingCard = false;

  Future<void> _sharePlayerCard() async {
    if (_sharingCard || kIsWeb) return;
    setState(() => _sharingCard = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary = _cardShareKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) {
        throw Exception('Carta ainda não está pronta para compartilhar.');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      if (byteData == null) {
        throw Exception('Não foi possível gerar a imagem da carta.');
      }
      await shareRankingImage(byteData.buffer.asUint8List());
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível compartilhar a carta: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sharingCard = false);
    }
  }
  bool _isSavingIcon = false;
  String? _creatorId;
  String? _goalSoundUrl;
  bool _isSavingAudio = false;

  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(_isAdmin);

  bool get _canEditProfile {
    if (_canAdminister) return true;
    if (AppServices.instance.features.isReadOnly) return false;
    final currentUserId = AppServices.instance.auth.currentUserId;
    return currentUserId != null && _creatorId != null && currentUserId == _creatorId;
  }

  // ── Filtro de período ────────────────────────────────────────
  // Afeta TODOS os dados da tela (nota, ranking, stats, gráfico, avançadas).
  List<dynamic> _rawHistory = []; // histórico completo, sem filtro
  List<SeasonModel> _allSeasons = [];
  String _selectedPeriodKey =
      'all'; // 'all'|'last'|'month'|'year'|'custom'|seasonId
  DateTime? _customFrom;
  DateTime? _customTo;

  // ── Gráfico ──────────────────────────────────────────────────
  List<dynamic> _allHistory = []; // histórico já filtrado (usado na tela toda)
  String _chartMetric = 'Nota'; // aba: 'Nota', 'G+A' (Gols/Assistências) ou 'Peladas'
  String _chartPeriod = 'Sessão';
  bool _chartAccumulated = false; // dia a dia (false) ou acumulado (true)
  List<Map<String, dynamic>> _chartData = [];

  // ── Aba "Peladas" (somente leitura; usa o mesmo histórico filtrado) ──
  List<PlayerSessionSummary> _sessionSummaries = const [];
  Map<String, String> _sessionTitles = {};

  Map<String, dynamic> playerStats = {
    'name': '',
    'goals': 0,
    'assists': 0,
    'ga': 0,
    'games': 0,
    'wins': 0,
    'draws': 0,
    'losses': 0,
    'nota': kRatingBase,
    'yellow': 0,
    'red': 0,
  };

  Map<String, dynamic> advancedStats = {};
  List<Map<String, dynamic>> manualBadges = [];
  List<Map<String, dynamic>> _allPlayers = [];

  bool _showRadarChart = true;
  bool _isAdmin = false;
  Set<String> _myPlayerIds = const {};
  bool _hasLoadedMyPlayers = false;
  int _loadGeneration = 0;

  bool get _canShowPlayerRetrospective {
    final features = AppServices.instance.features;
    if (features.isReadOnly) return true; // Site: todos podem ver retrospectiva
    if (!features.hasAuth) return true; // Peladex
    if (features.canAdminister(_isAdmin)) return true; // Admin pessoal
    return _hasLoadedMyPlayers && _myPlayerIds.contains(widget.playerId);
  }

  /// Atributos da comunidade (RIT/FIN/PAS/DRI/DEF/FIS + override).
  CommunityAttributes _community = CommunityAttributes.empty;

  @override
  void initState() {
    super.initState();
    _loadPreferences();
    _loadPlayerDetails();
    _checkAdminStatus();
  }

  Future<void> _checkAdminStatus() async {
    final features = AppServices.instance.features;
    bool isAdmin = false;
    try {
      isAdmin = await AppServices.instance.permissions.isAdmin(widget.groupId);
    } catch (_) {
      isAdmin = false; // fail-safe: sem internet e sem valor guardado
    }

    Set<String> myPlayerIds = const {};
    bool hasLoadedMyPlayers = false;
    if (features.hasAuth && !features.isReadOnly) {
      try {
        final mine = await AppServices.instance.playerAccounts.getMyPlayers();
        myPlayerIds = {for (final p in mine) p.id};
        hasLoadedMyPlayers = true;
      } catch (_) {
        myPlayerIds = const {};
        hasLoadedMyPlayers = true;
      }
    }

    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
        _myPlayerIds = myPlayerIds;
        _hasLoadedMyPlayers = hasLoadedMyPlayers;
      });
    }
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _showRadarChart = prefs.getBool('show_radar_chart') ?? true;
      });
    }
  }

  // ─────────────────────────────────────────────────────────────
  // CARREGAMENTO PRINCIPAL
  // ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _mapDetailPlayers(List<PlayerModel> fetched) {
    return fetched
        .map(
          (j) => {
            'id': j.id,
            'name': j.name,
            'icon': j.avatarUrl,
            'creator_id': j.creatorId,
            'goal_sound_url': j.goalSoundUrl,
            'manual_badges': j.manualBadges.map((b) => b.toMap()).toList(),
            'community': j.community,
          },
        )
        .toList();
  }

  Future<void> _applyPlayerDetailsData({
    required List<Map<String, dynamic>> players,
    required List<dynamic> rawHistory,
    required List<SeasonModel> seasons,
  }) async {
    final Map<String, dynamic>? player = players.firstWhere(
      (p) => (p['id'] ?? '').toString() == widget.playerId,
      orElse: () => {},
    );

    final String? icon = widget.playerIcon ?? player?['icon'] as String?;
    final String resolvedName =
        (player?['name'] ?? widget.initialPlayerName ?? '').toString();

    if (player?['manual_badges'] != null) {
      manualBadges = List<Map<String, dynamic>>.from(player!['manual_badges']);

      // Update with latest templates if available
      if (await AppServices.instance.customBadges
          .hasCustomBadges(widget.groupId)) {
        final List<Map<String, dynamic>> templates = await AppServices
            .instance.customBadges
            .getCustomBadges(widget.groupId);
        for (var i = 0; i < manualBadges.length; i++) {
          final badgeId = manualBadges[i]['id'];
          Map<String, dynamic>? tpl;

          if (badgeId != null) {
            tpl = templates.firstWhereOrNull((t) => t['id'] == badgeId);
          } else {
            // Legacy fallback: match by title or icon
            tpl = templates.firstWhereOrNull(
              (t) =>
                  t['title'] == manualBadges[i]['title'] ||
                  t['icon'] == manualBadges[i]['icon'],
            );
          }

          if (tpl != null) {
            manualBadges[i]['id'] = tpl['id'];
            manualBadges[i]['title'] = tpl['title'];
            manualBadges[i]['icon'] = tpl['icon'];
          }
        }
      }
    }

    // Filtro padrão: temporada ativa (igual à tela de estatísticas do grupo).
    // Se não houver temporadas cadastradas, mostra o histórico completo.
    String defaultPeriodKey = 'all';
    if (seasons.isNotEmpty) {
      final activeSeason =
          seasons.firstWhereOrNull((s) => s.isActive) ?? seasons.first;
      defaultPeriodKey = activeSeason.id;
    }

    _community =
        (player?['community'] as CommunityAttributes?) ?? CommunityAttributes.empty;

    _rawHistory = rawHistory;
    _allSeasons = seasons;
    _allPlayers = players;
    resolvedIcon = icon;
    playerName = resolvedName;
    _creatorId = player?['creator_id']?.toString();
    _goalSoundUrl = player?['goal_sound_url']?.toString();
    _selectedPeriodKey = defaultPeriodKey;

    _applyFilter();
  }

  Future<void> _loadPlayerDetails() async {
    final generation = ++_loadGeneration;
    final hadExistingData =
        _allPlayers.isNotEmpty || _rawHistory.isNotEmpty;

    // 1. Mostra o cache local na hora (sem esperar a rede).
    if (!hadExistingData) {
      try {
        final cachedResults = await Future.wait([
          AppServices.instance.players.getCachedPlayersByGroup(widget.groupId),
          AppServices.instance.matches.getCachedMatchesByGroup(widget.groupId),
          AppServices.instance.seasons.getCachedSeasons(widget.groupId),
        ]);
        if (!mounted || generation != _loadGeneration) return;
        final cachedPlayers = cachedResults[0] as List<PlayerModel>?;
        final cachedMatches = cachedResults[1] as List<MatchModel>?;
        final cachedSeasons = cachedResults[2] as List<SeasonModel>?;

        List<Map<String, dynamic>> players =
            cachedPlayers != null ? _mapDetailPlayers(cachedPlayers) : [];

        if (players.isEmpty) {
          final prefs = await SharedPreferences.getInstance();
          final String playersKey = 'players_${widget.groupId}';
          if (prefs.containsKey(playersKey)) {
            players = ensurePlayerIds(
              List<Map<String, dynamic>>.from(
                jsonDecode(prefs.getString(playersKey)!),
              ),
            );
          }
        }

        if (!mounted || generation != _loadGeneration) return;
        if (players.isNotEmpty || cachedMatches != null) {
          final rawHistory = cachedMatches != null
              ? mapMatchesToLegacyHistory(
                  cachedMatches,
                  cachedPlayers ?? const [],
                )
              : const <dynamic>[];
          await _applyPlayerDetailsData(
            players: players,
            rawHistory: rawHistory,
            seasons: cachedSeasons ?? const [],
          );
          if (!mounted || generation != _loadGeneration) return;
          setState(() => isLoading = false);
        }
      } catch (e) {
        debugPrint('Error reading cached player details: $e');
      }
    }

    // 2. Atualiza em segundo plano pela rede; falha não apaga os dados.
    bool gotNetworkPlayers = false;
    List<Map<String, dynamic>> players = [];
    try {
      final fetched = await AppServices.instance.players.getPlayersByGroup(
        widget.groupId,
      );
      if (!mounted || generation != _loadGeneration) return;
      players = _mapDetailPlayers(fetched);
      gotNetworkPlayers = true;
    } catch (_) {}

    if (players.isEmpty && !gotNetworkPlayers) {
      // Se já estávamos exibindo cache/dados e a rede falhou, não apagamos.
      if (_allPlayers.isNotEmpty || _rawHistory.isNotEmpty) {
        if (mounted && generation == _loadGeneration && isLoading) {
          setState(() => isLoading = false);
        }
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final String playersKey = 'players_${widget.groupId}';
      if (prefs.containsKey(playersKey)) {
        players = ensurePlayerIds(
          List<Map<String, dynamic>>.from(
            jsonDecode(prefs.getString(playersKey)!),
          ),
        );
      }
    }

    if (!mounted || generation != _loadGeneration) return;

    List<dynamic> rawHistory = _rawHistory;
    try {
      final fetchedHistory = await getAllGroupMatches(widget.groupId);
      if (fetchedHistory.isNotEmpty || rawHistory.isEmpty) {
        rawHistory = fetchedHistory;
      }
    } catch (_) {}

    if (!mounted || generation != _loadGeneration) return;

    List<SeasonModel> seasons = _allSeasons;
    try {
      final fetchedSeasons = await AppServices.instance.seasons.getSeasons(
        widget.groupId,
      );
      seasons = fetchedSeasons;
    } catch (_) {}

    if (!mounted || generation != _loadGeneration) return;

    await _applyPlayerDetailsData(
      players: players,
      rawHistory: rawHistory,
      seasons: seasons,
    );
    if (!mounted || generation != _loadGeneration) return;
    setState(() => isLoading = false);
  }

  // ─────────────────────────────────────────────────────────────
  // FILTRO DE PERÍODO — recalcula TODOS os dados da tela
  // ─────────────────────────────────────────────────────────────
  List<dynamic> _computeFilteredHistory() {
    if (_rawHistory.isEmpty) return [];

    DateTime? parseDate(dynamic m) {
      if (m is! Map) return null;
      final raw = m['session_date'] ?? m['date'];
      if (raw == null) return null;
      return DateTime.tryParse(raw.toString());
    }

    if (_selectedPeriodKey == 'all') return _rawHistory;

    if (_selectedPeriodKey == 'last') {
      final sorted = List<dynamic>.from(_rawHistory)
        ..sort(
          (a, b) => (parseDate(a) ?? DateTime(0)).compareTo(
            parseDate(b) ?? DateTime(0),
          ),
        );
      final dynamic lastMatch = sorted.last;
      final dynamic lastSessionId = (lastMatch as Map)['sessionId'];
      if (lastSessionId == null) return [lastMatch];
      return sorted
          .where((m) => (m as Map)['sessionId'] == lastSessionId)
          .toList();
    }

    if (_selectedPeriodKey == 'month') {
      final now = DateTime.now();
      return _rawHistory.where((m) {
        final d = parseDate(m);
        return d != null && d.year == now.year && d.month == now.month;
      }).toList();
    }

    if (_selectedPeriodKey == 'year') {
      final now = DateTime.now();
      return _rawHistory.where((m) {
        final d = parseDate(m);
        return d != null && d.year == now.year;
      }).toList();
    }

    if (_selectedPeriodKey == 'custom') {
      if (_customFrom == null || _customTo == null) return _rawHistory;
      final endInclusive = DateTime(
        _customTo!.year,
        _customTo!.month,
        _customTo!.day,
        23,
        59,
        59,
      );
      return _rawHistory.where((m) {
        final d = parseDate(m);
        return d != null &&
            !d.isBefore(_customFrom!) &&
            !d.isAfter(endInclusive);
      }).toList();
    }

    // Filtro por temporada
    final season = _allSeasons.firstWhereOrNull(
      (s) => s.id == _selectedPeriodKey,
    );
    if (season != null && season.startDate != null) {
      final from = season.startDate!;
      final to = season.endDate != null
          ? DateTime(
              season.endDate!.year,
              season.endDate!.month,
              season.endDate!.day,
              23,
              59,
              59,
            )
          : DateTime.now();
      return _rawHistory.where((m) {
        final d = parseDate(m);
        return d != null && !d.isBefore(from) && !d.isAfter(to);
      }).toList();
    }

    return _rawHistory;
  }

  void _applyFilter() {
    final List<dynamic> filtered = _computeFilteredHistory();
    final globalStats = calculateGlobalStats(filtered);

    // Ranking e nota usam a HISTÓRIA INTEIRA (igual ao Elenco), não o período.
    final allStats = calculateGlobalStats(_rawHistory);
    final List<Map<String, dynamic>> leaderboard = allStats.values
        .where((data) => (data['games'] as int) >= kMinGamesForGlobalRanking)
        .toList();
    leaderboard.sort(
      (a, b) => (b['nota'] as double).compareTo(a['nota'] as double),
    );

    final int index = leaderboard.indexWhere(
      (p) => (p['id'] as String) == widget.playerId,
    );
    final Map<String, dynamic>? pStats = globalStats[widget.playerId];
    final Map<String, dynamic> advStats = _calculateAdvancedStats(
      filtered,
      currentStats: pStats,
    );

    final double? ratingAll = allStats[widget.playerId]?['nota'] as double?;

    setState(() {
      _allHistory = filtered;
      totalPlayers = leaderboard.length;
      advancedStats = advStats;

      rankPosition = index >= 0 ? index + 1 : null;
      if (globalStats.containsKey(widget.playerId)) {
        playerStats = globalStats[widget.playerId]!;
      } else {
        playerStats = {
          'id': widget.playerId,
          'name': playerName,
          'nota': kRatingBase,
          'goals': 0,
          'assists': 0,
          'ga': 0,
          'games': 0,
          'wins': 0,
          'draws': 0,
          'losses': 0,
          'yellow': 0,
          'red': 0,
        };
      }
    });

    if (ratingAll != null) {
      playerStats = {...playerStats, 'nota': ratingAll};
    }

    _calculateChartData();
    _updateSessionSummaries();
  }

  /// Resume as peladas do jogador no período atual (sem rede).
  void _updateSessionSummaries() {
    final summaries = summarizePlayerSessions(_allHistory, widget.playerId);
    setState(() => _sessionSummaries = summaries);
    _loadSessionTitles(summaries);
  }

  /// Nomes das peladas vêm só do cache local (`getCachedSession`, sem rede).
  /// Se faltar, a lista mostra "Pelada de dd/MM/aaaa".
  Future<void> _loadSessionTitles(List<PlayerSessionSummary> summaries) async {
    final missing = {
      for (final s in summaries)
        if (s.sessionId.isNotEmpty && !_sessionTitles.containsKey(s.sessionId))
          s.sessionId,
    };
    if (missing.isEmpty) return;
    final found = <String, String>{};
    for (final id in missing) {
      try {
        final session = await AppServices.instance.sessions.getCachedSession(id);
        found[id] = session?.title.trim() ?? '';
      } catch (_) {
        found[id] = '';
      }
    }
    if (!mounted) return;
    setState(() => _sessionTitles = {..._sessionTitles, ...found});
  }

  void _onFilterChanged(String key) {
    setState(() => _selectedPeriodKey = key);
    _applyFilter();
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final tokens = context.appTokens;
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 1),
      initialDateRange: (_customFrom != null && _customTo != null)
          ? DateTimeRange(start: _customFrom!, end: _customTo!)
          : null,
      builder: (context, child) {
        final base = tokens.isDark ? ThemeData.dark() : ThemeData.light();
        return Theme(
          data: base.copyWith(
            colorScheme: base.colorScheme.copyWith(
              primary: tokens.accent,
              surface: tokens.surface,
              onSurface: tokens.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (range != null) {
      _customFrom = range.start;
      _customTo = range.end;
      _onFilterChanged('custom');
    }
  }

  Widget _buildFilterBar() {
    final tokens = context.appTokens;
    final options = const <AppPeriodOption<String>>[
      AppPeriodOption(value: 'last', label: 'Última Pelada'),
      AppPeriodOption(value: 'month', label: 'Mês'),
      AppPeriodOption(value: 'year', label: 'Ano'),
      AppPeriodOption(value: 'all', label: 'Tudo'),
      AppPeriodOption(value: 'custom', label: 'Personalizado'),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_allSeasons.isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(
                color: tokens.border,
                width: tokens.borderWidth,
              ),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: _allSeasons.any((s) => s.id == _selectedPeriodKey)
                    ? _selectedPeriodKey
                    : null,
                hint: Text(
                  'Temporadas',
                  style: TextStyle(
                    color: tokens.accentText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                dropdownColor: tokens.surface,
                isDense: true,
                icon: Icon(
                  Icons.arrow_drop_down,
                  color: tokens.accentText,
                  size: 18,
                ),
                style: TextStyle(color: tokens.textPrimary, fontSize: 12),
                items: _allSeasons.map((s) {
                  return DropdownMenuItem<String>(
                    value: s.id,
                    child: Text('Temporada: ${s.name}'),
                  );
                }).toList(),
                onChanged: (val) {
                  if (val != null) _onFilterChanged(val);
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        AppPeriodFilter<String>(
          options: options,
          selected: _selectedPeriodKey,
          onChanged: (val) async {
            if (val == 'custom') {
              await _pickCustomRange();
            } else {
              _onFilterChanged(val);
            }
          },
        ),
        if (_selectedPeriodKey == 'custom') ...[
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border.all(
                color: tokens.border,
                width: tokens.borderWidth,
              ),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'PERÍODO: ',
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  _customFrom != null
                      ? DateFormat('dd/MM/yyyy').format(_customFrom!)
                      : 'Início',
                  style: TextStyle(color: tokens.textPrimary, fontSize: 12),
                ),
                Text(
                  ' até ',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                Text(
                  _customTo != null
                      ? DateFormat('dd/MM/yyyy').format(_customTo!)
                      : 'Fim',
                  style: TextStyle(color: tokens.textPrimary, fontSize: 12),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: _pickCustomRange,
                  child: Icon(
                    Icons.edit_calendar,
                    size: 16,
                    color: tokens.accentText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ─────────────────────────────────────────────────────────────
  // CÁLCULO DOS DADOS DO GRÁFICO
  // ─────────────────────────────────────────────────────────────

  void _calculateChartData() {
    if (_allHistory.isEmpty) return;

    final String myId = widget.playerId;
    final Map<String, Map<String, dynamic>> grouped = {};

    for (final match in _allHistory) {
      final List<dynamic> redPlayers = [
        ...(match['players']['red'] ?? []),
        match['players']['gk_red'],
      ].where((p) => p != null).toList();

      final List<dynamic> whitePlayers = [
        ...(match['players']['white'] ?? []),
        match['players']['gk_white'],
      ].where((p) => p != null).toList();

      final bool inRed = redPlayers.any((p) => playerIdFromObject(p) == myId);
      final bool inWhite = whitePlayers.any(
        (p) => playerIdFromObject(p) == myId,
      );
      if (!inRed && !inWhite) continue;

      final String myTeam = inRed ? 'red' : 'white';
      final int scoreRed = match['scoreRed'] ?? 0;
      final int scoreWhite = match['scoreWhite'] ?? 0;
      final int conceded = inRed ? scoreWhite : scoreRed;
      final int scored = inRed ? scoreRed : scoreWhite;

      int myTeamResult = 0;
      if (scoreRed != scoreWhite) {
        myTeamResult =
            (myTeam == 'red' && scoreRed > scoreWhite) ||
                (myTeam == 'white' && scoreWhite > scoreRed)
            ? 1
            : -1;
      }

      // Grouping key (session or month)
      final String rawDate =
          match['session_date'] ??
          match['date'] ??
          DateTime.now().toIso8601String();
      final DateTime dt = DateTime.parse(rawDate);
      final String groupKey = _chartPeriod == 'Mês'
          ? '${dt.month.toString().padLeft(2, '0')}/${dt.year.toString().substring(2)}'
          : '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}';

      grouped.putIfAbsent(
        groupKey,
        () => {
          'goals': 0,
          'assists': 0,
          'own_goals': 0,
          'games': 0,
          'yellow': 0,
          'red': 0,
          'wins': 0,
          'draws': 0,
          'losses': 0,
          'goals_conceded': 0,
          'ratings': <double>[],
          'date': dt,
        },
      );

      // Jogo como goleiro não entra em "jogos" (fica à parte); gols e
      // assistências contam sempre.
      final bool iAmGk = playerIdFromObject(match['players']['gk_red']) == myId ||
          playerIdFromObject(match['players']['gk_white']) == myId;
      grouped[groupKey]!['goals_conceded'] += conceded;

      if (!iAmGk) {
        grouped[groupKey]!['games'] += 1;
        if (myTeamResult == 1)
          grouped[groupKey]!['wins'] += 1;
        else if (myTeamResult == -1)
          grouped[groupKey]!['losses'] += 1;
        else
          grouped[groupKey]!['draws'] += 1;
      }

      int g = 0, a = 0, og = 0, yc = 0, rc = 0;
      if (match['events'] != null) {
        for (final ev in match['events']) {
          final String scorerId = eventPlayerId(ev, 'player');
          final String assistId = eventPlayerId(ev, 'assist');
          if (ev['type'] == 'goal') {
            if (scorerId == myId) g++;
            if (assistId == myId) a++;
          } else if (ev['type'] == 'own_goal' && scorerId == myId)
            og++;
          else if (ev['type'] == 'yellow_card' && scorerId == myId)
            yc++;
          else if (ev['type'] == 'red_card' && scorerId == myId)
            rc++;
        }
      }

      grouped[groupKey]!['goals'] += g;
      grouped[groupKey]!['assists'] += a;
      grouped[groupKey]!['own_goals'] += og;
      grouped[groupKey]!['yellow'] += yc;
      grouped[groupKey]!['red'] += rc;

      final double matchRating = calculateMatchRating(
        status: myTeamResult,
        goals: g,
        assists: a,
        ownGoals: og,
        teamGoals: scored,
        conceded: conceded,
        yellow: yc,
        red: rc,
        teamWinStreak: 0,
      );
      (grouped[groupKey]!['ratings'] as List<double>).add(matchRating);
    }

    final List<Map<String, dynamic>> chartList = [];
    grouped.forEach((key, data) {
      final int games = data['games'] as int;
      final double avgNota = calculateFinalRating(
        ratings: data['ratings'] as List<double>,
      );

      chartList.add({
        'label': key,
        'date': data['date'],
        'games': games,
        'Nota': avgNota,
        'Gols': data['goals'],
        'Assistências': data['assists'],
        'G+A': (data['goals'] as int) + (data['assists'] as int),
      });
    });

    chartList.sort(
      (a, b) => (a['date'] as DateTime).compareTo(b['date'] as DateTime),
    );
    setState(() {
      _chartData = chartList;
    });
  }

  // ─────────────────────────────────────────────────────────────
  // ESTATÍSTICAS AVANÇADAS
  // ─────────────────────────────────────────────────────────────

  Map<String, dynamic> _calculateAdvancedStats(
    List<dynamic> allHistory, {
    Map<String, dynamic>? currentStats,
  }) {
    final Map<String, int> assistsGiven = {};
    final Map<String, int> assistsReceived = {};
    final Map<String, int> gamesWith = {};
    final Map<String, int> winsWith = {};
    final Map<String, int> lossesWith = {};
    final Map<String, int> gamesAgainst = {};
    final Map<String, int> winsAgainst = {};
    final Map<String, int> lossesAgainst = {};
    final Map<String, int> drawsAgainst = {};
    int hatTricks = 0;
    int cleanSheets = 0;
    int ownGoals = 0;
    int clutchGoals =
        0; // gols decisivos nos minutos finais (ver rating_calculator)
    int comebackGoals = 0; // gols da virada
    int currentUnbeatenStreak = 0;
    int maxUnbeatenStreak = 0;
    int biggestWinMargin = 0;
    String biggestWinScore = "-";
    int biggestLossMargin = 0;
    String biggestLossScore = "-";
    int totalTeamGoalsWhenPlaying = 0;

    int myCalculatedMatches = 0;
    int myCalculatedWins = 0;
    int myCalculatedLosses = 0;
    int myCalculatedGoals = 0;
    int myCalculatedAssists = 0;

    final Map<String, String> playerNamesMap = {};
    final String myId = widget.playerId;

    final List<dynamic> sortedHistory = List.from(allHistory);
    sortedHistory.sort((a, b) {
      DateTime da =
          DateTime.tryParse(a['date'] ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      DateTime db =
          DateTime.tryParse(b['date'] ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return da.compareTo(db);
    });

    for (final match in sortedHistory) {
      final List<dynamic> redPlayers = [
        ...(match['players']['red'] ?? []),
        match['players']['gk_red'],
      ].where((p) => p != null).toList();

      final List<dynamic> whitePlayers = [
        ...(match['players']['white'] ?? []),
        match['players']['gk_white'],
      ].where((p) => p != null).toList();

      void registerName(dynamic p) {
        final String id = playerIdFromObject(p);
        if (id.isNotEmpty && !playerNamesMap.containsKey(id)) {
          playerNamesMap[id] = (p['name'] ?? '').toString();
        }
      }

      redPlayers.forEach(registerName);
      whitePlayers.forEach(registerName);

      final bool inRed = redPlayers.any((p) => playerIdFromObject(p) == myId);
      final bool inWhite = whitePlayers.any(
        (p) => playerIdFromObject(p) == myId,
      );
      if (!inRed && !inWhite) continue;

      myCalculatedMatches++;
      final String myTeam = inRed ? 'red' : 'white';
      final int scoreRed = match['scoreRed'] ?? 0;
      final int scoreWhite = match['scoreWhite'] ?? 0;

      int myTeamResult = 0;
      int myTeamGoals = myTeam == 'red' ? scoreRed : scoreWhite;
      int opponentGoals = myTeam == 'red' ? scoreWhite : scoreRed;

      totalTeamGoalsWhenPlaying += myTeamGoals;

      if (myTeamGoals > opponentGoals) {
        myTeamResult = 1;
        myCalculatedWins++;
      } else if (myTeamGoals < opponentGoals) {
        myTeamResult = -1;
        myCalculatedLosses++;
      }

      if (opponentGoals == 0) cleanSheets++;

      if (myTeamResult == 1) {
        int margin = myTeamGoals - opponentGoals;
        if (margin > biggestWinMargin) {
          biggestWinMargin = margin;
          biggestWinScore = "$myTeamGoals x $opponentGoals";
        }
      }

      if (myTeamResult == -1) {
        int margin = opponentGoals - myTeamGoals;
        if (margin > biggestLossMargin) {
          biggestLossMargin = margin;
          biggestLossScore = "$opponentGoals x $myTeamGoals";
        }
      }

      if (myTeamResult >= 0) {
        currentUnbeatenStreak++;
        if (currentUnbeatenStreak > maxUnbeatenStreak)
          maxUnbeatenStreak = currentUnbeatenStreak;
      } else {
        currentUnbeatenStreak = 0;
      }

      final List<dynamic> teammates = myTeam == 'red'
          ? redPlayers
          : whitePlayers;
      final List<dynamic> opponents = myTeam == 'red'
          ? whitePlayers
          : redPlayers;

      for (final t in teammates) {
        final String tId = playerIdFromObject(t);
        if (tId == myId || tId.isEmpty) continue;
        gamesWith[tId] = (gamesWith[tId] ?? 0) + 1;
        if (myTeamResult == 1) winsWith[tId] = (winsWith[tId] ?? 0) + 1;
        if (myTeamResult == -1) lossesWith[tId] = (lossesWith[tId] ?? 0) + 1;
      }

      for (final o in opponents) {
        final String oId = playerIdFromObject(o);
        if (oId == myId || oId.isEmpty) continue;
        gamesAgainst[oId] = (gamesAgainst[oId] ?? 0) + 1;
        if (myTeamResult == 1) winsAgainst[oId] = (winsAgainst[oId] ?? 0) + 1;
        if (myTeamResult == -1)
          lossesAgainst[oId] = (lossesAgainst[oId] ?? 0) + 1;
        if (myTeamResult == 0) drawsAgainst[oId] = (drawsAgainst[oId] ?? 0) + 1;
      }

      // Gols decisivos (clutch) e gols da virada, usando a mesma detecção
      // do rating_calculator. O histórico salva o time do evento no campo
      // 'time' (legado) e o horário real no campo 'minute'.
      if (match['events'] != null) {
        final List<dynamic> rawEvents = match['events'];
        final List<Map<String, dynamic>> feEvents = rawEvents
            .map<Map<String, dynamic>>((ev) {
              final String teamCode = (ev['time'] ?? '').toString();
              return {
                'type': ev['type'],
                'team': teamCode == 'red' ? 'Vermelho' : 'Branco',
                'time': (ev['minute'] ?? '00:00').toString(),
              };
            })
            .toList();
        final GoalContext special = findSpecialGoals(feEvents);
        if (special.clutchGoalIndex >= 0 &&
            eventPlayerId(rawEvents[special.clutchGoalIndex], 'player') ==
                myId) {
          clutchGoals++;
        }
        if (special.comebackGoalIndex >= 0 &&
            eventPlayerId(rawEvents[special.comebackGoalIndex], 'player') ==
                myId) {
          comebackGoals++;
        }
      }

      int goalsInThisMatch = 0;
      if (match['events'] != null) {
        for (final ev in match['events']) {
          if (ev['type'] == 'own_goal' && eventPlayerId(ev, 'player') == myId) {
            ownGoals++;
          }
          if (ev['type'] != 'goal') continue;
          final String scorerId = eventPlayerId(ev, 'player');
          final String assistId = eventPlayerId(ev, 'assist');
          if (scorerId == myId) {
            goalsInThisMatch++;
            myCalculatedGoals++;
            if (assistId.isNotEmpty && assistId != myId) {
              assistsReceived[assistId] = (assistsReceived[assistId] ?? 0) + 1;
            }
          }
          if (assistId == myId && scorerId != myId && scorerId.isNotEmpty) {
            myCalculatedAssists++;
            assistsGiven[scorerId] = (assistsGiven[scorerId] ?? 0) + 1;
          }
        }
      }
      if (goalsInThisMatch >= 3) hatTricks++;
    }

    final int myTotalGoals =
        (currentStats?['goals'] as int?) ?? myCalculatedGoals;
    final int myTotalAssists =
        (currentStats?['assists'] as int?) ?? myCalculatedAssists;
    final int myTotalMatches =
        (currentStats?['games'] as int?) ?? myCalculatedMatches;
    final int myTotalWins =
        (currentStats?['wins'] as int?) ?? myCalculatedWins;
    final int myTotalLosses =
        (currentStats?['losses'] as int?) ?? myCalculatedLosses;

    List<PlayerStatDistributionItem> buildDistributionList(
      Map<String, int> countsMap, {
      required int totalReference,
    }) {
      final entries = countsMap.entries.where((e) => e.value > 0).toList();
      entries.sort((a, b) {
        final cmp = b.value.compareTo(a.value);
        if (cmp != 0) return cmp;
        final nameA = playerNamesMap[a.key] ?? '';
        final nameB = playerNamesMap[b.key] ?? '';
        return nameA.compareTo(nameB);
      });

      return entries.map((e) {
        final double pct =
            totalReference > 0 ? (e.value / totalReference) * 100 : 0.0;
        return PlayerStatDistributionItem(
          playerId: e.key,
          name: playerNamesMap[e.key] ?? 'Desconhecido',
          count: e.value,
          percentage: pct,
        );
      }).toList();
    }

    final int totalAssistsReceived = assistsReceived.values.fold<int>(
      0,
      (a, b) => a + b,
    );
    final int unassistedGoals = (myTotalGoals - totalAssistsReceived).clamp(
      0,
      myTotalGoals,
    );

    final categoryGarcom = PlayerStatCategoryData(
      id: 'topAssister',
      title: 'Garçom Favorito',
      subtitle: 'Quem mais deu passes para seus gols',
      calculationExplanation:
          'Calculado sobre os seus $myTotalGoals ${myTotalGoals == 1 ? "gol marcado" : "gols marcados"}. Mostra a porcentagem dos seus gols que vieram de passes de cada jogador.',
      icon: Icons.handshake,
      iconColor: Colors.amber,
      unitLabel: 'passes',
      unitLabelSingular: 'passe',
      totalReference: myTotalGoals,
      totalReferenceLabel:
          '$myTotalGoals ${myTotalGoals == 1 ? "gol no total" : "gols no total"}',
      items: buildDistributionList(
        assistsReceived,
        totalReference: myTotalGoals,
      ),
      unassignedCount: unassistedGoals,
      unassignedLabel: 'Gols individuais (sem assistência)',
    );

    final categoryMaisAssistiu = PlayerStatCategoryData(
      id: 'topAssisted',
      title: 'Mais Assistiu',
      subtitle: 'Para quem você mais deu assistências',
      calculationExplanation:
          'Calculado sobre as suas $myTotalAssists ${myTotalAssists == 1 ? "assistência distribuída" : "assistências distribuídas"}. Mostra a porcentagem dos seus passes que viraram gol para cada parceiro.',
      icon: Icons.sports_soccer,
      iconColor: Colors.greenAccent,
      unitLabel: 'gols',
      unitLabelSingular: 'gol',
      totalReference: myTotalAssists,
      totalReferenceLabel:
          '$myTotalAssists ${myTotalAssists == 1 ? "assistência no total" : "assistências no total"}',
      items: buildDistributionList(
        assistsGiven,
        totalReference: myTotalAssists,
      ),
    );

    final categoryVenceuJunto = PlayerStatCategoryData(
      id: 'mostWinsWith',
      title: 'Mais Venceu Junto',
      subtitle: 'Companheiro presente em mais vitórias suas',
      calculationExplanation:
          'Calculado sobre as suas $myTotalWins ${myTotalWins == 1 ? "vitória conquistada" : "vitórias conquistadas"}. Mostra a porcentagem das suas vitórias em que o jogador esteve no seu time.',
      icon: Icons.thumb_up,
      iconColor: Colors.green,
      unitLabel: 'vitórias',
      unitLabelSingular: 'vitória',
      totalReference: myTotalWins,
      totalReferenceLabel:
          '$myTotalWins ${myTotalWins == 1 ? "vitória no total" : "vitórias no total"}',
      items: buildDistributionList(winsWith, totalReference: myTotalWins),
    );

    final categoryPerdeuJunto = PlayerStatCategoryData(
      id: 'mostLossesWith',
      title: 'Mais Perdeu Junto',
      subtitle: 'Companheiro presente em mais derrotas suas',
      calculationExplanation:
          'Calculado sobre as suas $myTotalLosses ${myTotalLosses == 1 ? "derrota sofrida" : "derrotas sofridas"}. Mostra a porcentagem das suas derrotas em que o jogador esteve no mesmo time que você.',
      icon: Icons.thumb_down,
      iconColor: Colors.redAccent,
      unitLabel: 'derrotas',
      unitLabelSingular: 'derrota',
      totalReference: myTotalLosses,
      totalReferenceLabel:
          '$myTotalLosses ${myTotalLosses == 1 ? "derrota no total" : "derrotas no total"}',
      items: buildDistributionList(lossesWith, totalReference: myTotalLosses),
    );

    final categoryCarrasco = PlayerStatCategoryData(
      id: 'mostLossesAgainst',
      title: 'Carrasco',
      subtitle: 'Adversário que mais te venceu em campo',
      calculationExplanation:
          'Calculado sobre as suas $myTotalLosses ${myTotalLosses == 1 ? "derrota sofrida" : "derrotas sofridas"}. Mostra a porcentagem das suas derrotas em que o jogador estava no time adversário.',
      icon: Icons.mood_bad,
      iconColor: Colors.red,
      unitLabel: 'derrotas',
      unitLabelSingular: 'derrota',
      totalReference: myTotalLosses,
      totalReferenceLabel:
          '$myTotalLosses ${myTotalLosses == 1 ? "derrota no total" : "derrotas no total"}',
      items: buildDistributionList(
        lossesAgainst,
        totalReference: myTotalLosses,
      ),
    );

    final categoryFregues = PlayerStatCategoryData(
      id: 'mostWinsAgainst',
      title: 'Maior Freguês',
      subtitle: 'Adversário que você mais venceu em campo',
      calculationExplanation:
          'Calculado sobre as suas $myTotalWins ${myTotalWins == 1 ? "vitória conquistada" : "vitórias conquistadas"}. Mostra a porcentagem das suas vitórias em que o jogador estava no time adversário.',
      icon: Icons.mood,
      iconColor: Colors.blueAccent,
      unitLabel: 'vitórias',
      unitLabelSingular: 'vitória',
      totalReference: myTotalWins,
      totalReferenceLabel:
          '$myTotalWins ${myTotalWins == 1 ? "vitória no total" : "vitórias no total"}',
      items: buildDistributionList(winsAgainst, totalReference: myTotalWins),
    );

    final categoryJogouJunto = PlayerStatCategoryData(
      id: 'mostPlayedWith',
      title: 'Mais Jogou Junto',
      subtitle: 'Companheiro mais frequente no mesmo time',
      calculationExplanation:
          'Calculado sobre as suas $myTotalMatches ${myTotalMatches == 1 ? "partida disputada" : "partidas disputadas"}. Mostra a porcentagem dos seus jogos em que você atuou no mesmo time deste jogador.',
      icon: Icons.people,
      iconColor: const Color(0xFF64748B),
      unitLabel: 'jogos',
      unitLabelSingular: 'jogo',
      totalReference: myTotalMatches,
      totalReferenceLabel:
          '$myTotalMatches ${myTotalMatches == 1 ? "jogo no total" : "jogos no total"}',
      items: buildDistributionList(gamesWith, totalReference: myTotalMatches),
    );

    final categoryRival = PlayerStatCategoryData(
      id: 'mostPlayedAgainst',
      title: 'Maior Rival',
      subtitle: 'Adversário mais frequente do outro lado',
      calculationExplanation:
          'Calculado sobre as suas $myTotalMatches ${myTotalMatches == 1 ? "partida disputada" : "partidas disputadas"}. Mostra a porcentagem dos seus jogos em que enfrentou este adversário.',
      icon: Icons.local_fire_department,
      iconColor: Colors.orange,
      unitLabel: 'jogos contra',
      unitLabelSingular: 'jogo contra',
      totalReference: myTotalMatches,
      totalReferenceLabel:
          '$myTotalMatches ${myTotalMatches == 1 ? "jogo no total" : "jogos no total"}',
      items: buildDistributionList(
        gamesAgainst,
        totalReference: myTotalMatches,
      ),
    );

    final categories = [
      categoryGarcom,
      categoryMaisAssistiu,
      categoryVenceuJunto,
      categoryPerdeuJunto,
      categoryCarrasco,
      categoryFregues,
      categoryJogouJunto,
      categoryRival,
    ];

    Map<String, dynamic> findMax(
      Map<String, int> map, {
      Map<String, int>? ratioBaseMap,
      int minBase = 0,
    }) {
      if (map.isEmpty) return {'name': '-', 'count': 0};

      final candidates = map.entries.where((e) {
        if (ratioBaseMap == null) return e.value > 0;
        return (ratioBaseMap[e.key] ?? 0) >= minBase && e.value > 0;
      }).toList();

      if (candidates.isEmpty) return {'name': '-', 'count': 0};

      candidates.sort((a, b) {
        if (ratioBaseMap != null) {
          double ratioA = a.value / ratioBaseMap[a.key]!;
          double ratioB = b.value / ratioBaseMap[b.key]!;
          if (ratioB != ratioA) return ratioB.compareTo(ratioA);
          return ratioBaseMap[b.key]!.compareTo(
            ratioBaseMap[a.key]!,
          );
        }
        return b.value.compareTo(a.value);
      });

      final topId = candidates.first.key;
      return {
        'name': playerNamesMap[topId] ?? 'Desconhecido',
        'count': candidates.first.value,
        'base': ratioBaseMap?[topId] ?? 0,
      };
    }

    return {
      'categories': categories,
      'topAssisted': findMax(assistsGiven),
      'topAssister': findMax(assistsReceived),
      'mostPlayedWith': findMax(gamesWith),
      'mostWinsWith': findMax(winsWith, ratioBaseMap: gamesWith, minBase: 5),
      'mostLossesWith': findMax(
        lossesWith,
        ratioBaseMap: gamesWith,
        minBase: 5,
      ),
      'mostPlayedAgainst': findMax(gamesAgainst),
      'mostWinsAgainst': findMax(
        winsAgainst,
        ratioBaseMap: gamesAgainst,
        minBase: 5,
      ),
      'mostLossesAgainst': findMax(
        lossesAgainst,
        ratioBaseMap: gamesAgainst,
        minBase: 5,
      ),
      'mostDrawsAgainst': findMax(drawsAgainst),
      'hatTricks': hatTricks,
      'cleanSheets': cleanSheets,
      'ownGoals': ownGoals,
      'clutchGoals': clutchGoals,
      'comebackGoals': comebackGoals,
      'biggestWinScore': biggestWinScore,
      'biggestLossScore': biggestLossScore,
      'maxUnbeatenStreak': maxUnbeatenStreak,
      'currentUnbeatenStreak': currentUnbeatenStreak,
      'totalTeamGoals': totalTeamGoalsWhenPlaying,
    };
  }

  // ─────────────────────────────────────────────────────────────
  // PERSISTÊNCIA
  // ─────────────────────────────────────────────────────────────


  Future<void> _savePlayerName(String newName) async {
    if (!_canEditProfile) return;
    final trimmed = newName.trim();
    if (trimmed.isEmpty) return;

    try {
      final player =
          await AppServices.instance.players.getPlayerById(widget.playerId);
      if (player == null) {
        if (mounted) {
          await showItemDeletedWhileEditingDialog(
            context,
            itemLabel: 'Este jogador',
          );
        }
        return;
      }
      if (AppServices.instance.features.hasCloudDraftSync &&
          player.name.trim() != playerName.trim() &&
          mounted) {
        final choice = await showConcurrentEditDialog(
          context,
          itemLabel: 'este jogador',
        );
        if (choice != ConcurrentEditChoice.overwrite) {
          if (choice == ConcurrentEditChoice.reloadNewVersion && mounted) {
            setState(() => playerName = player.name);
          }
          return;
        }
      }

      final updatedPlayer = player.copyWith(name: trimmed);
      await AppServices.instance.players.updatePlayer(
        updatedPlayer,
        groupId: widget.groupId,
      );

      final prefs = await SharedPreferences.getInstance();
      final String key = 'players_${widget.groupId}';
      if (prefs.containsKey(key)) {
        try {
          final players = ensurePlayerIds(
            List<Map<String, dynamic>>.from(jsonDecode(prefs.getString(key)!)),
          );
          final int index = players.indexWhere(
            (p) => (p['id'] ?? '').toString() == widget.playerId,
          );
          if (index != -1) {
            players[index]['name'] = trimmed;
            await prefs.setString(key, jsonEncode(players));
          }
        } catch (_) {}
      }
      await GroupBootstrap.refreshLocalSnapshot(widget.groupId);

      if (mounted) {
        setState(() {
          playerName = trimmed;
          playerStats['name'] = trimmed;
        });
      }
    } catch (e) {
      debugPrint("Erro ao salvar nome do jogador: $e");
      if (mounted) {
        final message = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  Future<void> _savePlayerIcon(String iconPath) async {
    if (!_canEditProfile) return;
    setState(() => _isSavingIcon = true);
    try {
      // 1. Persistir no Supabase
      await AppServices.instance.players.setPlayerIcon(
        playerId: widget.playerId,
        iconPath: iconPath,
      );

      // 2. Persistir no cache local
      final prefs = await SharedPreferences.getInstance();
      final String key = 'players_${widget.groupId}';
      if (prefs.containsKey(key)) {
        final players = ensurePlayerIds(
          List<Map<String, dynamic>>.from(jsonDecode(prefs.getString(key)!)),
        );
        final int index = players.indexWhere(
          (p) => (p['id'] ?? '').toString() == widget.playerId,
        );
        if (index != -1) {
          players[index]['icon'] = iconPath;
          await prefs.setString(key, jsonEncode(players));
        }
      }

      setState(() {
        resolvedIcon = iconPath;
        _pendingIcon = null;
        _isSavingIcon = false;
        final idx = _allPlayers.indexWhere((p) => p['id'] == widget.playerId);
        if (idx != -1) _allPlayers[idx]['icon'] = iconPath;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Ícone atualizado com sucesso!")),
        );
      }
    } catch (e) {
      setState(() => _isSavingIcon = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erro ao salvar ícone: $e")),
        );
      }
    }
  }

  Future<void> _saveGoalSound(String? audioFile) async {
    if (!AppServices.instance.features.hasGoalSounds || !_canEditProfile) return;
    setState(() => _isSavingAudio = true);
    try {
      final updated = await AppServices.instance.players.setGoalSound(
        playerId: widget.playerId,
        audioFileName: audioFile,
        groupId: widget.groupId,
      );

      setState(() {
        _goalSoundUrl = updated.goalSoundUrl;
        _isSavingAudio = false;
        final idx = _allPlayers.indexWhere((p) => p['id'] == widget.playerId);
        if (idx != -1) _allPlayers[idx]['goal_sound_url'] = updated.goalSoundUrl;
      });

      // Atualiza o snapshot local em SharedPreferences
      try {
        final prefs = await SharedPreferences.getInstance();
        final key = 'players_${widget.groupId}';
        final raw = prefs.getString(key);
        if (raw != null) {
          final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
          final idx = list.indexWhere((p) => p['id'] == widget.playerId);
          if (idx != -1) {
            list[idx]['goal_sound_url'] = updated.goalSoundUrl;
            await prefs.setString(key, jsonEncode(list));
          }
        }
      } catch (_) {}

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              audioFile != null
                  ? "Som de gol salvo: ${getGoalAudioLabel(audioFile)}"
                  : "Som de gol redefinido para o padrão",
            ),
          ),
        );
      }
    } catch (e) {
      setState(() => _isSavingAudio = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Erro ao salvar som de gol: $e")),
        );
      }
    }
  }

  void _showAudioPickerModal() {
    if (!AppServices.instance.features.hasGoalSounds || !_canEditProfile) return;
    showGoalAudioPickerModal(
      context: context,
      currentGoalSoundUrl: _goalSoundUrl,
      onSaveGoalSound: _saveGoalSound,
    );
  }


  Future<void> _saveManualBadge(String? id, String icon, String title) async {
    if (!_canAdminister) return;
    if (hasManualBadge(manualBadges, id)) return; // já tem este prêmio
    final prefs = await SharedPreferences.getInstance();
    final String playersKey = 'players_${widget.groupId}';

    // Update local cache
    if (prefs.containsKey(playersKey)) {
      final List<Map<String, dynamic>> loadedPlayers =
          List<Map<String, dynamic>>.from(
            jsonDecode(prefs.getString(playersKey)!),
          );
      final int index = loadedPlayers.indexWhere(
        (p) => (p['id'] ?? '').toString() == widget.playerId,
      );

      if (index != -1) {
        loadedPlayers[index]['manual_badges'] ??= [];
        if (!hasManualBadge(loadedPlayers[index]['manual_badges'], id)) {
          loadedPlayers[index]['manual_badges'].add({
            'id': id,
            'icon': icon,
            'title': title,
          });
        }
        await prefs.setString(playersKey, jsonEncode(loadedPlayers));
      }
    }

    setState(() {
      manualBadges.add({'id': id, 'icon': icon, 'title': title});
    });

    // Update in Supabase
    try {
      final player = await AppServices.instance.players.getPlayerById(
        widget.playerId,
      );
      if (player != null &&
          !(id != null && player.manualBadges.any((b) => b.id == id))) {
        // Need to add it to their existing badges to be safe
        final updatedBadges = List.of(player.manualBadges);
        updatedBadges.add(PlayerBadgeModel(id: id, icon: icon, title: title));
        final updatedPlayer = player.copyWith(manualBadges: updatedBadges);
        await AppServices.instance.players.updatePlayer(updatedPlayer);
      }
    } catch (e) {
      debugPrint("Error updating badge in Supabase: $e");
    }
  }

  // ─────────────────────────────────────────────────────────────
  // BADGES AUTOMÁTICOS
  // ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _generateAutomaticBadges() {
    final int games = playerStats['games'] ?? 0;
    final int goals = playerStats['goals'] ?? 0;
    final int assists = playerStats['assists'] ?? 0;
    final int yellow = playerStats['yellow'] ?? 0;
    final int red = playerStats['red'] ?? 0;
    final int wins = playerStats['wins'] ?? 0;
    final int hatTricks = advancedStats['hatTricks'] ?? 0;

    final List<Map<String, dynamic>> badges = [];

    if (games >= 50)
      badges.add({
        'icon': 'assets/icons/legendario.png',
        'title': 'Lenda',
        'desc': '50+ Jogos',
        'color': Colors.amber,
      });
    else if (games >= 20)
      badges.add({
        'icon': 'assets/icons/veterano.png',
        'title': 'Veterano',
        'desc': '20+ Jogos',
        'color': Colors.blueAccent,
      });

    if (goals >= 100)
      badges.add({
        'icon': 'assets/icons/rei_do_gol.png',
        'title': 'Rei do Gol',
        'desc': '100+ Gols',
        'color': Colors.orangeAccent,
      });
    else if (goals >= 50)
      badges.add({
        'icon': 'assets/icons/artilheiro.png',
        'title': 'Artilheiro',
        'desc': '50+ Gols',
        'color': Colors.greenAccent,
      });

    if (assists >= 50)
      badges.add({
        'icon': 'assets/icons/mago.png',
        'title': 'Mago',
        'desc': '50+ Assist.',
        'color': Colors.purpleAccent,
      });
    else if (assists >= 20)
      badges.add({
        'icon': 'assets/icons/garçom.png',
        'title': 'Garçom',
        'desc': '20+ Assist.',
        'color': Colors.lightBlue,
      });

    if (yellow + red >= 10)
      badges.add({
        'icon': 'assets/icons/açogueiro.png',
        'title': 'Açougueiro',
        'desc': '10+ Cartões',
        'color': Colors.redAccent,
      });

    if (games >= 20 && wins / games > 0.6)
      badges.add({
        'icon': 'assets/icons/talismã.png',
        'title': 'Talismã',
        'desc': '>60% Vitórias',
        'color': Colors.green,
      });

    if (hatTricks >= 5)
      badges.add({
        'icon': 'assets/icons/dono_da_bola.png',
        'title': 'Dono da Bola',
        'desc': '5+ Hat-Tricks',
        'color': Colors.yellow,
      });
    return badges;
  }

  // ─────────────────────────────────────────────────────────────
  // HELPERS VISUAIS
  // ─────────────────────────────────────────────────────────────

  void _showRatingBreakdown() {
    final double nota = (playerStats['nota'] ?? kRatingBase) as double;
    showPlayerRatingBreakdownDialog(context, nota);
  }

  Color _getRatingColor(double rating) {
    if (rating >= 9.0) return Colors.purpleAccent;
    if (rating >= 8.0) return Colors.green[700]!;
    if (rating >= 7.0) return Colors.green;
    if (rating >= 6.0) return Colors.lightGreenAccent;
    if (rating >= 5.0) return Colors.yellow;
    if (rating >= 4.0) return Colors.orange;
    return Colors.red;
  }



  // ─────────────────────────────────────────────────────────────
  // DIÁLOGOS
  // ─────────────────────────────────────────────────────────────

  Future<void> _showEditNameDialog() async {
    if (!_canEditProfile) return;
    await showPlayerEditNameDialog(
      context: context,
      currentName: playerName,
      onSave: _savePlayerName,
      isOwnerMounted: () => mounted,
    );
  }

  void _openPlayerRetrospective() {
    final displayName = playerName.isNotEmpty
        ? playerName
        : (widget.initialPlayerName ?? 'Jogador');
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => YearRetrospectiveScreen(
          groupId: widget.groupId,
          initialPlayerId: widget.playerId,
          initialPlayerName: displayName,
        ),
      ),
    );
  }

  void _showCompareModal() {
    showPlayerCompareModal(
      context: context,
      groupId: widget.groupId,
      playerId: widget.playerId,
      allPlayers: _allPlayers,
    );
  }

  Future<void> _showAddManualBadgeDialog() async {
    await showAddManualBadgeModal(
      context: context,
      groupId: widget.groupId,
      playerId: widget.playerId,
      allPlayers: _allPlayers,
      manualBadges: manualBadges,
      isOwnerMounted: () => mounted,
      onSelectBadge: _saveManualBadge,
    );
  }

  Future<void> _showRemoveManualBadgeDialog(int index, String? badgeId) async {
    if (!_canAdminister) return;
    await showRemoveManualBadgeDialog(
      context: context,
      groupId: widget.groupId,
      playerId: widget.playerId,
      index: index,
      badgeId: badgeId,
      onLocalRemove: () {
        setState(() {
          manualBadges.removeAt(index);
        });
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // WIDGETS DE CONTEÚDO
  // ─────────────────────────────────────────────────────────────

  Widget _statValue(String label, String value, Color valueColor) {
    final tokens = context.appTokens;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: tokens.numberStyle(
              color: valueColor,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _resultColumn(String label, int value, Color color) {
    final tokens = context.appTokens;
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: tokens.numberStyle(
              color: color,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdvStatRow(
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                Text(
                  value,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  // ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────

  // ─────────────────────────────────────────────────────────────
  // ÍCONE
  // ─────────────────────────────────────────────────────────────
  void _openIconPicker() {
    if (!_canEditProfile) return;
    final effectiveIcon = _pendingIcon ?? resolvedIcon;
    final List<String> takenIcons = _allPlayers
        .map((p) => p['icon'] as String?)
        .where((icon) => icon != null && icon != effectiveIcon)
        .cast<String>()
        .toList();
    showIconPickerModal(
      context: context,
      takenIcons: takenIcons,
      currentIcon: effectiveIcon,
      groupId: widget.groupId,
      isAdmin: _canAdminister,
      onSelected: (path) {
        setState(() => _pendingIcon = path);
      },
    );
  }

  // ─────────────────────────────────────────────────────────────
  // ADMIN: EDITAR ATRIBUTOS DA COMUNIDADE
  // ─────────────────────────────────────────────────────────────
  Future<void> _showEditCommunityDialog() async {
    if (!_canAdminister) return;
    final double nota = (playerStats['nota'] ?? kRatingBase) as double;
    await showEditCommunityAttributesModal(
      context: context,
      groupId: widget.groupId,
      playerId: widget.playerId,
      playerName: playerName,
      currentCommunity: _community,
      nota: nota,
      onSaved: (updated) {
        if (mounted) {
          setState(() => _community = updated);
        }
      },
    );
  }

  void _showEditProfileSheet() {
    final tokens = context.appTokens;
    final hasGoalSounds =
        AppServices.instance.features.hasGoalSounds && _canEditProfile;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
      ),
      builder: (ctx) {
        final t = ctx.appTokens;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSheetDragHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Text(
                    'Editar perfil',
                    style: TextStyle(
                      fontFamily: t.bodyFontFamily,
                      color: t.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (_canEditProfile && _pendingIcon == null)
                  ListTile(
                    leading: Icon(Icons.photo_camera_front,
                        color: t.textPrimary),
                    title: Text('Mudar foto',
                        style: TextStyle(color: t.textPrimary)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _openIconPicker();
                    },
                  ),
                if (_canEditProfile)
                  ListTile(
                    leading: Icon(Icons.edit, color: t.textPrimary),
                    title: Text('Editar nome',
                        style: TextStyle(color: t.textPrimary)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showEditNameDialog();
                    },
                  ),
                if (_canAdminister)
                  ListTile(
                    leading: Icon(Icons.tune, color: t.warning),
                    title: Text('Atributos',
                        style: TextStyle(color: t.textPrimary)),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showEditCommunityDialog();
                    },
                  ),
                if (hasGoalSounds)
                  ListTile(
                    leading: Icon(Icons.music_note, color: t.warning),
                    title: Text('Som de Gol',
                        style: TextStyle(color: t.textPrimary)),
                    subtitle: Text(
                      getGoalAudioLabel(_goalSoundUrl),
                      style: TextStyle(color: t.textMuted, fontSize: 12),
                    ),
                    trailing: _isSavingAudio
                        ? SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: t.warning,
                            ),
                          )
                        : Icon(Icons.chevron_right, color: t.textMuted),
                    onTap: _isSavingAudio
                        ? null
                        : () {
                            Navigator.pop(ctx);
                            _showAudioPickerModal();
                          },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final int wins = playerStats['wins'] ?? 0;
    final int draws = playerStats['draws'] ?? 0;
    final int losses = playerStats['losses'] ?? 0;
    final int totalResults = wins + draws + losses;
    final double nota = (playerStats['nota'] ?? kRatingBase) as double;
    final String displayName = playerName.isNotEmpty
        ? playerName
        : (widget.initialPlayerName ?? 'Jogador');
    final int overall = calculateOverall(appRating10: nota, community: _community);

    double aproveitamento = 0;
    if (totalResults > 0) {
      aproveitamento = ((wins * 3 + draws * 1) / (totalResults * 3)) * 100;
    }
    String aproveitamentoStr = totalResults > 0
        ? '${aproveitamento.toStringAsFixed(1)}%'
        : '-';

    return Scaffold(
      backgroundColor: tokens.bg,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: displayName,
                leading: Navigator.of(context).canPop()
                    ? IconButton(
                        icon: Icon(Icons.arrow_back, color: tokens.headerText),
                        onPressed: () => Navigator.of(context).pop(),
                      )
                    : null,
              ),
              Expanded(
                child: isLoading
                    ? const AppLoadingState()
                    : SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // ── Card FIFA do jogador ────────────────────────
                            AppCard(
                              padding: const EdgeInsets.all(18),
                              child: Column(
                                children: [
                                  RepaintBoundary(
                                    key: _cardShareKey,
                                    child: SizedBox(
                                      width: 240,
                                      child: FifaCard(
                                        name: displayName,
                                        iconPath: _pendingIcon ?? resolvedIcon,
                                        overall: overall,
                                        attributes: _community,
                                        onIconTap: _canEditProfile
                                            ? _openIconPicker
                                            : null,
                                      ),
                                    ),
                                  ),
                                  if (!kIsWeb) ...[
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed: _sharingCard
                                          ? null
                                          : _sharePlayerCard,
                                      icon: _sharingCard
                                          ? const SizedBox(
                                              width: 16,
                                              height: 16,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            )
                                          : const Icon(
                                              Icons.share_outlined,
                                              size: 18,
                                            ),
                                      label: const Text('Compartilhar carta'),
                                    ),
                                  ],
                                  if (_pendingIcon != null) ...[
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        ElevatedButton.icon(
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: tokens.accent,
                                            foregroundColor: tokens.onAccent,
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                tokens.controlRadius,
                                              ),
                                            ),
                                          ),
                                          onPressed: _isSavingIcon
                                              ? null
                                              : () => _savePlayerIcon(
                                                  _pendingIcon!),
                                          icon: _isSavingIcon
                                              ? SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child:
                                                      CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: tokens.onAccent,
                                                  ),
                                                )
                                              : const Icon(Icons.check,
                                                  size: 18),
                                          label: Text(
                                            _isSavingIcon
                                                ? "Salvando..."
                                                : "Salvar Ícone",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        TextButton(
                                          onPressed: _isSavingIcon
                                              ? null
                                              : () => setState(
                                                  () => _pendingIcon = null),
                                          child: Text(
                                            "Cancelar",
                                            style: TextStyle(
                                              color: tokens.textMuted,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  Wrap(
                                    alignment: WrapAlignment.center,
                                    spacing: 10,
                                    runSpacing: 8,
                                    children: [
                                      ElevatedButton.icon(
                                        onPressed: _showCompareModal,
                                        icon: const Icon(
                                          Icons.compare_arrows,
                                          size: 18,
                                        ),
                                        label: const Text('Comparar'),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: tokens.accent,
                                          foregroundColor: tokens.onAccent,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 10,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              tokens.controlRadius,
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_canShowPlayerRetrospective)
                                        OutlinedButton.icon(
                                          key: const Key(
                                            'open_player_retrospective_button',
                                          ),
                                          onPressed: _openPlayerRetrospective,
                                          icon: const Icon(
                                            Icons.auto_awesome,
                                            size: 16,
                                          ),
                                          label: const Text('Retrospectiva'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: tokens.textPrimary,
                                            side: BorderSide(
                                              color: tokens.border,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                tokens.controlRadius,
                                              ),
                                            ),
                                          ),
                                        ),
                                      if (_canEditProfile || _canAdminister)
                                        OutlinedButton.icon(
                                          onPressed: _showEditProfileSheet,
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            size: 16,
                                          ),
                                          label: const Text('Editar perfil'),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: tokens.textPrimary,
                                            side: BorderSide(
                                              color: tokens.border,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 14,
                                              vertical: 10,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                tokens.controlRadius,
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    rankPosition != null
                                        ? 'Ranking Histórico Geral: #$rankPosition / $totalPlayers'
                                        : 'Em Avaliação (Estreante)',
                                    style: TextStyle(
                                      color: tokens.textMuted,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),
                            _buildFilterBar(),

                            const SizedBox(height: 16),
                            PlayerOverallSection(
                              nota: nota,
                              overall: overall,
                              playerStats: playerStats,
                              advancedStats: advancedStats,
                              community: _community,
                              ratingColorBuilder: _getRatingColor,
                              onShowRatingBreakdown: _showRatingBreakdown,
                            ),

                            const SizedBox(height: 16),
                            PlayerBadgesSection(
                              autoBadges: _generateAutomaticBadges(),
                              manualBadges: manualBadges,
                              canAdminister: _canAdminister,
                              onAddManualBadge: _showAddManualBadgeDialog,
                              onRemoveManualBadge: _showRemoveManualBadgeDialog,
                            ),

                            const SizedBox(height: 16),
                            PlayerEvolutionChart(
                              chartMetric: _chartMetric,
                              chartPeriod: _chartPeriod,
                              chartAccumulated: _chartAccumulated,
                              chartData: _chartData,
                              sessionSummaries: _sessionSummaries,
                              sessionTitles: _sessionTitles,
                              onMetricChanged: (m) =>
                                  setState(() => _chartMetric = m),
                              onPeriodChanged: (v) {
                                setState(() => _chartPeriod = v);
                                _calculateChartData();
                              },
                              onAccumulatedChanged: (v) =>
                                  setState(() => _chartAccumulated = v),
                            ),

                            const SizedBox(height: 16),

                            // ── Estatísticas ──────────────────────────────────────
                            AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      _statValue(
                                        'G+A',
                                        '${playerStats['ga'] ?? 0}',
                                        tokens.success,
                                      ),
                                      _statValue(
                                        'Gols',
                                        '${playerStats['goals'] ?? 0}',
                                        tokens.textPrimary,
                                      ),
                                      _statValue(
                                        'Assistências',
                                        '${playerStats['assists'] ?? 0}',
                                        tokens.warning,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  Row(
                                    children: [
                                      _resultColumn(
                                        'Vitórias',
                                        wins,
                                        tokens.success,
                                      ),
                                      _resultColumn(
                                        'Empates',
                                        draws,
                                        tokens.textMuted,
                                      ),
                                      _resultColumn(
                                        'Derrotas',
                                        losses,
                                        tokens.error,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: SizedBox(
                                      height: 14,
                                      child: Row(
                                        children: totalResults == 0
                                            ? [
                                                Expanded(
                                                  child: ColoredBox(
                                                    color: tokens.success
                                                        .withValues(alpha: 0.2),
                                                  ),
                                                ),
                                                Expanded(
                                                  child: ColoredBox(
                                                    color: tokens.border,
                                                  ),
                                                ),
                                                Expanded(
                                                  child: ColoredBox(
                                                    color: tokens.error
                                                        .withValues(alpha: 0.2),
                                                  ),
                                                ),
                                              ]
                                            : [
                                                Expanded(
                                                  flex: wins == 0 ? 1 : wins,
                                                  child: ColoredBox(
                                                    color: tokens.success,
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: draws == 0 ? 1 : draws,
                                                  child: ColoredBox(
                                                    color: tokens.textMuted
                                                        .withValues(alpha: 0.45),
                                                  ),
                                                ),
                                                Expanded(
                                                  flex: losses == 0 ? 1 : losses,
                                                  child: ColoredBox(
                                                    color: tokens.error,
                                                  ),
                                                ),
                                              ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ── Estatísticas Avançadas ────────────────────────────
                            if (_showRadarChart)
                              PlayerRadarChart(
                                playerStats: playerStats,
                                advancedStats: advancedStats,
                              ),

                            AppCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.psychology,
                                        color: tokens.accentText,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Estatísticas Avançadas',
                                        style: TextStyle(
                                          fontFamily: tokens.bodyFontFamily,
                                          color: tokens.textPrimary,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  _buildAdvStatRow(
                                    'Aproveitamento',
                                    aproveitamentoStr,
                                    Icons.pie_chart,
                                    tokens.accentText,
                                  ),
                                  _buildAdvStatRow(
                                    'Hat-Tricks (3 Gols/Jogo)',
                                    '${advancedStats['hatTricks'] ?? 0} marcados',
                                    Icons.whatshot,
                                    tokens.isDark
                                        ? const Color(0xFFFB923C)
                                        : const Color(0xFFC2410C),
                                  ),
                                  _buildAdvStatRow(
                                    'Gols Clutch (Decisivos)',
                                    '${advancedStats['clutchGoals'] ?? 0} nos minutos finais',
                                    Icons.bolt,
                                    tokens.warning,
                                  ),
                                  _buildAdvStatRow(
                                    'Gols da Virada',
                                    '${advancedStats['comebackGoals'] ?? 0} colocaram o time na frente',
                                    Icons.trending_up,
                                    tokens.success,
                                  ),
                                  _buildAdvStatRow(
                                    'Sequência Atual Sem Perder',
                                    '${advancedStats['currentUnbeatenStreak'] ?? 0} jogos',
                                    Icons.local_fire_department,
                                    tokens.isDark
                                        ? const Color(0xFFFB923C)
                                        : const Color(0xFFC2410C),
                                  ),
                                  _buildAdvStatRow(
                                    'Faltas Graves',
                                    '${playerStats['yellow'] ?? 0} Amarelos / ${playerStats['red'] ?? 0} Vermelhos',
                                    Icons.style,
                                    tokens.error,
                                  ),
                                  _buildAdvStatRow(
                                    'Clean Sheets',
                                    '${advancedStats['cleanSheets'] ?? 0} jogos sem tomar gol',
                                    Icons.shield,
                                    tokens.info,
                                  ),
                                  _buildAdvStatRow(
                                    'Gols Contra',
                                    '${advancedStats['ownGoals'] ?? 0} marcados',
                                    Icons.error_outline,
                                    tokens.error,
                                  ),
                                  _buildAdvStatRow(
                                    'Maior Sequência Invicta',
                                    '${advancedStats['maxUnbeatenStreak'] ?? 0} jogos',
                                    Icons.local_fire_department,
                                    tokens.warning,
                                  ),
                                  _buildAdvStatRow(
                                    'Maior Goleada a Favor',
                                    '${advancedStats['biggestWinScore'] ?? "-"}',
                                    Icons.sentiment_very_satisfied,
                                    tokens.success,
                                  ),
                                  _buildAdvStatRow(
                                    'Maior Derrota',
                                    '${advancedStats['biggestLossScore'] ?? "-"}',
                                    Icons.sentiment_very_dissatisfied,
                                    tokens.error,
                                  ),
                                  Divider(color: tokens.border, height: 24),
                                  Text(
                                    'Curiosidades e Rivalidades',
                                    style: TextStyle(
                                      color: tokens.textMuted,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  LayoutBuilder(
                                    builder: (context, constraints) {
                                      final categories =
                                          (advancedStats['categories']
                                                  as List<
                                                      PlayerStatCategoryData>?) ??
                                              [];
                                      if (categories.isEmpty) {
                                        return const SizedBox.shrink();
                                      }

                                      void navigateToPlayer(
                                        String targetId,
                                        String targetName,
                                      ) {
                                        if (targetId.isEmpty ||
                                            targetId == widget.playerId) {
                                          return;
                                        }
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (_) => PlayerDetailScreen(
                                              groupId: widget.groupId,
                                              playerId: targetId,
                                              initialPlayerName: targetName,
                                            ),
                                          ),
                                        );
                                      }

                                      if (constraints.maxWidth >= 600) {
                                        return Column(
                                          children: [
                                            for (var i = 0;
                                                i < categories.length;
                                                i += 2) ...[
                                              IntrinsicHeight(
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    Expanded(
                                                      child:
                                                          PlayerStatDistributionCard(
                                                        data: categories[i],
                                                        onTapPlayer:
                                                            navigateToPlayer,
                                                      ),
                                                    ),
                                                    const SizedBox(width: 12),
                                                    Expanded(
                                                      child: i + 1 <
                                                              categories.length
                                                          ? PlayerStatDistributionCard(
                                                              data: categories[
                                                                  i + 1],
                                                              onTapPlayer:
                                                                  navigateToPlayer,
                                                            )
                                                          : const SizedBox
                                                              .shrink(),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 12),
                                            ],
                                          ],
                                        );
                                      }

                                      return Column(
                                        children: [
                                          for (final cat in categories) ...[
                                            PlayerStatDistributionCard(
                                              data: cat,
                                              onTapPlayer: navigateToPlayer,
                                            ),
                                            const SizedBox(height: 12),
                                          ],
                                        ],
                                      );
                                    },
                                  ),
                                ],
                              ),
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
}
