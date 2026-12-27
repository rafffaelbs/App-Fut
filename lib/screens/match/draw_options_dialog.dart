import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../models/team_style.dart';
import '../../utils/team_balancer.dart';

void showSorteioOptionsDialog({
  required BuildContext context,
  required int totalPlayersPerTeam,
  required int activePlayersCount,
  required VoidCallback onDrawAll,
  required VoidCallback onDrawFirst,
}) {
  final int n = totalPlayersPerTeam * 2;
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        'Sorteio Nivelado',
        style: TextStyle(color: Colors.white),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.people, color: Colors.orangeAccent),
            title: const Text(
              'Sortear todos os jogadores',
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              activePlayersCount > n
                  ? 'Sorteia $n entre os $activePlayersCount presentes (quem desistiu fica de fora) e monta times equilibrados pelo Overall'
                  : 'Distribui os $activePlayersCount jogadores (sem os desistentes) em dois times equilibrados pelo Overall',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(ctx);
              onDrawAll();
            },
          ),
          const Divider(color: Colors.white24),
          ListTile(
            leading: const Icon(Icons.filter_list, color: Colors.greenAccent),
            title: Text(
              'Sortear os $n primeiros',
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              'Apenas os $n primeiros da chegada serão sorteados ($totalPlayersPerTeam por time)',
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
            onTap: () {
              Navigator.pop(ctx);
              onDrawFirst();
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(
            'Cancelar',
            style: TextStyle(color: Colors.white54),
          ),
        ),
      ],
    ),
  );
}

void showSplitSuggestionsDialog({
  required BuildContext context,
  required List<SplitResult> initialSuggestions,
  required Map<String, Map<String, dynamic>> byId,
  required TeamStyle leftStyle,
  required TeamStyle rightStyle,
  required List<SplitResult> Function() onRegenerate,
  required void Function(SplitResult split) onApply,
}) {
  List<SplitResult> suggestions = initialSuggestions;

  String firstNames(List<BalancePlayer> l) => l
      .map((bp) {
        final p = byId[bp.id]!;
        final first = p['name'].toString().split(' ')[0];
        return '$first ${bp.rating.round()}';
      })
      .join(' · ');

  String quality(double diff) {
    if (diff <= 1.0) return 'Super equilibrado';
    if (diff <= 2.5) return 'Equilibrado';
    return 'Mais ou menos';
  }

  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) => AlertDialog(
        backgroundColor: AppColors.headerBlue,
        title: const Text(
          'Sugestões de times',
          style: TextStyle(color: Colors.white),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: suggestions.length,
            itemBuilder: (c, i) {
              final s = suggestions[i];
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.deepBlue,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Opção ${i + 1} · ${quality(s.diff)} (dif. ${s.diff.toStringAsFixed(1)})',
                      style: const TextStyle(
                        color: Colors.orangeAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${leftStyle.dot} ${leftStyle.shortLabel} ${s.meanA.toStringAsFixed(1)}  (${s.eliteA} elite${s.eliteA == 1 ? '' : 's'})',
                      style: TextStyle(
                        color: leftStyle.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      firstNames(s.a),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rightStyle.dot} ${rightStyle.shortLabel} ${s.meanB.toStringAsFixed(1)}  (${s.eliteB} elite${s.eliteB == 1 ? '' : 's'})',
                      style: TextStyle(
                        color: rightStyle.accent,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      firstNames(s.b),
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(ctx);
                          onApply(s);
                        },
                        child: const Text('Usar esta'),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Cancelar',
              style: TextStyle(color: Colors.white54),
            ),
          ),
          TextButton(
            onPressed: () => setSt(() {
              suggestions = onRegenerate();
            }),
            child: const Text('Outras opções'),
          ),
        ],
      ),
    ),
  );
}

void showTeamDisbalanceDialog({
  required BuildContext context,
  required double diff,
  required double ratingRed,
  required double ratingWhite,
  required VoidCallback onRebalance,
  VoidCallback? onProceed,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: const Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orangeAccent, size: 28),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              "Times Desbalanceados",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "A diferença de força entre os times é muito grande: ${diff.toStringAsFixed(1)} pontos (${ratingRed.toStringAsFixed(1)} vs ${ratingWhite.toStringAsFixed(1)}).",
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 12),
          const Text(
            "Você gostaria de misturar os times para equilibrar a partida?",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(ctx);
            onProceed?.call();
          },
          child: const Text(
            "Não, manter assim",
            style: TextStyle(color: Colors.white54),
          ),
        ),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amber,
            foregroundColor: Colors.black,
          ),
          icon: const Icon(Icons.shuffle_rounded, size: 18),
          label: const Text(
            "Sim, misturar times",
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onRebalance();
            onProceed?.call();
          },
        ),
      ],
    ),
  );
}
