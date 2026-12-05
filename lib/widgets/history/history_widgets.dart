import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../services/avatar_style_manager.dart';
import '../../services/team_style_manager.dart';
import '../../utils/history_match_view.dart';
import '../shared/ranking_player_bits.dart';

Color _teamColor(String team) => TeamStyleManager.instance.styleOf(team).accent;

String _teamLabel(String team) =>
    TeamStyleManager.instance.styleOf(team).shortLabel;

/// Resumo da pelada no topo do histórico.
class HistorySummaryCard extends StatelessWidget {
  final HistorySummary summary;
  const HistorySummaryCard({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          Row(
            children: [
              _stat('${summary.games}', summary.games == 1 ? 'jogo' : 'jogos'),
              _stat('${summary.goals}', 'gols'),
              _stat('${summary.redWins}', 'vit. ${_teamLabel('red')}',
                  color: _teamColor('red')),
              _stat('${summary.draws}', 'empates'),
              _stat('${summary.whiteWins}', 'vit. ${_teamLabel('white')}',
                  color: _teamColor('white')),
            ],
          ),
          if (summary.topScorer != null || summary.topAssister != null) ...[
            const Divider(color: AppColors.borderSubtle, height: 22),
            if (summary.topScorer != null)
              _highlight(Icons.sports_soccer, 'Artilheiro',
                  '${summary.topScorer} (${summary.topScorerGoals})'),
            if (summary.topAssister != null) ...[
              const SizedBox(height: 6),
              _highlight(Icons.handshake_outlined, 'Garçom',
                  '${summary.topAssister} (${summary.topAssists})'),
            ],
          ],
        ],
      ),
    );
  }

  Widget _stat(String value, String label, {Color color = AppColors.textWhite}) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 2),
          Text(label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 10)),
        ],
      ),
    );
  }

  Widget _highlight(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.goldAccent),
        const SizedBox(width: 8),
        Text('$label: ',
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        Expanded(
          child: Text(value,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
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
    final m = widget.match;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _expanded = !_expanded),
          onLongPress: widget.onLongPress,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _header(m),
                const SizedBox(height: 14),
                _scoreboard(m),
                _scorers(m),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  alignment: Alignment.topCenter,
                  child: _expanded ? _details(m) : const SizedBox(width: double.infinity),
                ),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  color: AppColors.textDim,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(HistoryMatch m) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.accentBlue.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            'JOGO ${m.number}',
            style: const TextStyle(
              color: AppColors.accentBlueLight,
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        if (m.timeLabel.isNotEmpty) ...[
          const SizedBox(width: 8),
          Text(m.timeLabel,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        ],
        const Spacer(),
        const Icon(Icons.timer_outlined, size: 14, color: AppColors.textDim),
        const SizedBox(width: 4),
        Text(m.durationLabel,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
        if (widget.showAdminActions && widget.onEdit != null)
          SizedBox(
            height: 28,
            width: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              tooltip: 'Editar partida',
              icon: const Icon(Icons.edit_outlined,
                  size: 18, color: AppColors.accentBlueLight),
              onPressed: widget.onEdit,
            ),
          ),
      ],
    );
  }

  Widget _scoreboard(HistoryMatch m) {
    final winner = m.winner;
    Color scoreColor(String team) =>
        winner == null || winner == team ? AppColors.textWhite : AppColors.textDim;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _teamBlock('red', m.goalkeeperRed, CrossAxisAlignment.start)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('${m.scoreRed}',
                  style: TextStyle(
                      color: scoreColor('red'),
                      fontSize: 34,
                      fontWeight: FontWeight.w800)),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text('x',
                    style: TextStyle(color: AppColors.textDim, fontSize: 18)),
              ),
              Text('${m.scoreWhite}',
                  style: TextStyle(
                      color: scoreColor('white'),
                      fontSize: 34,
                      fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        Expanded(child: _teamBlock('white', m.goalkeeperWhite, CrossAxisAlignment.end)),
      ],
    );
  }

  Widget _teamBlock(String team, HistoryPlayer? gk, CrossAxisAlignment align) {
    final isWinner = widget.match.winner == team;
    return Column(
      crossAxisAlignment: align,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (align == CrossAxisAlignment.start) ...[
              _dot(team),
              const SizedBox(width: 6),
            ],
            Text(_teamLabel(team),
                style: TextStyle(
                    color: _teamColor(team),
                    fontWeight: FontWeight.bold,
                    fontSize: 13)),
            if (isWinner) ...[
              const SizedBox(width: 4),
              const Icon(Icons.emoji_events, size: 13, color: AppColors.goldAccent),
            ],
            if (align == CrossAxisAlignment.end) ...[
              const SizedBox(width: 6),
              _dot(team),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          gk != null ? '🧤 ${gk.name}' : 'sem goleiro registrado',
          overflow: TextOverflow.ellipsis,
          textAlign: align == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
          style: TextStyle(
            color: gk != null ? AppColors.textPrimary : AppColors.textDim,
            fontSize: 11,
            fontStyle: gk != null ? FontStyle.normal : FontStyle.italic,
          ),
        ),
      ],
    );
  }

  Widget _dot(String team) => Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(
          color: _teamColor(team),
          shape: BoxShape.circle,
          border: Border.all(
              color: TeamStyleManager.instance.styleOf(team).outline,
              width: 1),
        ),
      );

  Widget _scorers(HistoryMatch m) {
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
                      textAlign: a == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
                      style: TextStyle(
                        color: s.ownGoal ? AppColors.textDim : AppColors.textPrimary,
                        fontSize: 12,
                      ),
                    ),
                    if (s.assists.isNotEmpty)
                      Text(
                        'ass. ${s.assistsLabel}',
                        overflow: TextOverflow.ellipsis,
                        textAlign: a == CrossAxisAlignment.end ? TextAlign.end : TextAlign.start,
                        style: const TextStyle(
                          color: AppColors.textDim,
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

  Widget _details(HistoryMatch m) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(color: AppColors.borderSubtle, height: 24),
        _sectionTitle('Escalações'),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _lineup(m.red)),
            const SizedBox(width: 12),
            Expanded(child: _lineup(m.white)),
          ],
        ),
        const SizedBox(height: 14),
        _sectionTitle('Lances'),
        const SizedBox(height: 8),
        if (m.events.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Text('Nenhum lance registrado.',
                style: TextStyle(color: AppColors.textDim, fontSize: 12)),
          )
        else
          for (final e in m.events) _eventRow(e),
        const SizedBox(height: 4),
      ],
    );
  }

  Widget _sectionTitle(String t) => Text(
        t.toUpperCase(),
        style: const TextStyle(
          color: AppColors.textMuted,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      );

  Widget _lineup(List<HistoryPlayer> players) {
    if (players.isEmpty) {
      return const Text('—', style: TextStyle(color: AppColors.textDim));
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
                  child: Text(p.name,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: AppColors.textPrimary, fontSize: 12)),
                ),
                if (p.isGoalkeeper)
                  const Text('🧤', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _eventRow(HistoryEvent e) {
    final IconData icon;
    Color iconColor = AppColors.textPrimary;
    String title = e.playerName;
    String subtitle;
    switch (e.type) {
      case 'goal':
        icon = Icons.sports_soccer;
        iconColor = AppColors.highlightGreen;
        subtitle = e.assistName != null && e.assistName!.isNotEmpty
            ? 'Assistência: ${e.assistName}'
            : 'Jogada individual';
      case 'own_goal':
        icon = Icons.error_outline;
        iconColor = AppColors.redTeam;
        subtitle = 'Gol contra';
      case 'yellow_card':
        icon = Icons.style;
        iconColor = AppColors.yellowWarning;
        subtitle = 'Cartão amarelo';
      case 'red_card':
        icon = Icons.style;
        iconColor = AppColors.redTeam;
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
              style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
            ),
          ),
          Container(
            width: 3,
            height: 30,
            decoration: BoxDecoration(
              color: _teamColor(e.team),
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
                Text(title,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 13,
                        fontWeight: FontWeight.w600)),
                if (subtitle.isNotEmpty)
                  Text(subtitle,
                      style: const TextStyle(
                          color: AppColors.textMuted, fontSize: 11)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
