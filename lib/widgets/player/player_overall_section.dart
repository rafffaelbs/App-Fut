import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../../utils/attribute_labels.dart';
import '../../utils/overall_calculator.dart';
import '../../utils/rating_calculator.dart';
import '../shared/app_card.dart';

String _sg(double v) =>
    v >= 0 ? '+${v.toStringAsFixed(1)}' : v.toStringAsFixed(1);

/// Diálogo explicativo da composição da Nota do App.
void showPlayerRatingBreakdownDialog(BuildContext context, double nota) {
  showDialog(
    context: context,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          'Composição da Nota do App',
          style: TextStyle(color: tokens.textPrimary),
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Cada partida começa com a Nota Base (${kRatingBase.toStringAsFixed(1)}) e recebe ajustes pelo que você fez em campo. A nota exibida é a média das suas últimas $kFormWindowGames partidas (com menos de $kFormAnchorGames jogos, ela é puxada para a base).',
                style: TextStyle(color: tokens.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              _buildBreakdownRow(
                tokens,
                'Nota Base',
                kRatingBase.toStringAsFixed(1),
                tokens.textPrimary,
              ),
              _buildBreakdownRow(
                tokens,
                'Gol feito',
                _sg(kWeightGoal),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Assistência',
                _sg(kWeightAssist),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Vitória',
                _sg(kResultImpactWin),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Derrota',
                _sg(kResultImpactLoss),
                tokens.error,
              ),
              _buildBreakdownRow(
                tokens,
                'Sequência de vitórias (2 / 3+)',
                '${_sg(kStreakBonus2Wins)} / ${_sg(kStreakBonus3PlusWins)}',
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Saldo de gols (por gol)',
                '±${kGoalDiffImpact.toStringAsFixed(1)}',
                tokens.textMuted,
              ),
              _buildBreakdownRow(
                tokens,
                'Clean sheet',
                _sg(kBonusCleanSheet),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Gol sofrido (por gol)',
                _sg(kWeightConceded),
                tokens.error,
              ),
              _buildBreakdownRow(
                tokens,
                'Hat-trick (3+ gols)',
                _sg(kBonusHatTrick),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                '3+ assistências',
                _sg(kBonusPlaymaker),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Gol da virada',
                _sg(kBonusComebackGoal),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Gol decisivo (fim de jogo)',
                _sg(kBonusClutchGoal),
                tokens.accentText,
              ),
              _buildBreakdownRow(
                tokens,
                'Cartão amarelo',
                _sg(kWeightYellowCard),
                tokens.warning,
              ),
              _buildBreakdownRow(
                tokens,
                'Cartão vermelho',
                _sg(kWeightRedCard),
                tokens.error,
              ),
              _buildBreakdownRow(
                tokens,
                'Gol contra',
                _sg(kWeightOwnGoal),
                tokens.error,
              ),
              Divider(color: tokens.border, height: 24),
              Text(
                '* Gols e assistências extras na mesma partida valem ${(kDiminishingDecay * 100).round()}% do anterior. Vitória de time mais fraco vale mais; de time favorito, menos.',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 11,
                  fontStyle: FontStyle.italic,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Sua Nota Atual: ${nota.toStringAsFixed(1)}',
                  style: TextStyle(
                    color: tokens.accentText,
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
            child: Text(
              'Entendi',
              style: TextStyle(color: tokens.accentText),
            ),
          ),
        ],
      );
    },
  );
}

