import 'package:flutter/foundation.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/models/milestone_update.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/season_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:app_do_fut/utils/dashboard_highlights.dart';
import 'package:app_do_fut/utils/group_milestones_calculator.dart';
import 'package:app_do_fut/utils/rating_calculator.dart';
import 'package:app_do_fut/utils/stats_calculator.dart';

enum DashboardStatus { idle, loading, ready, error }

/// Resultado pronto da aba "Início" (somente leitura).
class DashboardData {
  final String groupId;
  final String currentMonth;
  final String previousMonth;
  final List<PlayerMonthStat> currentTop;
  final List<PlayerMonthStat> previousTop;
  final int currentMatches;
  final int previousMatches;
  final PlayerMonthStat? currentScorer;
  final PlayerMonthStat? previousScorer;
  final PlayerMonthStat? currentAssister;
  final PlayerMonthStat? previousAssister;
  final LastSessionSummary? lastSession;

  /// Jogadores com o selo manual `monthly_highlight` verdadeiro.
  final List<PlayerModel> officialCraques;

  /// Mapa de jogador (formato do ranking) por id, para avatar com moldura.
  final Map<String, Map<String, dynamic>> playerMaps;

  /// Atualizações e conquistas históricas do grupo ordenadas do mais recente para o menos recente.
  final List<MilestoneUpdate> updates;

  /// Estatísticas gerais do grupo (cards de resumo).
  final GroupOverviewStats overview;

  const DashboardData({
    required this.groupId,
    required this.currentMonth,
    required this.previousMonth,
    required this.currentTop,
    required this.previousTop,
    required this.currentMatches,
    required this.previousMatches,
    required this.currentScorer,
    required this.previousScorer,
    required this.currentAssister,
    required this.previousAssister,
    required this.lastSession,
    required this.officialCraques,
    required this.playerMaps,
    required this.overview,
    this.updates = const [],
  });
}

/// Guarda, fora de qualquer State, o resultado da aba "Início". Calcula UMA
/// vez por grupo depois do snapshot carregar (não recalcula ao trocar de aba).
class DashboardStore {
  DashboardStore._();
  static final DashboardStore instance = DashboardStore._();

  final ValueNotifier<DashboardStatus> status =
      ValueNotifier<DashboardStatus>(DashboardStatus.idle);

  DashboardData? data;
  String? _groupId;
  Future<void>? _running;

  /// Calcula se ainda não há resultado deste grupo. [force] recalcula.
  Future<void> ensure(String groupId, {bool force = false}) {
    if (!force && _groupId == groupId && data != null) return Future.value();
    if (_running != null && _groupId == groupId) return _running!;
    _groupId = groupId;
    data = null;
    return _running = _run(groupId).whenComplete(() => _running = null);
  }

  /// Descarta o resultado em memória para forçar recálculo na próxima abertura
  /// (ex.: após importar um banco `.db` no app público).
  void invalidate() {
    data = null;
    _groupId = null;
    _running = null;
    status.value = DashboardStatus.idle;
  }

  @visibleForTesting
  void reset() => invalidate();

  Future<void> _run(String groupId) async {
    status.value = DashboardStatus.loading;
    try {
      // Espera a carga inicial do grupo (dedupe: reaproveita a que já roda).
      final online = await GroupBootstrap.instance.prefetch(groupId);
      final svc = AppServices.instance;

      // Em paralelo: histórico, peladas, jogadores e temporada atual (independentes).
      // Se o prefetch já voltou em modo offline, pula a temporada (sem cache).
      Future<SeasonModel?> loadSeason() async {
        if (!online) return null;
        try {
          return await svc.seasons.getCurrentSeason(groupId);
        } catch (_) {
          return null;
        }
      }

      final fetched = await Future.wait<dynamic>([
        getAllGroupMatches(groupId),
        svc.sessions.getSessionsByGroup(groupId),
        svc.players.getPlayersByGroup(groupId),
        loadSeason(),
      ]);

      final history = fetched[0] as List<dynamic>;
      final sessions = fetched[1] as List<SessionModel>;
      final players = fetched[2] as List<PlayerModel>;
      final currentSeason = fetched[3] as SeasonModel?;

      final cur = monthKeyOf(DateTime.now());
      final prev = previousMonthKey(cur);

      final milestones = computeGroupMilestones(
        allHistory: history,
        sessions: sessions,
        players: players,
        currentSeason: currentSeason,
      );

      final overview = computeGroupOverview(
        allHistory: history,
        sessions: sessions,
        players: players,
        currentSeason: currentSeason,
      );

      final result = DashboardData(
        groupId: groupId,
        currentMonth: cur,
        previousMonth: prev,
        currentTop: monthlyHighlight(history, sessions, cur),
        previousTop: monthlyHighlight(history, sessions, prev),
        currentMatches: matchesInMonth(history, sessions, cur),
        previousMatches: matchesInMonth(history, sessions, prev),
        currentScorer: topScorerOfMonth(history, sessions, cur),
        previousScorer: topScorerOfMonth(history, sessions, prev),
        currentAssister: topAssisterOfMonth(history, sessions, cur),
        previousAssister: topAssisterOfMonth(history, sessions, prev),
        lastSession: lastSessionSummary(history, sessions),
        officialCraques: players.where((p) => p.monthlyHighlight).toList(),
        playerMaps: {
          for (final p in players)
            p.id: GroupBootstrap.playerSnapshotMap(p, p.rating ?? kRatingBase),
        },
        overview: overview,
        updates: milestones,
      );
      // O grupo pode ter mudado durante o cálculo.
      if (_groupId != groupId) return;
      data = result;
      status.value = DashboardStatus.ready;
    } catch (e, st) {
      debugPrint('DashboardStore($groupId) falhou: $e\n$st');
      if (_groupId == groupId) status.value = DashboardStatus.error;
    }
  }
}
