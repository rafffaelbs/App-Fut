import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Cartão individual de pódio (1º, 2º ou 3º lugar) padronizado (SH2).
class AppPodiumCard extends StatelessWidget {
  final int place;
  final String name;
  final String score;
  final String? placeLabel;
  final Widget? avatar;
  final double height;
  final VoidCallback? onTap;

  const AppPodiumCard({
    super.key,
    required this.place,
    required this.name,
    required this.score,
    this.placeLabel,
    this.avatar,
    this.height = 156,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isFirstHighlighted = place == 1 && tokens.highlightFirstPodium;
    final radius = BorderRadius.circular(tokens.cardRadius);

    final fg = isFirstHighlighted ? tokens.onAccent : tokens.textPrimary;
    final sub = isFirstHighlighted
        ? tokens.onAccent.withValues(alpha: 0.9)
        : tokens.textMuted;

    final Gradient? bgGradient =
        isFirstHighlighted && tokens.style == AppStyle.estadio
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [tokens.accent, tokens.accentDeep],
              )
            : null;

    final initial = name.trim().isNotEmpty ? name.trim()[0].toUpperCase() : '?';

    final hasPodiumFrame = tokens.podiumFrameWidth > 0;
    final isEditorial = tokens.style == AppStyle.jornal;
    final content = Container(
      constraints: BoxConstraints(minHeight: height),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: bgGradient == null
            ? (isFirstHighlighted ? tokens.accent : tokens.surface)
            : null,
        gradient: bgGradient,
        borderRadius: radius,
        border: isEditorial
            ? null
            : hasPodiumFrame
                ? Border.all(
                    color: tokens.podiumFrameColor,
                    width: tokens.podiumFrameWidth,
                  )
                : Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (avatar != null)
            avatar!
          else
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isFirstHighlighted
                    ? tokens.onAccent.withValues(alpha: 0.2)
                    : tokens.accentSoft,
                borderRadius: BorderRadius.circular(
                  switch (tokens.style) {
                    AppStyle.varzea => 0,
                    AppStyle.jornal => 0,
                    AppStyle.estadio => 4,
                    AppStyle.figurinha => 8,
                    _ => 19,
                  },
                ),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                  color: isFirstHighlighted ? tokens.onAccent : tokens.accentText,
                ),
              ),
            ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: fg,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            score,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.numberStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
          Text(
            placeLabel ?? '$placeº lugar',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              fontSize: 11,
              color: sub,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: content,
      ),
    );
  }
}

/// Linha de pódio alinhada pela base (2º, 1º, 3º) (SH2).
class AppPodiumRow extends StatelessWidget {
  final Widget first;
  final Widget second;
  final Widget third;
  final double spacing;

  const AppPodiumRow({
    super.key,
    required this.first,
    required this.second,
    required this.third,
    this.spacing = 8,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: second),
        SizedBox(width: spacing),
        Expanded(child: first),
        SizedBox(width: spacing),
        Expanded(child: third),
      ],
    );
  }
}
