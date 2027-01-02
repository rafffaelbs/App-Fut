import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Cartão padrão do App do Fut (SH2).
/// Aplica `surface`, `border`, `borderWidth`, `cardRadius` e `cardShadow` do estilo ativo.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final Color? color;
  final Gradient? gradient;
  final Color? borderColor;
  final double? borderWidth;
  final double? radius;
  final VoidCallback? onTap;
  final List<BoxShadow>? boxShadow;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.color,
    this.gradient,
    this.borderColor,
    this.borderWidth,
    this.radius,
    this.onTap,
    this.boxShadow,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final effectiveRadius = radius ?? tokens.cardRadius;
    final borderRadius = BorderRadius.circular(effectiveRadius);

    final isEditorial = tokens.style == AppStyle.jornal;
    final decoration = BoxDecoration(
      color: gradient == null ? (color ?? tokens.surface) : null,
      gradient: gradient,
      borderRadius: isEditorial ? null : borderRadius,
      border: isEditorial
          ? Border(
              top: BorderSide(
                color: borderColor ?? tokens.border,
                width: borderWidth ?? 2.0,
              ),
            )
          : Border.all(
              color: borderColor ?? tokens.border,
              width: borderWidth ?? tokens.borderWidth,
            ),
      boxShadow: boxShadow ?? tokens.cardShadow,
    );

    if (onTap == null) {
      return Container(
        margin: margin,
        padding: padding,
        decoration: decoration,
        child: child,
      );
    }

    return Container(
      margin: margin,
      decoration: decoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: borderRadius,
        child: InkWell(
          onTap: onTap,
          borderRadius: borderRadius,
          child: Padding(
            padding: padding ?? EdgeInsets.zero,
            child: child,
          ),
        ),
      ),
    );
  }
}
