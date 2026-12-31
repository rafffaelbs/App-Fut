import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import 'app_scroll_edge_fade.dart';

/// Opção de filtro de período para [AppPeriodFilter].
class AppPeriodOption<T> {
  final T value;
  final String label;

  const AppPeriodOption({required this.value, required this.label});
}

/// Barra horizontal de chips de período (Temporada / Mês / Última pelada / etc.) (SH2).
class AppPeriodFilter<T> extends StatelessWidget {
  final List<AppPeriodOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry? padding;
  final bool showEdgeFade;

  const AppPeriodFilter({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.padding,
    this.showEdgeFade = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final radius = BorderRadius.circular(tokens.chipRadius);

    return AppScrollEdgeFade(
      enabled: showEdgeFade,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: padding,
        child: Row(
          children: [
            for (var i = 0; i < options.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              _PeriodChip(
                label: options[i].label,
                isSelected: options[i].value == selected,
                radius: radius,
                onTap: () => onChanged(options[i].value),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PeriodChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final BorderRadius radius;
  final VoidCallback onTap;

  const _PeriodChip({
    required this.label,
    required this.isSelected,
    required this.radius,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Ink(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? tokens.accentSoft : tokens.surface,
            borderRadius: radius,
            border: Border.all(
              color: isSelected ? tokens.accent : tokens.border,
              width: tokens.borderWidth,
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? tokens.accentText : tokens.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}
