import 'package:flutter/material.dart';

import '../../models/match_model.dart';
import '../../models/player_model.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/team_stats_calculator.dart';
import '../shared/app_card.dart';
import '../shared/app_period_filter.dart';
import 'team_pitch_validator.dart';

class TeamStatsView extends StatefulWidget {
  final List<PlayerModel> players;
  final List<MatchModel> matches;
  final Map<String, Map<String, dynamic>> playerMaps;

  const TeamStatsView({
    super.key,
    required this.players,
    required this.matches,
    required this.playerMaps,
  });

  @override
  State<TeamStatsView> createState() => _TeamStatsViewState();
}

class _TeamStatsViewState extends State<TeamStatsView> {
  int? _filterTeamSize; // null = todos, 2 = duplas, 3 = trios, 4 = quartetos, 5 = 5+

  String _playerName(String id) {
    final p = widget.players.firstWhere(
      (pl) => pl.id == id,
      orElse: () => PlayerModel(id: id, name: id),
    );
    return p.name;
  }

  String _formatTeamNames(List<String> ids) {
    if (ids.isEmpty) return 'Time';
    return ids.map(_playerName).join(' + ');
  }

  void _showAllRivalriesModal(List<RivalryStat> rivalries) {
    final tokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
      ),
      isScrollControlled: true,
      builder: (ctx) {
        final t = ctx.appTokens;
        return Container(
          padding: const EdgeInsets.all(16),
          height: MediaQuery.of(ctx).size.height * 0.75,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Icon(Icons.sports_kabaddi, color: t.warning, size: 22),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Todas as Rivalidades',
                                style: TextStyle(
                                  fontFamily: t.bodyFontFamily,
                                  color: t.textPrimary,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Confrontos diretos: vitórias e gols contra o rival',
                                style: TextStyle(
                                  fontFamily: t.bodyFontFamily,
                                  color: t.textMuted,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: t.textMuted),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: rivalries.isEmpty
                    ? Center(
                        child: Text(
                          'Nenhuma rivalidade registrada.',
                          style: TextStyle(color: t.textMuted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: rivalries.length,
                        separatorBuilder: (_, _) =>
                            Divider(color: t.border, height: 1),
                        itemBuilder: (context, index) {
                          final r = rivalries[index];
                          return _buildRivalryTile(t, r, rank: index + 1);
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final allTeams = TeamStatsCalculator.computeExactTeams(
      widget.matches,
      minMatches: 2,
    );

    // Filtra pelo tamanho se selecionado
    final filteredTeams = allTeams.where((t) {
      if (_filterTeamSize == null) return true;
      if (_filterTeamSize == 5) return t.playerIds.length >= 5;
      return t.playerIds.length == _filterTeamSize;
    }).toList();

    // Rankings de Times
    final mostVictorious = List<TeamStats>.from(filteredTeams)
      ..sort((a, b) {
        if (b.wins != a.wins) return b.wins.compareTo(a.wins);
        return b.winRate.compareTo(a.winRate);
      });

    final topScoring = List<TeamStats>.from(filteredTeams)
      ..sort((a, b) {
        if (b.goalsForAvg != a.goalsForAvg) {
          return b.goalsForAvg.compareTo(a.goalsForAvg);
        }
        return b.goalsFor.compareTo(a.goalsFor);
      });

    final solidDefense = List<TeamStats>.from(filteredTeams)
      ..sort((a, b) {
        if (a.goalsAgainstAvg != b.goalsAgainstAvg) {
          return a.goalsAgainstAvg.compareTo(b.goalsAgainstAvg);
        }
        return b.cleanSheets.compareTo(a.cleanSheets);
      });

    final bestGoalDiff = List<TeamStats>.from(filteredTeams)
      ..sort((a, b) {
        if (b.goalDiff != a.goalDiff) return b.goalDiff.compareTo(a.goalDiff);
        return b.goalsFor.compareTo(a.goalsFor);
      });

    // Rivalidades
    final rivalries = TeamStatsCalculator.computeTopRivalries(
      widget.matches,
      minMatches: 2,
      limit: 20,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // ── 1. Filtros de Tamanho de Time (padronizado SH2) ────────
        AppPeriodFilter<int?>(
          options: const [
            AppPeriodOption(value: null, label: 'Todos'),
            AppPeriodOption(value: 2, label: 'Duplas (2)'),
            AppPeriodOption(value: 3, label: 'Trios (3)'),
            AppPeriodOption(value: 4, label: 'Quartetos (4)'),
            AppPeriodOption(value: 5, label: '5+ Jogadores'),
          ],
          selected: _filterTeamSize,
          onChanged: (val) => setState(() => _filterTeamSize = val),
        ),
        const SizedBox(height: 16),

        // ── 2. Pódios e Rankings de Times ─────────────────────────
        _buildRankingCard(
          tokens,
          title: 'Times Mais Vitoriosos',
          subtitle: 'Ordenados por vitórias e aproveitamento',
          icon: Icons.emoji_events,
          iconColor: tokens.warning,
          teams: mostVictorious.take(3).toList(),
          metricBuilder: (t) =>
              '${t.wins} vitórias (${t.winRate.toStringAsFixed(0)}%)',
        ),
        const SizedBox(height: 12),

        _buildRankingCard(
          tokens,
          title: 'Ataques Demolidores',
          subtitle: 'Times mais goleadores (média de gols/jogo)',
          icon: Icons.local_fire_department,
          iconColor: tokens.isDark
              ? const Color(0xFFFB923C)
              : const Color(0xFFC2410C),
          teams: topScoring.take(3).toList(),
          metricBuilder: (t) =>
              '${t.goalsForAvg.toStringAsFixed(1)} gols/jogo (${t.goalsFor} total)',
        ),
        const SizedBox(height: 12),

        _buildRankingCard(
          tokens,
          title: 'Muralhas Defensivas',
          subtitle: 'Menos gols sofridos por partida e clean sheets',
          icon: Icons.shield,
          iconColor: tokens.success,
          teams: solidDefense.take(3).toList(),
          metricBuilder: (t) =>
              '${t.goalsAgainstAvg.toStringAsFixed(1)} sofridos/jogo (${t.cleanSheets} clean sheets)',
        ),
        const SizedBox(height: 12),

        _buildRankingCard(
          tokens,
          title: 'Maior Saldo de Gols',
          subtitle: 'Maior diferencial positivo de gols',
          icon: Icons.trending_up,
          iconColor: tokens.accentText,
          teams: bestGoalDiff.take(3).toList(),
          metricBuilder: (t) =>
              '${t.goalDiff >= 0 ? '+' : ''}${t.goalDiff} saldo (${t.goalsFor} pró)',
        ),

        const SizedBox(height: 24),
        Divider(color: tokens.border),
        const SizedBox(height: 12),

        // ── 3. Quadro de Rivalidades (Frente a Frente) ─────────────
        _buildRivalriesSection(tokens, rivalries),

        const SizedBox(height: 24),
        Divider(color: tokens.border),
        const SizedBox(height: 12),

        // ── 4. Validador Interativo com Campo Tático ──────────────
        TeamPitchValidator(
          allPlayers: widget.players,
          matches: widget.matches,
          playerMaps: widget.playerMaps,
        ),
      ],
    );
  }

  Widget _buildRankingCard(
    AppThemeTokens tokens, {
    required String title,
    required String subtitle,
    required IconData icon,
    required Color iconColor,
    required List<TeamStats> teams,
    required String Function(TeamStats) metricBuilder,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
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
          const SizedBox(height: 12),
          if (teams.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nenhum time atingiu o critério mínimo (2 jogos juntos).',
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            )
          else
            for (var i = 0; i < teams.length; i++) ...[
              if (i > 0) Divider(color: tokens.border, height: 12),
              _buildTeamRow(tokens, teams[i],
                  rank: i + 1, metricText: metricBuilder(teams[i])),
            ],
        ],
      ),
    );
  }

  Widget _buildTeamRow(
    AppThemeTokens tokens,
    TeamStats team, {
    required int rank,
    required String metricText,
  }) {
    final badgeColors = tokens.isDark
        ? const [Color(0xFFFBBF24), Color(0xFFCBD5E1), Color(0xFFCD7F32)]
        : const [Color(0xFFA16207), Color(0xFF475569), Color(0xFF9A3412)];
    final badgeColor = rank <= 3 ? badgeColors[rank - 1] : tokens.textMuted;

    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.16),
            shape: BoxShape.circle,
            border: Border.all(color: badgeColor, width: 1),
          ),
          child: Text(
            '$rank',
            style: TextStyle(
              color: badgeColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatTeamNames(team.playerIds),
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                metricText,
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.accentText,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        Text(
          '${team.matches} j',
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            color: tokens.textMuted,
            fontSize: 11,
          ),
        ),
      ],
    );
  }

