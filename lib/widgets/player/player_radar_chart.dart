import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

/// Gráfico radar "Perfil do Jogador" com Ataque, Visão, Defesa, Tática e Gana.
class PlayerRadarChart extends StatelessWidget {
  final Map<String, dynamic> playerStats;
  final Map<String, dynamic> advancedStats;

  const PlayerRadarChart({
    super.key,
    required this.playerStats,
    required this.advancedStats,
  });

  @override
  Widget build(BuildContext context) {
    final int games = playerStats['games'] ?? 0;
    if (games == 0) return const SizedBox();

    final int goals = playerStats['goals'] ?? 0;
    final int assists = playerStats['assists'] ?? 0;
    final int cleanSheets = advancedStats['cleanSheets'] ?? 0;
    final int teamGoals = advancedStats['totalTeamGoals'] ?? 0;
    final int wins = playerStats['wins'] ?? 0;
    final int draws = playerStats['draws'] ?? 0;

    double attackScore = (goals / games) * 100;
    if (attackScore > 100) attackScore = 100;

    double visionScore = (assists / games) * 100;
    if (visionScore > 100) visionScore = 100;

    double defenseScore = (cleanSheets / games) * 200;
    if (defenseScore > 100) defenseScore = 100;

    double tacticScore = 0;
    if (teamGoals > 0) {
      int indirectGoals = teamGoals - goals - assists;
      if (indirectGoals < 0) indirectGoals = 0;
      tacticScore = (indirectGoals / teamGoals) * 100;
    }

    double ganaScore = 0;
    if (games > 0) ganaScore = ((wins * 3 + draws * 1) / (games * 3)) * 100;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.radar, color: AppColors.accentBlue),
                  SizedBox(width: 8),
                  Text(
                    'Perfil do Jogador',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              IconButton(
                icon: const Icon(
                  Icons.info_outline,
                  color: Colors.white54,
                  size: 20,
                ),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      backgroundColor: AppColors.deepBlue,
                      title: const Text(
                        'Entenda o Gráfico',
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      content: const Text(
                        'Ataque: Média de Gols por jogo.\n\n'
                        'Visão: Média de Assistências por jogo.\n\n'
                        'Defesa: Frequência de jogos sem sofrer gol (Clean Sheets).\n\n'
                        'Tática: Porcentagem de gols do time sem sua participação direta.\n\n'
                        'Gana: Taxa de vitórias e empates (Aproveitamento).',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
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
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 220,
            child: RadarChart(
              RadarChartData(
                tickCount: 5,
                ticksTextStyle: const TextStyle(color: Colors.transparent),
                tickBorderData: const BorderSide(color: Colors.white12),
                gridBorderData: const BorderSide(
                  color: Colors.white24,
                  width: 1.5,
                ),
                radarBackgroundColor: Colors.transparent,
                borderData: FlBorderData(show: false),
                radarBorderData: const BorderSide(color: Colors.transparent),
                getTitle: (index, angle) {
                  final text = [
                    'Ataque',
                    'Visão',
                    'Defesa',
                    'Tática',
                    'Gana',
                  ][index];
                  return RadarChartTitle(text: text, angle: angle);
                },
                dataSets: [
                  RadarDataSet(
                    fillColor: AppColors.accentBlue.withValues(alpha: 0.4),
                    borderColor: AppColors.accentBlue,
                    entryRadius: 3,
                    dataEntries: [
                      RadarEntry(value: attackScore),
                      RadarEntry(value: visionScore),
                      RadarEntry(value: defenseScore),
                      RadarEntry(value: tacticScore),
                      RadarEntry(value: ganaScore),
                    ],
                  ),
                ],
              ),
              swapAnimationDuration: const Duration(milliseconds: 150),
              swapAnimationCurve: Curves.linear,
            ),
          ),
        ],
      ),
    );
  }
}
