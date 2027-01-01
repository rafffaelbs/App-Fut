import 'package:flutter/material.dart';

import '../app/app_services.dart';
import '../domain/repositories/action_logs_repository.dart';
import '../models/group_conflict_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/session_model.dart';
import '../services/admin_action_gate.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/action_log_formatter.dart';
import '../utils/duplicate_detector.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/subtle_entrance.dart';
import 'player_detail.dart';
import 'ranking_screen.dart';

/// Tela "Revisar conflitos" (SH6 2.2 + 2.4 — só admin, só app pessoal).
class ConflictsScreen extends StatefulWidget {
  const ConflictsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ConflictsScreen> createState() => _ConflictsScreenState();
}

class _ConflictsScreenState extends State<ConflictsScreen> {
  bool _loading = true;
  String? _error;

  List<GroupConflictModel> _conflicts = const [];
  final Map<String, MatchModel> _existingMatchesById = {};
  final Map<String, String> _playerNames = {};
  List<List<PlayerModel>> _duplicatePlayers = const [];
  List<List<SessionModel>> _duplicateSessions = const [];
  String? _myAdminName;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final repo = AppServices.instance.conflicts;
    if (repo == null) {
      setState(() => _loading = false);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final results = await Future.wait([
        repo.getConflicts(widget.groupId),
        AppServices.instance.players.getPlayersByGroup(widget.groupId),
        AppServices.instance.sessions.getSessionsByGroup(widget.groupId),
        AppServices.instance.matches.getMatchesByGroup(widget.groupId),
      ]);

      final conflicts = results[0] as List<GroupConflictModel>;
      final players = results[1] as List<PlayerModel>;
      final sessions = results[2] as List<SessionModel>;
      final matches = results[3] as List<MatchModel>;

      _playerNames
        ..clear()
        ..addEntries(players.map((p) => MapEntry(p.id, p.name)));
      _existingMatchesById
        ..clear()
        ..addEntries(matches.map((m) => MapEntry(m.id, m)));

      try {
        final me =
            await AppServices.instance.members.getMyMembership(widget.groupId);
        _myAdminName = me?.player?.name;
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        _conflicts = conflicts;
        _duplicatePlayers = DuplicateDetector.groupDuplicatePlayers(players);
        _duplicateSessions = DuplicateDetector.groupDuplicateSessions(sessions);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Sem internet ou não foi possível carregar os conflitos.';
        _loading = false;
      });
    }
  }

  Future<void> _decide(
    GroupConflictModel conflict,
    String decision,
    String label,
  ) async {
    final repo = AppServices.instance.conflicts;
    if (repo == null) return;

    final confirmed = await confirmAdminAction(
      context,
      motivo: '$label no conflito de partida',
    );
    if (!confirmed || !mounted) return;

    try {
      final claimed = await repo.claimDecision(
        conflictId: conflict.id,
        decision: decision,
        decidedByName: _myAdminName,
      );
      if (!claimed) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Outro admin já decidiu este conflito.'),
          ),
        );
        await _load();
        return;
      }

      try {
        if (decision == GroupConflictModel.statusKeepBoth) {
          await _saveConflictMatch(conflict);
        } else if (decision == GroupConflictModel.statusReplaced) {
          // Grava a nova e só depois apaga a antiga.
          await _saveConflictMatch(conflict);
          await AppServices.instance.matches.deleteMatch(conflict.existingId);
        }
      } catch (e) {
        await repo.revertToPending(conflict.id);
        rethrow;
      }

      await AppServices.instance.actionLogs.log(
        groupId: widget.groupId,
        action: ActionLogsRepository.actionConflictDecided,
        details: {
          'conflict_id': conflict.id,
          'decision': decision,
          'item_id': conflict.itemId,
          'existing_id': conflict.existingId,
        },
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Conflito resolvido: $label.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Não foi possível aplicar a decisão: $e')),
      );
    }
  }

  Future<void> _saveConflictMatch(GroupConflictModel conflict) async {
    final payload = conflict.payload;
    final match = payload['match'] is Map
        ? Map<String, dynamic>.from(payload['match'] as Map)
        : <String, dynamic>{};
    final lineups = payload['lineups'] is List
        ? (payload['lineups'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    final events = payload['events'] is List
        ? (payload['events'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];

    await AppServices.instance.matches.savePendingMatch(
      matchId: conflict.itemId,
      match: match,
      lineups: lineups,
      events: events,
      isRetry: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final pending = _conflicts.where((c) => c.isPending).toList();
    final resolved = _conflicts.where((c) => !c.isPending).toList();

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Revisar conflitos'),
          actions: [
            IconButton(
              tooltip: 'Atualizar',
              icon: const Icon(Icons.refresh),
              onPressed: _load,
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: 'Pendentes (${pending.length})'),
              Tab(text: 'Resolvidos (${resolved.length})'),
              Tab(
                text:
                    'Repetidos (${_duplicatePlayers.length + _duplicateSessions.length})',
              ),
            ],
          ),
        ),
        body: _loading
            ? const AppLoadingState(message: 'Carregando conflitos...')
            : _error != null
                ? AppErrorState(message: _error!, onRetry: _load)
                : TabBarView(
                    children: [
                      _buildConflictsList(pending, tokens, isPending: true),
                      _buildConflictsList(resolved, tokens, isPending: false),
                      _buildDuplicatesTab(tokens),
                    ],
                  ),
      ),
    );
  }

  Widget _buildConflictsList(
    List<GroupConflictModel> items,
    AppThemeTokens tokens, {
    required bool isPending,
  }) {
    if (items.isEmpty) {
      return AppEmptyState(
        icon: isPending ? Icons.check_circle_outline : Icons.history,
        title: isPending
            ? 'Nenhum conflito pendente'
            : 'Nenhum conflito resolvido',
        subtitle: isPending
            ? 'Quando duas partidas repetidas forem enviadas, elas aparecerão aqui.'
            : 'As decisões anteriores dos admins aparecerão aqui.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => SubtleEntrance(
        child: _buildConflictCard(
          items[index],
          tokens,
          isPending: isPending,
        ),
      ),
    );
  }

  Widget _buildConflictCard(
    GroupConflictModel conflict,
    AppThemeTokens tokens, {
    required bool isPending,
  }) {
    final existing = _existingMatchesById[conflict.existingId];
    final newMatchMap = conflict.payload['match'] is Map
        ? Map<String, dynamic>.from(conflict.payload['match'] as Map)
        : const <String, dynamic>{};
    final newScore =
        '${newMatchMap['score_red'] ?? '?'} x ${newMatchMap['score_white'] ?? '?'}';
    final newEventsCount = (conflict.payload['events'] is List)
        ? (conflict.payload['events'] as List).length
        : 0;
    final newLineupsCount = (conflict.payload['lineups'] is List)
        ? (conflict.payload['lineups'] as List).length
        : 0;

    final existingScore = existing != null
        ? '${existing.teamAScore} x ${existing.teamBScore}'
        : 'Não encontrada';

    final existingTime = existing?.startTime != null
        ? ActionLogFormatter.formatDateTime(existing!.startTime!.toLocal())
        : 'Sem horário';
    final existingRed = existing != null
        ? existing.lineups
            .where((l) => l.isTeamA)
            .map((l) => _playerNames[l.playerId] ?? 'Jogador')
            .join(', ')
        : '-';
    final existingWhite = existing != null
        ? existing.lineups
            .where((l) => !l.isTeamA)
            .map((l) => _playerNames[l.playerId] ?? 'Jogador')
            .join(', ')
        : '-';
    final existingEventsText = existing != null && existing.events.isNotEmpty
        ? existing.events
            .map((e) => '${_eventLabel(e.eventType)}: ${_playerNames[e.playerId] ?? 'Jogador'}')
            .join(' • ')
        : 'Sem lances';

    final newPlayedAt = newMatchMap['played_at'] != null
        ? DateTime.tryParse(newMatchMap['played_at'].toString())?.toLocal()
        : null;
    final newTime = newPlayedAt != null
        ? ActionLogFormatter.formatDateTime(newPlayedAt)
        : 'Sem horário';
    final rawNewLineups = conflict.payload['lineups'] is List
        ? (conflict.payload['lineups'] as List).whereType<Map>().toList()
        : const <Map>[];
    final newRed = rawNewLineups
        .where((l) => (l['team'] ?? '').toString().toLowerCase() == 'red')
        .map((l) => _playerNames[l['player_id']?.toString() ?? ''] ?? 'Jogador')
        .join(', ');
    final newWhite = rawNewLineups
        .where((l) => (l['team'] ?? '').toString().toLowerCase() != 'red')
        .map((l) => _playerNames[l['player_id']?.toString() ?? ''] ?? 'Jogador')
        .join(', ');
    final rawNewEvents = conflict.payload['events'] is List
        ? (conflict.payload['events'] as List).whereType<Map>().toList()
        : const <Map>[];
    final newEventsText = rawNewEvents.isNotEmpty
        ? rawNewEvents
            .map((e) =>
                '${_eventLabel(e['event_type']?.toString() ?? '')}: ${_playerNames[e['player_id']?.toString() ?? ''] ?? 'Jogador'}')
            .join(' • ')
        : 'Sem lances';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Enviada por ${conflict.uploadedByName ?? 'Admin'} em '
            '${ActionLogFormatter.formatDateTime(conflict.uploadedAt)}',
            style: TextStyle(fontSize: 12, color: tokens.textMuted),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _versionBox(
                  tokens,
                  title: 'Primeira (no servidor)',
                  score: existingScore,
                  details:
                      'Horário: $existingTime\n'
                      'Time A: ${existingRed.isEmpty ? '-' : existingRed}\n'
                      'Time B: ${existingWhite.isEmpty ? '-' : existingWhite}\n'
                      'Lances: $existingEventsText',
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _versionBox(
                  tokens,
                  title: 'Nova (esperando)',
                  score: newScore,
                  details:
                      'Horário: $newTime\n'
                      'Time A: ${newRed.isEmpty ? '-' : newRed}\n'
                      'Time B: ${newWhite.isEmpty ? '-' : newWhite}\n'
                      'Lances: $newEventsText ($newLineupsCount jog., $newEventsCount lances)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (isPending)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: () => _decide(
                    conflict,
                    GroupConflictModel.statusKeepFirst,
                    'Ficar só com a primeira',
                  ),
                  child: const Text('Ficar só com a primeira'),
                ),
                OutlinedButton(
                  onPressed: () => _decide(
                    conflict,
                    GroupConflictModel.statusKeepBoth,
                    'Manter as duas',
                  ),
                  child: const Text('Manter as duas'),
                ),
                FilledButton(
                  onPressed: () => _decide(
                    conflict,
                    GroupConflictModel.statusReplaced,
                    'Trocar pela nova',
                  ),
                  child: const Text('Trocar pela nova'),
                ),
              ],
            )
          else
            Text(
              'Decisão: ${_statusLabel(conflict.status)} '
              'por ${conflict.decidedByName ?? 'Admin'}'
              '${conflict.decidedAt != null ? ' em ${ActionLogFormatter.formatDateTime(conflict.decidedAt!)}' : ''}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: tokens.accentText,
              ),
            ),
        ],
      ),
    );
  }

  Widget _versionBox(
    AppThemeTokens tokens, {
    required String title,
    required String score,
    required String details,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: tokens.bg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontSize: 11, color: tokens.textMuted)),
          const SizedBox(height: 4),
          Text(
            score,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(details, style: TextStyle(fontSize: 11, color: tokens.textMuted)),
        ],
      ),
    );
  }

  Widget _buildDuplicatesTab(AppThemeTokens tokens) {
    if (_duplicatePlayers.isEmpty && _duplicateSessions.isEmpty) {
      return const AppEmptyState(
        icon: Icons.verified_outlined,
        title: 'Nenhum possível repetido',
        subtitle:
            'Jogadores com o mesmo nome ou peladas na mesma data aparecerão aqui.',
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_duplicatePlayers.isNotEmpty) ...[
          Text(
            'Jogadores com o mesmo nome',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final group in _duplicatePlayers)
            Card(
              child: Column(
                children: [
                  for (final p in group)
                    ListTile(
                      title: Text(p.name),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PlayerDetailScreen(
                            groupId: widget.groupId,
                            playerId: p.id,
                            initialPlayerName: p.name,
                            playerIcon: p.icon,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
        ],
        if (_duplicateSessions.isNotEmpty) ...[
          Text(
            'Peladas na mesma data',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          for (final group in _duplicateSessions)
            Card(
              child: Column(
                children: [
                  for (final s in group)
                    ListTile(
                      title: Text(s.title),
                      subtitle: Text(
                        '${s.sessionDate.day.toString().padLeft(2, '0')}/${s.sessionDate.month.toString().padLeft(2, '0')}/${s.sessionDate.year}',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RankingScreen(
                            groupId: widget.groupId,
                            tournamentId: s.id,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  String _eventLabel(String type) {
    switch (type) {
      case 'goal':
        return 'Gol';
      case 'own_goal':
        return 'Gol contra';
      case 'yellow_card':
        return 'Amarelo';
      case 'red_card':
        return 'Vermelho';
      default:
        return type;
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case GroupConflictModel.statusKeepFirst:
        return 'Ficar só com a primeira';
      case GroupConflictModel.statusKeepBoth:
        return 'Manter as duas';
      case GroupConflictModel.statusReplaced:
        return 'Trocar pela nova';
      default:
        return status;
    }
  }
}
