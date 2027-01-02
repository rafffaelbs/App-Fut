import '../../services/team_style_manager.dart';
import 'package:app_do_fut/constants/news_data.dart';
import 'package:app_do_fut/screens/news_screen.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/tournament_dashboard_screen.dart';
import 'package:app_do_fut/screens/year_retrospective_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/dashboard_highlights.dart';
import 'package:app_do_fut/widgets/shared/app_card.dart';
import 'package:app_do_fut/widgets/shared/app_state_views.dart';
import 'package:app_do_fut/widgets/shared/connect_google_banner.dart';
import 'package:app_do_fut/widgets/shared/ranking_player_bits.dart';
import 'package:app_do_fut/widgets/shared/vote_entry_card.dart';
import 'package:app_do_fut/models/milestone_update.dart';
import 'package:app_do_fut/services/avatar_style_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:app_do_fut/app/app_services.dart';

const _meses = [
  'janeiro', 'fevereiro', 'março', 'abril', 'maio', 'junho', 'julho',
  'agosto', 'setembro', 'outubro', 'novembro', 'dezembro',
];

String _nomeMes(String key) {
  final p = key.split('-');
  return '${_meses[int.parse(p[1]) - 1]} de ${p[0]}';
}

String _dataBr(DateTime d) =>
    '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

/// Aba "Início": painel com destaques do mês e última pelada.
/// O cálculo é feito uma vez no [DashboardStore]; aqui só se desenha.
class HomeDashboardScreen extends StatefulWidget {
  final String groupId;
  final String? groupName;
  final Future<void> Function()? onRefresh;

  const HomeDashboardScreen({
    super.key,
    required this.groupId,
    this.groupName,
    this.onRefresh,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  String? _myPlayerName;
  String? _myPlayerId;
  int _updateTabFilter = 0; // 0 = Todas (Grupo), 1 = Minhas Notificações (Você)
  bool _showAllUpdates = false;

  @override
  void initState() {
    super.initState();
    // Depois do primeiro quadro: assim o esqueleto aparece antes da conta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      DashboardStore.instance.ensure(widget.groupId);
      _loadUserProfile();
    });
  }

  Future<void> _loadUserProfile() async {
    if (kIsWeb || !AppServices.instance.features.hasAuth) return;
    try {
      final membership = await AppServices.instance.members.getMyMembership(widget.groupId);
      if (membership != null && mounted) {
        setState(() {
          _myPlayerId = membership.playerId;
          _myPlayerName = membership.player?.name ?? membership.player?.displayName;
        });
      }
    } catch (_) {}
  }

