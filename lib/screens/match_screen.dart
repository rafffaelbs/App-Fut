import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:app_do_fut/constants/app_colors.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/entering_players_calculator.dart';
import '../utils/queue_balancer.dart';
import '../utils/player_identity.dart';
import '../utils/rating_calculator.dart';
import '../utils/overall_calculator.dart';
import '../utils/team_balancer.dart';

import '../utils/roster_utils.dart';
import '../utils/match_lineup_builder.dart';
import '../utils/stats_calculator.dart';
import '../services/group_bootstrap.dart';
import '../services/team_style_manager.dart';
import '../models/team_style.dart';
import 'package:uuid/uuid.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../models/session_model.dart';
import '../models/match_event_model.dart';

import '../widgets/match/match_scoreboard.dart';
import '../widgets/match/match_player_tile.dart';
import '../widgets/match/tactical_pitch.dart';
import '../widgets/match/match_events_panel.dart';
import '../widgets/match/arrival_swipe.dart';
import '../widgets/match/waiting_player_card.dart';
import '../widgets/match/match_finish_confirmation_dialog.dart';
import '../widgets/shared/player_name_text.dart';
import '../widgets/shared/player_avatar_frame.dart';
import '../utils/bench_time_calculator.dart';
import 'draft_screen.dart';
import 'match/arrival_dialogs.dart';
import 'match/draw_options_dialog.dart';
import 'match/goalkeeper_selection_dialog.dart';
import 'match/in_game_options_sheet.dart';
import 'match/match_summary_and_exit_dialogs.dart';

class MatchScreen extends StatefulWidget {
  final String tournamentName;
  final String tournamentId;
  final int totalPlayers;
  final String groupId;

  const MatchScreen({
    super.key,
    required this.tournamentName,
    required this.tournamentId,
    required this.totalPlayers,
    required this.groupId,
  });

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  // Player dedicado a sons locais da UI (fim de partida, vitória) -- modo de
  // baixa latência, feito pra assets locais.
  final AudioPlayer _audioPlayer = AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
  // Player dedicado exclusivamente ao áudio customizado de gol (URL de rede).
  // Precisa ser uma instância separada e em PlayerMode.mediaPlayer: o modo
  // lowLatency (usado acima) não é confiável pra tocar UrlSource em Android,
  // e compartilhar uma única instância entre asset local e URL de rede é o
  // que causava os áudios "engasgando"/não tocando no mobile.
  final AudioPlayer _goalSoundPlayer = AudioPlayer()..setPlayerMode(PlayerMode.mediaPlayer);
  /// Controla o índice do áudio atual no loop de gols de cada jogador.
  final Map<String, int> _playerGoalAudioIndices = {};

  List<Map<String, dynamic>> allSavedPlayers = [];
  List<Map<String, dynamic>> presentPlayers = [];
  final Map<String, DateTime> _waitingSince = {};
  List<FinishedMatchInfo> _finishedMatches = [];
  DateTime? _sessionStartTime;
  bool _confirmTimerEnabled = true;
  bool _queueBalanceEnabled = kDefaultQueueBalanceEnabled; // fila equilibrada (ver _planEntering)
  List<Map<String, dynamic>> teamRed = [];
  List<Map<String, dynamic>> teamWhite = [];

  // Guarda uma "chave" do último sorteio (times, sem levar a cor em conta)
  // pra garantir que o próximo sorteio nunca saia idêntico a ele.
  String? _lastDrawKey;

  Map<String, dynamic>? activeGkRed;
  Map<String, dynamic>? activeGkWhite;
  Map<String, dynamic>? firstGkRed;
  Map<String, dynamic>? firstGkWhite;

  int scoreRed = 0;
  int scoreWhite = 0;
  int redWinStreak = 0;
  int whiteWinStreak = 0;
  bool isMatchRunning = false;
  bool isOvertime = false;
  bool isDraftMode = false;
  int winLimit = 3;
  // Duração da partida vem da pelada (antes era 480s fixos no código).
  int matchDurationSeconds = 8 * 60;
  String streakAction = 'split';
  Timer? _matchTimer;

  int _secondsPlayedBeforePause = 0;
  DateTime? _lastStartTime;

  bool _showTacticalPitch = true;
  bool _pitchHorizontal = true;
  bool _pitchUseChips = false;
  // Jogador destacado no campo ao tocar num evento da timeline.
  final ValueNotifier<String?> _highlightedPlayer = ValueNotifier(null);
  bool _requireGk = kDefaultRequireGk;

  int get totalSecondsElapsed {
    if (!isMatchRunning || _lastStartTime == null)
      return _secondsPlayedBeforePause;
    return _secondsPlayedBeforePause +
        DateTime.now().difference(_lastStartTime!).inSeconds;
  }

