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
    final displayTitle = tokens.formatTitle(title);
    final fontSize = switch (tokens.style) {
      AppStyle.sumula => 22.0,
      AppStyle.estadio => 30.0,
      AppStyle.suave => 26.0,
      AppStyle.varzea => 21.0,
      AppStyle.figurinha => 26.0,
      AppStyle.jornal => 26.0,
      AppStyle.vidro => 26.0,
    };

    final bottomRadius = tokens.headerBottomRadius > 0
        ? BorderRadius.vertical(
            bottom: Radius.circular(tokens.headerBottomRadius),
          )
        : null;

    final row = Padding(
      padding: padding,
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

    final bottomBar = tokens.headerBorderWidth > 0
        ? (tokens.style == AppStyle.jornal
            ? SizedBox(
                width: double.infinity,
                height: tokens.headerBorderWidth,
                child: Column(
                  children: [
                    Container(
                      width: double.infinity,
                      height: 2,
                      color: tokens.headerBorderColor,
                    ),
                    const Spacer(),
                    Container(
                      width: double.infinity,
                      height: 2,
                      color: tokens.headerBorderColor,
                    ),
                  ],
                ),
              )
            : Container(
                width: double.infinity,
                height: tokens.headerBorderWidth,
                color: tokens.headerBorderColor,
              ))
        : null;

    final body = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.headerGradient == null ? tokens.headerBg : null,
        gradient: tokens.headerGradient,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row,
          ?bottomBar,
        ],
      ),
    );

    if (bottomRadius != null) {
      return ClipRRect(
        borderRadius: bottomRadius,
        child: body,
      );
    }

    return body;
  }
}
