import 'package:flutter/material.dart';

import '../../utils/overall_calculator.dart';

/// Selo com o Overall (0-99) do jogador, na cor da faixa (bronze/prata/ouro/elite).
class OverallBadge extends StatelessWidget {
  final Map<String, dynamic> player;

  const OverallBadge({
    super.key,
    required this.player,
  });

  @override
  Widget build(BuildContext context) {
    final int ovr = playerOverallOf(player).round();
    final Color c = overallColor(ovr);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: c.withValues(alpha: 0.4)),
      ),
      child: Text(
        '$ovr',
        style: TextStyle(color: c, fontWeight: FontWeight.bold, fontSize: 12),
      ),
    );
  }
}
