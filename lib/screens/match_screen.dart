import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';
import '../utils/coringa_calculator.dart';
import '../utils/entering_players_calculator.dart';
import '../utils/queue_balancer.dart';
import '../utils/player_identity.dart';
import '../utils/rating_calculator.dart';
import '../utils/overall_calculator.dart';
import '../utils/repeat_pair_penalty.dart';
import '../utils/team_balancer.dart';

import '../utils/roster_utils.dart';
import '../utils/match_lineup_builder.dart';
import '../services/coringa_config_store.dart';
import '../services/group_bootstrap.dart';
import '../domain/repositories/action_logs_repository.dart';
import 'live_queue_screen.dart';
import '../services/device_id_store.dart';
import '../services/match_state_store.dart';
import '../services/screen_wakelock_service.dart';
import '../services/session_confirmed_store.dart';
import '../utils/match_conflict_detector.dart';
import '../services/substitution_store.dart';
import '../services/team_style_manager.dart';
import '../services/troca_store.dart';
import '../models/team_style.dart';
import 'package:uuid/uuid.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../models/session_model.dart';
import '../models/match_event_model.dart';
import '../models/match_extras.dart';
import '../models/match_model.dart';

import '../widgets/match/match_scoreboard.dart';
import '../widgets/match/match_finish_confirmation_dialog.dart';
import '../widgets/match/match_tab.dart';
import '../widgets/match/next_teams_tab.dart';
import '../widgets/match/order_arrival_tab.dart';
import '../widgets/shared/app_page_header.dart';
import '../widgets/shared/app_theme_background.dart';
import '../widgets/shared/player_name_text.dart';
import '../utils/bench_time_calculator.dart';
import 'draft_screen.dart';
import 'match/arrival_dialogs.dart';
import 'match/coringa_exit_plan.dart';
import 'match/draw_options_dialog.dart';
import 'match/goalkeeper_selection_dialog.dart';
import 'match/in_game_options_sheet.dart';
import 'match/match_summary_and_exit_dialogs.dart';
import 'match/scoreboard_mode_screen.dart';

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
  List<Map<String, dynamic>> confirmedPlayers = [];
  final Map<String, DateTime> _waitingSince = {};
  List<FinishedMatchInfo> _finishedMatches = [];
  DateTime? _sessionStartTime;
  bool _confirmTimerEnabled = true;
  bool _queueBalanceEnabled = kDefaultQueueBalanceEnabled; // fila equilibrada (ver _planEntering)
  CoringaConfig _coringaConfig = CoringaConfig.disabled;
  bool _pendingCoringaQueueDisable = false;
  List<SubbedOutEntry> _currentSubbedOut = [];
  Map<String, Set<String>> _subbedOutByMatch = {};
  List<TrocaRecord> _currentTrocas = [];
  bool _hasMatchStarted = false;
  bool get _matchHasStarted =>
      _hasMatchStarted || isMatchRunning || _secondsPlayedBeforePause > 0;
  bool get _coringaEnabled => _coringaConfig.enabled;
  int get _coringaMaxPerTeam => _coringaConfig.maxPerTeam;
  List<Map<String, dynamic>> teamRed = [];
  List<Map<String, dynamic>> teamWhite = [];

  // Guarda uma "chave" do último sorteio (times, sem levar a cor em conta)
  // pra garantir que o próximo sorteio nunca saia idêntico a ele.
  String? _lastDrawKey;
  bool _avoidRepeatPairs = false;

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
  final ValueNotifier<int> _scoreboardRevision = ValueNotifier(0);
  bool _requireGk = kDefaultRequireGk;

  void _bumpScoreboard() {
    _scoreboardRevision.value++;
  }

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
    ScreenWakelockService.instance.acquire();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
    _loadMatchState().then((_) => _refreshSessionSettings());
    // Reenvia partidas que ficaram pendentes (ex.: sem internet na última vez).
    AppServices.instance.outbox.flush();
    if (AppServices.instance.features.hasCloudDraftSync &&
        widget.groupId.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkActiveEditorOnOpen();
      });
      _editorHeartbeatTimer = Timer.periodic(
        const Duration(minutes: 5),
        (_) => _renewEditorHeartbeat(),
      );
    }
  }

  Timer? _editorHeartbeatTimer;

  @override
  void dispose() {
    _matchTimer?.cancel();
    _cloudSyncDebounce?.cancel();
    _editorHeartbeatTimer?.cancel();
    _tabController.dispose();
    _highlightedPlayer.dispose();
    _scoreboardRevision.dispose();
    _audioPlayer.dispose();
    _goalSoundPlayer.dispose();
    ScreenWakelockService.instance.release();
    super.dispose();
  }

  int _matchGeneration = 0;

  bool get _isReadyToStart {
    final redCount = _coringaEnabled
        ? CoringaCalculator.normalCount(teamRed, coringaEnabled: true)
        : teamRed.length;
    final whiteCount = _coringaEnabled
        ? CoringaCalculator.normalCount(teamWhite, coringaEnabled: true)
        : teamWhite.length;
    return redCount == widget.totalPlayers &&
        whiteCount == widget.totalPlayers &&
        (!_requireGk || (activeGkRed != null && activeGkWhite != null));
  }

  String _formatTime(int totalSeconds) {
    int min = totalSeconds ~/ 60;
    int sec = totalSeconds % 60;
    return "${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}";
  }

  /// Força média do time = média do OVERALL (0-99) dos jogadores normais.
  /// No modo coringa (SH11), coringas nunca entram no cálculo de força.
  double _calculateTeamRating(List<Map<String, dynamic>> team) {
    final relevant = _coringaEnabled
        ? CoringaCalculator.normalPlayers(team, coringaEnabled: true)
        : team;
    if (relevant.isEmpty) return 0.0;
    double total = 0.0;
    for (var player in relevant) {
      total += playerOverallOf(player);
    }
    return total / relevant.length;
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

  late final MatchStateStore _stateStore = MatchStateStore(widget.tournamentId);

  MatchRuntimeSnapshot _currentSnapshot() => MatchRuntimeSnapshot(
        presentPlayers: presentPlayers,
        teamRed: teamRed,
        teamWhite: teamWhite,
        scoreRed: scoreRed,
        scoreWhite: scoreWhite,
        matchEvents: matchEvents,
        isOvertime: isOvertime,
        secondsPlayed: _secondsPlayedBeforePause,
        isRunning: isMatchRunning,
        lastStartTime: _lastStartTime,
        redWinStreak: redWinStreak,
        whiteWinStreak: whiteWinStreak,
        activeGkRed: activeGkRed,
        activeGkWhite: activeGkWhite,
        firstGkRed: firstGkRed,
        firstGkWhite: firstGkWhite,
      );

  // Várias chamadas seguidas (finalizar + sair + ratings) viravam 3 rodadas
  // completas de ~15 gravações. Agora, se já há uma gravação em andamento,
  // apenas marca que precisa de mais uma (que lê o estado mais recente).
  Future<void> _saveMatchState() async {
    await _stateStore.save(() {
      _scheduleCloudSync();
      return _currentSnapshot();
    });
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
  String? _takenOverByName;
  String? _myEditorName;

  Future<String> _resolveMyEditorName() async {
    if (_myEditorName != null && _myEditorName!.isNotEmpty) {
      return _myEditorName!;
    }
    try {
      final me =
          await AppServices.instance.members.getMyMembership(widget.groupId);
      final name = me?.player?.name.trim();
      if (name != null && name.isNotEmpty) {
        _myEditorName = name;
        return name;
      }
    } catch (_) {}
    return 'Admin';
  }

  Future<void> _checkActiveEditorOnOpen() async {
    if (!mounted ||
        !AppServices.instance.features.hasCloudDraftSync ||
        widget.groupId.isEmpty) {
      return;
    }
    try {
      final myDeviceId = await DeviceIdStore.getOrCreate();
      final remoteExtras = await AppServices.instance.sessions
          .getLiveExtras(widget.tournamentId)
          .timeout(const Duration(seconds: 6));
      final other = MatchConflictDetector.activeOtherEditor(
        remoteExtras,
        myDeviceId: myDeviceId,
      );
      if (other == null || !mounted) return;

      final mins = DateTime.now().toUtc().difference(other.at).inMinutes;
      final elapsedLabel = mins <= 1 ? 'há menos de 1 min' : 'há $mins min';

      setState(() => _takenOverByName = other.name);

      final action = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: Text('${other.name} está anotando ($elapsedLabel)'),
          content: const Text(
            'Apenas um celular deve anotar por vez para evitar conflitos. '
            'Você pode acompanhar a fila ou assumir a anotação.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('watch'),
              child: const Text('Só olhar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop('takeover'),
              child: const Text('Assumir'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (action == 'watch') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => LiveQueueScreen(
              groupId: widget.groupId,
            ),
          ),
        );
      } else if (action == 'takeover') {
        await _confirmAndTakeover(previousEditor: other.name);
      }
    } catch (_) {
      // Sem internet: segue normal.
    }
  }

  Future<void> _renewEditorHeartbeat() async {
    if (!mounted ||
        _takenOverByName != null ||
        !AppServices.instance.features.hasCloudDraftSync ||
        widget.groupId.isEmpty) {
      return;
    }
    await _syncToCloud();
  }

  Future<void> _confirmAndTakeover({String? previousEditor}) async {
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Assumir anotação?'),
        content: const Text(
          'Os gols e trocas da partida em andamento no outro celular não vêm '
          'junto (melhor assumir entre duas partidas). O rascunho local desta '
          'pelada será recarregado da nuvem.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Assumir'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final myDeviceId = await DeviceIdStore.getOrCreate();
      final editorName = await _resolveMyEditorName();
      final currentRemote = await AppServices.instance.sessions
              .getLiveExtras(widget.tournamentId)
              .timeout(const Duration(seconds: 6)) ??
          <String, dynamic>{'v': 1};
      final updatedExtras = Map<String, dynamic>.from(currentRemote);
      updatedExtras['v'] = updatedExtras['v'] ?? 1;
      updatedExtras['editor'] = {
        'device_id': myDeviceId,
        'name': editorName,
        'at': DateTime.now().toUtc().toIso8601String(),
      };
      // Só descarta o rascunho local depois de gravar no servidor.
      await AppServices.instance.sessions
          .updateLiveExtras(widget.tournamentId, updatedExtras)
          .timeout(const Duration(seconds: 10));

      await MatchStateStore(widget.tournamentId).clearSession();
      if (!mounted) return;
      setState(() => _takenOverByName = null);
      await _loadMatchState();

      await AppServices.instance.actionLogs.log(
        groupId: widget.groupId,
        action: ActionLogsRepository.actionSessionTakeover,
        details: {
          'session_id': widget.tournamentId,
          if (previousEditor != null && previousEditor.isNotEmpty)
            'previous_editor': previousEditor,
        },
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Sem internet: não foi possível assumir. Seu rascunho local foi mantido.',
          ),
        ),
      );
    }
  }

  Future<void> _syncToCloud() async {
    if (widget.groupId.isEmpty || presentPlayers.isEmpty) return;
    // Rede lenta: nunca empilha um sync em cima do outro.
    if (_cloudSyncInFlight) {
      _scheduleCloudSync();
      return;
    }
    _cloudSyncInFlight = true;
    try {
      final myDeviceId = await DeviceIdStore.getOrCreate();
      // SH6 2.1: antes de gravar, conferir se outro aparelho assumiu a anotação.
      try {
        final remoteExtras = await AppServices.instance.sessions
            .getLiveExtras(widget.tournamentId)
            .timeout(const Duration(seconds: 6));
        final other = MatchConflictDetector.activeOtherEditor(
          remoteExtras,
          myDeviceId: myDeviceId,
        );
        if (other != null) {
          if (mounted && _takenOverByName != other.name) {
            setState(() => _takenOverByName = other.name);
          }
          return;
        }
      } catch (_) {
        // Sem internet: quem já anota continua normal.
      }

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

      try {
        final liveExtras = LiveSessionExtras(
          coringaEnabled: _coringaEnabled,
          maxPerTeam: _coringaMaxPerTeam,
          coringas: presentPlayers
              .where((p) => p[kCoringaField] == true)
              .map(_pid)
              .where((id) => id.isNotEmpty)
              .toList(),
          resting: presentPlayers
              .where((p) => p[kCoringaRestingField] == true)
              .map(_pid)
              .where((id) => id.isNotEmpty)
              .toList(),
          pending: presentPlayers
              .where((p) => p[kCoringaPendingField] == true)
              .map(_pid)
              .where((id) => id.isNotEmpty)
              .toList(),
          gkRed: gkRedId,
          gkWhite: gkWhiteId,
        );
        final editorName = await _resolveMyEditorName();
        final extrasJson = Map<String, dynamic>.from(liveExtras.toJson());
        extrasJson['editor'] = {
          'device_id': myDeviceId,
          'name': editorName,
          'at': DateTime.now().toUtc().toIso8601String(),
        };
        await AppServices.instance.sessions
            .updateLiveExtras(widget.tournamentId, extrasJson)
            .timeout(const Duration(seconds: 10));
        if (mounted && _takenOverByName != null) {
          setState(() => _takenOverByName = null);
        }
      } catch (e) {
        debugPrint('Error syncing session live_extras to Supabase: $e');
      }
    } catch (e) {
      debugPrint('Error syncing session draft to Supabase: $e');
    } finally {
      _cloudSyncInFlight = false;
    }
  }

  Future<void> _loadMatchState() async {
    final prefs = await SharedPreferences.getInstance();
    final String id = widget.tournamentId;

    final screenPrefs = MatchStateStore.readPrefs(prefs);
    _showTacticalPitch = screenPrefs.showTacticalPitch;
    _pitchHorizontal = screenPrefs.pitchHorizontal;
    _pitchUseChips = screenPrefs.pitchUseChips;
    _requireGk = screenPrefs.requireGk;
    _confirmTimerEnabled = screenPrefs.confirmTimerEnabled;
    _queueBalanceEnabled = screenPrefs.queueBalanceEnabled;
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

          Map<String, dynamic>? raw;
          try {
            raw = await AppServices.instance.sessions.getRuntimeState(id);
          } catch (e) {
            debugPrint('Error recovering session runtime state: $e');
          }

          Map<String, dynamic>? recoveredGkRed;
          Map<String, dynamic>? recoveredGkWhite;
          try {
            final liveRaw =
                await AppServices.instance.sessions.getLiveExtras(id);
            final liveExtras = LiveSessionExtras.fromDynamic(liveRaw);
            if (liveExtras != null) {
              await CoringaConfigStore.save(
                id,
                CoringaConfig(
                  enabled: liveExtras.coringaEnabled,
                  maxPerTeam: liveExtras.maxPerTeam,
                ),
              );
              final arrivalIds = recoveredPresent.map(_pid).toSet();
              final coringaSet =
                  liveExtras.coringas.where(arrivalIds.contains).toSet();
              final restingSet =
                  liveExtras.resting.where(arrivalIds.contains).toSet();
              final pendingSet =
                  liveExtras.pending.where(arrivalIds.contains).toSet();

              void applyLiveFlags(List<Map<String, dynamic>> list) {
                for (final p in list) {
                  final pid = _pid(p);
                  if (coringaSet.contains(pid)) p[kCoringaField] = true;
                  if (restingSet.contains(pid)) p[kCoringaRestingField] = true;
                  if (pendingSet.contains(pid)) p[kCoringaPendingField] = true;
                }
              }

              applyLiveFlags(recoveredPresent);
              applyLiveFlags(recoveredRed);
              applyLiveFlags(recoveredWhite);

              if (liveExtras.gkRed != null &&
                  arrivalIds.contains(liveExtras.gkRed)) {
                recoveredGkRed = Map<String, dynamic>.from(
                  recoveredPresent.firstWhere(
                    (p) => _pid(p) == liveExtras.gkRed,
                  ),
                );
              }
              if (liveExtras.gkWhite != null &&
                  arrivalIds.contains(liveExtras.gkWhite)) {
                recoveredGkWhite = Map<String, dynamic>.from(
                  recoveredPresent.firstWhere(
                    (p) => _pid(p) == liveExtras.gkWhite,
                  ),
                );
              }
            }
          } catch (e) {
            debugPrint('Error recovering session live_extras: $e');
          }

          await _stateStore.writeRecoveredDraft(
            presentPlayers: recoveredPresent,
            teamRed: recoveredRed,
            teamWhite: recoveredWhite,
            runtimeRaw: raw,
            activeGkRed: recoveredGkRed,
            activeGkWhite: recoveredGkWhite,
            firstGkRed: recoveredGkRed,
            firstGkWhite: recoveredGkWhite,
          );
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

    final snapshot = _stateStore.readSnapshot(prefs);
    final legacy = MatchStateStore.readLegacySessionSettings(
      prefs,
      groupId: widget.groupId,
      sessionId: widget.tournamentId,
    );

    final CoringaConfig loadedCoringa =
        CoringaConfigStore.read(prefs, widget.tournamentId);
    final loadedSubbedCurrent =
        SubstitutionStore.readCurrent(prefs, widget.tournamentId);
    final loadedSubbedByMatch =
        SubstitutionStore.readByMatch(prefs, widget.tournamentId);
    final loadedTrocas =
        TrocaStore.readCurrent(prefs, widget.tournamentId);
    final loadedConfirmed =
        SessionConfirmedStore.readFromPrefs(prefs, widget.tournamentId);

    setState(() {
      presentPlayers = snapshot.presentPlayers;
      confirmedPlayers = loadedConfirmed;
      teamRed = snapshot.teamRed;
      teamWhite = snapshot.teamWhite;
      matchEvents = snapshot.matchEvents;

      _coringaConfig = loadedCoringa;
      _currentSubbedOut = loadedSubbedCurrent;
      _subbedOutByMatch = loadedSubbedByMatch;
      _currentTrocas = loadedTrocas;
      _hasMatchStarted = snapshot.isRunning || snapshot.secondsPlayed > 0;
      winLimit = legacy.winLimit;
      // SH11: modo draft desativado no app todo (código mantido, pelada antiga
      // roda como normal com a regra da SH9).
      isDraftMode = false;
      if (legacy.streakAction != null) streakAction = legacy.streakAction!;
      if (cachedSession != null) _applySessionSettings(cachedSession);

      void syncRatings(List<Map<String, dynamic>> list) {
        for (var p in list) {
          _refreshStrengthFromSnapshot(p);
        }
      }

      syncRatings(presentPlayers);
      syncRatings(teamRed);
      syncRatings(teamWhite);

      scoreRed = snapshot.scoreRed;
      scoreWhite = snapshot.scoreWhite;
      redWinStreak = snapshot.redWinStreak;
      whiteWinStreak = snapshot.whiteWinStreak;
      isOvertime = snapshot.isOvertime;
      _secondsPlayedBeforePause = snapshot.secondsPlayed;
      isMatchRunning = snapshot.isRunning;
      _lastStartTime = snapshot.lastStartTime;

      activeGkRed = snapshot.activeGkRed;
      activeGkWhite = snapshot.activeGkWhite;
      firstGkRed = snapshot.firstGkRed;
      firstGkWhite = snapshot.firstGkWhite;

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
          _bumpScoreboard();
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
    // SH11 item 12: modo draft desativado no app todo sem apagar o código.
    isDraftMode = false;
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
      _hasMatchStarted = true;
      _lastStartTime = DateTime.now();
    });
    try {
      await _audioPlayer.play(AssetSource('audio/end.mp3'));
    } catch (e) {}
    _saveMatchState();
    _bumpScoreboard();
    _matchTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        if (totalSecondsElapsed >= matchDurationSeconds && !isOvertime) {
          isOvertime = true;
          try {
            _audioPlayer.play(AssetSource('audio/end.mp3'));
          } catch (e) {}
        }
      });
      _bumpScoreboard();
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
  /// No modo coringa (SH11), equilibra só os normais e redistribui os coringas.
  void _rebalanceCurrentTeams() {
    final fullPool = [...teamRed, ...teamWhite];
    final pool = _coringaEnabled
        ? CoringaCalculator.normalPlayers(fullPool, coringaEnabled: true)
        : fullPool;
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
    _bumpScoreboard();
  }

  void _requestStopMatch() {
    showDialog(
      context: context,
      builder: (ctx) {
        final tokens = ctx.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Atenção",
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: Text(
            "Deseja pausar e revisar a Súmula da partida?",
            style: TextStyle(color: tokens.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                "Cancelar",
                style: TextStyle(color: tokens.textMuted),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _pauseMatch();
                _showMatchSummary();
              },
              child: Text(
                "Ver Súmula",
                style: TextStyle(
                  color: tokens.accentText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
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
      substitutions: _currentTrocas,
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
      initialAvoidRepeatPairs: _avoidRepeatPairs,
      onAvoidRepeatPairsChanged: (value) {
        _avoidRepeatPairs = value;
      },
      onDrawAll: () => _sortearTeams(useAllPlayers: true),
      onDrawFirst: () => _sortearTeams(useAllPlayers: false),
    );
  }

  /// Quem entra no sorteio. Desistentes NUNCA entram (um único ponto de
  /// verdade: [activePlayers]). Com coringa ligado, coringas ficam de fora
  /// antes de selecionar os [widget.totalPlayers] * 2 jogadores normais.
  List<Map<String, dynamic>> _drawPool({required bool useAllPlayers}) {
    final active = activePlayers(presentPlayers);
    final eligible = _coringaEnabled
        ? CoringaCalculator.normalPlayers(active, coringaEnabled: true)
        : active;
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
    final rawPool = _drawPool(useAllPlayers: useAllPlayers);
    final pool = _coringaEnabled
        ? CoringaCalculator.normalPlayers(rawPool, coringaEnabled: true)
        : rawPool;
    if (pool.length < 2) return;
    _showSplitSuggestions(pool);
  }

  Future<Map<String, int>> _loadRecentPairCounts() async {
    if (widget.groupId.isEmpty) return const {};
    try {
      final repo = AppServices.instance.matches;
      List<MatchModel>? groupMatches =
          await repo.getCachedMatchesByGroup(widget.groupId);
      if (groupMatches == null || groupMatches.isEmpty) {
        groupMatches = await repo.getMatchesByGroup(widget.groupId);
      }
      return countRecentPairs(groupMatches);
    } catch (_) {
      return const {};
    }
  }

  /// O balanceador analisa TODAS as divisões possíveis do grupo (até 20
  /// jogadores) e o app oferece 3 sugestões quase igualmente equilibradas
  /// (nunca igual ao último sorteio). Quem decide é o organizador.
  Future<void> _showSplitSuggestions(List<Map<String, dynamic>> pool) async {
    final byId = {for (final p in pool) _pid(p): p};
    final balancePool = pool.map(_balancePlayer).toList();
    final excludeKeys = _lastDrawKey == null ? <String>{} : {_lastDrawKey!};

    final Map<String, int> pairCounts =
        _avoidRepeatPairs ? await _loadRecentPairCounts() : const {};
    if (!mounted) return;

    List<SplitResult> generate() => _avoidRepeatPairs
        ? selectSplitsAvoidingRepeatPairs(
            balancePool,
            pairCounts,
            count: 3,
            tolerance: 1.0,
            excludeKeys: excludeKeys,
          )
        : TeamBalancer.suggest(
            balancePool,
            count: 3,
            tolerance: 1.0,
            excludeKeys: excludeKeys,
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
      if (_coringaEnabled) {
        final dist = CoringaCalculator.planCoringasForNextMatch(
          presentPlayers: presentPlayers,
          teamRed: teamRed,
          teamWhite: teamWhite,
          maxPerTeam: _coringaMaxPerTeam,
          ratingOf: playerOverallOf,
          coringaEnabled: true,
        );
        teamRed.addAll(dist.toRed);
        teamWhite.addAll(dist.toWhite);
      }
    });
    _saveMatchState();
  }

  /// Completa as vagas dos dois times com [entering] escolhendo a combinação
  /// mais equilibrada por Overall (considerando apenas jogadores normais).
  void _fillTeamsBalanced(List<Map<String, dynamic>> entering) {
    final normalEntering = _coringaEnabled
        ? CoringaCalculator.normalPlayers(entering, coringaEnabled: true)
        : entering;
    final normalRed = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamRed, coringaEnabled: true)
        : teamRed;
    final normalWhite = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamWhite, coringaEnabled: true)
        : teamWhite;
    final byId = {for (final p in normalEntering) _pid(p): p};
    final res = TeamBalancer.fill(
      stayersA: normalRed.map(_balancePlayer).toList(),
      stayersB: normalWhite.map(_balancePlayer).toList(),
      entering: normalEntering.map(_balancePlayer).toList(),
      capA: max(0, widget.totalPlayers - normalRed.length),
      capB: max(0, widget.totalPlayers - normalWhite.length),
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
      if (_coringaEnabled && CoringaCalculator.isCoringa(player, coringaEnabled: true)) {
        if (!CoringaCalculator.canAddCoringaToTeam(
          target,
          maxPerTeam: _coringaMaxPerTeam,
          coringaEnabled: true,
        )) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Limite de $_coringaMaxPerTeam coringa(s) por time atingido!",
              ),
            ),
          );
          return;
        }
      } else if (CoringaCalculator.normalCount(
            target,
            coringaEnabled: _coringaEnabled,
          ) >=
          widget.totalPlayers) {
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
    final addedIds = <String>{};
    setState(() {
      for (var p in selected) {
        final id = _pid(p);
        if (id.isEmpty) continue;
        if (!presentPlayers.any((e) => _pid(e) == id)) {
          presentPlayers.add(p);
        }
        addedIds.add(id);
      }
      if (addedIds.isNotEmpty) {
        confirmedPlayers.removeWhere((p) => addedIds.contains(_pid(p)));
      }
    });
    _saveMatchState();
    if (addedIds.isNotEmpty) {
      unawaited(SessionConfirmedStore.removeByIds(widget.tournamentId, addedIds));
    }
  }

  void _addPlayersToConfirmedList(List<Map<String, dynamic>> selected) {
    final presentIds = presentPlayers.map(_pid).toSet();
    final existingConfirmedIds = confirmedPlayers.map(_pid).toSet();
    final toAdd = <Map<String, dynamic>>[];
    for (final p in selected) {
      final id = _pid(p);
      if (id.isNotEmpty &&
          !presentIds.contains(id) &&
          existingConfirmedIds.add(id)) {
        toAdd.add(Map<String, dynamic>.from(p));
      }
    }
    if (toAdd.isEmpty) return;
    setState(() {
      confirmedPlayers.addAll(toAdd);
    });
    unawaited(SessionConfirmedStore.save(widget.tournamentId, confirmedPlayers));
  }

  void _removeConfirmedPlayer(Map<String, dynamic> player) {
    final id = _pid(player);
    setState(() {
      confirmedPlayers.removeWhere((p) => _pid(p) == id);
    });
    unawaited(SessionConfirmedStore.removeByIds(widget.tournamentId, {id}));
  }

  void _onPlayerCreatedQuick(Map<String, dynamic> created) {
    final id = _pid(created);
    if (id.isEmpty) return;
    setState(() {
      if (!allSavedPlayers.any((p) => _pid(p) == id)) {
        allSavedPlayers.add(created);
      }
    });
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
      _currentSubbedOut = [];
      _currentTrocas = [];
      _hasMatchStarted = false;
    });
    _saveMatchState();
    unawaited(SubstitutionStore.clearCurrent(widget.tournamentId));
    unawaited(TrocaStore.clearCurrent(widget.tournamentId));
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
      coringaEnabled: _coringaEnabled,
      coringaMaxPerTeam: _coringaMaxPerTeam,
      onSetCoringaConfig: _updateCoringaConfig,
    );
  }

  Future<void> _updateCoringaConfig(bool enabled, int maxPerTeam) async {
    final next = CoringaConfig(enabled: enabled, maxPerTeam: maxPerTeam);
    final wasEnabled = _coringaConfig.enabled;
    await CoringaConfigStore.save(widget.tournamentId, next);
    if (!mounted) return;
    setState(() {
      if (wasEnabled && !enabled && isMatchRunning) {
        // SH11 item 16: desativar durante a partida só vale ao fim dela.
        _pendingCoringaQueueDisable = true;
      } else {
        _pendingCoringaQueueDisable = false;
        _coringaConfig = next;
        if (wasEnabled && !enabled) {
          presentPlayers =
              CoringaCalculator.deactivateCoringaQueueForSession(presentPlayers);
        }
      }
    });
    _saveMatchState();
    if (wasEnabled && !enabled && isMatchRunning && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A fila de coringa será desativada no fim desta partida.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: appHeaderBackgroundColor(tokens),
        flexibleSpace: appHeaderFlexibleSpace(tokens),
        shape: appHeaderShape(tokens),
        bottom: appHeaderBottomPreferredSize(tokens),
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          tokens.formatTitle(widget.tournamentName),
          style: tokens.displayStyle(
            fontSize: tokens.style == AppStyle.varzea ? 18 : 20,
            color: tokens.headerText,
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
                        backgroundColor: tokens.error,
                        textColor: Colors.white,
                        label: Text('$total'),
                        child: Icon(
                          Icons.cloud_off_outlined,
                          color: tokens.error,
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
            key: const Key('open_scoreboard_mode_button'),
            tooltip: 'Modo placar',
            icon: const Icon(Icons.scoreboard_outlined),
            onPressed: _openScoreboardMode,
          ),
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: AppThemeBackground(
        child: Column(
          children: [
          if (_takenOverByName != null)
            Material(
              color: tokens.warning.withValues(alpha: 0.16),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    Icon(Icons.sync_disabled, size: 18, color: tokens.warning),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '$_takenOverByName assumiu a anotação',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _confirmAndTakeover(
                        previousEditor: _takenOverByName,
                      ),
                      child: const Text('Assumir de volta'),
                    ),
                  ],
                ),
              ),
            ),
          ValueListenableBuilder<String?>(
            valueListenable: AppServices.instance.outbox.lastError,
            builder: (context, err, _) {
              if (err == null || !err.contains('esperando confirmação')) {
                return const SizedBox.shrink();
              }
              return Material(
                color: tokens.accentSoft,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          size: 18, color: tokens.accentText),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '1 partida ficou esperando confirmação',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: tokens.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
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
            decoration: BoxDecoration(
              color: tokens.surface,
              border: Border(
                bottom: BorderSide(color: tokens.border, width: tokens.borderWidth),
              ),
            ),
            child: TabBar(
              controller: _tabController,
              labelColor: tokens.textPrimary,
              unselectedLabelColor: tokens.textMuted,
              indicatorColor: tokens.accent,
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
      ),
      floatingActionButton: _tabController.index == 0
          ? FloatingActionButton(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              onPressed: _showActionSheet,
              child: const Icon(Icons.add),
            )
          : null,
    );
  }

  Widget _buildGoalScorers() {
    return GoalScorersBar(
      matchEvents: matchEvents,
      leftStyle: _ls,
      rightStyle: _rs,
    );
  }

  Widget _buildOrderArrivalTab() {
    return OrderArrivalTab(
      presentPlayers: presentPlayers,
      confirmedPlayers: confirmedPlayers,
      totalPlayersPerTeam: widget.totalPlayers,
      pidOf: _pid,
      onReorder: (reordered) {
        setState(() {
          presentPlayers = reordered;
        });
        _saveMatchState();
      },
      onSwipeAbsent: _swipeAbsent,
      onSwipeArrived: _swipeArrived,
      onTapPlayer: _showChegadaOptions,
      onMarkConfirmedArrived: (p) => _addPlayersToArrivalList([p]),
      onMarkMultipleConfirmedArrived: _addPlayersToArrivalList,
      onRemoveConfirmed: _removeConfirmedPlayer,
    );
  }

  void _handleGkTap(bool isRed) {
    final gk = isRed ? activeGkRed : activeGkWhite;
    if (gk == null) {
      _showGoalkeeperSelectionDialog(isRed, (player) {
        setState(() {
          if (isRed) {
            activeGkRed = player;
            firstGkRed ??= player;
          } else {
            activeGkWhite = player;
            firstGkWhite ??= player;
          }
        });
        _saveMatchState();
      });
    } else {
      _showInGameOptions(gk, isRed, isGk: true);
    }
  }

  Widget _buildMatchTab() {
    return MatchTab(
      totalPlayersPerTeam: widget.totalPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      activeGkRed: activeGkRed,
      activeGkWhite: activeGkWhite,
      redWinStreak: redWinStreak,
      whiteWinStreak: whiteWinStreak,
      winLimit: winLimit,
      showTacticalPitch: _showTacticalPitch,
      pitchUseChips: _pitchUseChips,
      pitchHorizontal: _pitchHorizontal,
      matchEvents: matchEvents,
      substitutions: _currentTrocas,
      highlightedPlayerId: _highlightedPlayer,
      leftStyle: _ls,
      rightStyle: _rs,
      pidOf: _pid,
      getPlayerMatchStats: _getPlayerMatchStats,
      buildEventIconsList: _buildEventIconsList,
      onSetShowTacticalPitch: _setShowTacticalPitch,
      onPlayerTap: (player, isRed) {
        if (isMatchRunning) {
          _showInGameOptions(player, isRed);
        } else {
          _showRemovePopup(player);
        }
      },
      onGkTap: _handleGkTap,
      onEventTap: _highlightEventPlayer,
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
    final allWaiting = waitingPlayers(presentPlayers, teamRed, teamWhite, _pid);
    final waiting = _coringaEnabled
        ? CoringaCalculator.normalPlayers(allWaiting, coringaEnabled: true)
        : allWaiting;
    final coringaWaiting = _coringaEnabled
        ? CoringaCalculator.coringaQueue(
            presentPlayers,
            teamRed: teamRed,
            teamWhite: teamWhite,
            coringaEnabled: true,
          )
        : const <Map<String, dynamic>>[];
    return NextTeamsTab(
      waitingPlayers: waiting,
      coringaWaiting: coringaWaiting,
      coringaEnabled: _coringaEnabled,
      coringaMaxPerTeam: _coringaMaxPerTeam,
      excludedByMatch: _subbedOutByMatch,
      teamSize: widget.totalPlayers,
      finishedMatches: _finishedMatches,
      sessionStartTime: _sessionStartTime,
      pidOf: _pid,
      goalkeeperNoteOf: _goalkeeperNote,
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
            // Arrastando para baixo, o jogador deve ficar DEPOIS do que
            // estava na posição de destino (senão volta uma posição).
            if (oldIndex < newIndex && targetMainIndex >= 0) {
              targetMainIndex += 1;
            }
          }
          if (targetMainIndex > presentPlayers.length) {
            targetMainIndex = presentPlayers.length;
          }
          presentPlayers.insert(targetMainIndex, playerMoving);
        });
        _saveMatchState();
      },
      onTapPlayer: _showChegadaOptions,
    );
  }

  void _showChegadaOptions(Map<String, dynamic> player) {
    final pid = _pid(player);
    final isInField = teamRed.any((p) => _pid(p) == pid) ||
        teamWhite.any((p) => _pid(p) == pid);
    final isCoringa = CoringaCalculator.isCoringaMarked(player);
    final isResting = CoringaCalculator.isCoringaResting(player);
    showChegadaOptionsSheet(
      context: context,
      player: player,
      leftStyle: _ls,
      rightStyle: _rs,
      onReactivate: () => _reactivatePlayer(player),
      onAddLeft: () => _addToTeam(player, true),
      onAddRight: () => _addToTeam(player, false),
      onGiveUp: () => _confirmGiveUp(player),
      coringaEnabled: _coringaEnabled,
      isCoringa: isCoringa,
      isCoringaResting: isResting,
      onToggleCoringa: () => _toggleCoringaForPlayer(
        player,
        value: !isCoringa,
        isInField: isInField,
      ),
      onToggleCoringaResting: () => _toggleCoringaResting(player, !isResting),
    );
  }

  void _toggleCoringaForPlayer(
    Map<String, dynamic> player, {
    required bool value,
    required bool isInField,
    bool allowDeactivateInField = false,
  }) {
    final res = CoringaCalculator.toggleCoringa(
      presentPlayers: presentPlayers,
      playerId: _pid(player),
      value: value,
      isInField: isInField,
      allowDeactivateInField: allowDeactivateInField,
    );
    if (res.blocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Só é possível desativar o coringa de quem está na fila ou no fim da partida.',
          ),
        ),
      );
      return;
    }
    setState(() {
      presentPlayers = res.presentPlayers;
    });
    _saveMatchState();
    if (!res.appliedImmediately && value && isInField && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${player['name']} será coringa a partir do fim desta partida.',
          ),
        ),
      );
    }
  }

  void _toggleCoringaResting(Map<String, dynamic> player, bool resting) {
    final pid = _pid(player);
    setState(() {
      presentPlayers = CoringaCalculator.setCoringaResting(
        presentPlayers,
        pid,
        resting,
      ).map((p) {
        if (_pid(p) != pid) return p;
        return Map<String, dynamic>.from(p)..remove('coringa_descanso_usado');
      }).toList();
    });
    _saveMatchState();
  }

  void _removeCoringaFromField(Map<String, dynamic> player) {
    final pid = _pid(player);
    setState(() {
      teamRed.removeWhere((p) => _pid(p) == pid);
      teamWhite.removeWhere((p) => _pid(p) == pid);
      presentPlayers = CoringaCalculator.sendCoringasToQueueEnd(
        presentPlayers,
        [player],
      );
    });
    _saveMatchState();
  }

  void _swapCoringaWithNext(Map<String, dynamic> player, bool isRedTeam) {
    final next = CoringaCalculator.nextWaitingCoringa(
      presentPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      coringaEnabled: _coringaEnabled,
    );
    if (next == null) return;
    _performOneStepSubstitution(
      player,
      next,
      isRedTeam: isRedTeam,
      isGk: false,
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
    final prevFirstGkRed = firstGkRed;
    final prevFirstGkWhite = firstGkWhite;
    final bool started = _matchHasStarted;
    setState(() {
      teamRed.removeWhere((p) => _pid(p) == pid);
      teamWhite.removeWhere((p) => _pid(p) == pid);
      // Quem desiste também deixa de ser o goleiro em campo. Antes de iniciar
      // o cronômetro, limpa também `firstGk*` (regra do cronômetro).
      if (activeGkRed != null && _pid(activeGkRed!) == pid) {
        activeGkRed = null;
        if (!started) firstGkRed = null;
      }
      if (activeGkWhite != null && _pid(activeGkWhite!) == pid) {
        activeGkWhite = null;
        if (!started) firstGkWhite = null;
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
        firstGkRed = prevFirstGkRed;
        firstGkWhite = prevFirstGkWhite;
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
    final pid = _pid(player);
    final bool isRed = teamRed.any((p) => _pid(p) == pid) ||
        (activeGkRed != null && _pid(activeGkRed!) == pid);
    final bool isGk = (activeGkRed != null && _pid(activeGkRed!) == pid) ||
        (activeGkWhite != null && _pid(activeGkWhite!) == pid);
    _showSubstituteSheet(player, isRedTeam: isRed, isGk: isGk);
  }

  /// SH8: Troca de jogador em 1 passo (estilo Sofascore).
  /// Normal só troca por normal; coringa só por coringa não descansando.
  void _showSubstituteSheet(
    Map<String, dynamic> outgoing, {
    required bool isRedTeam,
    bool isGk = false,
  }) {
    final bool outgoingIsCoringa =
        CoringaCalculator.isCoringa(outgoing, coringaEnabled: _coringaEnabled);
    final List<Map<String, dynamic>> candidates;
    if (outgoingIsCoringa) {
      candidates = CoringaCalculator.coringaQueue(
        presentPlayers,
        teamRed: teamRed,
        teamWhite: teamWhite,
        coringaEnabled: true,
        excludeResting: true,
      );
    } else {
      final inField = {
        for (final p in teamRed) _pid(p),
        for (final p in teamWhite) _pid(p),
        ..._activeGkIds,
      };
      candidates = presentPlayers
          .where((p) =>
              p['desistiu'] != true &&
              !inField.contains(_pid(p)) &&
              CoringaCalculator.isNormalPlayer(
                p,
                coringaEnabled: _coringaEnabled,
              ))
          .toList();
    }

    showSubstitutePlayerSheet(
      context: context,
      outgoing: outgoing,
      candidates: candidates,
      isCoringa: outgoingIsCoringa,
      onSelectIncoming: (incoming) => _performOneStepSubstitution(
        outgoing,
        incoming,
        isRedTeam: isRedTeam,
        isGk: isGk,
      ),
      onSwapWithOtherTeam: () => _showSwapTeamSheet(
        outgoing,
        isRedTeam: isRedTeam,
        isGk: isGk,
      ),
      onRemoveOnly: () {
        if (isGk) {
          final started = _matchHasStarted;
          setState(() {
            if (activeGkRed != null && _pid(activeGkRed!) == _pid(outgoing)) {
              activeGkRed = null;
              if (!started) firstGkRed = null;
            }
            if (activeGkWhite != null &&
                _pid(activeGkWhite!) == _pid(outgoing)) {
              activeGkWhite = null;
              if (!started) firstGkWhite = null;
            }
          });
          _saveMatchState();
        } else {
          _removePlayerFromMatch(outgoing);
        }
      },
    );
  }

  void _performOneStepSubstitution(
    Map<String, dynamic> outgoing,
    Map<String, dynamic> incoming, {
    required bool isRedTeam,
    required bool isGk,
  }) {
    final int subGeneration = _matchGeneration;
    final prevRed = List<Map<String, dynamic>>.from(teamRed);
    final prevWhite = List<Map<String, dynamic>>.from(teamWhite);
    final prevPresent = List<Map<String, dynamic>>.from(presentPlayers);
    final prevGkRed = activeGkRed;
    final prevGkWhite = activeGkWhite;
    final prevFirstGkRed = firstGkRed;
    final prevFirstGkWhite = firstGkWhite;
    final prevSubbedOut = List<SubbedOutEntry>.from(_currentSubbedOut);
    final prevTrocas = List<TrocaRecord>.from(_currentTrocas);
    final bool started = _matchHasStarted;

    final outId = _pid(outgoing);
    final inId = _pid(incoming);
    final teamKey = isRedTeam ? 'red' : 'white';
    final minute = _formatTime(totalSecondsElapsed);

    setState(() {
      if (isGk) {
        if (isRedTeam) {
          activeGkRed = incoming;
          firstGkRed = incoming;
        } else {
          activeGkWhite = incoming;
          firstGkWhite = incoming;
        }
      } else {
        final targetTeam = isRedTeam ? teamRed : teamWhite;
        final idx = targetTeam.indexWhere((p) => _pid(p) == outId);
        if (idx != -1) {
          targetTeam[idx] = incoming;
        }
      }

      // Quem sai vai para o fim da fila.
      final pIdx = presentPlayers.indexWhere((p) => _pid(p) == outId);
      if (pIdx != -1) {
        final moved = presentPlayers.removeAt(pIdx);
        presentPlayers.add(moved);
      }

      // Regra do cronômetro: só conta jogo e grava registro de troca quando a
      // partida já foi iniciada. Troca antes do cronômetro iniciar não entra
      // na escalação gravada nem no histórico de trocas.
      if (started) {
        // Registra quem foi substituído para a escalação gravada no fim (SH8).
        // Mesmo ao substituir goleiro, quem saiu entra como jogador de linha do
        // mesmo time (isGoalkeeper: false) e quem entrou fica gravado no gol.
        // Se antes houve "Trocar goleiro" (A -> B) e agora "Substituir" (B -> C),
        // preserva também o goleiro titular original (A) para que continue
        // contando o jogo e o histórico encadeie A -> B -> C.
        final updatedSubbed =
            _currentSubbedOut.where((e) => e.playerId != outId).toList();
        if (isGk) {
          final prevFirst = isRedTeam ? prevFirstGkRed : prevFirstGkWhite;
          final prevFirstId = prevFirst != null ? _pid(prevFirst) : '';
          if (prevFirst != null &&
              prevFirstId.isNotEmpty &&
              prevFirstId != outId &&
              prevFirstId != inId &&
              !updatedSubbed.any((e) => e.playerId == prevFirstId)) {
            updatedSubbed.add(
              SubbedOutEntry(
                player: prevFirst,
                team: teamKey,
                isGoalkeeper: false,
              ),
            );
          }
        }
        updatedSubbed.add(
          SubbedOutEntry(
            player: outgoing,
            team: teamKey,
            isGoalkeeper: false,
          ),
        );
        _currentSubbedOut = updatedSubbed;
        if (outId.isNotEmpty && inId.isNotEmpty && outId != inId) {
          _currentTrocas = [
            ..._currentTrocas,
            TrocaRecord(
              outId: outId,
              outName: (outgoing['name'] ?? outId).toString(),
              inId: inId,
              inName: (incoming['name'] ?? inId).toString(),
              team: teamKey,
              isGoalkeeper: isGk,
              minute: minute,
            ),
          ];
        }
      }
    });
    _saveMatchState();
    if (started) {
      unawaited(
        SubstitutionStore.saveCurrent(widget.tournamentId, _currentSubbedOut),
      );
      unawaited(
        TrocaStore.saveCurrent(widget.tournamentId, _currentTrocas),
      );
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 5),
        content: Row(
          children: [
            const Icon(Icons.arrow_downward, color: Colors.redAccent, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${outgoing['name']}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.swap_horiz, color: Colors.white54, size: 16),
            ),
            const Icon(Icons.arrow_upward, color: Colors.greenAccent, size: 16),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                '${incoming['name']}',
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Desfazer',
          textColor: const Color(0xFFF59E0B),
          onPressed: () {
            if (!mounted || _matchGeneration != subGeneration) return;
            setState(() {
              teamRed = prevRed;
              teamWhite = prevWhite;
              presentPlayers = prevPresent;
              activeGkRed = prevGkRed;
              activeGkWhite = prevGkWhite;
              firstGkRed = prevFirstGkRed;
              firstGkWhite = prevFirstGkWhite;
              _currentSubbedOut = prevSubbedOut;
              _currentTrocas = prevTrocas;
            });
            _saveMatchState();
            unawaited(
              SubstitutionStore.saveCurrent(
                widget.tournamentId,
                _currentSubbedOut,
              ),
            );
            unawaited(
              TrocaStore.saveCurrent(
                widget.tournamentId,
                _currentTrocas,
              ),
            );
          },
        ),
      ),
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

  Future<List<Map<String, dynamic>>> _fetchAndSavePlayersSnapshot(
    SharedPreferences prefs,
  ) async {
    if (widget.groupId.isEmpty) return const [];
    final fetched =
        await AppServices.instance.players.getPlayersByGroup(widget.groupId);
    if (fetched.isEmpty) return const [];

    final String? dbData = prefs.getString('players_${widget.groupId}');
    final Map<String, double> existingRatings = {};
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

    final snapshot = fetched
        .map((p) => GroupBootstrap.playerSnapshotMap(
            p, existingRatings[p.id] ?? p.rating ?? kRatingBase))
        .toList();
    await prefs.setString('players_${widget.groupId}', jsonEncode(snapshot));
    return snapshot;
  }

  void _showMultiSelectDialog() async {
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> cachedPlayers = [];

    final String? dbData = prefs.getString('players_${widget.groupId}');
    if (dbData != null) {
      try {
        cachedPlayers = List<Map<String, dynamic>>.from(jsonDecode(dbData));
      } catch (_) {}
    }
    if (cachedPlayers.isEmpty && allSavedPlayers.isNotEmpty) {
      cachedPlayers = List<Map<String, dynamic>>.from(allSavedPlayers);
    }

    // SH10 item 5: com cache salvo, abre na hora e atualiza em segundo plano
    // (sem apagar a lista se a rede falhar).
    if (cachedPlayers.isNotEmpty) {
      if (!mounted) return;
      setState(() {
        allSavedPlayers = cachedPlayers;
      });
      showMultiSelectPlayersDialog(
        context: context,
        allSavedPlayers: cachedPlayers,
        presentPlayers: presentPlayers,
        confirmedPlayers: confirmedPlayers,
        groupId: widget.groupId,
        pidOf: _pid,
        onConfirm: _addPlayersToArrivalList,
        onConfirmAsConfirmed: _addPlayersToConfirmedList,
        onPlayerCreated: _onPlayerCreatedQuick,
      );
      unawaited(
        _fetchAndSavePlayersSnapshot(prefs).then((fresh) {
          if (fresh.isNotEmpty && mounted) {
            setState(() {
              allSavedPlayers = fresh;
            });
          }
        }).catchError((_) {}),
      );
      return;
    }

    // Sem cache salvo: mantém o carregamento de hoje.
    List<Map<String, dynamic>> loadedPlayers = [];
    try {
      loadedPlayers = await _fetchAndSavePlayersSnapshot(prefs);
    } catch (_) {}

    if (mounted) {
      setState(() {
        allSavedPlayers = loadedPlayers;
      });
    }
    if (allSavedPlayers.isEmpty && widget.groupId.isEmpty) {
      if (!mounted) return;
      showNoRegisteredPlayersDialog(context);
      return;
    }
    if (!mounted) return;

    showMultiSelectPlayersDialog(
      context: context,
      allSavedPlayers: allSavedPlayers,
      presentPlayers: presentPlayers,
      confirmedPlayers: confirmedPlayers,
      groupId: widget.groupId,
      pidOf: _pid,
      onConfirm: _addPlayersToArrivalList,
      onConfirmAsConfirmed: _addPlayersToConfirmedList,
      onPlayerCreated: _onPlayerCreatedQuick,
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
      builder: (ctx) {
        final tokens = ctx.appTokens;
        return SimpleDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Assistência",
            style: TextStyle(
              color: tokens.accentText,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              child: Text(
                "Jogada Individual",
                style: TextStyle(color: tokens.textPrimary, fontSize: 16),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _confirmEventDialog("goal", player, isRedTeam, assist: null);
              },
            ),
            Divider(color: tokens.border),
            ...teammates.map(
              (teammate) => SimpleDialogOption(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
                child: PlayerNameText(
                  name: teammate['name'].toString(),
                  nameEffect: teammate['name_effect']?.toString(),
                  style: TextStyle(
                    color: tokens.textPrimary,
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
        );
      },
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
          if (AppServices.instance.features.hasAuth) {
            await _goalSoundPlayer
                .play(UrlSource(customSound))
                .timeout(const Duration(seconds: 4));
          } else {
            await _audioPlayer.stop();
            await _audioPlayer.play(AssetSource('audio/default_goal.mp3'));
          }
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
    _bumpScoreboard();
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Evento registrado!"),
          duration: Duration(seconds: 1),
        ),
      );
  }

  bool _undoLastMatchEvent() {
    if (matchEvents.isEmpty) return false;
    setState(() {
      final removed = matchEvents.removeLast();
      final type = removed['type']?.toString();
      final isRed = removed['team']?.toString() == 'Vermelho';
      if (type == 'goal') {
        if (isRed && scoreRed > 0) {
          scoreRed--;
        } else if (!isRed && scoreWhite > 0) {
          scoreWhite--;
        }
      } else if (type == 'own_goal') {
        if (isRed && scoreWhite > 0) {
          scoreWhite--;
        } else if (!isRed && scoreRed > 0) {
          scoreRed--;
        }
      }
    });
    _saveMatchState();
    _bumpScoreboard();
    return true;
  }

  ScoreboardSnapshot _buildScoreboardSnapshot() {
    final mgr = TeamStyleManager.instance;
    final leftStyle = mgr.left;
    final rightStyle = mgr.right;

    final redList = <Map<String, dynamic>>[...teamRed];
    if (activeGkRed != null &&
        !redList.any((p) => _pid(p) == _pid(activeGkRed!))) {
      redList.add(activeGkRed!);
    }
    final whiteList = <Map<String, dynamic>>[...teamWhite];
    if (activeGkWhite != null &&
        !whiteList.any((p) => _pid(p) == _pid(activeGkWhite!))) {
      whiteList.add(activeGkWhite!);
    }

    return ScoreboardSnapshot(
      scoreRed: scoreRed,
      scoreWhite: scoreWhite,
      timeString: _formatTime(totalSecondsElapsed),
      isRunning: isMatchRunning,
      isOvertime: isOvertime,
      isReadyToStart: _isReadyToStart,
      leftLabel: leftStyle.shortLabel,
      rightLabel: rightStyle.shortLabel,
      leftColor: leftStyle.accent,
      rightColor: rightStyle.accent,
      redPlayers: redList,
      whitePlayers: whiteList,
      matchEvents: List<Map<String, dynamic>>.from(matchEvents),
    );
  }

  void _openScoreboardMode() {
    _bumpScoreboard();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScoreboardModeScreen(
          revision: _scoreboardRevision,
          readState: _buildScoreboardSnapshot,
          onToggleTimer: () {
            if (isMatchRunning) {
              _pauseMatch();
            } else {
              _startMatch();
            }
          },
          onRegisterGoal: (scorer, isRedTeam, {assist, assistId}) {
            _registerEvent(
              'goal',
              scorer,
              isRedTeam,
              assist: assist,
              assistId: assistId,
            );
          },
          onRegisterOwnGoal: (player, offendingTeamIsRed) {
            _registerEvent('own_goal', player, offendingTeamIsRed);
          },
          onUndoLastEvent: _undoLastMatchEvent,
        ),
      ),
    );
  }

  bool _swapRespectsCoringaLimit({
    required Map<String, dynamic> outgoing,
    required bool outgoingIsRed,
    required bool outgoingIsGk,
    required Map<String, dynamic> incoming,
    required bool incomingIsGk,
  }) {
    if (!_coringaEnabled) return true;
    final simRed = List<Map<String, dynamic>>.from(teamRed);
    final simWhite = List<Map<String, dynamic>>.from(teamWhite);
    final outId = _pid(outgoing);
    final inId = _pid(incoming);

    if (!outgoingIsGk) {
      final outTeam = outgoingIsRed ? simRed : simWhite;
      final outIdx = outTeam.indexWhere((p) => _pid(p) == outId);
      if (outIdx != -1) outTeam[outIdx] = incoming;
    }
    if (!incomingIsGk) {
      final inTeam = outgoingIsRed ? simWhite : simRed;
      final inIdx = inTeam.indexWhere((p) => _pid(p) == inId);
      if (inIdx != -1) {
        inTeam[inIdx] = outgoing;
      }
    }
    return CoringaCalculator.coringaPlayers(simRed, coringaEnabled: true)
                .length <=
            _coringaMaxPerTeam &&
        CoringaCalculator.coringaPlayers(simWhite, coringaEnabled: true)
                .length <=
            _coringaMaxPerTeam;
  }

  void _showSwapTeamSheet(
    Map<String, dynamic> outgoing, {
    required bool isRedTeam,
    required bool isGk,
  }) {
    final otherTeam = isRedTeam ? teamWhite : teamRed;
    final otherGk = isRedTeam ? activeGkWhite : activeGkRed;
    final otherLabel = isRedTeam
        ? TeamStyleManager.instance.right.shortLabel
        : TeamStyleManager.instance.left.shortLabel;

    final candidates = <SwapTeamCandidate>[
      for (final p in otherTeam)
        SwapTeamCandidate(
          player: p,
          isGk: false,
          isCoringa:
              CoringaCalculator.isCoringa(p, coringaEnabled: _coringaEnabled),
          blockedByCoringaLimit: !_swapRespectsCoringaLimit(
            outgoing: outgoing,
            outgoingIsRed: isRedTeam,
            outgoingIsGk: isGk,
            incoming: p,
            incomingIsGk: false,
          ),
        ),
      if (otherGk != null)
        SwapTeamCandidate(
          player: otherGk,
          isGk: true,
          isCoringa: CoringaCalculator.isCoringa(
            otherGk,
            coringaEnabled: _coringaEnabled,
          ),
          blockedByCoringaLimit: !_swapRespectsCoringaLimit(
            outgoing: outgoing,
            outgoingIsRed: isRedTeam,
            outgoingIsGk: isGk,
            incoming: otherGk,
            incomingIsGk: true,
          ),
        ),
    ];

    showSwapTeamPlayerSheet(
      context: context,
      outgoing: outgoing,
      otherTeamLabel: otherLabel,
      candidates: candidates,
      onSelectCandidate: (candidate) => _performSwapWithOtherTeam(
        outgoing: outgoing,
        outgoingIsRed: isRedTeam,
        outgoingIsGk: isGk,
        incoming: candidate.player,
        incomingIsGk: candidate.isGk,
      ),
    );
  }

  void _performSwapWithOtherTeam({
    required Map<String, dynamic> outgoing,
    required bool outgoingIsRed,
    required bool outgoingIsGk,
    required Map<String, dynamic> incoming,
    required bool incomingIsGk,
  }) {
    if (!_swapRespectsCoringaLimit(
      outgoing: outgoing,
      outgoingIsRed: outgoingIsRed,
      outgoingIsGk: outgoingIsGk,
      incoming: incoming,
      incomingIsGk: incomingIsGk,
    )) {
      return;
    }

    final int swapGeneration = _matchGeneration;
    final prevRed = List<Map<String, dynamic>>.from(teamRed);
    final prevWhite = List<Map<String, dynamic>>.from(teamWhite);
    final prevGkRed = activeGkRed;
    final prevGkWhite = activeGkWhite;
    final prevFirstGkRed = firstGkRed;
    final prevFirstGkWhite = firstGkWhite;

    final outId = _pid(outgoing);
    final inId = _pid(incoming);

    setState(() {
      // Atualiza lado de quem sai (time A).
      // O jogo conta para o time em que a pessoa terminou, então
      // firstGkRed/firstGkWhite também acompanham a troca mesmo com a
      // partida em andamento.
      if (outgoingIsGk) {
        if (outgoingIsRed) {
          activeGkRed = incoming;
          firstGkRed = incoming;
        } else {
          activeGkWhite = incoming;
          firstGkWhite = incoming;
        }
      } else {
        final outTeam = outgoingIsRed ? teamRed : teamWhite;
        final idx = outTeam.indexWhere((p) => _pid(p) == outId);
        if (idx != -1) outTeam[idx] = incoming;
      }

      // Atualiza lado de quem vem do outro time (time B).
      final incomingIsRed = !outgoingIsRed;
      if (incomingIsGk) {
        if (incomingIsRed) {
          activeGkRed = outgoing;
          firstGkRed = outgoing;
        } else {
          activeGkWhite = outgoing;
          firstGkWhite = outgoing;
        }
      } else {
        final inTeam = incomingIsRed ? teamRed : teamWhite;
        final idx = inTeam.indexWhere((p) => _pid(p) == inId);
        if (idx != -1) inTeam[idx] = outgoing;
      }
      // presentPlayers (fila de chegada), scoreRed/scoreWhite e matchEvents não mudam.
    });
    _saveMatchState();
    _bumpScoreboard();

    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        persist: false,
        duration: const Duration(seconds: 5),
        content: Text(
          '${outgoing['name']} ↔ ${incoming['name']} (trocaram de time)',
        ),
        action: SnackBarAction(
          label: 'Desfazer',
          textColor: const Color(0xFFF59E0B),
          onPressed: () {
            if (!mounted || _matchGeneration != swapGeneration) return;
            setState(() {
              teamRed = prevRed;
              teamWhite = prevWhite;
              activeGkRed = prevGkRed;
              activeGkWhite = prevGkWhite;
              firstGkRed = prevFirstGkRed;
              firstGkWhite = prevFirstGkWhite;
            });
            _saveMatchState();
            _bumpScoreboard();
          },
        ),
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
    final bool isCoringaPlayer =
        CoringaCalculator.isCoringa(player, coringaEnabled: _coringaEnabled);
    final bool isCoringaPending = CoringaCalculator.isCoringaPending(player);
    final Map<String, dynamic>? nextCoringa = _coringaEnabled && isCoringaPlayer
        ? CoringaCalculator.nextWaitingCoringa(
            presentPlayers,
            teamRed: teamRed,
            teamWhite: teamWhite,
            coringaEnabled: true,
          )
        : null;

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
          final int swapGeneration = _matchGeneration;
          final prevGk = isRedTeam ? activeGkRed : activeGkWhite;
          final prevFirstGk = isRedTeam ? firstGkRed : firstGkWhite;
          final prevTrocas = List<TrocaRecord>.from(_currentTrocas);
          final bool started = _matchHasStarted;
          final prevId = prevGk != null ? _pid(prevGk) : '';
          final nextId = _pid(selectedGk);
          final minute = _formatTime(totalSecondsElapsed);

          setState(() {
            if (isRedTeam) {
              activeGkRed = selectedGk;
              if (!started) firstGkRed = selectedGk;
            } else {
              activeGkWhite = selectedGk;
              if (!started) firstGkWhite = selectedGk;
            }
            if (started &&
                prevGk != null &&
                prevId.isNotEmpty &&
                nextId.isNotEmpty &&
                prevId != nextId) {
              _currentTrocas = [
                ..._currentTrocas,
                TrocaRecord(
                  outId: prevId,
                  outName: (prevGk['name'] ?? prevId).toString(),
                  inId: nextId,
                  inName: (selectedGk['name'] ?? nextId).toString(),
                  team: isRedTeam ? 'red' : 'white',
                  isGoalkeeper: true,
                  minute: minute,
                ),
              ];
            }
          });
          _saveMatchState();
          if (started &&
              prevGk != null &&
              prevId.isNotEmpty &&
              nextId.isNotEmpty &&
              prevId != nextId) {
            unawaited(
              TrocaStore.saveCurrent(widget.tournamentId, _currentTrocas),
            );
            if (!mounted) return;
            ScaffoldMessenger.of(context).clearSnackBars();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                persist: false,
                duration: const Duration(seconds: 5),
                content: Text(
                  'Goleiro: ${prevGk['name']} → ${selectedGk['name']}',
                ),
                action: SnackBarAction(
                  label: 'Desfazer',
                  textColor: const Color(0xFFF59E0B),
                  onPressed: () {
                    if (!mounted || _matchGeneration != swapGeneration) return;
                    setState(() {
                      if (isRedTeam) {
                        activeGkRed = prevGk;
                        firstGkRed = prevFirstGk;
                      } else {
                        activeGkWhite = prevGk;
                        firstGkWhite = prevFirstGk;
                      }
                      _currentTrocas = prevTrocas;
                    });
                    _saveMatchState();
                    unawaited(
                      TrocaStore.saveCurrent(
                        widget.tournamentId,
                        _currentTrocas,
                      ),
                    );
                  },
                ),
              ),
            );
          }
        });
      },
      onSubstitute: () => _showSubstituteSheet(
        player,
        isRedTeam: isRedTeam,
        isGk: isGk,
      ),
      onSwapWithOtherTeam: () => _showSwapTeamSheet(
        player,
        isRedTeam: isRedTeam,
        isGk: isGk,
      ),
      coringaEnabled: _coringaEnabled,
      isCoringaPlayer: isCoringaPlayer,
      isCoringaPending: isCoringaPending,
      onActivateCoringaAfterMatch: () => _toggleCoringaForPlayer(
        player,
        value: true,
        isInField: true,
      ),
      onDeactivateCoringaBlocked: () => _toggleCoringaForPlayer(
        player,
        value: false,
        isInField: true,
        allowDeactivateInField: false,
      ),
      onRemoveCoringaWithoutSub: () => _removeCoringaFromField(player),
      onSwapWithNextCoringa: nextCoringa == null
          ? null
          : () => _swapCoringaWithNext(player, isRedTeam),
    );
  }

  Map<String, dynamic> _buildLocalMatchRecord({
    required String matchId,
    Map<String, dynamic>? gkRedSnap,
    Map<String, dynamic>? gkWhiteSnap,
    List<SubbedOutEntry> subbedOutSnap = const [],
  }) {
    // SH8: inclui substituídos no registro local sem repetir jogador (último time vence).
    final redList = <Map<String, dynamic>>[];
    final whiteList = <Map<String, dynamic>>[];
    final effectiveGkRed = gkRedSnap ?? firstGkRed;
    final effectiveGkWhite = gkWhiteSnap ?? firstGkWhite;
    final finalIds = <String>{
      for (final p in teamRed) _pid(p),
      for (final p in teamWhite) _pid(p),
      if (effectiveGkRed != null) _pid(effectiveGkRed),
      if (effectiveGkWhite != null) _pid(effectiveGkWhite),
    };
    for (final entry in subbedOutSnap) {
      if (entry.isGoalkeeper || finalIds.contains(entry.playerId)) continue;
      if (entry.team == 'white') {
        whiteList.add(entry.player);
      } else {
        redList.add(entry.player);
      }
    }
    redList.addAll(teamRed);
    whiteList.addAll(teamWhite);

    return {
      "match_id": matchId,
      "date": DateTime.now().toIso8601String(),
      "match_duration": _formatTime(totalSecondsElapsed),
      "scoreRed": scoreRed,
      "scoreWhite": scoreWhite,
      "events": List.from(matchEvents),
      "players": {
        "red": redList,
        "white": whiteList,
        "gk_red": effectiveGkRed,
        "gk_white": effectiveGkWhite,
      },
    };
  }

  List<Map<String, dynamic>> _buildOutboxEventMaps(
    List<Map<String, dynamic>> eventsSnap,
  ) {
    return eventsSnap.map((ev) {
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
  }

  Future<void> _enqueueFinishedMatch({
    required String matchId,
    required List<Map<String, dynamic>> redSnap,
    required List<Map<String, dynamic>> whiteSnap,
    required Map<String, dynamic>? gkRedSnap,
    required Map<String, dynamic>? gkWhiteSnap,
    required List<Map<String, dynamic>> eventsSnap,
    required int redScoreSnap,
    required int whiteScoreSnap,
    required int durationSnap,
    required DateTime startedAtSnap,
    List<SubbedOutEntry> subbedOutSnap = const [],
    List<TrocaRecord> trocasSnap = const [],
    Set<String> coringaIdsSnap = const {},
  }) async {
    final List<Map<String, dynamic>> lineupMaps = buildMatchLineupMaps(
      redPlayers: redSnap,
      whitePlayers: whiteSnap,
      gkRed: gkRedSnap,
      gkWhite: gkWhiteSnap,
      extraPlayers: [
        for (final entry in subbedOutSnap)
          (
            player: entry.player,
            team: entry.team,
            isGoalkeeper: entry.isGoalkeeper,
          ),
      ],
    );
    final List<Map<String, dynamic>> eventMaps =
        _buildOutboxEventMaps(eventsSnap);
    final Map<String, dynamic>? extrasMap = MatchExtras.buildMap(
      subs: trocasSnap,
      coringaIds: coringaIdsSnap,
    );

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
        if (extrasMap != null) 'extras': extrasMap,
      },
      'lineups': lineupMaps,
      'events': eventMaps,
    });
  }

  void _recordFinishedMatchForBench({
    required String matchId,
    required List<Map<String, dynamic>> redSnap,
    required List<Map<String, dynamic>> whiteSnap,
    required Map<String, dynamic>? gkRedSnap,
    required Map<String, dynamic>? gkWhiteSnap,
  }) {
    final gkIds = <String>{
      if (gkRedSnap != null) playerIdFromObject(gkRedSnap),
      if (gkWhiteSnap != null) playerIdFromObject(gkWhiteSnap),
    }..removeWhere((id) => id.isEmpty);
    final newFinishedInfo = FinishedMatchInfo(
      id: matchId,
      endTime: DateTime.now(),
      playerIds: {
        for (final p in redSnap) playerIdFromObject(p),
        for (final p in whiteSnap) playerIdFromObject(p),
        ...gkIds,
      }..removeWhere((id) => id.isEmpty),
      goalkeeperIds: gkIds,
    );
    _finishedMatches.add(newFinishedInfo);
  }

  ({
    bool isTie,
    bool redWon,
    bool thresholdMet,
    String popupTitle,
    Color popupColor,
  }) _computeFinishResult() {
    final bool isTie = scoreRed == scoreWhite;
    final bool redWon = scoreRed > scoreWhite;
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
        popupColor = context.appTokens.textPrimary;
      }
    }

    final bool thresholdMet = winLimit > 0 &&
        ((redWon && redWinStreak >= winLimit) ||
            (!isTie && !redWon && whiteWinStreak >= winLimit));

    return (
      isTie: isTie,
      redWon: redWon,
      thresholdMet: thresholdMet,
      popupTitle: popupTitle,
      popupColor: popupColor,
    );
  }

  ({
    MatchExitAction defaultAction,
    List<MatchExitAction> manualOptions,
    List<Map<String, dynamic>> winners,
    List<Map<String, dynamic>> losers,
    Map<MatchExitType, _EnteringPlan> plans,
    _SplitPlan? splitPlan,
    List<Map<String, dynamic>> splitEntering,
  }) _buildMatchExitOptions({
    required bool isTie,
    required bool redWon,
    required bool thresholdMet,
  }) {
    // Quem sai volta para o fim da fila alternando forte/fraco (em vez de
    // aleatório), para os próximos grupos saírem equilibrados. Ver QueueBalancer.
    List<Map<String, dynamic>> orderLeavers(List<Map<String, dynamic>> l) =>
        QueueBalancer.interleaveLeavers<Map<String, dynamic>>(
          l,
          playerOverallOf,
        );
    // SH11: no modo coringa, vagas, fila e equilíbrio contam só os normais.
    // Coringas sempre saem no fim da partida e seguem a fila própria.
    final exitingCoringas = _coringaEnabled
        ? [
            ...CoringaCalculator.extractCoringasFromTeam(
              teamRed,
              coringaEnabled: true,
            ),
            ...CoringaCalculator.extractCoringasFromTeam(
              teamWhite,
              coringaEnabled: true,
            ),
          ]
        : const <Map<String, dynamic>>[];

    final normalWhite = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamWhite, coringaEnabled: true)
        : teamWhite;
    final normalRed = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamRed, coringaEnabled: true)
        : teamRed;
    final whiteLeavers = orderLeavers(normalWhite);
    final redLeavers = orderLeavers(normalRed);
    final bothLeavers = orderLeavers([...normalRed, ...normalWhite]);

    final planWhite = _planEntering(
      whiteLeavers,
      exitingCoringas: exitingCoringas,
    );
    final planRed = _planEntering(
      redLeavers,
      exitingCoringas: exitingCoringas,
    );
    final planBoth = _planEntering(
      bothLeavers,
      exitingCoringas: exitingCoringas,
    );

    final winners = redWon
        ? List<Map<String, dynamic>>.from(normalRed)
        : List<Map<String, dynamic>>.from(normalWhite);
    final losers = redWon
        ? List<Map<String, dynamic>>.from(normalWhite)
        : List<Map<String, dynamic>>.from(normalRed);

    String leavingText(
      String defaultLabel,
      List<Map<String, dynamic>> original,
      List<Map<String, dynamic>> actual,
    ) {
      if (actual.length == original.length) return defaultLabel;
      if (actual.isEmpty) return "Ninguém sai (todos voltam)";
      return actual
          .map((p) => (p['name'] ?? _pid(p)).toString())
          .join(', ');
    }

    final optWhite = MatchExitAction(
      type: MatchExitType.removeWhite,
      title: "Tirar o ${_rs.fullLabel}",
      badgeText: isTie
          ? "Ação Manual"
          : (redWon && !thresholdMet ? "Sugestão da Pelada" : "Ação Manual"),
      description:
          "O ${_rs.fullLabel} sai de campo e dá lugar aos próximos da fila.",
      leavingSummary: leavingText(
        "${_rs.fullLabel} (${whiteLeavers.length} jogadores)",
        whiteLeavers,
        planWhite.actualLeavers,
      ),
      stayingSummary: "${_ls.fullLabel} continua em campo",
      leavers: planWhite.actualLeavers,
      entering: planWhite.entering,
      balanceNote: _balanceNote(planWhite),
      queueNote: _queueNote(planWhite),
      coringasToRed: planWhite.coringaPlan?.toRed ?? const [],
      coringasToWhite: planWhite.coringaPlan?.toWhite ?? const [],
      coringasNoSide: planWhite.coringaPlan?.enteringNoSide ?? const [],
      leftTeamLabel: _ls.shortLabel,
      rightTeamLabel: _rs.shortLabel,
    );

    final optRed = MatchExitAction(
      type: MatchExitType.removeRed,
      title: "Tirar o ${_ls.fullLabel}",
      badgeText: isTie
          ? "Ação Manual"
          : (!redWon && !thresholdMet ? "Sugestão da Pelada" : "Ação Manual"),
      description:
          "O ${_ls.fullLabel} sai de campo e dá lugar aos próximos da fila.",
      leavingSummary: leavingText(
        "${_ls.fullLabel} (${redLeavers.length} jogadores)",
        redLeavers,
        planRed.actualLeavers,
      ),
      stayingSummary: "${_rs.fullLabel} continua em campo",
      leavers: planRed.actualLeavers,
      entering: planRed.entering,
      balanceNote: _balanceNote(planRed),
      queueNote: _queueNote(planRed),
      coringasToRed: planRed.coringaPlan?.toRed ?? const [],
      coringasToWhite: planRed.coringaPlan?.toWhite ?? const [],
      coringasNoSide: planRed.coringaPlan?.enteringNoSide ?? const [],
      leftTeamLabel: _ls.shortLabel,
      rightTeamLabel: _rs.shortLabel,
    );

    final optBoth = MatchExitAction(
      type: MatchExitType.removeBoth,
      title: "Sair os 2 Times",
      badgeText: isTie
          ? "Sugestão do Sistema"
          : (thresholdMet && streakAction == 'dual_exit'
              ? "Regra de Vitórias"
              : "Ação Manual"),
      description:
          "Ambos os times saem de campo e 2 novos times da fila entram.",
      leavingSummary: leavingText(
        "${_ls.fullLabel} e ${_rs.fullLabel}",
        bothLeavers,
        planBoth.actualLeavers,
      ),
      stayingSummary: "Nenhum time continua em campo",
      leavers: planBoth.actualLeavers,
      entering: planBoth.entering,
      balanceNote: _balanceNote(planBoth),
      queueNote: _queueNote(planBoth),
      coringasToRed: planBoth.coringaPlan?.toRed ?? const [],
      coringasToWhite: planBoth.coringaPlan?.toWhite ?? const [],
      coringasNoSide: planBoth.coringaPlan?.enteringNoSide ?? const [],
      leftTeamLabel: _ls.shortLabel,
      rightTeamLabel: _rs.shortLabel,
    );

    final enteringForSplit = EnteringPlayersCalculator.forSplit(
      presentPlayers: _coringaEnabled
          ? CoringaCalculator.normalPlayers(
              presentPlayers,
              coringaEnabled: true,
            )
          : presentPlayers,
      winners: winners,
      losers: losers,
      totalPlayers: widget.totalPlayers,
      gameCounts: isDraftMode
          ? null
          : FinishedMatchInfo.countOutfieldGames(
              _finishedMatches,
              excludedByMatch: _subbedOutByMatch,
            ),
      excludedIds: _activeGkIds,
    );
    final splitEnteringIds = enteringForSplit.map(_pid).toSet();
    final splitActualLosers =
        losers.where((p) => !splitEnteringIds.contains(_pid(p))).toList();

    _SplitPlan? splitPlan;
    List<Map<String, dynamic>> splitCoringasNoSide = const [];
    if (!isTie) {
      splitPlan = _planSplit(
        normalWinners: winners,
        normalLosers: losers,
        bench: enteringForSplit,
        exitingCoringas: exitingCoringas,
      );
    } else if (_coringaEnabled) {
      // Empate: lado ainda não pode ser conhecido antes de escolher o time.
      final tiePlan = planCoringaEndOfMatch(
        coringaEnabled: _coringaEnabled,
        pendingCoringaQueueDisable: _pendingCoringaQueueDisable,
        coringaMaxPerTeam: _coringaMaxPerTeam,
        presentPlayers: presentPlayers,
        nextTeamRed: const [],
        nextTeamWhite: const [],
        exitingCoringas: exitingCoringas,
        restCoringas: false,
        ratingOf: playerOverallOf,
      );
      splitCoringasNoSide = tiePlan.enteringNoSide;
    }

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
          : leavingText(
              redWon ? _rs.fullLabel : _ls.fullLabel,
              losers,
              splitActualLosers,
            ),
      stayingSummary: isTie
          ? "Time escolhido é dividido"
          : "Time vencedor (${(redWon ? _ls : _rs).shortLabel}) é dividido",
      leavers: splitActualLosers,
      entering: enteringForSplit,
      splitWinners: winners,
      splitLosers: losers,
      coringasToRed: splitPlan?.coringaPlan?.toRed ?? const [],
      coringasToWhite: splitPlan?.coringaPlan?.toWhite ?? const [],
      coringasNoSide: isTie
          ? splitCoringasNoSide
          : (splitPlan?.coringaPlan?.enteringNoSide ?? const []),
      coringaSideUnknown: isTie,
      leftTeamLabel: _ls.shortLabel,
      rightTeamLabel: _rs.shortLabel,
    );

    MatchExitAction defaultAction;
    if (isTie) {
      defaultAction = optBoth;
    } else if (thresholdMet) {
      defaultAction = streakAction == 'dual_exit' ? optBoth : optSplit;
    } else {
      defaultAction = redWon ? optWhite : optRed;
    }

    return (
      defaultAction: defaultAction,
      manualOptions: [optWhite, optRed, optBoth, optSplit],
      winners: winners,
      losers: losers,
      plans: {
        MatchExitType.removeWhite: planWhite,
        MatchExitType.removeRed: planRed,
        MatchExitType.removeBoth: planBoth,
      },
      splitPlan: splitPlan,
      splitEntering: enteringForSplit,
    );
  }

  void _showFinishConfirmationDialog({
    required int redScoreSnap,
    required int whiteScoreSnap,
    required bool isTie,
    required bool thresholdMet,
    required String popupTitle,
    required Color popupColor,
    required MatchExitAction defaultAction,
    required List<MatchExitAction> manualOptions,
    required List<Map<String, dynamic>> winners,
    required List<Map<String, dynamic>> losers,
    required Map<MatchExitType, _EnteringPlan> plans,
    required _SplitPlan? splitPlan,
    required List<Map<String, dynamic>> splitEntering,
  }) {
    void confirmExit(
      MatchExitAction action,
      bool mixAll, {
      bool restCoringas = false,
    }) {
      if (action.type == MatchExitType.splitWinner) {
        if (isTie) {
          _showChooseWinnerForSplitDialog(restCoringas: restCoringas);
        } else {
          _splitWinner(
            action.splitWinners ?? winners,
            action.splitLosers ?? losers,
            precomputedEntering: splitEntering,
            precomputedSplitPlan: splitPlan,
            restCoringas: restCoringas,
          );
        }
      } else {
        final plan = plans[action.type];
        _processMatchExit(
          plan?.originalLeavers ?? action.leavers,
          precomputedPlan: plan,
          restCoringas: restCoringas,
        );
        // "Misturar todos": refaz os dois times em campo, equilibrados.
        if (mixAll) _rebalanceCurrentTeams();
      }
    }

    final bool hasAnyCoringa = _coringaEnabled &&
        !_pendingCoringaQueueDisable &&
        (CoringaCalculator.coringaPlayers(teamRed, coringaEnabled: true)
                .isNotEmpty ||
            CoringaCalculator.coringaPlayers(teamWhite, coringaEnabled: true)
                .isNotEmpty ||
            CoringaCalculator.coringaQueue(
              presentPlayers,
              teamRed: teamRed,
              teamWhite: teamWhite,
              coringaEnabled: true,
            ).isNotEmpty ||
            presentPlayers.any(CoringaCalculator.isCoringaPending));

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
        showCoringasRestOption: hasAnyCoringa,
        onConfirmFull: (action, mixAll, restCoringas) => confirmExit(
          action,
          (isTie || thresholdMet) ? mixAll : false,
          restCoringas: restCoringas,
        ),
      ),
    );
  }

  void _finishMatch() async {
    if (AppServices.instance.features.isReadOnly) return;
    _matchTimer?.cancel();
    _matchGeneration++;
    if (mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
    }
    // Snapshot ANTES de zerar goleiros/estado: o código antigo montava as
    // escalações do Supabase depois do setState que limpa firstGkRed/White,
    // então o flag is_goalkeeper nunca era gravado.
    final Map<String, dynamic>? gkRedSnap = firstGkRed ?? activeGkRed;
    final Map<String, dynamic>? gkWhiteSnap = firstGkWhite ?? activeGkWhite;
    final List<Map<String, dynamic>> redSnap = List.from(teamRed);
    final List<Map<String, dynamic>> whiteSnap = List.from(teamWhite);
    final List<Map<String, dynamic>> eventsSnap = List.from(matchEvents);
    final int redScoreSnap = scoreRed;
    final int whiteScoreSnap = scoreWhite;
    final int durationSnap = totalSecondsElapsed;
    final DateTime startedAtSnap = _lastStartTime ??
        DateTime.now().subtract(Duration(seconds: totalSecondsElapsed));
    final List<SubbedOutEntry> subbedOutSnap = List.from(_currentSubbedOut);
    final List<TrocaRecord> trocasSnap = List.from(_currentTrocas);
    // Coringas que estiveram em campo COMO coringa nesta partida (inclui o
    // trocado, lido ANTES de aplicar regras de fim de partida; coringa
    // pendente não conta).
    final Set<String> coringaIdsSnap = _coringaEnabled
        ? <String>{
            for (final p in redSnap)
              if (p[kCoringaField] == true && _pid(p).isNotEmpty) _pid(p),
            for (final p in whiteSnap)
              if (p[kCoringaField] == true && _pid(p).isNotEmpty) _pid(p),
            for (final entry in subbedOutSnap)
              if (entry.player[kCoringaField] == true &&
                  entry.playerId.isNotEmpty)
                entry.playerId,
          }
        : const <String>{};
    final String matchId = const Uuid().v4();
    final Map<String, dynamic> matchRecord = _buildLocalMatchRecord(
      matchId: matchId,
      gkRedSnap: gkRedSnap,
      gkWhiteSnap: gkWhiteSnap,
      subbedOutSnap: subbedOutSnap,
    );

    setState(() {
      activeGkRed = null;
      activeGkWhite = null;
      firstGkRed = null;
      firstGkWhite = null;
      _currentSubbedOut = [];
      _currentTrocas = [];
    });
    _saveMatchState();
    unawaited(SubstitutionStore.clearCurrent(widget.tournamentId));
    unawaited(TrocaStore.clearCurrent(widget.tournamentId));

    // --- Persistência: nada aqui espera a rede ---------------------------
    if (subbedOutSnap.isNotEmpty) {
      final subbedIds = subbedOutSnap.map((e) => e.playerId).toSet();
      _subbedOutByMatch = await SubstitutionStore.recordMatchSubbedOut(
        widget.tournamentId,
        matchId,
        subbedIds,
      );
    }
    if (trocasSnap.isNotEmpty) {
      await TrocaStore.saveForMatch(matchId, trocasSnap);
    }
    await _enqueueFinishedMatch(
      matchId: matchId,
      redSnap: redSnap,
      whiteSnap: whiteSnap,
      gkRedSnap: gkRedSnap,
      gkWhiteSnap: gkWhiteSnap,
      eventsSnap: eventsSnap,
      redScoreSnap: redScoreSnap,
      whiteScoreSnap: whiteScoreSnap,
      durationSnap: durationSnap,
      startedAtSnap: startedAtSnap,
      subbedOutSnap: subbedOutSnap,
      trocasSnap: trocasSnap,
      coringaIdsSnap: coringaIdsSnap,
    );

    // Backup local do histórico: em segundo plano.
    unawaited(_appendLocalHistory(matchRecord));

    // Atualiza imediatamente a lista de partidas finalizadas para a fila de espera
    _recordFinishedMatchForBench(
      matchId: matchId,
      redSnap: redSnap,
      whiteSnap: whiteSnap,
      gkRedSnap: gkRedSnap,
      gkWhiteSnap: gkWhiteSnap,
    );

    final result = _computeFinishResult();
    final exitOptions = _buildMatchExitOptions(
      isTie: result.isTie,
      redWon: result.redWon,
      thresholdMet: result.thresholdMet,
    );

    _showFinishConfirmationDialog(
      redScoreSnap: redScoreSnap,
      whiteScoreSnap: whiteScoreSnap,
      isTie: result.isTie,
      thresholdMet: result.thresholdMet,
      popupTitle: result.popupTitle,
      popupColor: result.popupColor,
      defaultAction: exitOptions.defaultAction,
      manualOptions: exitOptions.manualOptions,
      winners: exitOptions.winners,
      losers: exitOptions.losers,
      plans: exitOptions.plans,
      splitPlan: exitOptions.splitPlan,
      splitEntering: exitOptions.splitEntering,
    );
  }

  /// Calcula de forma pura e determinística os próximos times normais a partir
  /// de quem fica ([stayRed], [stayWhite]) e quem entra ([entering]).
  ({
    List<Map<String, dynamic>> red,
    List<Map<String, dynamic>> white,
  }) _computeNextNormalTeams(
    List<Map<String, dynamic>> stayRed,
    List<Map<String, dynamic>> stayWhite,
    List<Map<String, dynamic>> entering,
  ) {
    final nextRed = List<Map<String, dynamic>>.from(stayRed);
    final nextWhite = List<Map<String, dynamic>>.from(stayWhite);
    if (isDraftMode) {
      for (final p in entering) {
        if (nextRed.length < widget.totalPlayers) {
          nextRed.add(p);
        } else if (nextWhite.length < widget.totalPlayers) {
          nextWhite.add(p);
        }
      }
      return (red: nextRed, white: nextWhite);
    }
    final normalEntering = _coringaEnabled
        ? CoringaCalculator.normalPlayers(entering, coringaEnabled: true)
        : entering;
    final byId = {for (final p in normalEntering) _pid(p): p};
    final res = TeamBalancer.fill(
      stayersA: nextRed.map(_balancePlayer).toList(),
      stayersB: nextWhite.map(_balancePlayer).toList(),
      entering: normalEntering.map(_balancePlayer).toList(),
      capA: max(0, widget.totalPlayers - nextRed.length),
      capB: max(0, widget.totalPlayers - nextWhite.length),
    );
    for (final bp in res.toA) {
      final p = byId[bp.id];
      if (p != null) nextRed.add(p);
    }
    for (final bp in res.toB) {
      final p = byId[bp.id];
      if (p != null) nextWhite.add(p);
    }
    return (red: nextRed, white: nextWhite);
  }

  /// Pré-calcula o plano completo do "Dividir o Time Vencedor" (metades
  /// equilibradas + banco + coringas) para que prévia e confirmação coincidam.
  _SplitPlan _planSplit({
    required List<Map<String, dynamic>> normalWinners,
    required List<Map<String, dynamic>> normalLosers,
    required List<Map<String, dynamic>> bench,
    required List<Map<String, dynamic>> exitingCoringas,
  }) {
    final List<Map<String, dynamic>> half1 = [];
    final List<Map<String, dynamic>> half2 = [];
    if (normalWinners.length >= 2) {
      final winnersById = {for (final p in normalWinners) _pid(p): p};
      final split = TeamBalancer.suggest(
        normalWinners.map(_balancePlayer).toList(),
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
      half1.addAll(normalWinners);
    }

    final teams = _computeNextNormalTeams(half1, half2, bench);
    final coringaPlan = _coringaEnabled
        ? planCoringaEndOfMatch(
            coringaEnabled: _coringaEnabled,
            pendingCoringaQueueDisable: _pendingCoringaQueueDisable,
            coringaMaxPerTeam: _coringaMaxPerTeam,
            presentPlayers: presentPlayers,
            nextTeamRed: teams.red,
            nextTeamWhite: teams.white,
            exitingCoringas: exitingCoringas,
            restCoringas: false,
            ratingOf: playerOverallOf,
          )
        : null;
    return _SplitPlan(
      entering: bench,
      nextNormalRed: teams.red,
      nextNormalWhite: teams.white,
      coringaPlan: coringaPlan,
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
  _EnteringPlan _planEntering(
    List<Map<String, dynamic>> leavers, {
    Random? random,
    List<Map<String, dynamic>> exitingCoringas = const [],
  }) {
    if (isDraftMode) {
      final fifo = EnteringPlayersCalculator.forExit(
        presentPlayers: presentPlayers,
        teamRed: teamRed,
        teamWhite: teamWhite,
        leavers: leavers,
      );
      return _EnteringPlan(
        fifo,
        originalLeavers: leavers,
        actualLeavers: leavers,
      );
    }

    final normalRed = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamRed, coringaEnabled: true)
        : teamRed;
    final normalWhite = _coringaEnabled
        ? CoringaCalculator.normalPlayers(teamWhite, coringaEnabled: true)
        : teamWhite;
    final leavingIds = leavers.map(_pid).toSet();
    final stayRed =
        normalRed.where((p) => !leavingIds.contains(_pid(p))).toList();
    final stayWhite =
        normalWhite.where((p) => !leavingIds.contains(_pid(p))).toList();
    final capRed = max(0, widget.totalPlayers - stayRed.length);
    final capWhite = max(0, widget.totalPlayers - stayWhite.length);
    final needed = capRed + capWhite;

    final inField = {
      for (final p in teamRed) _pid(p),
      for (final p in teamWhite) _pid(p),
      ..._activeGkIds,
    };
    final queue = presentPlayers
        .where((p) =>
            p['desistiu'] != true &&
            !inField.contains(_pid(p)) &&
            CoringaCalculator.isNormalPlayer(p, coringaEnabled: _coringaEnabled))
        .toList();

    // SH9: quando a fila não basta, entram todos da fila e quem acabou de sair
    // completa as vagas (priorizando menos jogos na linha; empate por sorteio).
    // SH11: coringa nunca entra na conta da SH9.
    final normalLeavers = _coringaEnabled
        ? CoringaCalculator.normalPlayers(leavers, coringaEnabled: true)
        : leavers;
    if (queue.length < needed) {
      final gameCounts = FinishedMatchInfo.countOutfieldGames(
        _finishedMatches,
        excludedByMatch: _subbedOutByMatch,
      );
      final returning = EnteringPlayersCalculator.pickReturning(
        candidates: normalLeavers,
        count: needed - queue.length,
        gameCounts: gameCounts,
        excludedIds: {
          for (final p in queue) _pid(p),
          ..._activeGkIds,
        },
        random: random,
      );
      final returningIds = returning.map(_pid).toSet();
      final actualLeavers =
          normalLeavers.where((p) => !returningIds.contains(_pid(p))).toList();
      final entering = [...queue, ...returning];
      FillEvaluation? evaluation;
      if (entering.isNotEmpty) {
        evaluation = TeamBalancer.evaluateFill(
          stayersA: stayRed.map(_balancePlayer).toList(),
          stayersB: stayWhite.map(_balancePlayer).toList(),
          entering: entering.map(_balancePlayer).toList(),
          capA: capRed,
          capB: capWhite,
        );
      }
      final nextTeams = _computeNextNormalTeams(stayRed, stayWhite, entering);
      final coringaPlan = _coringaEnabled
          ? planCoringaEndOfMatch(
              coringaEnabled: _coringaEnabled,
              pendingCoringaQueueDisable: _pendingCoringaQueueDisable,
              coringaMaxPerTeam: _coringaMaxPerTeam,
              presentPlayers: presentPlayers,
              nextTeamRed: nextTeams.red,
              nextTeamWhite: nextTeams.white,
              exitingCoringas: exitingCoringas,
              restCoringas: false,
              ratingOf: playerOverallOf,
            )
          : null;
      return _EnteringPlan(
        entering,
        originalLeavers: leavers,
        actualLeavers: actualLeavers,
        evaluation: evaluation,
        nextNormalRed: nextTeams.red,
        nextNormalWhite: nextTeams.white,
        coringaPlan: coringaPlan,
      );
    }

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
    final nextTeams = _computeNextNormalTeams(stayRed, stayWhite, entering);
    final coringaPlan = _coringaEnabled
        ? planCoringaEndOfMatch(
            coringaEnabled: _coringaEnabled,
            pendingCoringaQueueDisable: _pendingCoringaQueueDisable,
            coringaMaxPerTeam: _coringaMaxPerTeam,
            presentPlayers: presentPlayers,
            nextTeamRed: nextTeams.red,
            nextTeamWhite: nextTeams.white,
            exitingCoringas: exitingCoringas,
            restCoringas: false,
            ratingOf: playerOverallOf,
          )
        : null;
    return _EnteringPlan(
      entering,
      originalLeavers: leavers,
      actualLeavers: leavers,
      skippedIds: pick.skippedIds,
      evaluation: pick.evaluation,
      nextNormalRed: nextTeams.red,
      nextNormalWhite: nextTeams.white,
      coringaPlan: coringaPlan,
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

  /// Efetiva regras de fim de partida da SH11 recalculando [planCoringaEndOfMatch]
  /// sobre o `presentPlayers` já atualizado (quem saiu já no fim da fila e
  /// marcas `fila_pulado` já aplicadas). Como a ordem dos coringas e os times
  /// normais coincidem com a prévia, os coringas que entram permanecem idênticos.
  List<Map<String, dynamic>> _applyCoringaEndOfMatch({
    required List<Map<String, dynamic>> exitingCoringas,
    required bool restCoringas,
  }) {
    if (!_coringaEnabled) return const [];

    final plan = planCoringaEndOfMatch(
      coringaEnabled: _coringaEnabled,
      pendingCoringaQueueDisable: _pendingCoringaQueueDisable,
      coringaMaxPerTeam: _coringaMaxPerTeam,
      presentPlayers: presentPlayers,
      nextTeamRed: teamRed,
      nextTeamWhite: teamWhite,
      exitingCoringas: exitingCoringas,
      restCoringas: restCoringas,
      ratingOf: playerOverallOf,
    );

    presentPlayers = plan.updatedPresentPlayers;
    if (!plan.coringaEnabledAfter) {
      _pendingCoringaQueueDisable = false;
      _coringaConfig = _coringaConfig.copyWith(enabled: false);
      return const [];
    }

    teamRed.addAll(plan.toRed);
    teamWhite.addAll(plan.toWhite);
    return plan.entering;
  }

  void _splitWinner(
    List<Map<String, dynamic>> winners,
    List<Map<String, dynamic>> losers, {
    List<Map<String, dynamic>>? precomputedEntering,
    _SplitPlan? precomputedSplitPlan,
    bool restCoringas = false,
  }) {
    setState(() {
      final exitingCoringas = _coringaEnabled
          ? [
              ...CoringaCalculator.extractCoringasFromTeam(
                teamRed,
                coringaEnabled: true,
              ),
              ...CoringaCalculator.extractCoringasFromTeam(
                teamWhite,
                coringaEnabled: true,
              ),
            ]
          : const <Map<String, dynamic>>[];

      final normalWinners = _coringaEnabled
          ? CoringaCalculator.normalPlayers(winners, coringaEnabled: true)
          : winners;
      final normalLosers = _coringaEnabled
          ? CoringaCalculator.normalPlayers(losers, coringaEnabled: true)
          : losers;

      final List<Map<String, dynamic>> bench = precomputedSplitPlan?.entering ??
          (precomputedEntering != null
              ? List<Map<String, dynamic>>.from(precomputedEntering)
              : EnteringPlayersCalculator.forSplit(
                  presentPlayers: _coringaEnabled
                      ? CoringaCalculator.normalPlayers(
                          presentPlayers,
                          coringaEnabled: true,
                        )
                      : presentPlayers,
                  winners: normalWinners,
                  losers: normalLosers,
                  totalPlayers: widget.totalPlayers,
                  gameCounts: isDraftMode
                      ? null
                      : FinishedMatchInfo.countOutfieldGames(
                          _finishedMatches,
                          excludedByMatch: _subbedOutByMatch,
                        ),
                  excludedIds: _activeGkIds,
                ));

      // Só vão para o fim da fila (e para o aviso de saída) quem não voltou.
      final returningIds = bench.map(_pid).toSet();
      final actualLosers =
          normalLosers.where((p) => !returningIds.contains(_pid(p))).toList();
      for (var p in actualLosers) {
        int index = presentPlayers.indexWhere((e) => _pid(e) == _pid(p));
        if (index != -1) {
          var player = presentPlayers.removeAt(index);
          presentPlayers.add(player);
        }
      }

      if (precomputedSplitPlan != null) {
        teamRed = List<Map<String, dynamic>>.from(
          precomputedSplitPlan.nextNormalRed,
        );
        teamWhite = List<Map<String, dynamic>>.from(
          precomputedSplitPlan.nextNormalWhite,
        );
      } else {
        // Divide o time vencedor em duas metades EQUILIBRADAS por Overall
        // (antes era "primeiros pra um lado, últimos pro outro", sem olhar nota).
        final List<Map<String, dynamic>> half1 = [];
        final List<Map<String, dynamic>> half2 = [];
        if (normalWinners.length >= 2) {
          final winnersById = {for (final p in normalWinners) _pid(p): p};
          final split = TeamBalancer.suggest(
            normalWinners.map(_balancePlayer).toList(),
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
          half1.addAll(normalWinners);
        }

        teamRed = List.from(half1);
        teamWhite = List.from(half2);

        // Distribui o banco de forma balanceada (por Overall)
        _fillTeamsBalanced(bench);
      }

      // SH11: coringas saem e a fila deles define quem entra na próxima.
      final enteringCoringas = _applyCoringaEndOfMatch(
        exitingCoringas: exitingCoringas,
        restCoringas: restCoringas,
      );

      // Reseta sequências
      redWinStreak = 0;
      whiteWinStreak = 0;
      isMatchRunning = false;
      _hasMatchStarted = false;
      isOvertime = false;
      scoreRed = 0;
      scoreWhite = 0;
      matchEvents.clear();
      _secondsPlayedBeforePause = 0;
      _lastStartTime = null;
      _disbalanceWarned = false;

      _saveMatchState();
      _showLeaversPopup(
        [...actualLosers],
        [...bench, ...enteringCoringas],
      );
    });
  }

  void _showChooseWinnerForSplitDialog({bool restCoringas = false}) {
    showChooseWinnerForSplitDialog(
      context: context,
      leftStyle: _ls,
      rightStyle: _rs,
      onChooseLeft: () => _splitWinner(
        List.from(teamRed),
        List.from(teamWhite),
        restCoringas: restCoringas,
      ),
      onChooseRight: () => _splitWinner(
        List.from(teamWhite),
        List.from(teamRed),
        restCoringas: restCoringas,
      ),
    );
  }

  void _processMatchExit(
    List<Map<String, dynamic>> leavers, {
    _EnteringPlan? precomputedPlan,
    bool restCoringas = false,
  }) {
    setState(() {
      final exitingCoringas = _coringaEnabled
          ? [
              ...CoringaCalculator.extractCoringasFromTeam(
                teamRed,
                coringaEnabled: true,
              ),
              ...CoringaCalculator.extractCoringasFromTeam(
                teamWhite,
                coringaEnabled: true,
              ),
            ]
          : const <Map<String, dynamic>>[];

      final plan = precomputedPlan ?? _planEntering(leavers);
      final originalLeavers =
          plan.originalLeavers.isNotEmpty ? plan.originalLeavers : leavers;
      final actualLeavers = plan.actualLeavers;
      final List<Map<String, dynamic>> entering = plan.entering;

      bool redIsLeaving = teamRed.any(
        (p) => originalLeavers.any((l) => _pid(l) == _pid(p)),
      );
      bool whiteIsLeaving = teamWhite.any(
        (p) => originalLeavers.any((l) => _pid(l) == _pid(p)),
      );
      if (redIsLeaving) redWinStreak = 0;
      if (whiteIsLeaving) whiteWinStreak = 0;

      // Quem voltou não vai para o fim da fila; só quem saiu de vez.
      for (var p in actualLeavers) {
        int index = presentPlayers.indexWhere(
          (element) => _pid(element) == _pid(p),
        );
        if (index != -1) {
          var player = presentPlayers.removeAt(index);
          presentPlayers.add(player);
        }
      }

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

      // Remove quem saiu E remove todos os coringas (regra 5 SH11).
      final exitingCoringaIds = exitingCoringas.map(_pid).toSet();
      teamRed.removeWhere(
        (p) =>
            originalLeavers.any((l) => _pid(l) == _pid(p)) ||
            exitingCoringaIds.contains(_pid(p)),
      );
      teamWhite.removeWhere(
        (p) =>
            originalLeavers.any((l) => _pid(l) == _pid(p)) ||
            exitingCoringaIds.contains(_pid(p)),
      );

      // --- BALANCEAMENTO por OVERALL (apenas jogadores normais) ---
      if (plan.nextNormalRed != null && plan.nextNormalWhite != null) {
        teamRed = List<Map<String, dynamic>>.from(plan.nextNormalRed!);
        teamWhite = List<Map<String, dynamic>>.from(plan.nextNormalWhite!);
      } else if (isDraftMode) {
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

      // SH11: coringas saem e a fila deles define quem entra na próxima.
      final enteringCoringas = _applyCoringaEndOfMatch(
        exitingCoringas: exitingCoringas,
        restCoringas: restCoringas,
      );

      isMatchRunning = false;
      _hasMatchStarted = false;
      isOvertime = false;
      scoreRed = 0;
      scoreWhite = 0;
      matchEvents.clear();
      _secondsPlayedBeforePause = 0;
      _lastStartTime = null;
      _disbalanceWarned = false;

      _saveMatchState();
      _showLeaversPopup(
        actualLeavers,
        [...entering, ...enteringCoringas],
      );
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
  final List<Map<String, dynamic>> originalLeavers;
  final List<Map<String, dynamic>> actualLeavers;
  final List<String> skippedIds;
  final FillEvaluation? evaluation;
  final List<Map<String, dynamic>>? nextNormalRed;
  final List<Map<String, dynamic>>? nextNormalWhite;
  final CoringaEndOfMatchPlan? coringaPlan;

  const _EnteringPlan(
    this.entering, {
    this.originalLeavers = const [],
    this.actualLeavers = const [],
    this.skippedIds = const [],
    this.evaluation,
    this.nextNormalRed,
    this.nextNormalWhite,
    this.coringaPlan,
  });
}

/// Plano pré-calculado do "Dividir o Time Vencedor".
class _SplitPlan {
  final List<Map<String, dynamic>> entering;
  final List<Map<String, dynamic>> nextNormalRed;
  final List<Map<String, dynamic>> nextNormalWhite;
  final CoringaEndOfMatchPlan? coringaPlan;

  const _SplitPlan({
    required this.entering,
    required this.nextNormalRed,
    required this.nextNormalWhite,
    this.coringaPlan,
  });
}