Widget _buildBreakdownRow(
  AppThemeTokens tokens,
  String label,
  String value,
  Color valueColor,
) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: tokens.textPrimary, fontSize: 14)),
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

  Widget _statTile(
    AppThemeTokens tokens,
    String label,
    String value, {
    Color? color,
  }) {
    return Container(
      width: 96,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: tokens.numberStyle(
              color: color ?? tokens.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _overallRow(
    AppThemeTokens tokens,
    String label,
    String detail,
    String value, {
    Color? valueColor,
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
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: bold ? FontWeight.bold : FontWeight.w500,
                  ),
                ),
                if (detail.isNotEmpty)
                  Text(
                    detail,
                    style: TextStyle(color: tokens.textMuted, fontSize: 11),
                  ),
              ],
            ),
          ),
          Text(
            value,
            style: tokens.numberStyle(
              color: valueColor ?? tokens.textPrimary,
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
    final tokens = context.appTokens;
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
    final Color onNotaColor =
        notaColor.computeLuminance() > 0.45 ? const Color(0xFF0F172A) : Colors.white;

    String commDetail;
    if (community.ratingOverride != null) {
      commDetail = 'Valor informado diretamente pelo admin';
    } else if (community.average != null) {
      commDetail =
          'Média simples dos 6 atributos (${[for (final k in const ['pac', 'sho', 'pas', 'dri', 'def', 'phy']) attributeLabel(k)].join(', ')})';
    } else {
      commDetail =
          'Ainda sem avaliação da comunidade: usando ${kCommunityNeutral.round()} (neutro)';
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Nota do App ─────────────────────────────────
          Row(
            children: [
              Icon(Icons.analytics, color: tokens.accentText),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nota do App',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Histórico completo',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: onShowRatingBreakdown,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: notaColor,
                    borderRadius:
                        BorderRadius.circular(tokens.ratingPillRadius),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${nota.toStringAsFixed(1)} / 10',
                        style: TextStyle(
                          color: onNotaColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.info_outline,
                        size: 14,
                        color: onNotaColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Calculada automaticamente a partir dos números coletados em todo o histórico de partidas (não muda com o filtro de período): resultados (vitórias, empates, derrotas), gols, assistências, cartões, gols contra, clean sheets, hat-tricks, gols da virada e gols decisivos.',
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 12,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _statTile(tokens, 'Jogos', '$games'),
              _statTile(tokens, 'Vitórias', '$wins', color: tokens.success),
              _statTile(tokens, 'Empates', '$draws'),
              _statTile(tokens, 'Derrotas', '$losses', color: tokens.error),
              _statTile(tokens, 'Gols', '$goals'),
              _statTile(tokens, 'Assistências', '$assists', color: tokens.warning),
              _statTile(
                  tokens, 'Gols contra', '${advancedStats['ownGoals'] ?? 0}'),
              _statTile(tokens, 'Amarelos', '$yellow', color: tokens.warning),
              _statTile(tokens, 'Vermelhos', '$red', color: tokens.error),
              _statTile(tokens, 'Clean sheets',
                  '${advancedStats['cleanSheets'] ?? 0}'),
              _statTile(
                  tokens, 'Hat-tricks', '${advancedStats['hatTricks'] ?? 0}'),
              _statTile(
                tokens,
                'Gols da virada',
                '${advancedStats['comebackGoals'] ?? 0}',
              ),
              _statTile(
                tokens,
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
                foregroundColor: tokens.accentText,
                padding: const EdgeInsets.symmetric(horizontal: 0),
              ),
            ),
          ),
          Divider(color: tokens.border, height: 20),

          // ── Composição do Overall ───────────────────────
          Row(
            children: [
              Icon(Icons.military_tech, color: tokens.warning),
              const SizedBox(width: 8),
              Text(
                'Como o Overall é calculado',
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _overallRow(
            tokens,
            'Nota do App × ${(kOverallAppWeight * 100).round()}%',
            'Nota do App (${nota.toStringAsFixed(1)}) × 10 = ${app100.toStringAsFixed(0)}',
            (app100 * kOverallAppWeight).toStringAsFixed(1),
          ),
          _overallRow(
            tokens,
            'Nota da Comunidade × ${(kOverallCommunityWeight * 100).round()}%',
            commDetail,
            (commUsed * kOverallCommunityWeight).toStringAsFixed(1),
          ),
          Divider(color: tokens.border, height: 16),
          _overallRow(
            tokens,
            'Overall',
            'Arredondado, de 0 a $kOverallMax',
            '$overall',
            valueColor: tokens.success,
            bold: true,
          ),
        ],
      ),
    );
  }
}
