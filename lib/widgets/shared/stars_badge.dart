import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

/// Estrelas do Craque do Mês: 1–3 ★ individuais, 4–6 (ou [compact]) `★N`.
class StarsBadge extends StatelessWidget {
  final int stars;
  final bool compact;
  final double size;
  final Color? color;

  /// Cor da estrela no modo claro com contraste >= 4.5:1 sobre branco e creme (ES-01).
  static const lightModeColor = Color(0xFF92400E);

  const StarsBadge({
    super.key,
    required this.stars,
    this.compact = false,
    this.size = 12,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    if (stars <= 0) return const SizedBox.shrink();

    final resolvedColor = color ??
        (Theme.of(context).brightness == Brightness.light
            ? lightModeColor
            : AppColors.cosmeticStar);

    Widget star() =>
        Icon(Icons.star_rounded, color: resolvedColor, size: size);

    if (!compact && stars <= 3) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [for (var i = 0; i < stars; i++) star()],
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        star(),
        Text(
          '$stars',
          style: TextStyle(
            color: resolvedColor,
            fontSize: size < 10 ? 10 : size,
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ],
    );
  }
}