  Widget _buildRivalriesSection(
    AppThemeTokens tokens,
    List<RivalryStat> rivalries,
  ) {
    final top3 = rivalries.take(3).toList();

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Icon(Icons.sports_kabaddi, color: tokens.warning, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Top Rivalidades',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: tokens.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Confrontos diretos: vitórias e gols contra o rival',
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
              ),
              if (rivalries.length > 3)
                TextButton(
                  onPressed: () => _showAllRivalriesModal(rivalries),
                  child: Text(
                    'Ver Mais',
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.accentText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (top3.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nenhum confronto direto registrado com o filtro atual.',
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textMuted,
                  fontSize: 12,
                ),
              ),
            )
          else
            for (var i = 0; i < top3.length; i++) ...[
              if (i > 0) Divider(color: tokens.border, height: 14),
              _buildRivalryTile(tokens, top3[i], rank: i + 1),
            ],
        ],
      ),
    );
  }

  Widget _buildAvatarCircle(
    AppThemeTokens tokens, {
    required String? iconPath,
    required String name,
    required double size,
  }) {
    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    Widget fallback() => Center(
          child: Text(
            initial,
            style: TextStyle(
              color: tokens.accentText,
              fontWeight: FontWeight.w700,
              fontSize: size * 0.45,
            ),
          ),
        );

    Widget imageContent;
    if (iconPath == null || iconPath.trim().isEmpty) {
      imageContent = fallback();
    } else {
      final path = iconPath.trim();
      if (path.startsWith('http://') || path.startsWith('https://')) {
        imageContent = Image.network(
          path,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => fallback(),
        );
      } else {
        imageContent = Image.asset(
          path,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => fallback(),
        );
      }
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        shape: BoxShape.circle,
      ),
      child: ClipOval(child: imageContent),
    );
  }

  Widget _buildRivalryTile(
    AppThemeTokens tokens,
    RivalryStat r, {
    required int rank,
  }) {
    final name1 = _playerName(r.player1Id);
    final name2 = _playerName(r.player2Id);

    final p1 = widget.players.firstWhere(
      (pl) => pl.id == r.player1Id,
      orElse: () => PlayerModel(id: r.player1Id, name: name1),
    );
    final p2 = widget.players.firstWhere(
      (pl) => pl.id == r.player2Id,
      orElse: () => PlayerModel(id: r.player2Id, name: name2),
    );

    final meta1 = widget.playerMaps[r.player1Id] ?? {};
    final icon1 = (p1.avatarUrl != null && p1.avatarUrl!.isNotEmpty)
        ? p1.avatarUrl
        : (meta1['icon'] as String?);
    final meta2 = widget.playerMaps[r.player2Id] ?? {};
    final icon2 = (p2.avatarUrl != null && p2.avatarUrl!.isNotEmpty)
        ? p2.avatarUrl
        : (meta2['icon'] as String?);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          // Jogador 1
          Expanded(
            child: Row(
              children: [
                _buildAvatarCircle(
                  tokens,
                  iconPath: icon1,
                  name: name1,
                  size: 28,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name1,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontWeight: r.p1Wins > r.p2Wins
                              ? FontWeight.w700
                              : FontWeight.normal,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${r.p1Wins} ${r.p1Wins == 1 ? 'vitória' : 'vitórias'} no duelo',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: r.p1Wins > r.p2Wins
                              ? tokens.success
                              : tokens.textMuted,
                          fontSize: 10,
                          fontWeight: r.p1Wins > r.p2Wins
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '⚽ ${r.p1Goals} ${r.p1Goals == 1 ? 'gol' : 'gols'} contra este rival',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textMuted,
                          fontSize: 9,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Placar do Confronto Direto
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                    border: Border.all(
                      color: tokens.border,
                      width: tokens.borderWidth,
                    ),
                  ),
                  child: Text(
                    '${r.p1Wins} x ${r.p2Wins}',
                    style: tokens.numberStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  r.draws > 0
                      ? '${r.matchesAgainst} jogos (${r.draws}E)'
                      : '${r.matchesAgainst} jogos',
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textMuted,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),

          // Jogador 2
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        name2,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontWeight: r.p2Wins > r.p1Wins
                              ? FontWeight.w700
                              : FontWeight.normal,
                          fontSize: 12,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '${r.p2Wins} ${r.p2Wins == 1 ? 'vitória' : 'vitórias'} no duelo',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: r.p2Wins > r.p1Wins
                              ? tokens.success
                              : tokens.textMuted,
                          fontSize: 10,
                          fontWeight: r.p2Wins > r.p1Wins
                              ? FontWeight.w700
                              : FontWeight.normal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        '⚽ ${r.p2Goals} ${r.p2Goals == 1 ? 'gol' : 'gols'} contra este rival',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textMuted,
                          fontSize: 9,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildAvatarCircle(
                  tokens,
                  iconPath: icon2,
                  name: name2,
                  size: 28,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
