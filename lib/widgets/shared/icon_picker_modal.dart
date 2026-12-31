import 'package:flutter/material.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';

void showIconPickerModal({
  required BuildContext context,
  required List<String> takenIcons,
  required void Function(String) onSelected,
  String? currentIcon,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      // Sort: available icons first, taken icons last
      final sortedIcons = List<String>.from(availablePlayerIcons)
        ..sort((a, b) {
          final aTaken = takenIcons.contains(a) && a != currentIcon;
          final bTaken = takenIcons.contains(b) && b != currentIcon;
          if (aTaken == bTaken) return a.compareTo(b);
          return aTaken ? 1 : -1;
        });

      return Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.cardRadius),
          ),
          border: Border(
            top: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: tokens.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              "Escolher Ícone",
              style: TextStyle(
                fontFamily: tokens.bodyFontFamily,
                color: tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 400,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                itemCount: (sortedIcons.length / 4).ceil(),
                itemBuilder: (ctx, rowIndex) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      children: List.generate(4, (colIndex) {
                        final iconIndex = rowIndex * 4 + colIndex;
                        if (iconIndex >= sortedIcons.length) {
                          return const Expanded(child: SizedBox());
                        }

                        final path = sortedIcons[iconIndex];
                        final bool selected = currentIcon == path;
                        final bool isTaken = takenIcons.contains(path) && path != currentIcon;

                        return Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: colIndex < 3 ? 12 : 0),
                            child: GestureDetector(
                              onTap: isTaken
                                  ? null
                                  : () {
                                      onSelected(path);
                                      Navigator.pop(ctx);
                                    },
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: selected
                                      ? tokens.accentSoft
                                      : (isTaken
                                          ? tokens.surfaceAlt.withValues(alpha: 0.5)
                                          : tokens.surfaceAlt),
                                  border: Border.all(
                                    color: selected
                                        ? tokens.accent
                                        : (isTaken ? Colors.transparent : tokens.border),
                                    width: selected ? 2 : 1,
                                  ),
                                ),
                                padding: const EdgeInsets.all(8),
                                child: Opacity(
                                  opacity: isTaken ? 0.2 : 1.0,
                                  child: Image.asset(
                                    path,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.person_outline,
                                      color: tokens.textMuted,
                                      size: 28,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}