  void _openPlayer(String id, String name, String? icon) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerDetailScreen(
          groupId: widget.groupId,
          playerId: id,
          initialPlayerName: name,
          playerIcon: icon,
        ),
      ),
    );
  }

  Future<void> _handleRefresh() async {
    if (widget.onRefresh != null) {
      await widget.onRefresh!();
      return;
    }
    await DashboardStore.instance.ensure(widget.groupId, force: true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return ValueListenableBuilder<DashboardStatus>(
      valueListenable: DashboardStore.instance.status,
      builder: (_, st, _) {
        final data = DashboardStore.instance.data;
        if (data == null || data.groupId != widget.groupId) {
          if (st == DashboardStatus.error) {
            return AppErrorState(
              message: 'Não foi possível carregar o início.',
              onRetry: _handleRefresh,
            );
          }
          return const AppLoadingState();
        }
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: RefreshIndicator(
              onRefresh: _handleRefresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
              children: [
                const ConnectGoogleBanner(),
                VoteEntryCard(groupId: widget.groupId),
                _buildWelcomeHero(tokens, data),
                _retrospectiveEntryCard(tokens),
                _overviewCards(tokens, data),
                _updatesCard(tokens, data),
                _monthCard(
                  tokens,
                  'Destaque do mês · ${_nomeMes(data.currentMonth)} (parcial)',
                  data.currentTop,
                  data.currentMatches,
                  data,
                  icon: Icons.emoji_events,
                  iconColor: Colors.amber,
                ),
                _monthCard(
                  tokens,
                  'Destaque do mês anterior · ${_nomeMes(data.previousMonth)}',
                  data.previousTop,
                  data.previousMatches,
                  data,
                  icon: Icons.history,
                  iconColor: tokens.textMuted,
                ),
                if (data.officialCraques.isNotEmpty) _craqueCard(tokens, data),
                _lastSessionCard(tokens, data),
                _scorerCard(
                  tokens,
                  'Artilheiro do mês',
                  Icons.sports_soccer,
                  data.currentScorer,
                  data.previousScorer,
                  (p) => '${p.goals} ${p.goals == 1 ? 'gol' : 'gols'}',
                  data,
                ),
                _scorerCard(
                  tokens,
                  'Garçom do mês',
                  Icons.handshake_outlined,
                  data.currentAssister,
                  data.previousAssister,
                  (p) =>
                      '${p.assists} ${p.assists == 1 ? 'assistência' : 'assistências'}',
                  data,
                ),
                _newsLink(tokens),
              ],
            ),
            ),
          ),
        );
      },
    );
  }

  /// Entrada rápida para a Retrospectiva do ano (app e site).
  Widget _retrospectiveEntryCard(AppThemeTokens tokens) {
    return AppCard(
      key: const Key('home_retrospective_button'),
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      borderColor: tokens.accent.withValues(alpha: 0.35),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => YearRetrospectiveScreen(groupId: widget.groupId),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(color: tokens.accent.withValues(alpha: 0.3)),
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: tokens.accentText,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Retrospectiva',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Destaques do ano do grupo e de cada jogador',
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: tokens.textMuted,
            size: 22,
          ),
        ],
      ),
    );
  }

  /// Entrada discreta para "Novidades", no fim do Início.
  Widget _newsLink(AppThemeTokens tokens) {
    return Center(
      child: TextButton.icon(
        icon: Icon(Icons.new_releases_outlined,
            size: 18, color: tokens.textMuted),
        label: Text('Novidades', style: TextStyle(color: tokens.textMuted)),
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NewsScreen(
              app: newsAppFor(AppServices.instance.features),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeHero(AppThemeTokens tokens, DashboardData data) {
    final hasUser = !kIsWeb && _myPlayerName != null && _myPlayerName!.isNotEmpty;
    final groupTitle = (widget.groupName != null && widget.groupName!.isNotEmpty)
        ? widget.groupName!
        : 'Pelada';

    final welcomeText = hasUser
        ? 'Bem-vindo ao $groupTitle, $_myPlayerName!'
        : 'Bem-vindo ao $groupTitle!';

    final isEditorial = tokens.style == AppStyle.jornal;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      gradient: isEditorial
          ? null
          : LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                tokens.accentSoft,
                tokens.surface,
              ],
            ),
      borderColor: isEditorial ? tokens.border : tokens.accent.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: tokens.accent.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.accent.withValues(alpha: 0.4)),
                ),
                child: Icon(
                  Icons.sports_soccer,
                  color: tokens.accentText,
                  size: 24,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      welcomeText,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Acompanhe os destaques, resultados e estatísticas do grupo.',
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (data.lastSession != null || data.currentTop.isNotEmpty) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (data.lastSession != null)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tokens.surfaceAlt,
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.event, size: 13, color: tokens.accentText),
                        const SizedBox(width: 5),
                        Text(
                          'Última pelada: ${_dataBr(data.lastSession!.date)}',
                          style: TextStyle(color: tokens.textPrimary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                if (data.currentTop.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tokens.surfaceAlt,
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                      border: Border.all(color: tokens.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star, size: 13, color: Colors.amber),
                        const SizedBox(width: 5),
                        Text(
                          'Top 1 do mês: ${data.currentTop.first.name}',
                          style: TextStyle(color: tokens.textPrimary, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _overviewCards(AppThemeTokens tokens, DashboardData data) {
    final ov = data.overview;
    final hasUser = !kIsWeb && _myPlayerId != null && _myPlayerId!.isNotEmpty;

    final userMatches = hasUser ? (ov.playerMatches[_myPlayerId] ?? 0) : 0;
    final pctMatches =
        ov.totalMatches > 0 ? (userMatches / ov.totalMatches * 100) : 0.0;
    final matchesSub = hasUser
        ? '($userMatches/${pctMatches.toStringAsFixed(0)}% participou)'
        : 'Total no grupo';

    final userSessions = hasUser ? (ov.playerSessions[_myPlayerId] ?? 0) : 0;
    final pctSessions =
        ov.totalSessions > 0 ? (userSessions / ov.totalSessions * 100) : 0.0;
    final sessionsSub = hasUser
        ? '($userSessions/${pctSessions.toStringAsFixed(0)}% participou)'
        : 'Total no grupo';

    final playersSub = ov.activePlayersSeason > 0
        ? '(${ov.activePlayersSeason} ativos na temporada)'
        : 'no elenco do grupo';
    final goalsSub =
        '${ov.averageGoalsPerMatch.toStringAsFixed(1)} por partida';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _statCard(
                    tokens: tokens,
                    title: 'Partidas jogadas',
                    value: '${ov.totalMatches}',
                    subtitle: matchesSub,
                    icon: Icons.sports_soccer,
                    iconColor: tokens.accentText,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    tokens: tokens,
                    title: 'Sessões jogadas',
                    value: '${ov.totalSessions}',
                    subtitle: sessionsSub,
                    icon: Icons.calendar_month,
                    iconColor: tokens.success,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _statCard(
                    tokens: tokens,
                    title: 'Jogadores',
                    value: '${ov.totalPlayers}',
                    subtitle: playersSub,
                    tooltip: 'Ativos = com pelo menos 5 jogos na temporada atual',
                    icon: Icons.people_alt_outlined,
                    iconColor: Colors.amber,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _statCard(
                    tokens: tokens,
                    title: 'Gols marcados',
                    value: '${ov.totalGoals}',
                    subtitle: goalsSub,
                    icon: Icons.whatshot,
                    iconColor: Colors.orangeAccent,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard({
    required AppThemeTokens tokens,
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    String? tooltip,
  }) {
    Widget cardContent = AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
                child: Icon(icon, size: 14, color: iconColor),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: tokens.numberStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 10,
              height: 1.2,
            ),
          ),
        ],
      ),
    );

    if (tooltip != null) {
      return Tooltip(
        message: tooltip,
        child: cardContent,
      );
    }
    return cardContent;
  }

  Widget _card(
    AppThemeTokens tokens,
    String title,
    Widget child, {
    VoidCallback? onTap,
    IconData? icon,
    Color? iconColor,
  }) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: (iconColor ?? tokens.accent).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                  child: Icon(
                    icon,
                    size: 16,
                    color: iconColor ?? tokens.accentText,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(
                  Icons.chevron_right,
                  color: tokens.textMuted,
                  size: 20,
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _empty(AppThemeTokens tokens, String text) => Text(
        text,
        style: TextStyle(color: tokens.textMuted, fontSize: 13),
      );

  Widget _avatar(DashboardData d, String id, String name, String? icon,
      {double size = 40}) {
    return RankAvatar(
      player: d.playerMaps[id] ?? {'id': id, 'name': name, 'icon': icon},
      size: size,
      contextType: AvatarContext.dashboard,
    );
  }

  Widget _updatesCard(AppThemeTokens tokens, DashboardData d) {
    final hasUserFilter =
        !kIsWeb && _myPlayerId != null && _myPlayerId!.isNotEmpty;
    final allUpdates = d.updates;
    final myUpdates = hasUserFilter
        ? allUpdates.where((u) => u.playerId == _myPlayerId).toList()
        : <MilestoneUpdate>[];
    final displayedUpdates = (_updateTabFilter == 1 && hasUserFilter)
        ? myUpdates
        : allUpdates;

    return _card(
      tokens,
      'Atualizações Recentes',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasUserFilter) ...[
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  ChoiceChip(
                    label: Text(
                      'Todas (${allUpdates.length})',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _updateTabFilter == 0
                            ? tokens.onAccent
                            : tokens.textMuted,
                      ),
                    ),
                    selected: _updateTabFilter == 0,
                    selectedColor: tokens.accent,
                    backgroundColor: tokens.surfaceAlt,
                    side: BorderSide(
                      color: _updateTabFilter == 0
                          ? tokens.accent
                          : tokens.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                    ),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _updateTabFilter = 0),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: Text(
                      'Minhas Notificações (${myUpdates.length})',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: _updateTabFilter == 1
                            ? tokens.onAccent
                            : tokens.textMuted,
                      ),
                    ),
                    selected: _updateTabFilter == 1,
                    selectedColor: tokens.accent,
                    backgroundColor: tokens.surfaceAlt,
                    side: BorderSide(
                      color: _updateTabFilter == 1
                          ? tokens.accent
                          : tokens.border,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                    ),
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => setState(() => _updateTabFilter = 1),
                  ),
                ],
              ),
            ),
          ],
          if (displayedUpdates.isEmpty)
            _empty(
              tokens,
              _updateTabFilter == 1
                  ? 'Você ainda não possui marcas históricas alcançadas.'
                  : 'Nenhuma atualização recente no grupo ainda.',
            )
          else ...[
            for (final u in displayedUpdates.take(_showAllUpdates ? 50 : 5))
              InkWell(
                onTap: () =>
                    _openPlayer(u.playerId, u.playerName, u.playerIcon),
                borderRadius: BorderRadius.circular(tokens.controlRadius),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
                  child: Row(
                    children: [
                      _avatar(d, u.playerId, u.playerName, u.playerIcon,
                          size: 38),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              u.title,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                                fontSize: 13,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  _dataBr(u.date),
                                  style: TextStyle(
                                    color: tokens.textMuted,
                                    fontSize: 11,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    u.description,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: tokens.textMuted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: u.color.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(u.icon, color: u.color, size: 16),
                      ),
                    ],
                  ),
                ),
              ),
            if (displayedUpdates.length > 5) ...[
              const SizedBox(height: 6),
              Align(
                alignment: Alignment.center,
                child: TextButton(
                  onPressed: () =>
                      setState(() => _showAllUpdates = !_showAllUpdates),
                  child: Text(
                    _showAllUpdates
                        ? 'Mostrar menos'
                        : 'Ver todas (${displayedUpdates.length})',
                    style: TextStyle(
                      color: tokens.accentText,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
      icon: Icons.trending_up,
      iconColor: tokens.success,
    );
  }

  Widget _playerRow(
    AppThemeTokens tokens,
    DashboardData d,
    PlayerMonthStat p,
    String detail, {
    int? position,
  }) {
    Color? posColor;
    if (position == 1) posColor = const Color(0xFFD4AF37);
    if (position == 2) posColor = const Color(0xFF94A3B8);
    if (position == 3) posColor = const Color(0xFFB45309);

    return InkWell(
      onTap: () => _openPlayer(p.playerId, p.name, p.icon),
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          children: [
            if (position != null)
              Container(
                width: 24,
                height: 24,
                margin: const EdgeInsets.only(right: 8),
                alignment: Alignment.center,
                decoration: posColor != null
                    ? BoxDecoration(
                        color: posColor.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: posColor.withValues(alpha: 0.6),
                          width: 1.5,
                        ),
                      )
                    : null,
                child: Text(
                  '$position',
                  style: TextStyle(
                    color: posColor ?? tokens.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            _avatar(d, p.playerId, p.name, p.icon),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _monthCard(
    AppThemeTokens tokens,
    String title,
    List<PlayerMonthStat> top,
    int matches,
    DashboardData d, {
    IconData? icon,
    Color? iconColor,
  }) {
    Widget body;
    if (top.isEmpty) {
      body = _empty(
        tokens,
        matches == 0
            ? 'Sem peladas neste mês.'
            : 'Poucos jogos neste mês (mínimo de $kHighlightMinMatches jogos por jogador).',
      );
    } else {
      body = Column(
        children: [
          for (var i = 0; i < top.length; i++)
            _playerRow(
              tokens,
              d,
              top[i],
              '${top[i].goals} gols · ${top[i].assists} assist. · ${top[i].matches} jogos',
              position: i + 1,
            ),
        ],
      );
    }
    return _card(tokens, title, body, icon: icon, iconColor: iconColor);
  }

  Widget _craqueCard(AppThemeTokens tokens, DashboardData d) {
    return _card(
      tokens,
      'Craque do mês (selo oficial)',
      Column(
        children: [
          for (final PlayerModel p in d.officialCraques)
            InkWell(
              onTap: () => _openPlayer(p.id, p.displayName, p.icon),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Row(
                  children: [
                    _avatar(d, p.id, p.displayName, p.icon),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        p.displayName,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(Icons.military_tech, color: Colors.amber, size: 20),
                  ],
                ),
              ),
            ),
        ],
      ),
      icon: Icons.star,
      iconColor: Colors.amber,
    );
  }

  Widget _lastSessionCard(AppThemeTokens tokens, DashboardData d) {
    final s = d.lastSession;
    if (s == null) {
      return _card(
        tokens,
        'Última pelada',
        _empty(tokens, 'Sem peladas ainda.'),
        icon: Icons.sports_soccer,
      );
    }
    final goleada = s.bigWinWinner == null
        ? 'Sem goleada registrada'
        : '${TeamStyleManager.instance.styleOf(s.bigWinWinner).shortLabel} ${s.bigWinWinnerScore} x ${s.bigWinLoserScore}';
    final artilheiros = s.topScorers.isEmpty
        ? 'Ninguém marcou'
        : '${s.topScorers.map((p) => p.name).join(', ')} (${s.topScorers.first.goals})';

    return _card(
      tokens,
      'Última pelada',
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              children: [
                Icon(Icons.calendar_today, size: 14, color: tokens.accentText),
                const SizedBox(width: 8),
                Text(
                  '${s.name.isEmpty ? 'Pelada' : s.name} · ${_dataBr(s.date)}',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _statBadge(tokens, 'Partidas', '${s.matches}', Icons.sports),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _statBadge(tokens, 'Gols Feitos', '${s.totalGoals}', Icons.sports_soccer),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _line(tokens, 'Maior goleada', goleada),
          _line(tokens, 'Artilharia do dia', artilheiros),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Toque para ver o resumo completo ➔',
              style: TextStyle(
                color: tokens.accentText,
                fontSize: 11,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
      icon: Icons.sports_soccer,
      iconColor: tokens.success,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TournamentDashboardScreen(
            groupId: widget.groupId,
            tournamentId: s.sessionId,
            tournamentName: s.name,
            totalPlayers: s.playerCount,
          ),
        ),
      ),
    );
  }

  Widget _statBadge(
    AppThemeTokens tokens,
    String title,
    String value,
    IconData icon,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: tokens.accentText),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: TextStyle(color: tokens.textMuted, fontSize: 10)),
              Text(
                value,
                style: tokens.numberStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(AppThemeTokens tokens, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 120,
              child: Text(
                k,
                style: TextStyle(color: tokens.textMuted, fontSize: 13),
              ),
            ),
            Expanded(
              child: Text(
                v,
                style: TextStyle(color: tokens.textPrimary, fontSize: 13),
              ),
            ),
          ],
        ),
      );

  Widget _scorerCard(
    AppThemeTokens tokens,
    String title,
    IconData icon,
    PlayerMonthStat? current,
    PlayerMonthStat? previous,
    String Function(PlayerMonthStat) label,
    DashboardData d,
  ) {
    final isGarcom = title.startsWith('Garçom');
    String detail(PlayerMonthStat p) => isGarcom
        ? '${p.assists} ${p.assists == 1 ? 'assistência' : 'assistências'}'
        : label(p);
    return _card(
      tokens,
      title,
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (current == null)
            _empty(tokens, 'Poucos jogos neste mês')
          else
            _playerRow(tokens, d, current, detail(current)),
          const SizedBox(height: 6),
          Text(
            previous == null
                ? 'Mês passado: sem destaque'
                : 'Mês passado: ${previous.name} (${detail(previous)})',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
      icon: icon,
      iconColor: isGarcom ? tokens.accentText : tokens.success,
    );
  }
}
