import 'package:flutter/material.dart';

import '../../models/team_style.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/team_balancer.dart';

void showSorteioOptionsDialog({
  required BuildContext context,
  required int totalPlayersPerTeam,
  required int activePlayersCount,
  required VoidCallback onDrawAll,
  required VoidCallback onDrawFirst,
  bool initialAvoidRepeatPairs = false,
  ValueChanged<bool>? onAvoidRepeatPairsChanged,
}) {
  final int n = totalPlayersPerTeam * 2;
  bool avoidRepeatPairs = initialAvoidRepeatPairs;
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSt) {
        final tokens = ctx.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            'Sorteio Nivelado',
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Evitar duplas repetidas',
                  style: TextStyle(color: tokens.textPrimary, fontSize: 14),
                ),
                subtitle: Text(
                  'Entre times equilibrados, prefere repetir menos duplas das últimas peladas',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                value: avoidRepeatPairs,
                activeThumbColor: tokens.accentText,
                onChanged: (value) {
                  setSt(() => avoidRepeatPairs = value);
                  onAvoidRepeatPairsChanged?.call(value);
                },
              ),
              Divider(color: tokens.border),
              ListTile(
                leading: Icon(Icons.people, color: tokens.warning),
                title: Text(
                  'Sortear todos os jogadores',
                  style: TextStyle(color: tokens.textPrimary),
                ),
                subtitle: Text(
                  activePlayersCount > n
                      ? 'Sorteia $n entre os $activePlayersCount presentes (quem desistiu fica de fora) e monta times equilibrados pelo Overall'
                      : 'Distribui os $activePlayersCount jogadores (sem os desistentes) em dois times equilibrados pelo Overall',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onDrawAll();
                },
              ),
              Divider(color: tokens.border),
              ListTile(
                leading: Icon(Icons.filter_list, color: tokens.success),
                title: Text(
                  'Sortear os $n primeiros',
                  style: TextStyle(color: tokens.textPrimary),
                ),
                subtitle: Text(
                  'Apenas os $n primeiros da chegada serão sorteados ($totalPlayersPerTeam por time)',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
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
              child: Text(
                'Cancelar',
                style: TextStyle(color: tokens.textMuted),
              ),
            ),
          ],
        );
      },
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
      builder: (ctx, setSt) {
        final tokens = ctx.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            'Sugestões de times',
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: suggestions.length,
              itemBuilder: (c, i) {
                final s = suggestions[i];
                final leftColor = leftStyle.color.computeLuminance() > 0.8 && !tokens.isDark
                    ? tokens.textPrimary
                    : leftStyle.accent;
                final rightColor = rightStyle.color.computeLuminance() > 0.8 && !tokens.isDark
                    ? tokens.textPrimary
                    : rightStyle.accent;
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    borderRadius: BorderRadius.circular(tokens.cardRadius),
                    border: Border.all(color: tokens.border, width: tokens.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Opção ${i + 1} · ${quality(s.diff)} (dif. ${s.diff.toStringAsFixed(1)})',
                        style: TextStyle(
                          color: tokens.warning,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${leftStyle.dot} ${leftStyle.shortLabel} ${s.meanA.toStringAsFixed(1)}  (${s.eliteA} elite${s.eliteA == 1 ? '' : 's'})',
                        style: TextStyle(
                          color: leftColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        firstNames(s.a),
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${rightStyle.dot} ${rightStyle.shortLabel} ${s.meanB.toStringAsFixed(1)}  (${s.eliteB} elite${s.eliteB == 1 ? '' : 's'})',
                        style: TextStyle(
                          color: rightColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        firstNames(s.b),
                        style: TextStyle(
                          color: tokens.textMuted,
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
                          child: Text(
                            'Usar esta',
                            style: TextStyle(color: tokens.accentText),
                          ),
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
              child: Text(
                'Cancelar',
                style: TextStyle(color: tokens.textMuted),
              ),
            ),
            TextButton(
              onPressed: () => setSt(() {
                suggestions = onRegenerate();
              }),
              child: Text(
                'Outras opções',
                style: TextStyle(color: tokens.accentText),
              ),
            ),
          ],
        );
      },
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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: tokens.warning, size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                "Times Desbalanceados",
                style: TextStyle(
                  color: tokens.textPrimary,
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
              style: TextStyle(color: tokens.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 12),
            Text(
              "Você gostaria de misturar os times para equilibrar a partida?",
              style: TextStyle(
                color: tokens.textPrimary,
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
            child: Text(
              "Não, manter assim",
              style: TextStyle(color: tokens.textMuted),
            ),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD97706),
              foregroundColor: Colors.white,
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
      );
    },
  );
}