  List<Map<String, dynamic>> matchEvents = [];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _loadMatchState().then((_) => _refreshSessionSettings());
    // Reenvia partidas que ficaram pendentes (ex.: sem internet na última vez).
    AppServices.instance.outbox.flush();
  }

  @override
  void dispose() {
    _matchTimer?.cancel();
    _cloudSyncDebounce?.cancel();
    _tabController.dispose();
    _highlightedPlayer.dispose();
    _audioPlayer.dispose();
    _goalSoundPlayer.dispose();
    super.dispose();
  }

  bool get _isReadyToStart =>
      teamRed.length == widget.totalPlayers &&
      teamWhite.length == widget.totalPlayers &&
      (!_requireGk || (activeGkRed != null && activeGkWhite != null));

  String _formatTime(int totalSeconds) {
    int min = totalSeconds ~/ 60;
    int sec = totalSeconds % 60;
    return "${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}";
  }

  /// Força média do time = média do OVERALL (0-99) dos jogadores.
  double _calculateTeamRating(List<Map<String, dynamic>> team) {
    if (team.isEmpty) return 0.0;
    double total = 0.0;
    for (var player in team) {
      total += playerOverallOf(player);
    }
    return total / team.length;
  }

  /// Converte um jogador da partida para o formato do balanceador.
  BalancePlayer _balancePlayer(Map<String, dynamic> p) =>
      BalancePlayer(_pid(p), playerOverallOf(p));

  /// Chaves do snapshot que carregam a "força" do jogador (overall + atributos
  /// da comunidade). Copiadas do snapshot do grupo para os jogadores já
  /// presentes, que podem ter sido gravados antes do overall existir.
  static const List<String> _strengthKeys = [
    'rating',
    'overall',
    'community_pac',
    'community_sho',
    'community_pas',
    'community_dri',
    'community_def',
    'community_phy',
    'community_rating_override',
  ];

  void _refreshStrengthFromSnapshot(Map<String, dynamic> p) {
    final saved = allSavedPlayers.firstWhere(
      (dbP) => _pid(dbP) == _pid(p),
      orElse: () => {},
    );
    if (saved.isEmpty) return;
    for (final k in _strengthKeys) {
      if (saved.containsKey(k) && saved[k] != null) p[k] = saved[k];
    }
    p['rating'] ??= kRatingBase;
  }

  String _pid(Map<String, dynamic> player) => playerIdFromObject(player);

  // Várias chamadas seguidas (finalizar + sair + ratings) viravam 3 rodadas
  // completas de ~15 gravações. Agora, se já há uma gravação em andamento,
  // apenas marca que precisa de mais uma (que lê o estado mais recente).
  bool _savingState = false;
  bool _saveStateQueued = false;

  Future<void> _saveMatchState() async {
    if (_savingState) {
      _saveStateQueued = true;
      return;
    }
    _savingState = true;
    try {
      do {
        _saveStateQueued = false;
        await _writeMatchState();
      } while (_saveStateQueued);
    } finally {
      _savingState = false;
    }
  }

  Future<void> _writeMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    final String id = widget.tournamentId;

    await prefs.setString('present_players_$id', jsonEncode(presentPlayers));
    await prefs.setString('team_red_$id', jsonEncode(teamRed));
    await prefs.setString('team_white_$id', jsonEncode(teamWhite));
    await prefs.setInt('score_red_$id', scoreRed);
    await prefs.setInt('score_white_$id', scoreWhite);
    await prefs.setString('match_events_$id', jsonEncode(matchEvents));
    await prefs.setBool('is_overtime_$id', isOvertime);
    await prefs.setInt('seconds_played_$id', _secondsPlayedBeforePause);
    await prefs.setBool('is_running_$id', isMatchRunning);

    if (_lastStartTime != null) {
      await prefs.setString(
        'start_timestamp_$id',
        _lastStartTime!.toIso8601String(),
      );
    } else {
      await prefs.remove('start_timestamp_$id');
    }

    await prefs.setInt('red_streak_$id', redWinStreak);
    await prefs.setInt('white_streak_$id', whiteWinStreak);

    if (activeGkRed != null) await prefs.setString('active_gk_red_$id', jsonEncode(activeGkRed));
    else await prefs.remove('active_gk_red_$id');
    if (activeGkWhite != null) await prefs.setString('active_gk_white_$id', jsonEncode(activeGkWhite));
    else await prefs.remove('active_gk_white_$id');
    if (firstGkRed != null) await prefs.setString('first_gk_red_$id', jsonEncode(firstGkRed));
    else await prefs.remove('first_gk_red_$id');
    if (firstGkWhite != null) await prefs.setString('first_gk_white_$id', jsonEncode(firstGkWhite));
    else await prefs.remove('first_gk_white_$id');

    _scheduleCloudSync();
  }

  Timer? _cloudSyncDebounce;

  /// Agenda um envio pro Supabase da presença/placar/cronômetro atuais,
  /// com debounce -- várias chamadas seguidas (arrastar jogador, tick do
  /// timer, gol) resultam em um único request depois que as mudanças
  /// pararem por um instante, em vez de martelar a rede a cada setState.
  void _scheduleCloudSync() {
    if (!AppServices.instance.features.hasCloudDraftSync) return;
    if (widget.groupId.isEmpty) return;
    _cloudSyncDebounce?.cancel();
    _cloudSyncDebounce = Timer(const Duration(seconds: 5), _syncToCloud);
  }

  /// Envia o estado "rascunho" da pelada (quem chegou, times, goleiros,
  /// placar, cronômetro) pro Supabase, pra sobreviver a troca de
  /// aparelho/reinstalação antes de "Encerrar Partida". Falha
  /// silenciosamente (fica só local) se estiver offline -- o cache local
  /// via SharedPreferences continua sendo a fonte imediata de verdade.
  bool _cloudSyncInFlight = false;

  Future<void> _syncToCloud() async {
    if (widget.groupId.isEmpty || presentPlayers.isEmpty) return;
    // Rede lenta: nunca empilha um sync em cima do outro.
    if (_cloudSyncInFlight) {
      _scheduleCloudSync();
      return;
    }
    _cloudSyncInFlight = true;
    try {
      final redIds = teamRed.map((p) => _pid(p)).toSet();
      final whiteIds = teamWhite.map((p) => _pid(p)).toSet();
      final gkRedId = activeGkRed != null ? _pid(activeGkRed!) : null;
      final gkWhiteId = activeGkWhite != null ? _pid(activeGkWhite!) : null;

      final draft = presentPlayers.map((p) {
        final pid = _pid(p);
        String? team;
        if (redIds.contains(pid)) team = 'red';
        if (whiteIds.contains(pid)) team = 'white';
        return {
          'id': pid,
          'desistiu': p['desistiu'] == true,
          if (team != null) 'team': team,
          if (pid == gkRedId || pid == gkWhiteId) 'is_goalkeeper': true,
        };
      }).toList();

      await AppServices.instance.sessionArrivals
          .replaceArrivals(widget.tournamentId, draft)
          .timeout(const Duration(seconds: 10));

      await AppServices.instance.sessions.updateRuntimeState(
        widget.tournamentId,
        isRunning: isMatchRunning,
        secondsPlayed: _secondsPlayedBeforePause,
        scoreRed: scoreRed,
        scoreWhite: scoreWhite,
        redStreak: redWinStreak,
        whiteStreak: whiteWinStreak,
        isOvertime: isOvertime,
        startedAt: _lastStartTime,
        status: SessionModel.statusInProgress,
      ).timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('Error syncing session draft to Supabase: $e');
    } finally {
      _cloudSyncInFlight = false;
    }
  }

  Future<void> _loadMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    final String id = widget.tournamentId;

    _showTacticalPitch = prefs.getBool('show_tactical_pitch') ?? true;
    _pitchHorizontal = prefs.getBool('pitch_horizontal') ?? true;
    final bool useCards = prefs.getBool('pitch_use_cards') ??
        (!(prefs.getBool('pitch_use_chips') ?? false));
    _pitchUseChips = !useCards;
    final defaults = resolveMatchToggleDefaults(
      requireGkPref: prefs.getBool('require_gk'),
      queueBalancePref: prefs.getBool(kPrefQueueBalanceEnabled),
    );
    _requireGk = defaults.requireGk;
    _confirmTimerEnabled = prefs.getBool(kPrefConfirmTimerEnabled) ?? true;
    _queueBalanceEnabled = defaults.queueBalanceEnabled;
    unawaited(_loadSessionMatches());

    final String? dbData = prefs.getString('players_${widget.groupId}');
    if (dbData != null) {
      allSavedPlayers = ensurePlayerIds(
        List<Map<String, dynamic>>.from(jsonDecode(dbData)),
      );
    }
    if (widget.groupId.isNotEmpty) {
      // Estratégia offline-first: elenco + notas vêm do snapshot gravado na
      // entrada do grupo (GroupBootstrap). Abrir a pelada não depende de
      // rede. As notas ficam fixas durante toda a pelada.
      final bool hasSnapshot = await GroupBootstrap.hasLocalSnapshot(widget.groupId);
      if (!hasSnapshot) {
        // Primeira vez neste aparelho: única situação em que esperamos a rede.
        await GroupBootstrap.instance.prefetch(widget.groupId, force: true);
      } else {
        // Já temos tudo localmente; só renova em segundo plano pra próxima.
        unawaited(GroupBootstrap.instance.prefetch(widget.groupId));
      }
      final String? snap = prefs.getString('players_${widget.groupId}');
      if (snap != null) {
        allSavedPlayers = ensurePlayerIds(
          List<Map<String, dynamic>>.from(jsonDecode(snap)),
        );
        for (final p in allSavedPlayers) {
          p['rating'] ??= kRatingBase;
        }
      }
    }

    // Se não existe nada localmente (app reinstalado, storage limpo, ou
    // pelada aberta em outro aparelho), tenta recuperar o "rascunho" salvo
    // no Supabase (session_arrivals + colunas de runtime da session) antes
    // de cair pra listas vazias.
    if (AppServices.instance.features.hasCloudDraftSync &&
        !prefs.containsKey('present_players_$id') &&
        widget.groupId.isNotEmpty) {
      try {
        final arrivals = await AppServices.instance.sessionArrivals
            .getArrivals(id);
        if (arrivals.isNotEmpty) {
          Map<String, dynamic> hydrate(Map<String, dynamic> arrival) {
            final pid = arrival['player_id']?.toString() ?? '';
            final base = allSavedPlayers.firstWhere(
              (p) => _pid(p) == pid,
              orElse: () => {'id': pid, 'name': pid},
            );
            final player = Map<String, dynamic>.from(base);
            if (arrival['desistiu'] == true) player['desistiu'] = true;
            return player;
          }

          final recoveredPresent = arrivals.map(hydrate).toList();
          final recoveredRed = arrivals
              .where((a) => a['team'] == 'red')
              .map(hydrate)
              .toList();
          final recoveredWhite = arrivals
              .where((a) => a['team'] == 'white')
              .map(hydrate)
              .toList();

          await prefs.setString(
              'present_players_$id', jsonEncode(recoveredPresent));
          await prefs.setString('team_red_$id', jsonEncode(recoveredRed));
          await prefs.setString('team_white_$id', jsonEncode(recoveredWhite));

          // As colunas de runtime (score/timer/streak) não fazem parte do
          // SessionModel, então busca direto pra não perder esse estado.
          try {
            final raw =
                await AppServices.instance.sessions.getRuntimeState(id);
            if (raw != null) {
              await prefs.setInt(
                  'seconds_played_$id', (raw['seconds_played'] as num?)?.toInt() ?? 0);
              await prefs.setBool('is_running_$id', false);
              await prefs.setInt(
                  'score_red_$id', (raw['score_red'] as num?)?.toInt() ?? 0);
              await prefs.setInt('score_white_$id',
                  (raw['score_white'] as num?)?.toInt() ?? 0);
              await prefs.setInt(
                  'red_streak_$id', (raw['red_streak'] as num?)?.toInt() ?? 0);
              await prefs.setInt('white_streak_$id',
                  (raw['white_streak'] as num?)?.toInt() ?? 0);
              await prefs.setBool(
                  'is_overtime_$id', raw['is_overtime'] == true);
              // O cronômetro nunca volta rodando automaticamente após uma
              // recuperação -- o usuário aperta o play de novo, evitando
              // um `_lastStartTime` de outro aparelho/sessão desatualizado.
              await prefs.remove('start_timestamp_$id');
            }
          } catch (e) {
            debugPrint('Error recovering session runtime state: $e');
          }
        }
      } catch (e) {
        debugPrint('Error recovering session draft from Supabase: $e');
      }
    }

    if (!mounted) return; // usuário já saiu da tela enquanto isso carregava
    // Configurações da pelada (limite de vitórias, duração...) do cache local.
    final SessionModel? cachedSession =
        await AppServices.instance.sessions.getCachedSession(widget.tournamentId);
    if (!mounted) return;
    setState(() {
      if (prefs.containsKey('present_players_$id'))
        presentPlayers = ensurePlayerIds(
          List<Map<String, dynamic>>.from(
            jsonDecode(prefs.getString('present_players_$id')!),
          ),
        );
      if (prefs.containsKey('team_red_$id'))
        teamRed = ensurePlayerIds(
          List<Map<String, dynamic>>.from(
            jsonDecode(prefs.getString('team_red_$id')!),
          ),
        );
      if (prefs.containsKey('team_white_$id'))
        teamWhite = ensurePlayerIds(
          List<Map<String, dynamic>>.from(
            jsonDecode(prefs.getString('team_white_$id')!),
          ),
        );
      if (prefs.containsKey('match_events_$id'))
        matchEvents = List<Map<String, dynamic>>.from(
          jsonDecode(prefs.getString('match_events_$id')!),
        );

      int sessionWinLimit = 3;
      final sessionsData = prefs.getString('sessions_${widget.groupId}');
      if (sessionsData != null) {
        // Legado: só vale se não houver nada melhor (cache/Supabase abaixo).
        final List<dynamic> allSessions = jsonDecode(sessionsData);
        final currentSession = allSessions.firstWhere(
          (s) => s['id'] == widget.tournamentId,
          orElse: () => null,
        );
        if (currentSession != null && currentSession is Map) {
          if (currentSession.containsKey('win_limit')) {
            sessionWinLimit = currentSession['win_limit'];
          }
          if (currentSession.containsKey('draft_mode')) {
            isDraftMode = currentSession['draft_mode'];
          }
          if (currentSession.containsKey('streak_action')) {
            streakAction = currentSession['streak_action'];
          }
        }
      }
      winLimit = sessionWinLimit;
      if (cachedSession != null) _applySessionSettings(cachedSession);

      void syncRatings(List<Map<String, dynamic>> list) {
        for (var p in list) {
          _refreshStrengthFromSnapshot(p);
        }
      }

      syncRatings(presentPlayers);
      syncRatings(teamRed);
      syncRatings(teamWhite);

      scoreRed = prefs.getInt('score_red_$id') ?? 0;
      scoreWhite = prefs.getInt('score_white_$id') ?? 0;
      redWinStreak = prefs.getInt('red_streak_$id') ?? 0;
      whiteWinStreak = prefs.getInt('white_streak_$id') ?? 0;
      isOvertime = prefs.getBool('is_overtime_$id') ?? false;
      _secondsPlayedBeforePause = prefs.getInt('seconds_played_$id') ?? 0;
      isMatchRunning = prefs.getBool('is_running_$id') ?? false;

      String? stamp = prefs.getString('start_timestamp_$id');
      _lastStartTime = stamp != null ? DateTime.parse(stamp) : null;

      if (prefs.containsKey('active_gk_red_$id')) activeGkRed = Map<String, dynamic>.from(jsonDecode(prefs.getString('active_gk_red_$id')!));
      if (prefs.containsKey('active_gk_white_$id')) activeGkWhite = Map<String, dynamic>.from(jsonDecode(prefs.getString('active_gk_white_$id')!));
      if (prefs.containsKey('first_gk_red_$id')) firstGkRed = Map<String, dynamic>.from(jsonDecode(prefs.getString('first_gk_red_$id')!));
      if (prefs.containsKey('first_gk_white_$id')) firstGkWhite = Map<String, dynamic>.from(jsonDecode(prefs.getString('first_gk_white_$id')!));

      if (activeGkRed != null) _refreshStrengthFromSnapshot(activeGkRed!);
      if (activeGkWhite != null) _refreshStrengthFromSnapshot(activeGkWhite!);

      if (isMatchRunning && _lastStartTime != null) {
        _matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          setState(() {
            if (totalSecondsElapsed >= matchDurationSeconds && !isOvertime) {
              isOvertime = true;
              try {
                _audioPlayer.play(AssetSource('audio/end.mp3'));
              } catch (e) {}
            }
          });
        });
      }
    });
  }

  /// Aplica limite de vitórias, duração, modo de sorteio e ação de sequência
  /// da pelada. Usado ao abrir (cache) e quando o Supabase responde.
  void _applySessionSettings(SessionModel s) {
    winLimit = s.winLimit ?? 0; // null = sem limite
    matchDurationSeconds = (s.durationMinutes ?? 8) * 60;
    streakAction = s.streakAction;
    isDraftMode = s.draftMode;
    _sessionStartTime = s.sessionDate;
  }

  /// Carrega as partidas já encerradas desta sessão para cálculo do banco.
  Future<void> _loadSessionMatches() async {
    try {
      final matches = await AppServices.instance.matches
          .getMatchesBySession(widget.tournamentId);
      if (matches.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _finishedMatches =
              matches.map(FinishedMatchInfo.fromMatchModel).toList();
        });
        return;
      }
    } catch (e) {
      debugPrint('Error loading remote/cached matches for queue: $e');
    }

    // Fallback MatchHistoryStore
    try {
      if (await AppServices.instance.matchHistory
          .hasSession(widget.tournamentId)) {
        final local = await AppServices.instance.matchHistory
            .readSession(widget.tournamentId);
        if (!mounted) return;
        setState(() {
          _finishedMatches =
              local.map((m) => FinishedMatchInfo.fromMap(m)).toList();
        });
      }
    } catch (e) {
      debugPrint('Error loading local match history for queue: $e');
    }
  }

  /// Em segundo plano, confere se a pelada foi editada (ex.: de 8 pra 7 min,
  /// de 3 pra 2 vitórias) e aplica sem precisar recriar a pelada.
  Future<void> _refreshSessionSettings() async {
    try {
      final fresh =
          await AppServices.instance.sessions.getSessionById(widget.tournamentId);
      if (fresh == null || !mounted) return;
      setState(() => _applySessionSettings(fresh));
    } catch (e) {
      debugPrint('Error refreshing session settings: $e');
    }
  }

  bool _disbalanceWarned = false;

  void _startMatch() async {
    // Bola rolando = bom momento pra subir súmulas pendentes em segundo plano.
    AppServices.instance.outbox.flush();
    if (isMatchRunning) return;
    if (_requireGk && (activeGkRed == null || activeGkWhite == null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Os times precisam de goleiros para iniciar a partida"),
        ),
      );
      return;
    }

    if (totalSecondsElapsed == 0 && !_disbalanceWarned) {
      final rRed = _calculateTeamRating(teamRed);
      final rWhite = _calculateTeamRating(teamWhite);
      if ((rRed - rWhite).abs() >= 3.5) {
        _checkAndWarnTeamDisbalance(onProceed: _doStartMatch);
        return;
      }
    }
    _doStartMatch();
  }

  void _doStartMatch() async {
    if (isMatchRunning) return;
    setState(() {
      isMatchRunning = true;
      _lastStartTime = DateTime.now();
    });
    try {
      await _audioPlayer.play(AssetSource('audio/end.mp3'));
    } catch (e) {}
    _saveMatchState();
    _matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (totalSecondsElapsed >= matchDurationSeconds && !isOvertime) {
          isOvertime = true;
          try {
            _audioPlayer.play(AssetSource('audio/end.mp3'));
          } catch (e) {}
        }
      });
    });
  }

  /// Alerta caso a diferença de força entre os times seja >= 3.5 pontos de Overall.
  /// Oferece a opção de misturar e equilibrar os dois times na hora.
  void _checkAndWarnTeamDisbalance({VoidCallback? onProceed}) {
    if (teamRed.isEmpty || teamWhite.isEmpty || !mounted) {
      onProceed?.call();
      return;
    }
    final rRed = _calculateTeamRating(teamRed);
    final rWhite = _calculateTeamRating(teamWhite);
    final diff = (rRed - rWhite).abs();

    if (diff < 3.5 || _disbalanceWarned) {
      onProceed?.call();
      return;
    }

    // Quem ganhou e continua em campo não é mexido por uma vitória só: o aviso
    // de "misturar" só aparece quando ninguém está numa sequência de vitórias
    // abaixo do limite (ex.: limite 2: depois de 1 vitória o time fica como está).
    final int streak = max(redWinStreak, whiteWinStreak);
    if (streak > 0 && (winLimit == 0 || streak < winLimit)) {
      onProceed?.call();
      return;
    }

    _disbalanceWarned = true;

    showTeamDisbalanceDialog(
      context: context,
      diff: diff,
      ratingRed: rRed,
      ratingWhite: rWhite,
      onRebalance: _rebalanceCurrentTeams,
      onProceed: onProceed,
    );
  }

  /// Mistura e rebalanceia os times atuais em campo usando o TeamBalancer.
  void _rebalanceCurrentTeams() {
    final pool = [...teamRed, ...teamWhite];
    if (pool.length < 2) return;
    final byId = {for (final p in pool) _pid(p): p};
    final balancePool = pool.map(_balancePlayer).toList();
    final suggestions = TeamBalancer.suggest(
      balancePool,
      count: 1,
      tolerance: 1.0,
      excludeKeys: _lastDrawKey == null ? <String>{} : {_lastDrawKey!},
    );
    if (suggestions.isNotEmpty) {
      _applySplit(suggestions.first, byId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Times misturados e equilibrados com sucesso!"),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _pauseMatch() {
    _matchTimer?.cancel();
    setState(() {
      isMatchRunning = false;
      if (_lastStartTime != null) {
        _secondsPlayedBeforePause += DateTime.now()
            .difference(_lastStartTime!)
            .inSeconds;
        _lastStartTime = null;
      }
    });
    _saveMatchState();
  }

  void _requestStopMatch() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.headerBlue,
        title: const Text(
          "Atenção",
          style: TextStyle(color: AppColors.textWhite),
        ),
        content: const Text(
          "Deseja pausar e revisar a Súmula da partida?",
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              "Cancelar",
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _pauseMatch();
              _showMatchSummary();
            },
            child: const Text(
              "Ver Súmula",
              style: TextStyle(
                color: AppColors.accentBlue,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _editAssistInSummary(int eventIndex, StateSetter setSummaryState) {
    final ev = matchEvents[eventIndex];
    bool isRedTeam = ev['team'] == 'Vermelho';
    List<Map<String, dynamic>> teammates = isRedTeam
        ? List.from(teamRed)
        : List.from(teamWhite);

    teammates.removeWhere((p) => _pid(p) == ev['playerId']);

    showEditAssistDialog(
      context: context,
      teammates: teammates,
      onClearAssist: () {
        setState(() {
          matchEvents[eventIndex]['assist'] = null;
          matchEvents[eventIndex]['assistId'] = null;
        });
        _saveMatchState();
        setSummaryState(() {});
      },
      onSelectTeammate: (teammate) {
        setState(() {
          matchEvents[eventIndex]['assist'] = teammate['name'];
          matchEvents[eventIndex]['assistId'] = _pid(teammate);
        });
        _saveMatchState();
        setSummaryState(() {});
      },
      onSelectGoalkeeper: () {
        _showGoalkeeperSelectionDialog(isRedTeam, (selectedGk) {
          setState(() {
            matchEvents[eventIndex]['assist'] = selectedGk['name'];
            matchEvents[eventIndex]['assistId'] = _pid(selectedGk);
          });
          _saveMatchState();
          setSummaryState(() {});
        });
      },
    );
  }

  void _showMatchSummary() {
    showMatchSummaryDialog(
      context: context,
      getScoreRed: () => scoreRed,
      getScoreWhite: () => scoreWhite,
      matchEvents: matchEvents,
      onEditAssist: _editAssistInSummary,
      onDeleteEvent: (i) {
        setState(() {
          var removed = matchEvents.removeAt(i);
          bool isRed = removed['team'] == 'Vermelho';
          if (removed['type'] == 'goal') {
            final pid = removed['playerId']?.toString();
            if (pid != null && _playerGoalAudioIndices.containsKey(pid)) {
              _playerGoalAudioIndices[pid] = max(
                0,
                (_playerGoalAudioIndices[pid] ?? 1) - 1,
              );
            }
            if (isRed) {
              scoreRed = max(0, scoreRed - 1);
            } else {
              scoreWhite = max(0, scoreWhite - 1);
            }
          } else if (removed['type'] == 'own_goal') {
            if (isRed) {
              scoreWhite = max(0, scoreWhite - 1);
            } else {
              scoreRed = max(0, scoreRed - 1);
            }
          }
        });
        _saveMatchState();
      },
      onFinishMatch: _finishMatch,
    );
  }

  void _updateScore(bool isRed, int delta) {
    setState(() {
      if (isRed) {
        scoreRed = max(0, scoreRed + delta);
      } else {
        scoreWhite = max(0, scoreWhite + delta);
      }
    });
    _saveMatchState();
  }

  void _showSorteioOptionsDialog() {
    showSorteioOptionsDialog(
      context: context,
      totalPlayersPerTeam: widget.totalPlayers,
      activePlayersCount: activePlayers(presentPlayers).length,
      onDrawAll: () => _sortearTeams(useAllPlayers: true),
      onDrawFirst: () => _sortearTeams(useAllPlayers: false),
    );
  }

  /// Quem entra no sorteio. Desistentes NUNCA entram (um único ponto de
  /// verdade: [activePlayers]).
  List<Map<String, dynamic>> _drawPool({required bool useAllPlayers}) {
    final eligible = activePlayers(presentPlayers);
    final int needed = widget.totalPlayers * 2;
    if (useAllPlayers) {
      final shuffled = List<Map<String, dynamic>>.from(eligible)
        ..shuffle(Random());
      return shuffled.take(needed).toList();
    }
    // Ordem de chegada, sem embaralhar.
    return eligible.take(needed).toList();
  }

  void _sortearTeams({bool useAllPlayers = false}) {
    if (activePlayers(presentPlayers).length < 2) return;
    final pool = _drawPool(useAllPlayers: useAllPlayers);
    if (pool.length < 2) return;
    _showSplitSuggestions(pool);
  }

  /// O balanceador analisa TODAS as divisões possíveis do grupo (até 20
  /// jogadores) e o app oferece 3 sugestões quase igualmente equilibradas
  /// (nunca igual ao último sorteio). Quem decide é o organizador.
  void _showSplitSuggestions(List<Map<String, dynamic>> pool) {
    final byId = {for (final p in pool) _pid(p): p};
    final balancePool = pool.map(_balancePlayer).toList();

    List<SplitResult> generate() => TeamBalancer.suggest(
          balancePool,
          count: 3,
          tolerance: 1.0,
          excludeKeys: _lastDrawKey == null ? <String>{} : {_lastDrawKey!},
        );

    final initial = generate();
    if (initial.isEmpty) return;

    showSplitSuggestionsDialog(
      context: context,
      initialSuggestions: initial,
      byId: byId,
      leftStyle: _ls,
      rightStyle: _rs,
      onRegenerate: generate,
      onApply: (s) => _applySplit(s, byId),
    );
  }

  void _applySplit(SplitResult split, Map<String, Map<String, dynamic>> byId) {
    final red = [for (final bp in split.a) if (byId[bp.id] != null) byId[bp.id]!];
    final white = [for (final bp in split.b) if (byId[bp.id] != null) byId[bp.id]!];
    setState(() {
      teamRed
        ..clear()
        ..addAll(red);
      teamWhite
        ..clear()
        ..addAll(white);
      _lastDrawKey = _splitKey(teamRed, teamWhite);
    });
    _saveMatchState();
  }

  /// Completa as vagas dos dois times com [entering] escolhendo a combinação
  /// mais equilibrada por Overall (considerando quem já está em campo).
  void _fillTeamsBalanced(List<Map<String, dynamic>> entering) {
    final byId = {for (final p in entering) _pid(p): p};
    final res = TeamBalancer.fill(
      stayersA: teamRed.map(_balancePlayer).toList(),
      stayersB: teamWhite.map(_balancePlayer).toList(),
      entering: entering.map(_balancePlayer).toList(),
      capA: max(0, widget.totalPlayers - teamRed.length),
      capB: max(0, widget.totalPlayers - teamWhite.length),
    );
    for (final bp in res.toA) {
      final p = byId[bp.id];
      if (p != null) teamRed.add(p);
    }
    for (final bp in res.toB) {
      final p = byId[bp.id];
      if (p != null) teamWhite.add(p);
    }
  }

  /// Chave única de uma divisão de times, ignorando qual lado é vermelho ou
  /// branco -- duas divisões com os mesmos jogadores só de lado trocado
  /// geram a mesma chave (contam como repetição). Mesmo formato de
  /// [SplitResult.key].
  String _splitKey(List<Map<String, dynamic>> a, List<Map<String, dynamic>> b) {
    final keyA = (a.map(_pid).toList()..sort()).join(',');
    final keyB = (b.map(_pid).toList()..sort()).join(',');
    return keyA.compareTo(keyB) <= 0 ? '$keyA|$keyB' : '$keyB|$keyA';
  }

  void _iniciarTimesDraft() async {
    final eligible = activePlayers(presentPlayers);
    if (eligible.length < 2) return;

    final List<List<Map<String, dynamic>>>? result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DraftScreen(
          presentPlayers: List<Map<String, dynamic>>.from(eligible),
          playersPerTeam: widget.totalPlayers,
        ),
      ),
    );

    if (result == null || result.isEmpty) return;

    setState(() {
      teamRed = result.isNotEmpty
          ? List<Map<String, dynamic>>.from(result[0])
          : [];
      teamWhite = result.length > 1
          ? List<Map<String, dynamic>>.from(result[1])
          : [];
    });
    _saveMatchState();
  }

  Set<String> get _activeGkIds => activeGoalkeeperIds(
        activeGkRed: activeGkRed,
        activeGkWhite: activeGkWhite,
      );

  void _addToTeam(Map<String, dynamic> player, bool isRedTeam) {
    if (player['desistiu'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("${player['name']} desistiu e não pode ser escalado.")),
      );
      return;
    }
    List<Map<String, dynamic>> target = isRedTeam ? teamRed : teamWhite;
    List<Map<String, dynamic>> other = isRedTeam ? teamWhite : teamRed;
    final pid = _pid(player);
    setState(() {
      if (target.any((p) => _pid(p) == pid) ||
          other.any((p) => _pid(p) == pid) ||
          isActiveGoalkeeperId(
            pid,
            activeGkRed: activeGkRed,
            activeGkWhite: activeGkWhite,
          )) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("${player['name']} já está jogando!")),
        );
        return;
      }
      if (target.length >= widget.totalPlayers) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("O time já está cheio!")));
        return;
      }
      target.add(player);
    });
    _saveMatchState();
  }

  void _removePlayerFromMatch(Map<String, dynamic> player) {
    setState(() {
      teamRed.removeWhere((p) => _pid(p) == _pid(player));
      teamWhite.removeWhere((p) => _pid(p) == _pid(player));
      final playerIndex = presentPlayers.indexWhere(
        (p) => _pid(p) == _pid(player),
      );
      if (playerIndex != -1) {
        final playerData = presentPlayers.removeAt(playerIndex);
        presentPlayers.add(playerData);
      }
    });
    _saveMatchState();
  }

  void _addPlayersToArrivalList(List<Map<String, dynamic>> selected) {
    setState(() {
      for (var p in selected)
        if (!presentPlayers.any((e) => _pid(e) == _pid(p)))
          presentPlayers.add(p);
    });
    _saveMatchState();
  }

  void _clearList() {
    _matchTimer?.cancel();
    setState(() {
      presentPlayers.clear();
      teamRed.clear();
      teamWhite.clear();
      scoreRed = 0;
      scoreWhite = 0;
      redWinStreak = 0;
      whiteWinStreak = 0;
      _secondsPlayedBeforePause = 0;
      _lastStartTime = null;
      isMatchRunning = false;
      isOvertime = false;
      matchEvents.clear();
      activeGkRed = null;
      activeGkWhite = null;
      firstGkRed = null;
      firstGkWhite = null;
    });
    _saveMatchState();
  }

  void _showGoalkeeperSelectionDialog(
    bool isRedTeam,
    Function(Map<String, dynamic>) onSelected,
  ) {
    final otherGk = isRedTeam ? activeGkWhite : activeGkRed;
    final otherGkId = otherGk != null ? _pid(otherGk) : null;
    final waiting = waitingPlayers(
      presentPlayers,
      teamRed,
      teamWhite,
      _pid,
      excludedIds: _activeGkIds,
    ).where((p) => _pid(p) != otherGkId).toList();
    showGoalkeeperSelectionDialog(
      context: context,
      waitingPlayers: waiting,
      onSelected: onSelected,
    );
  }

  Map<String, dynamic> _getPlayerMatchStats(
    Map<String, dynamic> player,
    bool isRedTeam,
  ) {
    int goals = 0, assists = 0, ownGoals = 0, yellow = 0, red = 0;
    for (var ev in matchEvents) {
      if (ev['playerId'] == _pid(player)) {
        if (ev['type'] == 'goal') goals++;
        if (ev['type'] == 'own_goal') ownGoals++;
        if (ev['type'] == 'yellow_card') yellow++;
        if (ev['type'] == 'red_card') red++;
      }
      if (ev['assistId'] == _pid(player)) assists++;
    }
    int myScore = isRedTeam ? scoreRed : scoreWhite;
    int oppScore = isRedTeam ? scoreWhite : scoreRed;

    // Status para usar na matemática central
    int status = myScore > oppScore ? 1 : (myScore < oppScore ? -1 : 0);
    int streak = isRedTeam ? redWinStreak : whiteWinStreak;

    // Gol da virada / gol decisivo do fim de jogo -- derivados dos
    // próprios eventos da partida (minuto + placar), sem pedir nada novo.
    final specialGoals = findSpecialGoals(matchEvents);
    final bool scoredComeback = specialGoals.comebackGoalIndex != -1 &&
        matchEvents[specialGoals.comebackGoalIndex]['playerId'] == _pid(player);
    final bool scoredClutch = specialGoals.clutchGoalIndex != -1 &&
        matchEvents[specialGoals.clutchGoalIndex]['playerId'] == _pid(player);

    // USANDO O RATING CALCULATOR AQUI!
    double matchRating = calculateMatchRating(
      status: status,
      goals: goals,
      assists: assists,
      ownGoals: ownGoals,
      teamGoals: myScore,
      conceded: oppScore,
      yellow: yellow,
      red: red,
      teamWinStreak: streak,
      scoredComebackGoal: scoredComeback,
      scoredClutchGoal: scoredClutch,
    );

    return {
      'nota': matchRating.clamp(0.0, 10.0),
      'goals': goals,
      'assists': assists,
      'ownGoals': ownGoals,
      'yellow': yellow,
      'red': red,
      'ga': goals + assists,
    };
  }

  List<Widget> _buildEventIconsList(Map<String, dynamic> stats) {
    List<Widget> icons = [];
    for (int i = 0; i < stats['goals']; i++)
      icons.add(const Text('⚽', style: TextStyle(fontSize: 11)));
    for (int i = 0; i < stats['assists']; i++)
      icons.add(
        const Padding(
          padding: EdgeInsets.only(left: 2),
          child: Icon(Icons.handshake, color: Colors.lightBlueAccent, size: 11),
        ),
      );
    for (int i = 0; i < stats['ownGoals']; i++)
      icons.add(const Text('❌', style: TextStyle(fontSize: 10)));
    for (int i = 0; i < stats['yellow']; i++)
      icons.add(
        Container(
          margin: const EdgeInsets.only(left: 2),
          width: 7,
          height: 10,
          color: Colors.yellow,
        ),
      );
    for (int i = 0; i < stats['red']; i++)
      icons.add(
        Container(
          margin: const EdgeInsets.only(left: 2),
          width: 7,
          height: 10,
          color: Colors.red,
        ),
      );
    return icons;
  }

  void _showSettingsDialog() {
    showMatchSettingsSheet(
      context: context,
      showTacticalPitch: _showTacticalPitch,
      pitchHorizontal: _pitchHorizontal,
      pitchUseChips: _pitchUseChips,
      requireGk: _requireGk,
      confirmTimerEnabled: _confirmTimerEnabled,
      queueBalanceEnabled: _queueBalanceEnabled,
      onSetShowTacticalPitch: _setShowTacticalPitch,
      onSetPitchHorizontal: (val) => setState(() => _pitchHorizontal = val),
      onSetPitchUseChips: (val) => setState(() => _pitchUseChips = val),
      onSetRequireGk: (val) => setState(() => _requireGk = val),
      onSetConfirmTimerEnabled: (val) =>
          setState(() => _confirmTimerEnabled = val),
      onSetQueueBalanceEnabled: (val) =>
          setState(() => _queueBalanceEnabled = val),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      appBar: AppBar(
        backgroundColor: AppColors.headerBlue,
        iconTheme: const IconThemeData(color: AppColors.textWhite),
        title: Text(
          widget.tournamentName,
          style: const TextStyle(
            color: AppColors.textWhite,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: AppServices.instance.outbox.pending,
            builder: (context, pendingCount, _) {
              return ValueListenableBuilder<int>(
                valueListenable: AppServices.instance.outbox.failed,
                builder: (context, failedCount, _) {
                  final total = pendingCount + failedCount;
                  if (total == 0) return const SizedBox.shrink();

                  if (failedCount > 0) {
                    return IconButton(
                      tooltip: 'Partidas com problema: $failedCount'
                          '${pendingCount > 0 ? ' (aguardando envio: $pendingCount)' : ''}',
                      icon: Badge(
                        backgroundColor: AppColors.danger,
                        textColor: AppColors.textWhite,
                        label: Text('$total'),
                        child: const Icon(
                          Icons.cloud_off_outlined,
                          color: AppColors.danger,
                        ),
                      ),
                      onPressed: _showPendingSyncDialog,
                    );
                  }

                  return IconButton(
                    tooltip: 'Aguardando envio: $pendingCount',
                    icon: Badge(
                      label: Text('$pendingCount'),
                      child: const Icon(Icons.cloud_upload_outlined),
                    ),
                    onPressed: _showPendingSyncDialog,
                  );
                },
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          MatchScoreboard(
            scoreRed: scoreRed,
            scoreWhite: scoreWhite,
            timeString: _formatTime(totalSecondsElapsed),
            isMatchRunning: isMatchRunning,
            isOvertime: isOvertime,
            isReadyToStart: _isReadyToStart,
            redTeamRating: _calculateTeamRating(teamRed),
            whiteTeamRating: _calculateTeamRating(teamWhite),
            onUpdateScore: _updateScore,
            onStart: _startMatch,
            onPause: _pauseMatch,
            onStop: _requestStopMatch,
          ),
          _buildGoalScorers(),
          Container(
            decoration: const BoxDecoration(
              color: AppColors.headerBlue,
              border: Border(
                bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.textWhite,
              unselectedLabelColor: AppColors.textMuted,
              indicatorColor: AppColors.accentBlue,
              indicatorWeight: 3,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
                letterSpacing: 0.8,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                letterSpacing: 0.8,
              ),
              tabs: const [
                Tab(text: "CHEGADA"),
                Tab(text: "PARTIDA"),
                Tab(text: "PRÓXIMOS"),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildOrderArrivalTab(),
                _buildMatchTab(),
                _buildNextTeamsTab(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: AppColors.accentBlue,
              onPressed: _showActionSheet,
              child: const Icon(Icons.add, color: AppColors.textWhite),
            )
          : null,
    );
  }

  Widget _buildGoalScorers() {
    List<Widget> redScorers = [];
    List<Widget> whiteScorers = [];
    for (var ev in matchEvents) {
      if (ev['type'] == 'goal') {
        if (ev['team'] == 'Vermelho')
          redScorers.add(
            Text(
              "⚽ ${ev['player']} (${ev['time']})",
              style: TextStyle(
                color: _ls.accent,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        else
          whiteScorers.add(
            Text(
              "⚽ ${ev['player']} (${ev['time']})",
              style: TextStyle(
                color: _rs.accent,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
      } else if (ev['type'] == 'own_goal') {
        if (ev['team'] == 'Vermelho')
          whiteScorers.add(
            Text(
              "⚽ ${ev['player']} (GC) (${ev['time']})",
              style: TextStyle(
                color: _rs.accent,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
        else
          redScorers.add(
            Text(
              "⚽ ${ev['player']} (GC) (${ev['time']})",
              style: TextStyle(
                color: _ls.accent,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
      }
    }
    if (redScorers.isEmpty && whiteScorers.isEmpty)
      return const SizedBox.shrink();
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.headerBlue,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: redScorers,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: whiteScorers,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderArrivalTab() {
    if (presentPlayers.isEmpty)
      return const Center(
        child: Text("Lista vazia.", style: TextStyle(color: AppColors.textMuted)),
      );
    final activePlayers =
        presentPlayers.where((p) => p['desistiu'] != true).toList();
    final desistPlayers =
        presentPlayers.where((p) => p['desistiu'] == true).toList();
    final displayList = [...activePlayers, ...desistPlayers];
    int total = activePlayers.length;
    int times = total ~/ widget.totalPlayers;
    int sobram = total % widget.totalPlayers;
    // "8/12 chegaram": meta = próximo múltiplo do tamanho do time (mín. 2 times).
    final int meta = max(
      widget.totalPlayers * 2,
      ((total + widget.totalPlayers - 1) ~/ widget.totalPlayers) *
          widget.totalPlayers,
    );
    String resumoText = "$total/$meta chegaram | $times Times";
    if (sobram > 0) resumoText += " | Restam $sobram";
    return ReorderableListView(
      padding: const EdgeInsets.all(16),
      header: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Center(
          child: Text(
            resumoText,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex -= 1;
          // Jogadores que desistiram ficam fixos na seção final;
          // arrastar não se aplica a eles.
          if (oldIndex >= activePlayers.length) return;
          if (newIndex >= activePlayers.length) {
            newIndex = activePlayers.length - 1;
          }
          final item = activePlayers.removeAt(oldIndex);
          activePlayers.insert(newIndex, item);
          presentPlayers = [...activePlayers, ...desistPlayers];
        });
        _saveMatchState();
      },
      children: [
        for (int i = 0, activeCount = 0; i < displayList.length; i++)
          Builder(
            key: ValueKey(_pid(displayList[i])), // ✅ Mova a key para o filho direto (Builder)
            builder: (context) {
            final bool desistiu = displayList[i]['desistiu'] == true;
            final bool isFirstDesistente =
                desistiu && i == activePlayers.length;
            if (!desistiu) activeCount++;
            final int displayOrder = activeCount;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isFirstDesistente)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, top: 4),
                    child: Row(
                      children: [
                        const Expanded(child: Divider(color: Colors.white24)),
                        Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 8),
                          child: Text(
                            "DESISTIRAM (${desistPlayers.length})",
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                        const Expanded(child: Divider(color: Colors.white24)),
                      ],
                    ),
                  ),
                ArrivalSwipe(
                playerId: _pid(displayList[i]),
                absent: desistiu,
                onAbsent: () => _swipeAbsent(displayList[i]),
                onArrived: () => _swipeArrived(displayList[i]),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: AppColors.headerBlue,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                child: Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomRight,
                    children: [
                      PlayerAvatarFrame(
                        frame: resolvePlayerFrame(displayList[i]),
                        compact: true,
                        isCircular: true,
                        child: CircleAvatar(
                          backgroundColor: AppColors.deepBlue,
                          backgroundImage: displayList[i]['icon'] != null
                              ? AssetImage(displayList[i]['icon'])
                              : null,
                          child: displayList[i]['icon'] == null
                              ? Text(
                                  displayList[i]['name'][0].toUpperCase(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      if (!desistiu)
                        Positioned(
                          right: -2,
                          bottom: -2,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: AppColors.accentBlue,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              "$displayOrder",
                              style: const TextStyle(
                                fontSize: 9,
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  title: Row(
                    children: [
                      Expanded(
                        child: PlayerNameText(
                          name: displayList[i]['name'].toString(),
                          nameEffect: displayList[i]['name_effect']?.toString(),
                          style: TextStyle(
                            color: desistiu
                                ? Colors.white54
                                : AppColors.textWhite,
                            fontWeight: FontWeight.bold,
                            decoration: desistiu
                                ? TextDecoration.lineThrough
                                : TextDecoration.none,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (desistiu)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            "Desistiu",
                            style: TextStyle(
                              color: Colors.white54,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        )
                      else
                        _overallBadge(displayList[i]),
                    ],
                  ),
                  trailing: Icon(
                    desistiu ? Icons.undo : Icons.more_vert,
                    color: desistiu ? Colors.white38 : Colors.white24,
                  ),
                  onTap: () => _showChegadaOptions(displayList[i]),
                ),
              ),
              ),
            ),
              ],
            );
          }),
      ],
    );
  }

  Widget _buildMatchTab() {
    Map<String, Map<String, dynamic>> allStats = {};
    String? motmPlayerId;
    double highestNota = -1;
    int highestGa = -1;
    void checkMotm(Map<String, dynamic> player, Map<String, dynamic> stats) {
      double n = stats['nota'];
      int ga = stats['ga'];
      if (n > highestNota) {
        highestNota = n;
        highestGa = ga;
        motmPlayerId = _pid(player);
      } else if (n == highestNota && n > 7.0) {
        if (ga > highestGa) {
          highestGa = ga;
          motmPlayerId = _pid(player);
        }
      }
    }

    for (var p in teamRed) {
      var s = _getPlayerMatchStats(p, true);
      allStats[_pid(p)] = s;
      checkMotm(p, s);
    }
    for (var p in teamWhite) {
      var s = _getPlayerMatchStats(p, false);
      allStats[_pid(p)] = s;
      checkMotm(p, s);
    }
    if (activeGkRed != null) {
      var s = _getPlayerMatchStats(activeGkRed!, true);
      allStats[_pid(activeGkRed!)] = s;
      checkMotm(activeGkRed!, s);
    }
    if (activeGkWhite != null) {
      var s = _getPlayerMatchStats(activeGkWhite!, false);
      allStats[_pid(activeGkWhite!)] = s;
      checkMotm(activeGkWhite!, s);
    }
    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: MatchEventsPanel.peekHeight),
              child: Column(
        children: [
          _buildPitchListToggle(),
          if (redWinStreak > 0 || whiteWinStreak > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text(
                    redWinStreak > 0
                        ? "🔥 Sequência: $redWinStreak${winLimit > 0 ? '/$winLimit' : ''}"
                        : "",
                    style: const TextStyle(
                      color: Colors.redAccent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    whiteWinStreak > 0
                        ? "🔥 Sequência: $whiteWinStreak${winLimit > 0 ? '/$winLimit' : ''}"
                        : "",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          if (_showTacticalPitch)
            TacticalPitch(
              teamSize: widget.totalPlayers,
              teamRed: teamRed,
              teamWhite: teamWhite,
              gkRed: activeGkRed,
              gkWhite: activeGkWhite,
              allStats: allStats,
              motmPlayerId: motmPlayerId,
              onPlayerTap: (player, isRed) {
                if (isMatchRunning) {
                  _showInGameOptions(player, isRed);
                } else {
                  _showRemovePopup(player);
                }
              },
              onGkRedTap: () {
                if (activeGkRed == null) {
                  _showGoalkeeperSelectionDialog(true, (player) {
                    setState(() {
                      activeGkRed = player;
                      firstGkRed ??= player;
                    });
                    _saveMatchState();
                  });
                } else {
                  _showInGameOptions(activeGkRed!, true, isGk: true);
                }
              },
              onGkWhiteTap: () {
                if (activeGkWhite == null) {
                  _showGoalkeeperSelectionDialog(false, (player) {
                    setState(() {
                      activeGkWhite = player;
                      firstGkWhite ??= player;
                    });
                    _saveMatchState();
                  });
                } else {
                  _showInGameOptions(activeGkWhite!, false, isGk: true);
                }
              },
              eventIconsOf: _buildEventIconsList,
              highlightedPlayerId: _highlightedPlayer,
              availableHeight: box.maxHeight - MatchEventsPanel.peekHeight - 90,
              useChips: _pitchUseChips,
              isHorizontal: _pitchHorizontal,
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        right: BorderSide(color: Colors.white10, width: 1),
                      ),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
                          child: Text(
                            "Linha ${_ls.shortLabel}",
                            style: TextStyle(
                              color: _ls.accent,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        ...teamRed.map(
                          (p) => MatchPlayerTile(
                            player: p,
                            isRed: true,
                            matchStats: allStats[_pid(p)]!,
                            onTap: () {
                              if (isMatchRunning) {
                                _showInGameOptions(p, true);
                              } else {
                                _showRemovePopup(p);
                              }
                            },
                            eventIcons: _buildEventIconsList(allStats[_pid(p)]!),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 12.0, bottom: 8.0),
                        child: Text(
                          "Linha ${_rs.shortLabel}",
                          style: TextStyle(
                            color: _rs.accent,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      ...teamWhite.map(
                        (p) => MatchPlayerTile(
                          player: p,
                          isRed: false,
                          matchStats: allStats[_pid(p)]!,
                          onTap: () {
                            if (isMatchRunning) {
                              _showInGameOptions(p, false);
                            } else {
                              _showRemovePopup(p);
                            }
                          },
                          eventIcons: _buildEventIconsList(allStats[_pid(p)]!),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 16.0),
              child: Row(
                children: [
                  _buildGkTile(true),
                  const SizedBox(width: 12),
                  _buildGkTile(false),
                ],
              ),
            ),
          ],
        ],
      ),
            ),
          ),
          Positioned.fill(
            child: MatchEventsPanel(
              events: matchEvents,
              onEventTap: _highlightEventPlayer,
            ),
          ),
        ],
      ),
    );
  }

  void _highlightEventPlayer(Map<String, dynamic> event) {
    final id = event['playerId']?.toString();
    if (id == null) return;
    _highlightedPlayer.value = id;
    Future.delayed(const Duration(seconds: 2), () {
      if (_highlightedPlayer.value == id) _highlightedPlayer.value = null;
    });
  }

  Widget _buildPitchListToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: _viewModeChip(
              selected: _showTacticalPitch,
              icon: Icons.sports_soccer,
              label: 'Campo tático',
              onTap: () => _setShowTacticalPitch(true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _viewModeChip(
              selected: !_showTacticalPitch,
              icon: Icons.view_list,
              label: 'Lista',
              onTap: () => _setShowTacticalPitch(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewModeChip({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected
          ? AppColors.accentBlue
          : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.accentBlue : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.textWhite : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.textWhite : AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _setShowTacticalPitch(bool value) async {
    if (_showTacticalPitch == value) return;
    setState(() => _showTacticalPitch = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('show_tactical_pitch', value);
  }

  // Aparência dos lados (cor/uniforme escolhidos nas Configurações).
  // Por dentro, esquerda = 'Vermelho'/red e direita = 'Branco'/white.
  TeamStyle get _ls => TeamStyleManager.instance.left;
  TeamStyle get _rs => TeamStyleManager.instance.right;

  Widget _buildGkTile(bool isRed) {
    final gk = isRed ? activeGkRed : activeGkWhite;
    final sideStyle = isRed ? _ls : _rs;
    final teamColor = sideStyle.accent;
    final borderColor = isRed ? sideStyle.accent.withValues(alpha: 0.4) : AppColors.borderSubtle;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (gk == null) {
            _showGoalkeeperSelectionDialog(isRed, (player) {
              setState(() {
                if (isRed) {
                  activeGkRed = player;
                  if (firstGkRed == null) firstGkRed = player;
                } else {
                  activeGkWhite = player;
                  if (firstGkWhite == null) firstGkWhite = player;
                }
              });
              _saveMatchState();
            });
          } else {
            _showInGameOptions(gk, isRed, isGk: true);
          }
        },
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.sports_handball, color: teamColor, size: 16),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  gk != null ? gk['name'] : "Goleiro",
                  style: TextStyle(
                    color: gk != null ? AppColors.textWhite : AppColors.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Texto do card da fila para quem está no gol agora (null = não é goleiro).
  String? _goalkeeperNote(Map<String, dynamic> player) {
    final pid = _pid(player);
    if (activeGkRed != null && _pid(activeGkRed!) == pid) {
      return 'Jogando de goleiro no time ${_ls.shortLabel}';
    }
    if (activeGkWhite != null && _pid(activeGkWhite!) == pid) {
      return 'Jogando de goleiro no time ${_rs.shortLabel}';
    }
    return null;
  }

  Widget _buildNextTeamsTab() {
    // O goleiro ativo continua na fila (só fica marcado): no fim da partida
    // ele concorre às vagas na posição em que está.
    final waiting = waitingPlayers(presentPlayers, teamRed, teamWhite, _pid);
    if (waiting.isEmpty)
      return const Center(
        child: Text(
          "Todos os jogadores estão jogando!",
          style: TextStyle(color: Colors.white38),
        ),
      );
    final int teamSize = widget.totalPlayers;
    return ReorderableListView(
      padding: const EdgeInsets.all(16),
      buildDefaultDragHandles: false,
      onReorder: (oldIndex, newIndex) {
        setState(() {
          if (newIndex > oldIndex) newIndex -= 1;
          final playerMoving = waiting[oldIndex];
          presentPlayers.remove(playerMoving);
          int targetMainIndex;
          if (newIndex >= waiting.length - 1) {
            targetMainIndex = presentPlayers.length;
          } else {
            final playerAtTarget = waiting[newIndex];
            targetMainIndex = presentPlayers.indexOf(playerAtTarget);
          }
          if (targetMainIndex > presentPlayers.length)
            targetMainIndex = presentPlayers.length;
          presentPlayers.insert(targetMainIndex, playerMoving);
        });
        _saveMatchState();
      },
      children: _buildIndividualPlayerCards(waiting, teamSize),
    );
  }

  /// Selo com o Overall (0-99) do jogador, na cor da faixa (bronze/prata/ouro/elite).
  Widget _overallBadge(Map<String, dynamic> player) {
    final int ovr = playerOverallOf(player).round();
    final Color c = overallColor(ovr);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withOpacity(0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withOpacity(0.4)),
      ),
      child: Text(
        '$ovr',
        style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }

  List<Widget> _buildIndividualPlayerCards(
    List<Map<String, dynamic>> waiting,
    int teamSize,
  ) {
    final List<Widget> cards = [];
    final int numCompleteTeams = waiting.length ~/ teamSize;
    final int remainingPlayers = waiting.length % teamSize;
    for (int teamIndex = 0; teamIndex < numCompleteTeams; teamIndex++) {
      final int startIndex = teamIndex * teamSize;
      for (int i = 0; i < teamSize; i++) {
        final playerIndex = startIndex + i;
        cards.add(
          _buildIndividualPlayerCard(
            player: waiting[playerIndex],
            index: playerIndex,
            isCompleteTeam: true,
            isFirstPlayerInTeam: i == 0,
            isLastPlayerInTeam: i == teamSize - 1,
            teamBatch: teamIndex + 1,
          ),
        );
      }
    }
    if (remainingPlayers > 0) {
      final int startIndex = numCompleteTeams * teamSize;
      for (int i = 0; i < remainingPlayers; i++) {
        final playerIndex = startIndex + i;
        cards.add(
          _buildIndividualPlayerCard(
            player: waiting[playerIndex],
            index: playerIndex,
            isCompleteTeam: false,
            isFirstPlayerInTeam: true,
            isLastPlayerInTeam: true,
            teamBatch: 0,
          ),
        );
      }
    }
    return cards;
  }

  Widget _buildIndividualPlayerCard({
    required Map<String, dynamic> player,
    required int index,
    required bool isCompleteTeam,
    required bool isFirstPlayerInTeam,
    required bool isLastPlayerInTeam,
    required int teamBatch,
  }) {
    const batchColors = [
      AppColors.accentBlue,
      AppColors.orangeStreak,
      AppColors.goldAccent,
      AppColors.success,
    ];
    final stats = BenchTimeCalculator.calculate(
      playerId: _pid(player),
      finishedMatches: _finishedMatches,
      sessionStartTime: _sessionStartTime,
    );
    return WaitingPlayerCard(
      key: ValueKey(_pid(player)),
      player: player,
      position: index + 1,
      dragIndex: index,
      benchStats: stats,
      waitingSince: stats.waitingSince ?? DateTime.now(),
      frame: resolvePlayerFrame(player),
      batchColor:
          isCompleteTeam ? batchColors[(teamBatch - 1) % batchColors.length] : null,
      isFirstInBatch: isFirstPlayerInTeam,
      isLastInBatch: isLastPlayerInTeam,
      goalkeeperNote: _goalkeeperNote(player),
      onTap: () => _showChegadaOptions(player),
    );
  }

  void _showChegadaOptions(Map<String, dynamic> player) {
    showChegadaOptionsSheet(
      context: context,
      player: player,
      leftStyle: _ls,
      rightStyle: _rs,
      onReactivate: () => _reactivatePlayer(player),
      onAddLeft: () => _addToTeam(player, true),
      onAddRight: () => _addToTeam(player, false),
      onGiveUp: () => _confirmGiveUp(player),
    );
  }

  /// Marca como desistente (sai dos times/fila, continua na lista). Devolve
  /// o desfazer, que restaura times, goleiros e posição na lista.
  VoidCallback _markAbsent(Map<String, dynamic> player) {
    final String pid = _pid(player);
    final prevPresent = [...presentPlayers];
    final prevRed = [...teamRed];
    final prevWhite = [...teamWhite];
    final prevGkRed = activeGkRed;
    final prevGkWhite = activeGkWhite;
    setState(() {
      teamRed.removeWhere((p) => _pid(p) == pid);
      teamWhite.removeWhere((p) => _pid(p) == pid);
      // Quem desiste também deixa de ser o goleiro em campo. (O `firstGk*` é
      // histórico da partida atual e não é mexido.)
      if (activeGkRed != null && _pid(activeGkRed!) == pid) activeGkRed = null;
      if (activeGkWhite != null && _pid(activeGkWhite!) == pid) {
        activeGkWhite = null;
      }
      final idx = presentPlayers.indexWhere((p) => _pid(p) == pid);
      if (idx != -1) {
        presentPlayers[idx] = {...presentPlayers[idx], 'desistiu': true};
      }
    });
    _saveMatchState();
    return () {
      if (!mounted) return;
      setState(() {
        presentPlayers = prevPresent;
        teamRed = prevRed;
        teamWhite = prevWhite;
        activeGkRed = prevGkRed;
        activeGkWhite = prevGkWhite;
      });
      _saveMatchState();
    };
  }

  void _showUndoSnackBar(String message, VoidCallback undo) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 4),
        action: SnackBarAction(label: 'DESFAZER', onPressed: undo),
      ),
    );
  }

  void _swipeAbsent(Map<String, dynamic> player) {
    final undo = _markAbsent(player);
    _showUndoSnackBar("${player['name']} marcado como faltou", undo);
  }

  void _swipeArrived(Map<String, dynamic> player) {
    _reactivatePlayer(player);
    _showUndoSnackBar("${player['name']} chegou", () {
      _markAbsent(player);
    });
  }

  void _showRemovePopup(Map<String, dynamic> player) {
    showRemovePlayerDialog(
      context: context,
      player: player,
      onConfirmRemove: () => _removePlayerFromMatch(player),
    );
  }

  void _confirmGiveUp(Map<String, dynamic> player) {
    showConfirmGiveUpDialog(
      context: context,
      onConfirm: () => _markAbsent(player),
    );
  }

  void _reactivatePlayer(Map<String, dynamic> player) {
    setState(() {
      final idx = presentPlayers.indexWhere((p) => _pid(p) == _pid(player));
      if (idx != -1) {
        presentPlayers[idx] = {...presentPlayers[idx]}..remove('desistiu');
      }
    });
    _saveMatchState();
  }

  void _showMultiSelectDialog() async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> loadedPlayers = [];
    bool fetchedFromRepo = false;

    if (widget.groupId.isNotEmpty) {
      try {
        final fetched =
            await AppServices.instance.players.getPlayersByGroup(widget.groupId);
        if (fetched.isNotEmpty) {
          final String? dbData = prefs.getString('players_${widget.groupId}');
          Map<String, double> existingRatings = {};
          if (dbData != null) {
            try {
              final list = jsonDecode(dbData) as List;
              for (final item in list) {
                if (item is Map && item['id'] != null && item['rating'] is num) {
                  existingRatings[item['id'].toString()] =
                      (item['rating'] as num).toDouble();
                }
              }
            } catch (_) {}
          }

          loadedPlayers = fetched
              .map((p) => GroupBootstrap.playerSnapshotMap(
                  p, existingRatings[p.id] ?? p.rating ?? kRatingBase))
              .toList();
          await prefs.setString(
              'players_${widget.groupId}', jsonEncode(loadedPlayers));
          fetchedFromRepo = true;
        }
      } catch (_) {}
    }

    if (!fetchedFromRepo) {
      final String? dbData = prefs.getString('players_${widget.groupId}');
      if (dbData != null) {
        try {
          loadedPlayers = List<Map<String, dynamic>>.from(jsonDecode(dbData));
        } catch (_) {}
      }
    }

    if (mounted) {
      setState(() {
        allSavedPlayers = loadedPlayers;
      });
    }
    if (allSavedPlayers.isEmpty) {
      if (!mounted) return;
      showNoRegisteredPlayersDialog(context);
      return;
    }
    if (!mounted) return;

    showMultiSelectPlayersDialog(
      context: context,
      allSavedPlayers: allSavedPlayers,
      presentPlayers: presentPlayers,
      pidOf: _pid,
      onConfirm: _addPlayersToArrivalList,
    );
  }

  void _showActionSheet() {
    showMatchActionSheet(
      context: context,
      isDraftMode: isDraftMode,
      onAddPlayers: _showMultiSelectDialog,
      onSorteio: _showSorteioOptionsDialog,
      onDraft: _iniciarTimesDraft,
      onClearList: _clearList,
    );
  }

  void _confirmEventDialog(
    String type,
    Map<String, dynamic> player,
    bool isRedTeam, {
    String? assist,
    String? assistId,
  }) {
    showConfirmEventDialog(
      context: context,
      type: type,
      player: player,
      assist: assist,
      onConfirm: () => _registerEvent(
        type,
        player,
        isRedTeam,
        assist: assist,
        assistId: assistId,
      ),
    );
  }

  void _handleGoal(Map<String, dynamic> player, bool isRedTeam) {
    List<Map<String, dynamic>> teammates = isRedTeam
        ? List.from(teamRed)
        : List.from(teamWhite);
    
    // Inclui o goleiro do próprio time se ele não for o autor do gol
    final currentGk = isRedTeam ? activeGkRed : activeGkWhite;
    if (currentGk != null && !teammates.any((p) => _pid(p) == _pid(currentGk))) {
      teammates.add(currentGk);
    }

    teammates.removeWhere((p) => _pid(p) == _pid(player));
    showDialog(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: AppColors.headerBlue,
        title: const Text(
          "Assistência",
          style: TextStyle(
            color: AppColors.highlightBlue,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: const Text(
              "Jogada Individual",
              style: TextStyle(color: AppColors.textWhite, fontSize: 16),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              _confirmEventDialog("goal", player, isRedTeam, assist: null);
            },
          ),
          const Divider(color: Colors.white12),
          ...teammates.map(
            (teammate) => SimpleDialogOption(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              child: PlayerNameText(
                name: teammate['name'].toString(),
                nameEffect: teammate['name_effect']?.toString(),
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 16,
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _confirmEventDialog(
                  "goal",
                  player,
                  isRedTeam,
                  assist: teammate['name'],
                  assistId: _pid(teammate),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Toca o som do gol SEM bloquear o placar. Suporta loop de áudios: se o
  /// jogador tiver múltiplos sons configurados, toca o próximo da sequência.
  Future<void> _playGoalSound(String type, Map<String, dynamic> player) async {
    if (type != "goal" && type != "own_goal") return;
    final pid = _pid(player);

    final savedPlayer = allSavedPlayers.firstWhere(
      (p) => _pid(p) == pid,
      orElse: () => player,
    );
    String? rawSound = savedPlayer['goal_sound_url']?.toString() ??
        player['goal_sound_url']?.toString();

    try {
      final prefs = await SharedPreferences.getInstance();
      final rawSnap = prefs.getString('players_${widget.groupId}');
      if (rawSnap != null) {
        final list = List<dynamic>.from(jsonDecode(rawSnap));
        final fresh = list.firstWhere(
          (p) =>
              p is Map &&
              (p['id']?.toString() == pid || p['name'] == player['name']),
          orElse: () => null,
        );
        if (fresh is Map && fresh['goal_sound_url'] != null) {
          rawSound = fresh['goal_sound_url']?.toString();
          final idx = allSavedPlayers.indexWhere((p) => _pid(p) == pid);
          if (idx != -1) {
            allSavedPlayers[idx]['goal_sound_url'] = rawSound;
          }
        }
      }
    } catch (_) {}

    final List<String> sounds = parseGoalSounds(rawSound);
    try {
      if (sounds.isNotEmpty && type == "goal") {
        final currentIndex = _playerGoalAudioIndices[pid] ?? 0;
        final customSound = sounds[currentIndex % sounds.length];
        _playerGoalAudioIndices[pid] = (currentIndex + 1) % sounds.length;

        // Só quem fez o gol de verdade tem seu áudio tocado; gol contra
        // sempre usa o som padrão.
        await _goalSoundPlayer.stop();
        if (customSound.startsWith('http://') ||
            customSound.startsWith('https://')) {
          await _goalSoundPlayer
              .play(UrlSource(customSound))
              .timeout(const Duration(seconds: 4));
        } else {
          await _goalSoundPlayer
              .play(AssetSource('audio/$customSound'))
              .timeout(const Duration(seconds: 4));
        }
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.play(AssetSource('audio/default_goal.mp3'));
      }
    } catch (e) {
      // Link quebrado, sem internet ou erro: som padrão.
      try {
        await _goalSoundPlayer.stop();
        await _audioPlayer.stop();
        await _audioPlayer.play(AssetSource('audio/default_goal.mp3'));
      } catch (_) {}
    }
  }


  void _registerEvent(
    String type,
    Map<String, dynamic> player,
    bool isRedTeam, {
    String? assist,
    String? assistId,
  }) async {
    // 1) placar e súmula primeiro; 2) áudio em paralelo.
    unawaited(_playGoalSound(type, player));
    setState(() {
      if (type == "goal") {
        if (isRedTeam)
          scoreRed++;
        else
          scoreWhite++;
      } else if (type == "own_goal") {
        if (isRedTeam)
          scoreWhite++;
        else
          scoreRed++;
      }
      matchEvents.add({
        "type": type,
        "playerId": _pid(player),
        "player": player['name'],
        "assistId": assistId,
        "assist": assist,
        "team": isRedTeam ? "Vermelho" : "Branco",
        "time": _formatTime(totalSecondsElapsed),
      });
    });
    _saveMatchState();
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Evento registrado!"),
          duration: Duration(seconds: 1),
        ),
      );
  }

  void _showInGameOptions(
    Map<String, dynamic> player,
    bool isRedTeam, {
    bool isGk = false,
  }) {
    final bool isLinePlayer =
        teamRed.any((p) => _pid(p) == _pid(player)) ||
        teamWhite.any((p) => _pid(p) == _pid(player));

    showInGameOptionsSheet(
      context: context,
      player: player,
      isGk: isGk,
      isLinePlayer: isLinePlayer,
      onGoal: () => _handleGoal(player, isRedTeam),
      onOwnGoal: () => _confirmEventDialog("own_goal", player, isRedTeam),
      onYellowCard: () => _confirmEventDialog("yellow_card", player, isRedTeam),
      onRedCard: () => _confirmEventDialog("red_card", player, isRedTeam),
      onSwapGoalkeeper: () {
        _showGoalkeeperSelectionDialog(isRedTeam, (selectedGk) {
          setState(() {
            if (isRedTeam) {
              activeGkRed = selectedGk;
            } else {
              activeGkWhite = selectedGk;
            }
          });
          _saveMatchState();
        });
      },
      onSubstitute: () => _showRemovePopup(player),
    );
  }

  void _finishMatch() async {
    if (AppServices.instance.features.isReadOnly) return;
    _matchTimer?.cancel();
    // Snapshot ANTES de zerar goleiros/estado: o código antigo montava as
    // escalações do Supabase depois do setState que limpa firstGkRed/White,
    // então o flag is_goalkeeper nunca era gravado.
    final Map<String, dynamic>? gkRedSnap = firstGkRed;
    final Map<String, dynamic>? gkWhiteSnap = firstGkWhite;
    final List<Map<String, dynamic>> redSnap = List.from(teamRed);
    final List<Map<String, dynamic>> whiteSnap = List.from(teamWhite);
    final List<Map<String, dynamic>> eventsSnap = List.from(matchEvents);
    final int redScoreSnap = scoreRed;
    final int whiteScoreSnap = scoreWhite;
    final int durationSnap = totalSecondsElapsed;
    final DateTime startedAtSnap = _lastStartTime ??
        DateTime.now().subtract(Duration(seconds: totalSecondsElapsed));
    final Map<String, dynamic> matchRecord = {
      "match_id": DateTime.now().millisecondsSinceEpoch.toString(),
      "date": DateTime.now().toIso8601String(),
      "match_duration": _formatTime(totalSecondsElapsed),
      "scoreRed": scoreRed,
      "scoreWhite": scoreWhite,
      "events": List.from(matchEvents),
      "players": {
        "red": List.from(teamRed),
        "white": List.from(teamWhite),
        "gk_red": firstGkRed,
        "gk_white": firstGkWhite,
      },
    };

    setState(() {
      activeGkRed = null;
      activeGkWhite = null;
      firstGkRed = null;
      firstGkWhite = null;
    });
    _saveMatchState();

    // --- Persistência: nada aqui espera a rede ---------------------------
    final String matchId = const Uuid().v4();

    final List<Map<String, dynamic>> lineupMaps = buildMatchLineupMaps(
      redPlayers: redSnap,
      whitePlayers: whiteSnap,
      gkRed: gkRedSnap,
      gkWhite: gkWhiteSnap,
    );

    final List<Map<String, dynamic>> eventMaps = eventsSnap.map((ev) {
      final pid = eventPlayerId(ev, 'player');
      final astId = eventPlayerId(ev, 'assist');
      // matchEvents guarda "Vermelho"/"Branco" pra exibição; o banco só
      // aceita 'red'/'white'.
      final rawTeam = ev['team']?.toString() ?? '';
      final normalizedTeam = rawTeam == 'Branco' ? 'white' : 'red';
      return MatchEventModel(
        matchId: '',
        playerId: pid,
        assistPlayerId: astId.isNotEmpty ? astId : null,
        eventType: ev['type']?.toString() ?? 'goal',
        team: normalizedTeam,
        minute: ev['time']?.toString(),
      ).toMap(includeId: false)..remove('match_id');
    }).toList();

    // 1 escrita local rápida e o envio vai pra fila (retry automático).
    await AppServices.instance.outbox.enqueue({
      'match_id': matchId,
      'match': {
        'id': matchId,
        'session_id': widget.tournamentId,
        'group_id': widget.groupId,
        'score_red': redScoreSnap,
        'score_white': whiteScoreSnap,
        'played_at': startedAtSnap.toIso8601String(),
        'duration_seconds': durationSnap,
      },
      'lineups': lineupMaps,
      'events': eventMaps,
    });

    // Backup local do histórico: em segundo plano.
    unawaited(_appendLocalHistory(matchRecord));

    // Atualiza imediatamente a lista de partidas finalizadas para a fila de espera
    final newFinishedInfo = FinishedMatchInfo(
      id: matchId,
      endTime: DateTime.now(),
      playerIds: {
        for (final p in redSnap) playerIdFromObject(p),
        for (final p in whiteSnap) playerIdFromObject(p),
        if (gkRedSnap != null) playerIdFromObject(gkRedSnap),
        if (gkWhiteSnap != null) playerIdFromObject(gkWhiteSnap),
      }..removeWhere((id) => id.isEmpty),
    );
    _finishedMatches.add(newFinishedInfo);

    bool isTie = scoreRed == scoreWhite;
    bool redWon = scoreRed > scoreWhite;
    String popupTitle;
    Color popupColor;

    if (isTie) {
      redWinStreak = 0;
      whiteWinStreak = 0;
      popupTitle = "Empate!";
      popupColor = Colors.orangeAccent;
    } else {
      _playVictorySound();
      if (redWon) {
        redWinStreak++;
        whiteWinStreak = 0;
        popupTitle = winLimit > 0 && redWinStreak >= winLimit
            ? "🔥 VERMELHO INVICTO!"
            : "Vitória do VERMELHO!";
        popupColor = Colors.redAccent;
      } else {
        whiteWinStreak++;
        redWinStreak = 0;
        popupTitle = winLimit > 0 && whiteWinStreak >= winLimit
            ? "🔥 BRANCO INVICTO!"
            : "Vitória do BRANCO!";
        popupColor = Colors.white;
      }
    }

    final bool thresholdMet = winLimit > 0 &&
        ((redWon && redWinStreak >= winLimit) ||
            (!isTie && !redWon && whiteWinStreak >= winLimit));

    // Quem sai volta para o fim da fila alternando forte/fraco (em vez de
    // aleatório), para os próximos grupos saírem equilibrados. Ver QueueBalancer.
    List<Map<String, dynamic>> orderLeavers(List<Map<String, dynamic>> l) =>
        QueueBalancer.interleaveLeavers<Map<String, dynamic>>(
          l,
          playerOverallOf,
        );
    final whiteLeavers = orderLeavers(teamWhite);
    final redLeavers = orderLeavers(teamRed);
    final bothLeavers = orderLeavers([...teamRed, ...teamWhite]);

    final planWhite = _planEntering(whiteLeavers);
    final planRed = _planEntering(redLeavers);
    final planBoth = _planEntering(bothLeavers);

    final winners = redWon
        ? List<Map<String, dynamic>>.from(teamRed)
        : List<Map<String, dynamic>>.from(teamWhite);
    final losers = redWon
        ? List<Map<String, dynamic>>.from(teamWhite)
        : List<Map<String, dynamic>>.from(teamRed);

    final optWhite = MatchExitAction(
      type: MatchExitType.removeWhite,
      title: "Tirar o ${_rs.fullLabel}",
      badgeText: isTie
          ? "Ação Manual"
          : (redWon && !thresholdMet ? "Sugestão da Pelada" : "Ação Manual"),
      description: "O ${_rs.fullLabel} sai de campo e dá lugar aos próximos da fila.",
      leavingSummary: "${_rs.fullLabel} (${whiteLeavers.length} jogadores)",
      stayingSummary: "${_ls.fullLabel} continua em campo",
      leavers: whiteLeavers,
      entering: planWhite.entering,
      balanceNote: _balanceNote(planWhite),
      queueNote: _queueNote(planWhite),
    );

    final optRed = MatchExitAction(
      type: MatchExitType.removeRed,
      title: "Tirar o ${_ls.fullLabel}",
      badgeText: isTie
          ? "Ação Manual"
          : (!redWon && !thresholdMet ? "Sugestão da Pelada" : "Ação Manual"),
      description: "O ${_ls.fullLabel} sai de campo e dá lugar aos próximos da fila.",
      leavingSummary: "${_ls.fullLabel} (${redLeavers.length} jogadores)",
      stayingSummary: "${_rs.fullLabel} continua em campo",
      leavers: redLeavers,
      entering: planRed.entering,
      balanceNote: _balanceNote(planRed),
      queueNote: _queueNote(planRed),
    );

    final optBoth = MatchExitAction(
      type: MatchExitType.removeBoth,
      title: "Sair os 2 Times",
      badgeText: isTie
          ? "Sugestão do Sistema"
          : (thresholdMet && streakAction == 'dual_exit'
              ? "Regra de Vitórias"
              : "Ação Manual"),
      description: "Ambos os times saem de campo e 2 novos times da fila entram.",
      leavingSummary: "${_ls.fullLabel} e ${_rs.fullLabel}",
      stayingSummary: "Nenhum time continua em campo",
      leavers: bothLeavers,
      entering: planBoth.entering,
      balanceNote: _balanceNote(planBoth),
      queueNote: _queueNote(planBoth),
    );

    final enteringForSplit = EnteringPlayersCalculator.forSplit(
      presentPlayers: presentPlayers,
      winners: winners,
      losers: losers,
      totalPlayers: widget.totalPlayers,
    );

    final optSplit = MatchExitAction(
      type: MatchExitType.splitWinner,
      title: isTie
          ? "Dividir um dos Times"
          : "Dividir o Time Vencedor (${(redWon ? _ls : _rs).shortLabel})",
      badgeText: thresholdMet && streakAction == 'split'
          ? "Regra de Vitórias"
          : "Ação Manual",
      description: isTie
          ? "Escolha qual time dividir entre os dois lados."
          : "O time vencedor é dividido entre os dois lados e a fila completa, tudo equilibrado por força.",
      leavingSummary: isTie
          ? "Time perdedor a definir"
          : (redWon ? _rs.fullLabel : _ls.fullLabel),
      stayingSummary: isTie
          ? "Time escolhido é dividido"
          : "Time vencedor (${(redWon ? _ls : _rs).shortLabel}) é dividido",
      leavers: losers,
      entering: enteringForSplit,
      splitWinners: winners,
      splitLosers: losers,
    );

    MatchExitAction defaultAction;
    if (isTie) {
      defaultAction = optBoth;
    } else if (thresholdMet) {
      defaultAction = streakAction == 'dual_exit' ? optBoth : optSplit;
    } else {
      defaultAction = redWon ? optWhite : optRed;
    }

    final manualOptions = [optWhite, optRed, optBoth, optSplit];

    void confirmExit(MatchExitAction action, bool mixAll) {
      if (action.type == MatchExitType.splitWinner) {
        if (isTie) {
          _showChooseWinnerForSplitDialog();
        } else {
          _splitWinner(
            action.splitWinners ?? winners,
            action.splitLosers ?? losers,
          );
        }
      } else {
        _processMatchExit(action.leavers);
        // "Misturar todos": refaz os dois times em campo, equilibrados.
        if (mixAll) _rebalanceCurrentTeams();
      }
    }

    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => MatchFinishConfirmationDialog(
        scoreRed: redScoreSnap,
        scoreWhite: whiteScoreSnap,
        resultTitle: popupTitle,
        resultColor: popupColor,
        defaultAction: defaultAction,
        manualOptions: manualOptions,
        timerEnabled: _confirmTimerEnabled,
        timerDurationSeconds: kMatchFinishConfirmationDelaySeconds,
        onConfirm: (action) => confirmExit(action, false),
        // Misturar o time que está em campo só é oferecido quando ninguém
        // "ganhou o direito de ficar": empate ou limite de vitórias atingido.
        // Depois de uma vitória só, quem ganhou fica como está.
        onConfirmMix: (isTie || thresholdMet) ? confirmExit : null,
      ),
    );
  }

  /// Plano de quem entra caso [leavers] saiam de campo. A MESMA conta serve
  /// para o preview do diálogo e para confirmar (é determinística), então o
  /// "Entra:" mostrado é sempre quem realmente entra.
  ///
  /// Regra: a fila anda na ordem, exceto as últimas vagas, que podem trocar
  /// por alguém logo atrás se isso equilibrar bem mais os times. Quem foi
  /// pulado entra garantido no jogo seguinte (marca `fila_pulado`).
  /// No modo draft, ou se as vagas não fecham, vale a fila pura.
  /// Com a "Fila equilibrada" desligada nas Configurações, ninguém é pulado
  /// (flex 0 = a fila anda na ordem), mas o equilíbrio ainda é mostrado.
  _EnteringPlan _planEntering(List<Map<String, dynamic>> leavers) {
    final fifo = EnteringPlayersCalculator.forExit(
      presentPlayers: presentPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      leavers: leavers,
    );
    if (isDraftMode) return _EnteringPlan(fifo);

    final leavingIds = leavers.map(_pid).toSet();
    final stayRed =
        teamRed.where((p) => !leavingIds.contains(_pid(p))).toList();
    final stayWhite =
        teamWhite.where((p) => !leavingIds.contains(_pid(p))).toList();
    final capRed = widget.totalPlayers - stayRed.length;
    final capWhite = widget.totalPlayers - stayWhite.length;
    if (capRed < 0 || capWhite < 0 || capRed + capWhite != leavers.length) {
      return _EnteringPlan(fifo);
    }

    final inField = {
      for (final p in teamRed) _pid(p),
      for (final p in teamWhite) _pid(p),
      ..._activeGkIds,
    };
    final queue = presentPlayers
        .where((p) => p['desistiu'] != true && !inField.contains(_pid(p)))
        .toList();
    final byId = {for (final p in queue) _pid(p): p};
    final pick = QueueBalancer.pickEntering(
      queue: [
        for (final p in queue)
          QueueEntry(_balancePlayer(p), skippedLast: p['fila_pulado'] == true),
      ],
      stayersA: stayRed.map(_balancePlayer).toList(),
      stayersB: stayWhite.map(_balancePlayer).toList(),
      capA: capRed,
      capB: capWhite,
      flex: _queueBalanceEnabled ? null : 0,
    );
    final entering = [
      for (final bp in pick.entering)
        if (byId[bp.id] != null) byId[bp.id]!,
    ];
    return _EnteringPlan(
      entering,
      skippedIds: pick.skippedIds,
      evaluation: pick.evaluation,
    );
  }

  String? _balanceNote(_EnteringPlan plan) {
    final ev = plan.evaluation;
    if (ev == null) return null;
    return 'diferença de força ≈ ${ev.diff.toStringAsFixed(1)} pt '
        '(${_ls.shortLabel} ${ev.meanA.toStringAsFixed(1)} x '
        '${_rs.shortLabel} ${ev.meanB.toStringAsFixed(1)})';
  }

  String? _queueNote(_EnteringPlan plan) {
    if (plan.skippedIds.isEmpty) return null;
    final names = [
      for (final p in presentPlayers)
        if (plan.skippedIds.contains(_pid(p))) p['name'].toString(),
    ];
    if (names.isEmpty) return null;
    return '${names.join(', ')} ${names.length == 1 ? 'fica' : 'ficam'} '
        'para o próximo jogo (entra${names.length == 1 ? '' : 'm'} garantido'
        '${names.length == 1 ? '' : 's'}).';
  }

  Future<void> _appendLocalHistory(Map<String, dynamic> matchRecord) async {
    await AppServices.instance.matchHistory
        .appendToSession(widget.tournamentId, matchRecord);
  }

  void _showPendingSyncDialog() {
    showPendingSyncDialog(
      context: context,
      leftStyle: _ls,
      rightStyle: _rs,
    );
  }

  void _splitWinner(
    List<Map<String, dynamic>> winners,
    List<Map<String, dynamic>> losers,
  ) {
    setState(() {
      // Perdedores saem
      for (var p in losers) {
        int index = presentPlayers.indexWhere((e) => _pid(e) == _pid(p));
        if (index != -1) {
          var player = presentPlayers.removeAt(index);
          presentPlayers.add(player);
        }
      }

      // Divide o time vencedor em duas metades EQUILIBRADAS por Overall
      // (antes era "primeiros pra um lado, últimos pro outro", sem olhar nota).
      final List<Map<String, dynamic>> half1 = [];
      final List<Map<String, dynamic>> half2 = [];
      if (winners.length >= 2) {
        final winnersById = {for (final p in winners) _pid(p): p};
        final split = TeamBalancer.suggest(
          winners.map(_balancePlayer).toList(),
          count: 1,
          tolerance: 1.0,
        ).first;
        for (final bp in split.a) {
          final p = winnersById[bp.id];
          if (p != null) half1.add(p);
        }
        for (final bp in split.b) {
          final p = winnersById[bp.id];
          if (p != null) half2.add(p);
        }
      } else {
        half1.addAll(winners);
      }

      // Calculates how many players are missing on each team
      int neededRed = widget.totalPlayers - half1.length;
      int neededWhite = widget.totalPlayers - half2.length;
      int totalNeeded = neededRed + neededWhite;

      // Gets the players outside (waiting queue)
      final Set<String> winnerIds = winners.map(_pid).toSet();
      final Set<String> blockedIds = {...winnerIds, ..._activeGkIds};
      final List<Map<String, dynamic>> bench = presentPlayers
          .where((p) {
            final id = _pid(p);
            return p['desistiu'] != true && !blockedIds.contains(id);
          })
          .take(totalNeeded)
          .toList();

      teamRed = List.from(half1);
      teamWhite = List.from(half2);

      // Distribui o banco de forma balanceada (por Overall)
      _fillTeamsBalanced(bench);

      // Reseta sequências
      redWinStreak = 0;
      whiteWinStreak = 0;
      isMatchRunning = false;
      isOvertime = false;
      scoreRed = 0;
      scoreWhite = 0;
      matchEvents.clear();
      _secondsPlayedBeforePause = 0;
      _lastStartTime = null;
      _disbalanceWarned = false;

      _saveMatchState();
      _showLeaversPopup(losers, bench);
    });
  }

  void _showChooseWinnerForSplitDialog() {
    showChooseWinnerForSplitDialog(
      context: context,
      leftStyle: _ls,
      rightStyle: _rs,
      onChooseLeft: () => _splitWinner(List.from(teamRed), List.from(teamWhite)),
      onChooseRight: () => _splitWinner(List.from(teamWhite), List.from(teamRed)),
    );
  }

  void _processMatchExit(List<Map<String, dynamic>> leavers) {
    setState(() {
      bool redIsLeaving = teamRed.any(
        (p) => leavers.any((l) => _pid(l) == _pid(p)),
      );
      bool whiteIsLeaving = teamWhite.any(
        (p) => leavers.any((l) => _pid(l) == _pid(p)),
      );
      if (redIsLeaving) redWinStreak = 0;
      if (whiteIsLeaving) whiteWinStreak = 0;

      for (var p in leavers) {
        int index = presentPlayers.indexWhere(
          (element) => _pid(element) == _pid(p),
        );
        if (index != -1) {
          var player = presentPlayers.removeAt(index);
          presentPlayers.add(player);
        }
      }

      // Mesma conta do preview do diálogo (quem desistiu nunca entra).
      final plan = _planEntering(leavers);
      final List<Map<String, dynamic>> entering = plan.entering;
      // Quem foi pulado entra garantido no próximo jogo; quem entrou limpa a marca.
      final enteringIds = entering.map(_pid).toSet();
      for (final p in presentPlayers) {
        final id = _pid(p);
        if (plan.skippedIds.contains(id)) {
          p['fila_pulado'] = true;
        } else if (enteringIds.contains(id)) {
          p.remove('fila_pulado');
        }
      }

      teamRed.removeWhere((p) => leavers.any((l) => _pid(l) == _pid(p)));
      teamWhite.removeWhere((p) => leavers.any((l) => _pid(l) == _pid(p)));

      // --- BALANCEAMENTO por OVERALL ---
      if (isDraftMode) {
        // Modo draft: o organizador escolhe depois; só preenche as vagas.
        for (var p in entering) {
          if (teamRed.length < widget.totalPlayers) {
            teamRed.add(p);
          } else if (teamWhite.length < widget.totalPlayers) {
            teamWhite.add(p);
          }
        }
      } else {
        _fillTeamsBalanced(entering);
      }

      isMatchRunning = false;
      isOvertime = false;
      scoreRed = 0;
      scoreWhite = 0;
      matchEvents.clear();
      _secondsPlayedBeforePause = 0;
      _lastStartTime = null;
      _disbalanceWarned = false;

      _saveMatchState();
      _showLeaversPopup(leavers, entering);
    });
  }

  void _showLeaversPopup(
    List<Map<String, dynamic>> leavers,
    List<Map<String, dynamic>> entering,
  ) {
    showLeaversPopupDialog(
      context: context,
      leavers: leavers,
      onShowEntering: () {
        if (entering.isNotEmpty) _showEnteringPlayersPopup(entering);
      },
    );
  }

  void _playVictorySound() async {
    final sounds = [
      'audio/vitoria1.mp3',
      'audio/vitoria2.mp3',
      'audio/vitoria3.mp3',
    ]..shuffle(Random());
    // Se um arquivo estiver corrompido/incompatível (ex.: Format error no
    // Chrome), tenta o próximo em vez de ficar sem som.
    for (final sound in sounds) {
      try {
        await _audioPlayer.play(AssetSource(sound));
        return;
      } catch (e) {
        debugPrint('Falha ao tocar $sound: $e');
      }
    }
  }

  void _showEnteringPlayersPopup(List<Map<String, dynamic>> entering) {
    showEnteringPlayersPopupDialog(
      context: context,
      entering: entering,
      onOk: _checkAndWarnTeamDisbalance,
    );
  }
}

/// Quem entra em campo (ver `_planEntering`).
class _EnteringPlan {
  final List<Map<String, dynamic>> entering;
  final List<String> skippedIds;
  final FillEvaluation? evaluation;
  const _EnteringPlan(
    this.entering, {
    this.skippedIds = const [],
    this.evaluation,
  });
}
