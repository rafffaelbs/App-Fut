import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../utils/attribute_labels.dart';
import '../../utils/overall_calculator.dart';
import '../../utils/rating_calculator.dart';

String _sg(double v) =>
    v >= 0 ? '+${v.toStringAsFixed(1)}' : v.toStringAsFixed(1);

/// Diálogo explicativo da composição da Nota do App.
void showPlayerRatingBreakdownDialog(BuildContext context, double nota) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        'Composição da Nota do App',
        style: TextStyle(color: Colors.white),
      ),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Cada partida começa com a Nota Base (${kRatingBase.toStringAsFixed(1)}) e recebe ajustes pelo que você fez em campo. A nota exibida é a média das suas últimas $kFormWindowGames partidas (com menos de $kFormAnchorGames jogos, ela é puxada para a base).',
              style: const TextStyle(color: Colors.white70, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _buildBreakdownRow(
              'Nota Base',
              kRatingBase.toStringAsFixed(1),
              Colors.white,
            ),
            _buildBreakdownRow(
              'Gol feito',
              _sg(kWeightGoal),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Assistência',
              _sg(kWeightAssist),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Vitória',
              _sg(kResultImpactWin),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Derrota',
              _sg(kResultImpactLoss),
              Colors.redAccent,
            ),
            _buildBreakdownRow(
              'Sequência de vitórias (2 / 3+)',
              '${_sg(kStreakBonus2Wins)} / ${_sg(kStreakBonus3PlusWins)}',
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Saldo de gols (por gol)',
              '±${kGoalDiffImpact.toStringAsFixed(1)}',
              Colors.white70,
            ),
            _buildBreakdownRow(
              'Clean sheet',
              _sg(kBonusCleanSheet),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Gol sofrido (por gol)',
              _sg(kWeightConceded),
              Colors.redAccent,
            ),
            _buildBreakdownRow(
              'Hat-trick (3+ gols)',
              _sg(kBonusHatTrick),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              '3+ assistências',
              _sg(kBonusPlaymaker),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Gol da virada',
              _sg(kBonusComebackGoal),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Gol decisivo (fim de jogo)',
              _sg(kBonusClutchGoal),
              AppColors.accentBlue,
            ),
            _buildBreakdownRow(
              'Cartão amarelo',
              _sg(kWeightYellowCard),
              Colors.yellow,
            ),
            _buildBreakdownRow(
              'Cartão vermelho',
              _sg(kWeightRedCard),
              Colors.redAccent,
            ),
            _buildBreakdownRow(
              'Gol contra',
              _sg(kWeightOwnGoal),
              Colors.redAccent,
            ),
            const Divider(color: Colors.white24, height: 24),
            Text(
              '* Gols e assistências extras na mesma partida valem ${(kDiminishingDecay * 100).round()}% do anterior. Vitória de time mais fraco vale mais; de time favorito, menos.',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Sua Nota Atual: ${nota.toStringAsFixed(1)}',
                style: const TextStyle(
                  color: AppColors.accentBlue,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(
            'Entendi',
            style: TextStyle(color: AppColors.accentBlue),
          ),
        ),
      ],
    ),
  );
}

Widget _buildBreakdownRow(String label, String value, Color valueColor) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 14)),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
  );
}

/// Seção "Nota do App" + "Como o Overall é calculado".
class PlayerOverallSection extends StatelessWidget {
  final double nota;
  final int overall;
  final Map<String, dynamic> playerStats;
  final Map<String, dynamic> advancedStats;
  final CommunityAttributes community;
  final Color Function(double rating) ratingColorBuilder;
  final VoidCallback onShowRatingBreakdown;

  const PlayerOverallSection({
    super.key,
    required this.nota,
    required this.overall,
    required this.playerStats,
    required this.advancedStats,
    required this.community,
    required this.ratingColorBuilder,
    required this.onShowRatingBreakdown,
  });

