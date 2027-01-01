import 'dart:async';

import 'package:flutter/material.dart';

import '../app/app_services.dart';
import '../domain/services/live_queue_service.dart';
import '../models/team_style.dart';
import '../services/avatar_style_manager.dart';
import '../services/team_style_manager.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/ranking_player_bits.dart';
import '../widgets/shared/team_kit_icon.dart';

/// Tela somente leitura "Fila de agora" (app pessoal e site).
///
/// Mostra os times em campo (com goleiros), a fila normal na ordem, a fila de
/// coringas, quem está descansando e o horário da última atualização.
/// Atualiza ao abrir, ao puxar para baixo e automaticamente em silêncio
/// (30 s no app pessoal, 60 s no site) enquanto a tela estiver visível.
class LiveQueueScreen extends StatefulWidget {
  final String groupId;

  /// Intervalo opcional de atualização automática (usado em testes).
  final Duration? refreshInterval;

  const LiveQueueScreen({
    super.key,
    required this.groupId,
    this.refreshInterval,
  });

  @override
  State<LiveQueueScreen> createState() => _LiveQueueScreenState();
}

class _LiveQueueScreenState extends State<LiveQueueScreen>
    with WidgetsBindingObserver {
  LiveQueueSnapshot? _snapshot;
  bool _isLoading = true;
  bool _isFetching = false;
  bool _isAppVisible = true;
  String? _friendlyError;
  Timer? _autoRefreshTimer;

  TeamStyle _leftStyle = TeamStyle.defaultLeft;
  TeamStyle _rightStyle = TeamStyle.defaultRight;

  Duration get _effectiveInterval =>
      widget.refreshInterval ??
      (AppServices.instance.features.isReadOnly
          ? const Duration(seconds: 60)
          : const Duration(seconds: 30));

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadTeamStyles();
    _load();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final visible = state == AppLifecycleState.resumed;
    if (visible == _isAppVisible) return;
    _isAppVisible = visible;
    if (visible) {
      _startAutoRefresh();
    } else {
      _stopAutoRefresh();
    }
  }

  void _startAutoRefresh() {
    _stopAutoRefresh();
    if (!_isAppVisible || _effectiveInterval <= Duration.zero) return;
    _autoRefreshTimer = Timer.periodic(_effectiveInterval, (_) {
      if (!mounted || !_isAppVisible) return;
      final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
      if (!isCurrentRoute) return;
      _load(silent: true);
    });
  }

  void _stopAutoRefresh() {
    _autoRefreshTimer?.cancel();
    _autoRefreshTimer = null;
  }

  Future<void> _loadTeamStyles() async {
    try {
      await TeamStyleManager.instance.load();
      if (!mounted) return;
      setState(() {
        _leftStyle = TeamStyleManager.instance.left;
        _rightStyle = TeamStyleManager.instance.right;
      });
    } catch (_) {}
  }

  Future<void> _load({bool silent = false}) async {
    if (_isFetching) return;
    final service = AppServices.instance.liveQueue;
    if (service == null) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _snapshot = null;
          _friendlyError = null;
        });
      }
      return;
    }

    _isFetching = true;
    if (!silent && _snapshot == null && mounted) {
      setState(() {
        _isLoading = true;
        _friendlyError = null;
      });
    }

    try {
      final result = await service.fetchLiveQueue(widget.groupId);
      if (!mounted) return;
      setState(() {
        _snapshot = result;
        _isLoading = false;
        _friendlyError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        // Se já havia dados na tela, mantém últimos dados e horário sem erro.
        if (_snapshot == null) {
          _friendlyError =
              'Não foi possível carregar a fila agora. Verifique sua conexão e puxe para tentar novamente.';
        }
      });
    } finally {
      _isFetching = false;
    }
  }

  String _formatHourMinute(DateTime? dt) {
    if (dt == null) return '--:--';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg,
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          tokens.formatTitle('Fila de agora'),
          style: tokens.displayStyle(
            fontSize: 20,
            color: tokens.headerText,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Atualizar',
            icon: const Icon(Icons.refresh),
            onPressed: _load,
          ),
        ],
      ),
      body: RefreshIndicator(
        color: tokens.accent,
        backgroundColor: tokens.surface,
        onRefresh: _load,
        child: _buildBody(tokens),
      ),
    );
  }

  Widget _buildBody(AppThemeTokens tokens) {
    if (_isLoading && _snapshot == null) {
      return const AppLoadingState(message: 'Carregando fila...');
    }

    if (_friendlyError != null && _snapshot == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: 420,
            child: AppErrorState(
              message: _friendlyError!,
              onRetry: _load,
            ),
          ),
        ],
      );
    }

    final snap = _snapshot;
    if (snap == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: const [
          SizedBox(
            height: 420,
            child: AppEmptyState(
              icon: Icons.groups_outlined,
              title: 'Nenhuma pelada em andamento',
              subtitle:
                  'Quando alguém montar os times e a fila na pelada de hoje, ela aparece aqui. Puxe para baixo para atualizar.',
            ),
          ),
        ],
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        _buildHeaderCard(tokens, snap),
        const SizedBox(height: 16),
        _buildTeamsSection(tokens, snap),
        const SizedBox(height: 16),
        _buildQueueSection(
          tokens: tokens,
          title: 'Fila normal (${snap.normalQueue.length})',
          icon: Icons.format_list_numbered,
          players: snap.normalQueue,
          emptyText: 'Ninguém aguardando na fila normal.',
          numbered: true,
        ),
        if (snap.coringaEnabled) ...[
          const SizedBox(height: 16),
          _buildQueueSection(
            tokens: tokens,
            title: 'Fila de coringas (${snap.coringaQueue.length})',
            icon: Icons.auto_awesome,
            players: snap.coringaQueue,
            emptyText: 'Nenhum coringa aguardando na fila.',
            numbered: true,
            badgeLabel: 'Coringa',
            badgeColor: tokens.warning,
          ),
        ],
        if (snap.restingCoringas.isNotEmpty) ...[
          const SizedBox(height: 16),
          _buildQueueSection(
            tokens: tokens,
            title: 'Descansando (${snap.restingCoringas.length})',
            icon: Icons.hotel_outlined,
            players: snap.restingCoringas,
            emptyText: '',
            numbered: false,
            badgeLabel: 'Descanso',
            badgeColor: tokens.textMuted,
          ),
        ],
      ],
    );
  }

  Widget _buildHeaderCard(AppThemeTokens tokens, LiveQueueSnapshot snap) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: BorderRadius.circular(tokens.chipRadius),
            ),
            child: Icon(Icons.sports_soccer, color: tokens.accentText, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  snap.sessionTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Atualizado às ${_formatHourMinute(snap.updatedAt)} · Atualiza a cada ${_effectiveInterval.inSeconds}s',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamsSection(AppThemeTokens tokens, LiveQueueSnapshot snap) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _buildTeamCard(
            tokens: tokens,
            style: _leftStyle,
            players: snap.teamRed,
            gk: snap.gkRed,
            coringaIds: snap.coringaIds,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTeamCard(
            tokens: tokens,
            style: _rightStyle,
            players: snap.teamWhite,
            gk: snap.gkWhite,
            coringaIds: snap.coringaIds,
          ),
        ),
      ],
    );
  }

  Widget _buildTeamCard({
    required AppThemeTokens tokens,
    required TeamStyle style,
    required List<LiveQueuePlayer> players,
    required LiveQueuePlayer? gk,
    required Set<String> coringaIds,
  }) {
    final allInTeam = <LiveQueuePlayer>[
      ?gk,
      for (final p in players)
        if (gk == null || p.id != gk.id) p,
    ];

    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              TeamKitIcon(style: style, size: 18),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  style.shortLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${allInTeam.length}',
                style: tokens.numberStyle(
                  fontSize: 13,
                  color: tokens.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Divider(color: tokens.border, height: 16),
          if (allInTeam.isEmpty)
            Text(
              'Time vazio',
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textMuted,
                fontSize: 12,
              ),
            )
          else
            for (final p in allInTeam)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    RankAvatar(
                      player: {'name': p.name, 'icon': p.icon},
                      size: 22,
                      ratingStyle: AvatarRatingStyle.off,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        p.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontSize: 12,
                          fontWeight: (gk != null && p.id == gk.id)
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (gk != null && p.id == gk.id)
                      _smallBadge(tokens, 'GK', tokens.accentText),
                    if (coringaIds.contains(p.id))
                      _smallBadge(tokens, 'C', tokens.warning),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _buildQueueSection({
    required AppThemeTokens tokens,
    required String title,
    required IconData icon,
    required List<LiveQueuePlayer> players,
    required String emptyText,
    required bool numbered,
    String? badgeLabel,
    Color? badgeColor,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: tokens.accentText),
              const SizedBox(width: 6),
              Text(
                title,
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Divider(color: tokens.border, height: 18),
          if (players.isEmpty)
            Text(
              emptyText,
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textMuted,
                fontSize: 13,
              ),
            )
          else
            for (int i = 0; i < players.length; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == players.length - 1 ? 0 : 8),
                child: Row(
                  children: [
                    if (numbered) ...[
                      SizedBox(
                        width: 26,
                        child: Text(
                          '${i + 1}º',
                          style: tokens.numberStyle(
                            fontSize: 13,
                            color: tokens.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    RankAvatar(
                      player: {
                        'name': players[i].name,
                        'icon': players[i].icon,
                      },
                      size: 28,
                      ratingStyle: AvatarRatingStyle.off,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        players[i].name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    if (badgeLabel != null)
                      _smallBadge(
                        tokens,
                        badgeLabel,
                        badgeColor ?? tokens.accentText,
                      ),
                  ],
                ),
              ),
        ],
      ),
    );
  }

  Widget _smallBadge(AppThemeTokens tokens, String text, Color color) {
    return Container(
      margin: const EdgeInsets.only(left: 4),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tokens.chipRadius),
        border: Border.all(color: color.withValues(alpha: 0.45), width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
