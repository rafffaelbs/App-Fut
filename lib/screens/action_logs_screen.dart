import 'package:flutter/material.dart';

import '../app/app_services.dart';
import '../models/action_log_entry.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/action_log_formatter.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/subtle_entrance.dart';

/// Tela "Registro de ações" (SH7 — só admin, só app pessoal com `hasAuditLog`).
///
/// Mostra o histórico de ações administrativas do grupo do mais novo para o mais
/// antigo, com filtros por admin e por tipo e paginação de 50 em 50.
class ActionLogsScreen extends StatefulWidget {
  const ActionLogsScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ActionLogsScreen> createState() => _ActionLogsScreenState();
}

class _ActionLogsScreenState extends State<ActionLogsScreen> {
  static const int _pageSize = 50;

  final List<ActionLogEntry> _entries = [];
  final Map<String, String> _playerNamesById = {};
  final Map<String, String> _memberNamesByUserId = {};
  final List<({String userId, String name})> _admins = [];

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;
  String? _error;

  String? _selectedActorId;
  String? _selectedAction;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _loading = true;
      _error = null;
      _entries.clear();
      _hasMore = true;
    });

    try {
      await _loadMetadata();
      final page = await AppServices.instance.actionLogs.getLogs(
        widget.groupId,
        limit: _pageSize,
        offset: 0,
        actorId: _selectedActorId,
        action: _selectedAction,
      );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page);
        _hasMore = page.length == _pageSize;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Sem internet ou não foi possível carregar o registro.';
        _loading = false;
      });
    }
  }

  Future<void> _loadMetadata() async {
    if (_playerNamesById.isNotEmpty || _memberNamesByUserId.isNotEmpty) return;
    try {
      final players =
          await AppServices.instance.players.getPlayersByGroup(widget.groupId);
      for (final p in players) {
        _playerNamesById[p.id] = p.name;
      }
    } catch (_) {}

    try {
      final members =
          await AppServices.instance.members.getMembers(widget.groupId);
      final seenAdmins = <String>{};
      for (final m in members) {
        final uid = m.player?.creatorId;
        final name = m.player?.name ?? _playerNamesById[m.playerId];
        if (uid != null && uid.isNotEmpty && name != null && name.isNotEmpty) {
          _memberNamesByUserId[uid] = name;
          if (m.isAdmin && seenAdmins.add(uid)) {
            _admins.add((userId: uid, name: name));
          }
        }
      }
    } catch (_) {}
  }

  Future<void> _loadMore() async {
    if (_loadingMore || !_hasMore) return;
    setState(() => _loadingMore = true);
    try {
      final page = await AppServices.instance.actionLogs.getLogs(
        widget.groupId,
        limit: _pageSize,
        offset: _entries.length,
        actorId: _selectedActorId,
        action: _selectedAction,
      );
      if (!mounted) return;
      setState(() {
        _entries.addAll(page);
        _hasMore = page.length == _pageSize;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Não foi possível carregar mais registros.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Registro de ações'),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _loadInitial,
          ),
        ],
      ),
      body: Column(
        children: [
          _buildFilters(tokens),
          Expanded(child: _buildBody(tokens)),
        ],
      ),
    );
  }

  Widget _buildFilters(AppThemeTokens tokens) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: DropdownButtonFormField<String?>(
              value: _selectedActorId,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Admin',
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos'),
                ),
                for (final a in _admins)
                  DropdownMenuItem<String?>(
                    value: a.userId,
                    child: Text(a.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                setState(() => _selectedActorId = value);
                _loadInitial();
              },
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DropdownButtonFormField<String?>(
              value: _selectedAction,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Tipo',
                isDense: true,
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Todos'),
                ),
                for (final entry in ActionLogFormatter.actionLabels.entries)
                  DropdownMenuItem<String?>(
                    value: entry.key,
                    child: Text(entry.value, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: (value) {
                setState(() => _selectedAction = value);
                _loadInitial();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AppThemeTokens tokens) {
    if (_loading) {
      return const AppLoadingState(message: 'Carregando registro...');
    }
    if (_error != null) {
      return AppErrorState(
        message: _error!,
        onRetry: _loadInitial,
      );
    }
    if (_entries.isEmpty) {
      return const AppEmptyState(
        icon: Icons.history,
        title: 'Nenhuma ação registrada',
        subtitle: 'As alterações feitas pelos admins aparecerão aqui.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadInitial,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _entries.length + (_hasMore ? 1 : 0),
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          if (index == _entries.length) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Center(
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : OutlinedButton(
                        onPressed: _loadMore,
                        child: const Text('Carregar mais'),
                      ),
              ),
            );
          }

          final entry = _entries[index];
          final message = ActionLogFormatter.formatMessage(
            entry,
            playerNamesById: _playerNamesById,
            memberNamesByUserId: _memberNamesByUserId,
          );
          final when = ActionLogFormatter.formatDateTime(entry.createdAt);

          return SubtleEntrance(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(color: tokens.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    when,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      fontSize: 12,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
