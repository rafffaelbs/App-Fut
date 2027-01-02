import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Fundo decorativo do tema ativo.
///
/// No estilo [AppStyle.vidro], desenha o fundo base com duas manchas suaves em
/// degradê radial (`main` no alto à direita; `light` no claro / `deep` no
/// escuro embaixo à esquerda) e linhas verticais bem fracas a cada 130dp, sem
/// usar `BackdropFilter`. Nos demais estilos, usa `bgGradient` ou `bg`.
class AppThemeBackground extends StatelessWidget {
  final Widget child;

  const AppThemeBackground({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    if (tokens.style == AppStyle.vidro) {
      final p = tokens.themeColor.palette;
      final isDark = tokens.isDark;
      final isMonoDark =
          tokens.themeColor == AppThemeColor.pretoBranco && isDark;
      return CustomPaint(
        painter: _GlassBackgroundPainter(
          baseColor: tokens.bg,
          topRightColor: isMonoDark
              ? p.light.withValues(alpha: 0.14)
              : p.main.withValues(alpha: isDark ? 0.34 : 0.24),
          bottomLeftColor: isMonoDark
              ? p.light.withValues(alpha: 0.10)
              : (isDark ? p.deep : p.light)
                  .withValues(alpha: isDark ? 0.34 : 0.24),
          lineColor: isDark
              ? const Color(0x0DFFFFFF) // ~5% branco
              : const Color(0x0F0F172A), // ~6% escuro
        ),
        child: child,
      );
    }

    return Container(
      decoration: tokens.bgGradient != null
          ? BoxDecoration(gradient: tokens.bgGradient)
          : BoxDecoration(color: tokens.bg),
      child: child,
    );
  }
}

class _GlassBackgroundPainter extends CustomPainter {
  final Color baseColor;
  final Color topRightColor;
  final Color bottomLeftColor;
  final Color lineColor;

  const _GlassBackgroundPainter({
    required this.baseColor,
    required this.topRightColor,
    required this.bottomLeftColor,
    required this.lineColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = baseColor);

    final shortest = size.shortestSide > 0 ? size.shortestSide : 390.0;
    final topRightCenter = Offset(size.width * 0.92, size.height * 0.08);
    final topRightRadius = shortest * 0.95;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [topRightColor, topRightColor.withValues(alpha: 0)],
        ).createShader(
          Rect.fromCircle(center: topRightCenter, radius: topRightRadius),
        ),
    );

    final bottomLeftCenter = Offset(size.width * 0.08, size.height * 0.92);
    final bottomLeftRadius = shortest * 0.95;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          colors: [bottomLeftColor, bottomLeftColor.withValues(alpha: 0)],
        ).createShader(
          Rect.fromCircle(center: bottomLeftCenter, radius: bottomLeftRadius),
        ),
    );

    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 1.0;
    for (double x = 130; x < size.width; x += 130) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), linePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlassBackgroundPainter oldDelegate) {
    return baseColor != oldDelegate.baseColor ||
        topRightColor != oldDelegate.topRightColor ||
        bottomLeftColor != oldDelegate.bottomLeftColor ||
        lineColor != oldDelegate.lineColor;
  }
}
