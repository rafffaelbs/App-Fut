import 'package:flutter/material.dart';

import '../../models/team_style.dart';
import '../../theme/app_theme_tokens.dart';

/// Ícone do uniforme do time (camisa, colete, sem camisa, sem colete, com camisa).
/// Desenhado em código: não precisa de imagens.
class TeamKitIcon extends StatelessWidget {
  final TeamStyle style;
  final double size;

  const TeamKitIcon({super.key, required this.style, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isLightKit = style.color.computeLuminance() > 0.82;
    final Color? outlineColor;
    if (style.kit == TeamKit.any) {
      outlineColor =
          tokens.isDark ? const Color(0xff64748b) : const Color(0xff475569);
    } else if (isLightKit) {
      outlineColor = tokens.whiteTeamBorder;
    } else {
      outlineColor = null;
    }
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: TeamKitPainter(style, outlineOverride: outlineColor),
      ),
    );
  }
}

class TeamKitPainter extends CustomPainter {
  final TeamStyle style;
  final Color? outlineOverride;
  TeamKitPainter(this.style, {this.outlineOverride});

  // Desenho feito numa grade de 24x24.
  static Path shirtPath() => Path()
    ..moveTo(8, 3)
    ..quadraticBezierTo(12, 7, 16, 3)
    ..lineTo(21, 6)
    ..lineTo(23, 11)
    ..lineTo(19.5, 12.5)
    ..lineTo(19.5, 21)
    ..lineTo(4.5, 21)
    ..lineTo(4.5, 12.5)
    ..lineTo(1, 11)
    ..lineTo(3, 6)
    ..close();

  static Path vestPath() => Path()
    ..moveTo(7, 3)
    ..lineTo(9.5, 3)
    ..quadraticBezierTo(12, 10, 14.5, 3)
    ..lineTo(17, 3)
    ..quadraticBezierTo(17.5, 8, 20.5, 10)
    ..lineTo(20.5, 21)
    ..lineTo(3.5, 21)
    ..lineTo(3.5, 10)
    ..quadraticBezierTo(6.5, 8, 7, 3)
    ..close();

  static Path torsoPath() => Path()
    ..moveTo(3.5, 21)
    ..quadraticBezierTo(3.5, 13, 12, 13)
    ..quadraticBezierTo(20.5, 13, 20.5, 21)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);

    final effectiveOutline = outlineOverride ?? style.outline;
    final fill = Paint()
      ..style = PaintingStyle.fill
      ..color = style.color;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = outlineOverride != null ? 1.5 : 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = effectiveOutline;

    switch (style.kit) {
      case TeamKit.shirt:
        canvas.drawPath(shirtPath(), fill);
        canvas.drawPath(shirtPath(), line);
        break;
      case TeamKit.vest:
        canvas.drawPath(vestPath(), fill);
        canvas.drawPath(vestPath(), line);
        // Faixa do colete (detalhe para diferenciar da camisa).
        canvas.drawLine(
          const Offset(3.5, 16),
          const Offset(20.5, 16),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = style.onColor.withValues(alpha: 0.35),
        );
        break;
      case TeamKit.bare:
        canvas.drawPath(torsoPath(), fill);
        canvas.drawCircle(const Offset(12, 7), 3.6, fill);
        canvas.drawPath(torsoPath(), line);
        canvas.drawCircle(const Offset(12, 7), 3.6, line);
        break;
      case TeamKit.plain:
        // Camisa só de contorno = roupa livre (sem colete).
        canvas.drawPath(
          shirtPath(),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..strokeJoin = StrokeJoin.round
            ..color = outlineOverride ?? style.color,
        );
        break;
      case TeamKit.any:
        // Camisa cheia em cinza claro com contorno = qualquer camisa.
        canvas.drawPath(shirtPath(), fill);
        canvas.drawPath(shirtPath(), line);
        break;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant TeamKitPainter old) =>
      old.style != style || old.outlineOverride != outlineOverride;
}
