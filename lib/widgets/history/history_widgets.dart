import 'package:flutter/material.dart';

import '../../services/avatar_style_manager.dart';
import '../../services/team_style_manager.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/history_match_view.dart';
import '../shared/app_card.dart';
import '../shared/ranking_player_bits.dart';

Color _teamColor(String team) => TeamStyleManager.instance.styleOf(team).accent;

Color _teamTextColor(AppThemeTokens tokens, String team) {
  final c = _teamColor(team);
  if (team == 'white' && !tokens.isDark && c.computeLuminance() > 0.7) {
    return tokens.whiteTeamBorder;
  }
  return c;
}

String _teamLabel(String team) =>
    TeamStyleManager.instance.styleOf(team).shortLabel;

/// Resumo da pelada no topo do histórico.
class HistorySummaryCard extends StatelessWidget {
  final HistorySummary summary;
  const HistorySummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              _stat(tokens, '${summary.games}',
                  summary.games == 1 ? 'jogo' : 'jogos'),
              _stat(tokens, '${summary.goals}', 'gols'),
              _stat(tokens, '${summary.redWins}', 'vit. ${_teamLabel('red')}',
                  color: _teamTextColor(tokens, 'red')),
              _stat(tokens, '${summary.draws}', 'empates'),
              _stat(
                  tokens, '${summary.whiteWins}', 'vit. ${_teamLabel('white')}',
                  color: _teamTextColor(tokens, 'white')),
            ],
          ),
          if (summary.topScorer != null || summary.topAssister != null) ...[
            Divider(color: tokens.border, height: 22),
            if (summary.topScorer != null)
              _highlight(tokens, Icons.sports_soccer, 'Artilheiro',
                  '${summary.topScorer} (${summary.topScorerGoals})'),
            if (summary.topAssister != null) ...[
              const SizedBox(height: 6),
              _highlight(tokens, Icons.handshake_outlined, 'Garçom',
                  '${summary.topAssister} (${summary.topAssists})'),
            ],
          ],
        ],
      ),
    );
  }

  Widget _stat(
    AppThemeTokens tokens,
    String value,
    String label, {
    Color? color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: tokens.numberStyle(
              fontSize: 22,
              fontWeight: FontWeight.w700,
              color: color ?? tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              color: tokens.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _highlight(
    AppThemeTokens tokens,
    IconData icon,
    String label,
    String value,
  ) {
    return Row(
      children: [
        Icon(icon, size: 16, color: tokens.warning),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            color: tokens.textMuted,
            fontSize: 12,
          ),
        ),
        Expanded(
          child: Text(
            value,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              color: tokens.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

/// Cartão de uma partida: placar, goleiros, quem fez os gols e, ao abrir,
/// escalações e linha do tempo (gols, assistências, cartões).
class HistoryMatchCard extends StatefulWidget {
  final HistoryMatch match;
  final bool showAdminActions;
  final VoidCallback? onEdit;
  final VoidCallback? onLongPress;

  const HistoryMatchCard({
    super.key,
    required this.match,
    this.showAdminActions = false,
    this.onEdit,
    this.onLongPress,
  });

  @override
  State<HistoryMatchCard> createState() => _HistoryMatchCardState();
}

class _HistoryMatchCardState extends State<HistoryMatchCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final m = widget.match;
    final radius = BorderRadius.circular(tokens.cardRadius);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: radius,
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => setState(() => _expanded = !_expanded),
          onLongPress: widget.onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(tokens, m),
                const SizedBox(height: 14),
                _scoreboard(tokens, m),
                _scorers(tokens, m),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: _expanded
                      ? _details(tokens, m)
                      : const SizedBox(width: double.infinity),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: tokens.textMuted,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(AppThemeTokens tokens, HistoryMatch m) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: tokens.accentSoft,
            borderRadius: BorderRadius.circular(tokens.chipRadius),
          ),
          child: Text(
            'JOGO ${m.number}',
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              color: tokens.accentText,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (m.timeLabel.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(
            m.timeLabel,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              color: tokens.textMuted,
              fontSize: 12,
            ),
          ),
        ],
        const Spacer(),
        Icon(Icons.timer_outlined, size: 14, color: tokens.textMuted),
        const SizedBox(width: 4),
        Text(
          m.durationLabel,
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            color: tokens.textMuted,
            fontSize: 12,
          ),
        ),
        if (widget.showAdminActions && widget.onEdit != null)
          SizedBox(
            height: 28,
            width: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Editar partida',
              icon: Icon(Icons.edit_outlined,
                  size: 18, color: tokens.accentText),
              onPressed: widget.onEdit,
            ),
          ),
      ],
    );
  }

  Widget _scoreboard(AppThemeTokens tokens, HistoryMatch m) {
    final winner = m.winner;
    Color scoreColor(String team) =>
        winner == null || winner == team ? tokens.textPrimary : tokens.textMuted;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child:
              _teamBlock(tokens, 'red', m.goalkeeperRed, CrossAxisAlignment.start),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${m.scoreRed}',
                style: tokens.numberStyle(
                  color: scoreColor('red'),
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  'x',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textMuted,
                    fontSize: 18,
                  ),
                ),
              ),
              Text(
                '${m.scoreWhite}',
                style: tokens.numberStyle(
                  color: scoreColor('white'),
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: _teamBlock(
              tokens, 'white', m.goalkeeperWhite, CrossAxisAlignment.end),
        ),
      ],
    );
  }

  Widget _teamBlock(
    AppThemeTokens tokens,
    String team,
    HistoryPlayer? gk,
    CrossAxisAlignment align,
  ) {
    final isWinner = widget.match.winner == team;
    return Column(
      crossAxisAlignment: align,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (align == CrossAxisAlignment.start) ...[
              _dot(tokens, team),
              const SizedBox(width: 6),
            ],
            Text(
              _teamLabel(team),
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: _teamTextColor(tokens, team),
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
            ),
            if (isWinner) ...[
              const SizedBox(width: 4),
              Icon(Icons.emoji_events, size: 13, color: tokens.warning),
            ],
            if (align == CrossAxisAlignment.end) ...[
              const SizedBox(width: 6),
              _dot(tokens, team),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          gk != null ? '🧤 ${gk.name}' : 'sem goleiro registrado',
          overflow: TextOverflow.ellipsis,
          textAlign:
              align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            color: gk != null ? tokens.textPrimary : tokens.textMuted,
            fontSize: 11,
            fontStyle: gk != null ? FontStyle.normal : FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _dot(AppThemeTokens tokens, String team) => Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: _teamColor(team),
          shape: BoxShape.circle,
          border: Border.all(
            color: team == 'white'
                ? tokens.whiteTeamBorder
                : TeamStyleManager.instance.styleOf(team).outline,
            width: 1,
          ),
        ),
      );

  Widget _scorers(AppThemeTokens tokens, HistoryMatch m) {
    final red = m.scorersOf('red');
    final white = m.scorersOf('white');
    if (red.isEmpty && white.isEmpty) return const SizedBox(height: 4);
    Widget col(List<ScorerLine> l, CrossAxisAlignment a) => Column(
          crossAxisAlignment: a,
          children: [
            for (final s in l)
              Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Column(
                  crossAxisAlignment: a,
                  children: [
                    Text(
                      '⚽ ${s.name}${s.count > 1 ? ' x${s.count}' : ''}${s.ownGoal ? ' (contra)' : ''}',
                      overflow: TextOverflow.ellipsis,
                      textAlign: a == CrossAxisAlignment.end
                          ? TextAlign.end
                          : TextAlign.start,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: s.ownGoal ? tokens.textMuted : tokens.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                    if (s.assists.isNotEmpty)
                      Text(
                        'ass. ${s.assistsLabel}',
                        overflow: TextOverflow.ellipsis,
                        textAlign: a == CrossAxisAlignment.end
                            ? TextAlign.end
                            : TextAlign.start,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: col(red, CrossAxisAlignment.start)),
          const SizedBox(width: 12),
          Expanded(child: col(white, CrossAxisAlignment.end)),
        ],
      ),
    );
  }

  Widget _details(AppThemeTokens tokens, HistoryMatch m) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Divider(color: tokens.border, height: 24),
        _sectionTitle(tokens, 'Escalações'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _lineup(tokens, m.red)),
            const SizedBox(width: 12),
            Expanded(child: _lineup(tokens, m.white)),
          ],
        ),
        const SizedBox(height: 14),
        _sectionTitle(tokens, 'Lances'),
        const SizedBox(height: 8),
        if (m.events.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(
              'Nenhum lance registrado.',
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textMuted,
                fontSize: 12,
              ),
            ),
          )
        else
          for (final e in m.events) _eventRow(tokens, e),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _sectionTitle(AppThemeTokens tokens, String t) => Text(
        t.toUpperCase(),
        style: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          color: tokens.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1,
        ),
      );

  Widget _lineup(AppThemeTokens tokens, List<HistoryPlayer> players) {
    if (players.isEmpty) {
      return Text('—', style: TextStyle(color: tokens.textMuted));
    }
    return Column(
      children: [
        for (final p in players)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                RankAvatar(
                  player: {'name': p.name, 'icon': p.icon},
                  size: 24,
                  ratingStyle: AvatarRatingStyle.off,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p.name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textPrimary,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (p.isGoalkeeper)
                  const Text('🧤', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _eventRow(AppThemeTokens tokens, HistoryEvent e) {
    final IconData icon;
    Color iconColor = tokens.textPrimary;
    String title = e.playerName;
    String subtitle;
    switch (e.type) {
      case 'goal':
        icon = Icons.sports_soccer;
        iconColor = tokens.success;
        subtitle = e.assistName != null && e.assistName!.isNotEmpty
            ? 'Assistência: ${e.assistName}'
            : 'Jogada individual';
      case 'own_goal':
        icon = Icons.error_outline;
        iconColor = tokens.error;
        subtitle = 'Gol contra';
      case 'yellow_card':
        icon = Icons.style;
        iconColor = tokens.warning;
        subtitle = 'Cartão amarelo';
      case 'red_card':
        icon = Icons.style;
        iconColor = tokens.error;
        subtitle = 'Cartão vermelho';
      default:
        icon = Icons.circle;
        subtitle = '';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              e.minute.isEmpty ? '' : "${e.minute}'",
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textMuted,
                fontSize: 11,
              ),
            ),
          ),
          Container(
            width: 3,
            height: 30,
            decoration: BoxDecoration(
              color: e.team == 'white' && !tokens.isDark
                  ? tokens.whiteTeamBorder
                  : _teamColor(e.team),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textMuted,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
