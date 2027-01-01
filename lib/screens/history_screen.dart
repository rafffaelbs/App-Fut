import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:app_do_fut/screens/edit_match_screen.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/services/match_outbox.dart';
import '../services/admin_action_gate.dart';
import '../services/troca_store.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../utils/history_match_view.dart';
import '../utils/share_helper.dart';
import '../widgets/history/history_widgets.dart';
import '../widgets/shared/app_confirm_dialog.dart';
import '../widgets/shared/app_page_header.dart';
import '../widgets/shared/app_state_views.dart';

class HistoryScreen extends StatefulWidget {
  final String tournamentId;
  final String groupId;

  const HistoryScreen({
    super.key,
    required this.tournamentId,
    required this.groupId,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> history = [];
  bool isLoading = true;
  String? errorMessage;
  bool _showingCachedData = false;
  bool _isAdmin = false;
  int _loadGeneration = 0;

  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(_isAdmin);

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    bool isAdmin = false;
    try {
      isAdmin = await AppServices.instance.permissions.isAdmin(widget.groupId);
    } catch (_) {
      isAdmin = false;
    }
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
      });
    }
  }

  final Map<String, String> _idToName = {};
  final Map<String, PlayerModel> _playersById = {};
  Map<String, List<TrocaRecord>> _trocasByMatch = {};
  List<HistoryMatch> _views = []; // cronológica: Jogo 1 primeiro
  bool _newestFirst = true;

  /// Converts MatchModel into the dynamic map the UI already consumes.
  Map<String, dynamic> _toLegacyMatch(dynamic match) {
    final redPlayers = match.lineups
        .where((e) => e.isRed || e.isTeamA || e.team.toLowerCase() == 'red')
        .map((e) => {
              'name': _idToName[e.playerId] ?? e.player?.name ?? e.player?.name ?? e.playerId,
              'id': e.playerId
            })
        .toList();
    final whitePlayers = match.lineups
        .where((e) => e.isWhite || e.isTeamB || e.team.toLowerCase() == 'white')
        .map((e) => {
              'name': _idToName[e.playerId] ?? e.player?.name ?? e.player?.name ?? e.playerId,
              'id': e.playerId
            })
        .toList();

    final events = match.events.map<Map<String, dynamic>>((ev) {
      final playerName = _idToName[ev.playerId] ?? ev.player?.name ?? ev.player?.name ?? ev.playerId;
      final assistName = ev.assistPlayerId != null
          ? (_idToName[ev.assistPlayerId!] ?? ev.assistPlayer?.name ?? ev.assistPlayer?.name)
          : null;

      return {
        'type': ev.eventType,
        'playerId': ev.playerId,
        'player': playerName,
        'assistId': ev.assistPlayerId,
        'assist': assistName,
        'team': ev.team ?? 'red',
        'time': ev.minute ?? ev.timestamp ?? '',
      };
    }).toList();

    String durationMin;
    if (match.resolvedDurationSeconds != null) {
      final secs = match.resolvedDurationSeconds!;
      durationMin = '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    } else if (match.matchDuration != null && match.matchDuration!.isNotEmpty) {
      durationMin = match.matchDuration!;
    } else {
      durationMin = '—';
    }

    return {
      'id': match.id,
      'session_id': match.sessionId,
      'start_time': match.startTime?.toIso8601String(),
      'end_time': match.endTime?.toIso8601String(),
      'date': match.timestamp.toIso8601String(),
      'scoreRed': match.scoreRed,
      'scoreWhite': match.scoreWhite,
      'match_duration': durationMin,
      'players': {'red': redPlayers, 'white': whitePlayers},
      'events': events,
    };
  }

  void _applyMatches(
    List<MatchModel> matchList,
    String defaultDuration, {
    SharedPreferences? prefs,
  }) {
    final List<dynamic> mapped = matchList.map(_toLegacyMatch).toList();

    for (final match in mapped) {
      if (match['match_duration'] == '—' || match['match_duration'] == null) {
        match['match_duration'] = defaultDuration;
      }
    }

    mapped.sort((a, b) {
      final dateA = DateTime.parse(a['date'] ?? '1970-01-01');
      final dateB = DateTime.parse(b['date'] ?? '1970-01-01');
      return dateB.compareTo(dateA);
    });

    final views = HistoryViewBuilder.build(
      matchList,
      _playersById,
      defaultDuration: defaultDuration,
    );

    final mergedTrocas = <String, List<TrocaRecord>>{};
    final localByMatch = prefs != null
        ? TrocaStore.readAllForMatches(prefs, matchList.map((m) => m.id))
        : const <String, List<TrocaRecord>>{};
    for (final m in matchList) {
      final local = localByMatch[m.id];
      if (local != null && local.isNotEmpty) {
        mergedTrocas[m.id] = local;
      } else {
        final fromExtras = m.extraSubstitutions;
        if (fromExtras.isNotEmpty) {
          mergedTrocas[m.id] = fromExtras;
        }
      }
    }
    _trocasByMatch = mergedTrocas;

    history = mapped;
    _views = views;
  }

  Future<void> _loadHistory() async {
    final generation = ++_loadGeneration;
    final hadExistingData = history.isNotEmpty;
    if (!hadExistingData) {
      setState(() {
        isLoading = true;
        errorMessage = null;
      });
    }

    String defaultDuration = '08:00';
    bool hasCache = hadExistingData;
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {}

    // 1. Mostra o cache local na hora (sem esperar a rede).
    try {
      if (widget.groupId.isNotEmpty) {
        final cachedPlayers = await AppServices.instance.players
            .getCachedPlayersByGroup(widget.groupId);
        if (cachedPlayers != null) {
          for (final p in cachedPlayers) {
            _idToName[p.id] = p.displayName;
            _playersById[p.id] = p;
          }
        }
      }

      final cachedSession = await AppServices.instance.sessions
          .getCachedSession(widget.tournamentId);
      if (cachedSession?.durationMinutes != null) {
        defaultDuration =
            '${cachedSession!.durationMinutes.toString().padLeft(2, '0')}:00';
      }

      final cachedMatches = await AppServices.instance.matches
          .getCachedMatchesBySession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;

      if (cachedMatches != null) {
        hasCache = true;
        setState(() {
          _applyMatches(cachedMatches, defaultDuration, prefs: prefs);
          isLoading = false;
          errorMessage = null;
        });
      }
    } catch (e) {
      debugPrint('Error loading cached history: $e');
    }

    // 2. Atualiza em segundo plano (rede / banco local / snapshot).
    try {
      if (widget.groupId.isNotEmpty) {
        try {
          final groupPlayers = await AppServices.instance.players
              .getPlayersByGroup(widget.groupId);
          if (generation != _loadGeneration || !mounted) return;
          for (final p in groupPlayers) {
            _idToName[p.id] = p.displayName;
            _playersById[p.id] = p;
          }
        } catch (e) {
          debugPrint('Error refreshing players for history: $e');
        }
      }

      // Default duration: comes from the session itself (duration_minutes), no longer
      // de uma chave solta em SharedPreferences.
      try {
        final session = await AppServices.instance.sessions
            .getSessionById(widget.tournamentId);
        if (generation != _loadGeneration || !mounted) return;
        if (session?.durationMinutes != null) {
          defaultDuration =
              '${session!.durationMinutes.toString().padLeft(2, '0')}:00';
        }
      } catch (e) {
        debugPrint('Error refreshing session for history: $e');
      }

      final matchList = await AppServices.instance.matches
          .getMatchesBySession(widget.tournamentId);
      if (generation != _loadGeneration || !mounted) return;

      final fromCache = AppServices.instance.matches.lastLoadFromCache;
      setState(() {
        _applyMatches(matchList, defaultDuration, prefs: prefs);
        isLoading = false;
        errorMessage = null;
        _showingCachedData = fromCache;
      });
    } catch (e) {
      debugPrint('Error loading history: $e');
      if (generation != _loadGeneration || !mounted) return;
      if (hasCache) {
        setState(() {
          isLoading = false;
          errorMessage = null;
          _showingCachedData = true;
        });
      } else {
        setState(() {
          isLoading = false;
          _showingCachedData = false;
          errorMessage =
              'Não foi possível carregar o histórico. Verifique sua conexão.';
        });
      }
    }
  }


  Future<void> _exportHistory() async {
    if (kIsWeb) return;
    if (history.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Nada para exportar!")));
      return;
    }

    try {
      String jsonString = const JsonEncoder.withIndent('  ').convert(history);
      await exportHistoryJson(jsonString);
    } catch (e) {
      debugPrint("Erro ao exportar: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Erro ao criar arquivo de exportação.")),
      );
    }
  }

  Future<void> _clearHistory() async {
    if (!_canAdminister) return;
    setState(() => isLoading = true);
    final outbox = AppServices.instance.outbox;
    final guard = outbox is MatchOutboxDeletionGuard
        ? outbox as MatchOutboxDeletionGuard
        : null;
    try {
      // Deletes each match individually to ensure the repository cascades
      // the deletion to the associated events, lineups, and rating history.
      final matchesToDelete = List<Map<String, dynamic>>.from(history);
      for (final match in matchesToDelete) {
        if (match['id'] != null) {
          final matchId = match['id'].toString();
          await guard?.beginDeleteMatch(matchId);
          try {
            await AppServices.instance.matches.deleteMatch(matchId);
            await outbox.removeByMatchId(matchId);
            await AppServices.instance.matchHistory
                .removeFromSession(widget.tournamentId, matchId);
            await TrocaStore.deleteForMatch(matchId);
          } catch (_) {
            guard?.cancelDeleteMatch(matchId);
            rethrow;
          }
        }
      }
      await _loadHistory();
    } catch (e) {
      debugPrint('Error clearing history: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao limpar histórico: ${e.toString()}')),
        );
      }
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _promptPasswordForEdit(HistoryMatch match) async {
    if (!_canAdminister) return;
    final confirmed = await confirmAdminAction(context, motivo: 'editar partida');
    if (!confirmed || !mounted) return;

    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EditMatchScreen(
          tournamentId: widget.tournamentId,
          groupId: widget.groupId,
          match: match,
        ),
      ),
    );

    if (result == true) {
      _loadHistory();
    }
  }

  Future<void> _promptDeleteMatch(HistoryMatch match) async {
    if (!_canAdminister) return;
    final confirmed = await confirmAdminAction(
      context,
      motivo: 'apagar partida',
    );
    if (!confirmed || !mounted) return;

    final ok = await showAppConfirmDialog(
      context,
      title: 'Apagar partida?',
      message:
          'A partida ${match.scoreRed} x ${match.scoreWhite} será apagada permanentemente do histórico, do ranking e das estatísticas.',
      confirmLabel: 'Apagar partida',
      cancelLabel: 'Cancelar',
      destructive: true,
    );
    if (!ok || !mounted) return;

    await _deleteSingleMatch(match);
  }

  Future<void> _deleteSingleMatch(HistoryMatch match) async {
    if (!_canAdminister) return;
    setState(() => isLoading = true);
    final outbox = AppServices.instance.outbox;
    final guard = outbox is MatchOutboxDeletionGuard
        ? outbox as MatchOutboxDeletionGuard
        : null;
    await guard?.beginDeleteMatch(match.id);
    try {
      await AppServices.instance.matches.deleteMatch(match.id);
      await outbox.removeByMatchId(match.id);
      await AppServices.instance.matchHistory
          .removeFromSession(widget.tournamentId, match.id);
      await TrocaStore.deleteForMatch(match.id);
      history.removeWhere((m) => m['id']?.toString() == match.id);
      _views.removeWhere((v) => v.id == match.id);
      await _loadHistory();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Partida apagada.')),
        );
      }
    } catch (e) {
      guard?.cancelDeleteMatch(match.id);
      debugPrint('Error deleting match: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao apagar partida: ${e.toString()}')),
        );
        setState(() => isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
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
                title: 'Histórico',
                leading: Navigator.of(context).canPop()
                    ? IconButton(
                        icon: Icon(Icons.arrow_back, color: tokens.headerText),
                        onPressed: () => Navigator.of(context).pop(),
                      )
                    : null,
                actions: [
                  if (_views.length > 1)
                    IconButton(
                      icon: Icon(
                        Icons.swap_vert,
                        color: tokens.headerText,
                      ),
                      tooltip: _newestFirst
                          ? 'Mais recentes primeiro'
                          : 'Primeiro jogo primeiro',
                      onPressed: () =>
                          setState(() => _newestFirst = !_newestFirst),
                    ),
                  if (!kIsWeb)
                    IconButton(
                      icon: Icon(Icons.share, color: tokens.headerText),
                      onPressed: _exportHistory,
                      tooltip: "Exportar",
                    ),
                  if (_canAdminister)
                    PopupMenuButton<String>(
                      icon: Icon(Icons.more_vert, color: tokens.headerText),
                      tooltip: 'Mais opções',
                      color: tokens.surface,
                      onSelected: (value) async {
                        if (value != 'clear') return;
                        final confirmed = await confirmAdminAction(
                          context,
                          motivo: 'limpar todo o histórico',
                        );
                        if (!confirmed || !context.mounted) return;
                        final ok = await showAppConfirmDialog(
                          context,
                          title: 'Limpar Tudo?',
                          message:
                              'Todas as partidas registradas serão apagadas permanentemente.',
                          confirmLabel: 'Limpar',
                          cancelLabel: 'Cancelar',
                          destructive: true,
                        );
                        if (ok && mounted) _clearHistory();
                      },
                      itemBuilder: (ctx) => [
                        PopupMenuItem<String>(
                          value: 'clear',
                          child: Row(
                            children: [
                              Icon(Icons.delete_forever,
                                  color: tokens.error, size: 20),
                              const SizedBox(width: 10),
                              Text(
                                'Limpar histórico',
                                style: TextStyle(
                                  color: tokens.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                ],
              ),
              Expanded(
                child: isLoading
                    ? const AppLoadingState()
                    : errorMessage != null
                        ? AppErrorState(
                            message: errorMessage!,
                            onRetry: _loadHistory,
                            retryLabel: 'Tentar novamente',
                          )
                        : Column(
                            children: [
                              if (_showingCachedData) _buildOfflineNotice(),
                              Expanded(
                                child: history.isEmpty
                                    ? const AppEmptyState(
                                        icon: Icons.sports_soccer_outlined,
                                        title: 'Sem partidas.',
                                      )
                                    : _buildList(),
                              ),
                            ],
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOfflineNotice() {
    final tokens = context.appTokens;
    return Container(
      width: double.infinity,
      color: tokens.surfaceAlt,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.cloud_off, color: tokens.textMuted, size: 14),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              'Sem conexão. Mostrando dados salvos.',
              style: TextStyle(color: tokens.textMuted, fontSize: 12),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildList() {
    final tokens = context.appTokens;
    final views = _newestFirst ? _views.reversed.toList() : _views;
    final summary = HistoryViewBuilder.summarize(_views);
    return RefreshIndicator(
      onRefresh: _loadHistory,
      color: tokens.accent,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            itemCount: views.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) return HistorySummaryCard(summary: summary);
              final v = views[index - 1];
              final legacyIndex = history.indexWhere((m) => m['id'] == v.id);
              return HistoryMatchCard(
                match: v,
                substitutions: _trocasByMatch[v.id] ?? const [],
                playersById: _playersById,
                showAdminActions: _canAdminister,
                onEdit: () => _promptPasswordForEdit(v),
                onDelete: () => _promptDeleteMatch(v),
                onLongPress: !_canAdminister || legacyIndex < 0
                    ? null
                    : () => _showDebugInfo(history[legacyIndex]),
              );
            },
          ),
        ),
      ),
    );
  }

  void _showDebugInfo(Map<String, dynamic> match) {
    if (!_canAdminister) return;
    final tokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
      ),
      builder: (ctx) {
        final t = ctx.appTokens;
        final rows = <_DebugRow>[
          _DebugRow('match_id', match['id']?.toString() ?? '—'),
          _DebugRow('session_id', match['session_id']?.toString() ?? '—'),
          _DebugRow('start_time', match['start_time']?.toString() ?? '—'),
          _DebugRow('end_time', match['end_time']?.toString() ?? '—'),
          _DebugRow('date', match['date']?.toString() ?? '—'),
          _DebugRow('duration', match['match_duration']?.toString() ?? '—'),
          _DebugRow('score', '${match['scoreRed']} x ${match['scoreWhite']}'),
        ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: t.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Debug Info',
                style: TextStyle(
                    color: t.textMuted, fontSize: 11, letterSpacing: 1.2),
              ),
              const SizedBox(height: 10),
              ...rows.map((r) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 90,
                          child: Text(r.label,
                              style: TextStyle(
                                  color: t.textMuted,
                                  fontSize: 11,
                                  fontFamily: 'monospace')),
                        ),
                        Expanded(
                          child: SelectableText(r.value,
                              style: TextStyle(
                                  color: t.textPrimary,
                                  fontSize: 11,
                                  fontFamily: 'monospace')),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }
}

class _DebugRow {
  final String label;
  final String value;
  const _DebugRow(this.label, this.value);
}
