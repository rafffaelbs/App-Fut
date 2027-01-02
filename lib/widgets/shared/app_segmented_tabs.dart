import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Item de aba para [AppSegmentedTabs].
class AppTabItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const AppTabItem({
    required this.value,
    required this.label,
    this.icon,
  });
}

/// Seletor segmentado de abas padronizado (SH2).
class AppSegmentedTabs<T> extends StatelessWidget {
  final List<AppTabItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry? margin;

  const AppSegmentedTabs({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isEditorial = tokens.style == AppStyle.jornal;
    final radius = BorderRadius.circular(tokens.controlRadius);

    return Container(
      margin: margin,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: isEditorial ? null : radius,
        border: isEditorial
            ? Border(
                top: BorderSide(color: tokens.border, width: 1),
                bottom: BorderSide(color: tokens.border, width: 2),
              )
            : Border.all(
                color: tokens.border,
                width: tokens.borderWidth,
              ),
      ),
      child: Row(
        children: [
          for (final item in items) ...[
            Expanded(
              child: _AppSegmentedTabButton<T>(
                item: item,
                isSelected: item.value == selected,
                onTap: () => onChanged(item.value),
              ),
            ),
            if (item != items.last) const SizedBox(width: 4),
          ],
        ],
      ),
    );
  }
}

class _AppSegmentedTabButton<T> extends StatelessWidget {
  final AppTabItem<T> item;
  final bool isSelected;
  final VoidCallback onTap;

  const _AppSegmentedTabButton({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final radius = BorderRadius.circular(tokens.controlRadius);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          height: 40,
          decoration: BoxDecoration(
            borderRadius: radius,
            color: isSelected && tokens.accentGradient == null
                ? tokens.accent
                : isSelected
                    ? null
                    : Colors.transparent,
            gradient: isSelected ? tokens.accentGradient : null,
          ),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (item.icon != null) ...[
                    Icon(
                      item.icon,
                      size: 16,
                      color: isSelected ? tokens.onAccent : tokens.textMuted,
                    ),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 13,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w600,
                        color: isSelected ? tokens.onAccent : tokens.textMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
