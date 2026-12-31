import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Cabeçalho padronizado de página (SH2).
/// Adapta fundo, degradê, borda inferior, caixa alta e itálico ao estilo ativo.
class AppPageHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? leading;
  final List<Widget>? actions;
  final EdgeInsetsGeometry padding;

  const AppPageHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 14),
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final displayTitle = tokens.headerUppercase ? title.toUpperCase() : title;
    final fontSize = switch (tokens.style) {
      AppStyle.sumula => 22.0,
      AppStyle.estadio => 30.0,
      AppStyle.suave => 26.0,
      AppStyle.varzea => 26.0,
    };

    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.headerGradient == null ? tokens.headerBg : null,
        gradient: tokens.headerGradient,
        border: tokens.headerBorderWidth > 0
            ? Border(
                bottom: BorderSide(
                  color: tokens.headerBorderColor,
                  width: tokens.headerBorderWidth,
                ),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (leading != null) ...[
            leading!,
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  displayTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.displayStyle(
                    fontSize: fontSize,
                    color: tokens.headerText,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      fontSize: 12,
                      color: tokens.headerText.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Row(mainAxisSize: MainAxisSize.min, children: actions!),
          ],
        ],
      ),
    );
  }
}
