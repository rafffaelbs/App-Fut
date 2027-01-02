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

    final bottomBar = buildAppHeaderBottomBar(tokens);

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

/// Barra inferior compartilhada de cabeçalho/AppBar:
/// - Jornal: linha dupla editorial com `tokens.headerBorderWidth` (6dp).
/// - Figurinha: faixa de moldura `tokens.headerBorderWidth` (6dp).
/// - Estádio/Várzea/Súmula: barra sólida.
Widget? buildAppHeaderBottomBar(AppThemeTokens tokens) {
  if (tokens.headerBorderWidth <= 0) return null;
  if (tokens.style == AppStyle.jornal) {
    return SizedBox(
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
    );
  }
  return Container(
    width: double.infinity,
    height: tokens.headerBorderWidth,
    color: tokens.headerBorderColor,
  );
}

/// `PreferredSizeWidget` pronto para o `bottom` de um `AppBar`.
PreferredSizeWidget? appHeaderBottomPreferredSize(AppThemeTokens tokens) {
  final bar = buildAppHeaderBottomBar(tokens);
  if (bar == null) return null;
  return PreferredSize(
    preferredSize: Size.fromHeight(tokens.headerBorderWidth),
    child: bar,
  );
}

/// Formato de borda inferior arredondada do `AppBar` (ex.: Figurinha 18dp).
ShapeBorder? appHeaderShape(AppThemeTokens tokens) {
  if (tokens.headerBottomRadius <= 0) return null;
  return RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      bottom: Radius.circular(tokens.headerBottomRadius),
    ),
  );
}

/// Cor de fundo do `AppBar` respeitando `headerGradient` e `headerBg`.
Color appHeaderBackgroundColor(AppThemeTokens tokens) {
  if (tokens.headerGradient != null) return Colors.transparent;
  return tokens.headerBg == Colors.transparent
      ? tokens.surface
      : tokens.headerBg;
}

/// `flexibleSpace` do `AppBar` com suporte a degradê (Estádio) e recorte
/// inferior arredondado (Figurinha).
Widget? appHeaderFlexibleSpace(AppThemeTokens tokens) {
  if (tokens.headerGradient == null) return null;
  final gradientBox = Container(
    decoration: BoxDecoration(gradient: tokens.headerGradient),
  );
  if (tokens.headerBottomRadius > 0) {
    return ClipRRect(
      borderRadius: BorderRadius.vertical(
        bottom: Radius.circular(tokens.headerBottomRadius),
      ),
      child: gradientBox,
    );
  }
  return gradientBox;
}
