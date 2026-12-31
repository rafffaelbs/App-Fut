import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../../utils/cosmetic_resolver.dart';
import '../../utils/overall_calculator.dart';
import '../player/fifa_card.dart';
import 'cosmetic_frame.dart';
import 'player_name_text.dart';
import 'player_avatar_frame.dart';
import 'stars_badge.dart';

import '../../services/avatar_style_manager.dart';

/// Peças compartilhadas por ranking, lista completa e Elenco, para que o
/// mesmo jogador tenha a mesma cara (cor + estrelas) em todo lugar.

ResolvedCosmetic cosmeticOfMap(Map<String, dynamic> p) =>
    resolveCosmetic(PlayerCosmetics.fromMap(p));

/// Avatar redondo com moldura cosmética e estilo visual de rating configurável
/// (Desligado, Auréola ou Fundo igual ao rating).
class RankAvatar extends StatelessWidget {
  final Map<String, dynamic> player;
  final double size;
  final bool glow;
  final bool? showTierBorder;
  final AvatarRatingStyle? ratingStyle;
  final AvatarContext contextType;

  const RankAvatar({
    super.key,
    required this.player,
    this.size = 40,
    this.glow = false,
    this.showTierBorder,
    this.ratingStyle,
    this.contextType = AvatarContext.ranking,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AvatarStyleManager.instance.changeNotifier,
      builder: (context, _, _) {
        final icon = player['icon'] as String?;
        final name = (player['name'] ?? '').toString();
        final hasIcon = icon != null && icon.isNotEmpty;
        final overall = playerOverallOf(player);
        final tierColor = overallColor(overall);
        final tier = tierForOverall(overall.round());
        final palette = cardPaletteFor(tier);

        // Resolve o estilo visual de rating:
        final style = ratingStyle ??
            (showTierBorder == false
                ? AvatarRatingStyle.off
                : AvatarStyleManager.instance.getStyle(contextType));

        final bool isBackground = style == AvatarRatingStyle.background;
        final bool isHalo = style == AvatarRatingStyle.halo;

        final tokens = context.appTokens;
        final Color fallbackLetterColor = isBackground
            ? palette.text
            : tokens.textPrimary;

        final Widget photoChild = hasIcon
            ? Image.asset(
                icon,
                fit: BoxFit.contain,
                gaplessPlayback: true,
                errorBuilder: (_, _, _) => Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: fallbackLetterColor,
                      fontWeight: FontWeight.bold,
                      fontSize: size * 0.4,
                    ),
                  ),
                ),
              )
            : Center(
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: TextStyle(
                    color: fallbackLetterColor,
                    fontWeight: FontWeight.bold,
                    fontSize: size * 0.4,
                  ),
                ),
              );

        final circle = Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isBackground ? null : tokens.surfaceAlt,
            gradient: isBackground
                ? LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: palette.gradient,
                  )
                : null,
          ),
          child: ClipOval(child: photoChild),
        );

        final avatar = isHalo
            ? Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tierColor,
                    width: tier == CardTier.legendary
                        ? 2.5
                        : (tier == CardTier.platinum ? 2.0 : 1.5),
                  ),
                  boxShadow: (glow || tier == CardTier.legendary)
                      ? [
                          BoxShadow(
                            color: tierColor.withValues(alpha: 0.35),
                            blurRadius: 5,
                            spreadRadius: 0.5,
                          ),
                        ]
                      : null,
                ),
                child: circle,
              )
            : circle;

        return CosmeticFrame(
          cosmetic: cosmeticOfMap(player),
          thickness: size >= 56 ? 2.5 : 2,
          gap: 1.5,
          glow: glow,
          child: avatar,
        );
      },
    );
  }
}

/// Nome cosmético + estrelas compactas (linha de lista).
class RankName extends StatelessWidget {
  final Map<String, dynamic> player;
  final TextStyle? style;
  final TextAlign? textAlign;
  final bool showStars;

  const RankName({
    super.key,
    required this.player,
    this.style,
    this.textAlign,
    this.showStars = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final c = cosmeticOfMap(player);
    final name = PlayerNameText(
      name: (player['name'] ?? '').toString(),
      cosmetic: c,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      textAlign: textAlign,
      style: (style ?? const TextStyle(fontSize: 14)).copyWith(
        color: tokens.textPrimary,
        fontWeight: FontWeight.w600,
      ),
    );
    if (!showStars || c.stars == 0) return name;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: name),
        const SizedBox(width: 4),
        StarsBadge(stars: c.stars, compact: true, size: 12),
      ],
    );
  }
}

/// Nota em pílula sólida (sem glow, texto branco).
class RatingPill extends StatelessWidget {
  final double rating;
  final double fontSize;
  final double minWidth;
  final EdgeInsetsGeometry padding;

  const RatingPill({
    super.key,
    required this.rating,
    this.fontSize = 14,
    this.minWidth = 40,
    this.padding = const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
  });

  /// Variante compacta centralizada para pódios (COM-04: `minWidth: 54`).
  const RatingPill.podium({
    super.key,
    required this.rating,
    this.fontSize = 13,
    this.minWidth = 54,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppThemeTokens.ratingPillColor(rating),
        borderRadius: BorderRadius.circular(tokens.ratingPillRadius),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: minWidth),
        child: Padding(
          padding: padding,
          child: Text(
            rating.toStringAsFixed(1),
            textAlign: TextAlign.center,
            style: tokens.numberStyle(
              fontSize: fontSize,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// "V 3  E 1  D 0", com letras (verde / cinza / vermelho).
/// Gols e assistências separados: `⚽ 2 · 👟 1` (mín. 10sp).
class GoalsAssistsText extends StatelessWidget {
  final int goals;
  final int assists;
  final double fontSize;

  const GoalsAssistsText({
    super.key,
    required this.goals,
    required this.assists,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Text(
      '⚽ $goals · 👟 $assists',
      style: TextStyle(
        fontFamily: tokens.bodyFontFamily,
        fontSize: fontSize < 10 ? 10 : fontSize,
        color: tokens.textMuted,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class WdlText extends StatelessWidget {
  final int wins;
  final int draws;
  final int losses;
  final double fontSize;

  const WdlText({
    super.key,
    required this.wins,
    required this.draws,
    required this.losses,
    this.fontSize = 12,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    TextSpan part(String letter, int n, Color color) => TextSpan(
          text: '$letter $n',
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        );
    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          fontSize: fontSize,
          color: tokens.textMuted,
        ),
        children: [
          part('V', wins, tokens.success),
          const TextSpan(text: '  '),
          part('E', draws, tokens.textMuted),
          const TextSpan(text: '  '),
          part('D', losses, tokens.error),
        ],
      ),
    );
  }
}

/// Peek da carta completa (mesmo componente do campo e do Elenco).
void showPlayerCardPeek(BuildContext context, Map<String, dynamic> player) {
  final rating = ((player['nota'] ?? player['rating'] ?? 6.0) as num).toDouble();
  final community = player['community'] as CommunityAttributes?;
  showDialog<void>(
    context: context,
    barrierColor: Colors.black87,
    builder: (ctx) => GestureDetector(
      onTap: () => Navigator.pop(ctx),
      behavior: HitTestBehavior.opaque,
      child: Center(
        child: SizedBox(
          width: FifaCard.designWidth * 1.4,
          height: FifaCard.designHeight * 1.4,
          child: FifaCard(
            name: (player['name'] ?? '').toString(),
            iconPath: player['icon'] as String?,
            overall: calculateOverall(appRating10: rating, community: community),
            attributes: community,
            frame: resolvePlayerFrame(player),
          ),
        ),
      ),
    ),
  );
}