  Widget _statTile(String label, String value, {Color? color}) {
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: color ?? Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white54, fontSize: 10.5),
          ),
        ],
      ),
    );
  }

  Widget _overallRow(
    String label,
    String detail,
    String value, {
    Color valueColor = Colors.white,
    bool bold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: const TextStyle(color: Colors.white54, fontSize: 11),
                  ),
              ],
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: bold ? 18 : 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int games = playerStats['games'] ?? 0;
    final int wins = playerStats['wins'] ?? 0;
    final int draws = playerStats['draws'] ?? 0;
    final int losses = playerStats['losses'] ?? 0;
    final int goals = playerStats['goals'] ?? 0;
    final int assists = playerStats['assists'] ?? 0;
    final int yellow = playerStats['yellow'] ?? 0;
    final int red = playerStats['red'] ?? 0;

    final double app100 = appRatingTo100(nota);
    final double? comm = community.communityRating;
    final double commUsed = comm ?? kCommunityNeutral;
    final Color notaColor = ratingColorBuilder(nota);

    String commDetail;
    if (community.ratingOverride != null) {
      commDetail = 'Valor informado diretamente pelo admin';
    } else if (community.average != null) {
      commDetail = 'Média simples dos 6 atributos (${[for (final k in const ['pac', 'sho', 'pas', 'dri', 'def', 'phy']) attributeLabel(k)].join(', ')})';
    } else {
      commDetail =
          'Ainda sem avaliação da comunidade: usando ${kCommunityNeutral.round()} (neutro)';
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Nota do App ─────────────────────────────────
          Row(
            children: [
              const Icon(Icons.analytics, color: AppColors.accentBlue),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Nota do App (histórico completo)',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              GestureDetector(
                onTap: onShowRatingBreakdown,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: notaColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${nota.toStringAsFixed(1)} / 10',
                        style: const TextStyle(
                          color: AppColors.headerBlue,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.info_outline,
                        size: 14,
                        color: AppColors.headerBlue,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Calculada automaticamente a partir dos números coletados em todo o histórico de partidas (não muda com o filtro de período): resultados (vitórias, empates, derrotas), gols, assistências, cartões, gols contra, clean sheets, hat-tricks, gols da virada e gols decisivos.',
            style: TextStyle(color: Colors.white60, fontSize: 12, height: 1.35),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statTile('Jogos', '$games'),
              _statTile('Vitórias', '$wins', color: Colors.greenAccent),
              _statTile('Empates', '$draws'),
              _statTile('Derrotas', '$losses', color: Colors.redAccent),
              _statTile('Gols', '$goals'),
              _statTile('Assistências', '$assists', color: Colors.amber),
              _statTile('Gols contra', '${advancedStats['ownGoals'] ?? 0}'),
              _statTile('Amarelos', '$yellow', color: Colors.yellow),
              _statTile('Vermelhos', '$red', color: Colors.redAccent),
              _statTile('Clean sheets', '${advancedStats['cleanSheets'] ?? 0}'),
              _statTile('Hat-tricks', '${advancedStats['hatTricks'] ?? 0}'),
              _statTile(
                'Gols da virada',
                '${advancedStats['comebackGoals'] ?? 0}',
              ),
              _statTile(
                'Gols decisivos',
                '${advancedStats['clutchGoals'] ?? 0}',
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: onShowRatingBreakdown,
              icon: const Icon(Icons.help_outline, size: 16),
              label: const Text('Ver quanto vale cada número'),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.accentBlue,
                padding: const EdgeInsets.symmetric(horizontal: 0),
              ),
            ),
          ),
          const Divider(color: Colors.white12, height: 20),

          // ── Composição do Overall ───────────────────────
          const Row(
            children: [
              Icon(Icons.military_tech, color: Colors.amber),
              SizedBox(width: 8),
              Text(
                'Como o Overall é calculado',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _overallRow(
            'Nota do App × ${(kOverallAppWeight * 100).round()}%',
            'Nota do App (${nota.toStringAsFixed(1)}) × 10 = ${app100.toStringAsFixed(0)}',
            (app100 * kOverallAppWeight).toStringAsFixed(1),
          ),
          _overallRow(
            'Nota da Comunidade × ${(kOverallCommunityWeight * 100).round()}%',
            commDetail,
            (commUsed * kOverallCommunityWeight).toStringAsFixed(1),
          ),
          const Divider(color: Colors.white12, height: 16),
          _overallRow(
            'Overall',
            'Arredondado, de 0 a $kOverallMax',
            '$overall',
            valueColor: AppColors.highlightGreen,
            bold: true,
          ),
        ],
      ),
    );
  }
}
