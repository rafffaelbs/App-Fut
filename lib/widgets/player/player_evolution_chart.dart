import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../utils/player_session_summary.dart';
import '../../utils/rating_calculator.dart';
import 'player_sessions_list.dart';

/// Bloco "Evolução" da tela do jogador: abas Nota | Gols e Assist. | Peladas.
class PlayerEvolutionChart extends StatelessWidget {
  static const String tabNota = 'Nota';
  static const String tabGoals = 'G+A';
  static const String tabSessions = 'Peladas';

  final String chartMetric;
  final String chartPeriod;
  final bool chartAccumulated;
  final List<Map<String, dynamic>> chartData;
  final List<PlayerSessionSummary> sessionSummaries;
  final Map<String, String> sessionTitles;
  final ValueChanged<String> onMetricChanged;
  final ValueChanged<String> onPeriodChanged;
  final ValueChanged<bool> onAccumulatedChanged;

  const PlayerEvolutionChart({
    super.key,
    required this.chartMetric,
    required this.chartPeriod,
    required this.chartAccumulated,
    required this.chartData,
    required this.sessionSummaries,
    required this.sessionTitles,
    required this.onMetricChanged,
    required this.onPeriodChanged,
    required this.onAccumulatedChanged,
  });

  /// Transforma [chartData] em série "dia a dia" ou "acumulada".
  List<Map<String, dynamic>> _seriesFor(List<String> keys) {
    if (!chartAccumulated) return chartData;

    final List<Map<String, dynamic>> result = [];
    final Map<String, num> running = {for (final k in keys) k: 0};
    int runningGames = 0;
    double runningRatingSum = 0; // soma ponderada por jogos (para Nota)

    for (final item in chartData) {
      final Map<String, dynamic> acc = Map<String, dynamic>.from(item);
      for (final k in keys) {
        if (k == 'Nota') continue; // tratado à parte abaixo
        running[k] = (running[k] ?? 0) + (item[k] as num);
        acc[k] = running[k];
      }
      if (keys.contains('Nota')) {
        final int games = (item['games'] as int?) ?? 1;
        final double nota = (item['Nota'] as num).toDouble();
        runningRatingSum += nota * games;
        runningGames += games;
        acc['Nota'] = runningGames == 0
            ? nota
            : (runningRatingSum / runningGames);
      }
      result.add(acc);
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_graph, color: AppColors.accentBlue),
              SizedBox(width: 8),
              Text(
                'Evolução',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildEvolutionTabs(),
          const SizedBox(height: 16),
          if (chartMetric == tabSessions)
            PlayerSessionsList(
              summaries: sessionSummaries,
              titles: sessionTitles,
            )
          else
            _buildChartPanel(),
        ],
      ),
    );
  }

  /// Seletor de abas (estilo "segmentado") do bloco de evolução.
  Widget _buildEvolutionTabs() {
    const tabs = {
      tabNota: 'Nota',
      tabGoals: 'Gols e Assist.',
      tabSessions: 'Peladas',
    };
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (final e in tabs.entries)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onMetricChanged(e.key),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: chartMetric == e.key
                        ? AppColors.accentBlue.withOpacity(0.2)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    e.value,
                    style: TextStyle(
                      color: chartMetric == e.key
                          ? AppColors.accentBlue
                          : Colors.white54,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  /// Controles (sessão/mês e acumulado) + gráfico das abas Nota e Gols/Assist.
  Widget _buildChartPanel() {
    if (chartData.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(
          child: Text(
            'Jogue mais partidas para ver o gráfico.',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      );
    }

    final bool isNota = chartMetric == tabNota;
    final List<String> keys = isNota
        ? ['Nota']
        : ['G+A', 'Gols', 'Assistências'];
    final List<Map<String, dynamic>> series = _seriesFor(keys);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              height: 30,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                color: AppColors.deepBlue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  value: chartPeriod,
                  dropdownColor: AppColors.deepBlue,
                  icon: const Icon(
                    Icons.keyboard_arrow_down,
                    color: Colors.white54,
                    size: 16,
                  ),
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  items: ['Sessão', 'Mês']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      onPeriodChanged(v);
                    }
                  },
                ),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: () => onAccumulatedChanged(!chartAccumulated),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 22,
                    width: 22,
                    child: Checkbox(
                      value: chartAccumulated,
                      activeColor: AppColors.accentBlue,
                      checkColor: Colors.white,
                      side: const BorderSide(color: Colors.white38),
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      onChanged: (v) => onAccumulatedChanged(v ?? false),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text(
                    'Acumulado',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 220,
          child: isNota
              ? _buildSingleLineChart(series)
              : _buildGoalsAssistsChart(series),
        ),
        if (!isNota) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildLegendDot('G+A', AppColors.highlightBlue),
              const SizedBox(width: 16),
              _buildLegendDot('Gols', AppColors.highlightGreen),
              const SizedBox(width: 16),
              _buildLegendDot('Assistências', Colors.amberAccent),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildLegendDot(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildSingleLineChart(List<Map<String, dynamic>> series) {
    final List<FlSpot> spots = [];
    double maxY = kMaxRating;
    double minY = kMinRating;

    for (int i = 0; i < series.length; i++) {
      final double value = (series[i]['Nota'] as num).toDouble();
      spots.add(FlSpot(i.toDouble(), value));
    }

    const Color lineColor = Colors.amber;

    return LineChart(
      LineChartData(
        minY: minY,
        maxY: maxY,
        minX: 0,
        maxX: (spots.length - 1).toDouble(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 2.0,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: Colors.white10, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 32,
              getTitlesWidget: (value, _) => Text(
                value.toStringAsFixed(1),
                style: const TextStyle(color: Colors.white54, fontSize: 10),
                textAlign: TextAlign.right,
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, _) {
                final int i = value.toInt();
                if (i < 0 || i >= series.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    series[i]['label'],
                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: lineColor,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 4,
                color: lineColor,
                strokeWidth: 1.5,
                strokeColor: AppColors.headerBlue,
              ),
            ),
            belowBarData: BarAreaData(
              show: true,
              color: lineColor.withOpacity(0.15),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
              return LineTooltipItem(
                '${series[spot.x.toInt()]['label']}\n',
                const TextStyle(color: Colors.white70, fontSize: 10),
                children: [
                  TextSpan(
                    text: spot.y.toStringAsFixed(1),
                    style: const TextStyle(
                      color: lineColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildGoalsAssistsChart(List<Map<String, dynamic>> series) {
    List<FlSpot> spotsFor(String key) => [
      for (int i = 0; i < series.length; i++)
        FlSpot(i.toDouble(), (series[i][key] as num).toDouble()),
    ];

    final List<FlSpot> gaSpots = spotsFor('G+A');
    final List<FlSpot> golsSpots = spotsFor('Gols');
    final List<FlSpot> assistSpots = spotsFor('Assistências');

    double maxY = 0;
    for (final s in [...gaSpots, ...golsSpots, ...assistSpots]) {
      if (s.y > maxY) maxY = s.y;
    }
    maxY = (maxY + 2).ceilToDouble();

    Widget label(double value) => Text(
      value.toInt().toString(),
      style: const TextStyle(color: Colors.white54, fontSize: 10),
      textAlign: TextAlign.right,
    );

    return LineChart(
      LineChartData(
        minY: 0,
        maxY: maxY,
        minX: 0,
        maxX: (series.length - 1).toDouble(),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 1.0,
          getDrawingHorizontalLine: (_) =>
              const FlLine(color: Colors.white10, strokeWidth: 1),
        ),
        titlesData: FlTitlesData(
          show: true,
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, _) => label(value),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 22,
              interval: 1,
              getTitlesWidget: (value, _) {
                final int i = value.toInt();
                if (i < 0 || i >= series.length) return const SizedBox();
                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    series[i]['label'],
                    style: const TextStyle(color: Colors.white54, fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        borderData: FlBorderData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: golsSpots,
            isCurved: true,
            color: AppColors.highlightGreen,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 3,
                color: AppColors.highlightGreen,
                strokeWidth: 1,
                strokeColor: AppColors.headerBlue,
              ),
            ),
          ),
          LineChartBarData(
            spots: assistSpots,
            isCurved: true,
            color: Colors.amberAccent,
            barWidth: 2,
            isStrokeCapRound: true,
            dotData: FlDotData(
              show: true,
              getDotPainter: (_, __, ___, ____) => FlDotCirclePainter(
                radius: 3,
                color: Colors.amberAccent,
                strokeWidth: 1,
                strokeColor: AppColors.headerBlue,
              ),
            ),
          ),
          LineChartBarData(
            spots: gaSpots,
            isCurved: true,
            color: AppColors.highlightBlue,
            barWidth: 3,
            isStrokeCapRound: true,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.highlightBlue.withOpacity(0.10),
            ),
          ),
        ],
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            getTooltipItems: (touchedSpots) => touchedSpots.map((spot) {
              final String key = spot.barIndex == 0
                  ? 'Gols'
                  : spot.barIndex == 1
                  ? 'Assistências'
                  : 'G+A';
              final Color color = spot.barIndex == 0
                  ? AppColors.highlightGreen
                  : spot.barIndex == 1
                  ? Colors.amberAccent
                  : AppColors.highlightBlue;
              return LineTooltipItem(
                '${series[spot.x.toInt()]['label']}\n',
                const TextStyle(color: Colors.white70, fontSize: 10),
                children: [
                  TextSpan(
                    text: '$key: ${spot.y.toInt()}',
                    style: TextStyle(
                      color: color,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}
