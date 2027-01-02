import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Linha padronizada de jogador em listas de ranking / estatísticas (SH2).
class AppPlayerListRow extends StatelessWidget {
  final String? rank;
  final Widget? leading;
  final String name;
  final String? subtitle;
  final String? pillValue;
  final Color? pillColor;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showDivider;

  const AppPlayerListRow({
    super.key,
    this.rank,
    this.leading,
    required this.name,
    this.subtitle,
    this.pillValue,
    this.pillColor,
    this.trailing,
    this.onTap,
    this.showDivider = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isSeparated = tokens.style == AppStyle.suave;
    final radius = BorderRadius.circular(isSeparated ? 16 : 0);

    final rowContent = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (rank != null) ...[
            SizedBox(
              width: 24,
              child: Text(
                rank!,
                textAlign: TextAlign.center,
                style: tokens.numberStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: tokens.textMuted,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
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
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                if (subtitle != null && subtitle!.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      fontSize: 11,
                      color: tokens.textMuted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: 8),
            trailing!,
          ] else if (pillValue != null) ...[
            const SizedBox(width: 8),
            Container(
              constraints: const BoxConstraints(minWidth: 42),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: pillColor ?? tokens.accent,
                borderRadius: BorderRadius.circular(tokens.ratingPillRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                pillValue!,
                style: tokens.numberStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: pillColor != null ? Colors.white : tokens.onAccent,
                ),
              ),
            ),
          ],
        ],
      ),
    );

    final isEditorial = tokens.style == AppStyle.jornal;
    final dividerColor = isEditorial
        ? (tokens.isDark ? const Color(0xFF333333) : const Color(0xFFD9D9D4))
        : tokens.border;
    final decoration = BoxDecoration(
      color: tokens.surface,
      borderRadius: radius,
      border: isSeparated
          ? Border.all(color: tokens.border, width: tokens.borderWidth)
          : showDivider
              ? Border(
                  bottom: BorderSide(
                    color: dividerColor,
                    width: tokens.borderWidth,
                  ),
                )
              : null,
      boxShadow: isSeparated ? tokens.cardShadow : const [],
    );

    final child = Container(
      margin: isSeparated ? const EdgeInsets.only(bottom: 8) : EdgeInsets.zero,
      decoration: decoration,
      child: onTap == null
          ? rowContent
          : Material(
              color: Colors.transparent,
              borderRadius: radius,
              child: InkWell(
                onTap: onTap,
                borderRadius: radius,
                child: rowContent,
              ),
            ),
    );

    return child;
  }
}
