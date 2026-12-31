import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Opção de ordenação para [AppSortDropdown].
class AppSortOption<T> {
  final T value;
  final String label;

  const AppSortOption({required this.value, required this.label});
}

/// Linha padronizada "Ordenar por" + seletor dropdown (SH2).
class AppSortDropdown<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<AppSortOption<T>> options;
  final ValueChanged<T> onChanged;
  final EdgeInsetsGeometry? padding;

  const AppSortDropdown({
    super.key,
    this.label = 'Ordenar por',
    required this.value,
    required this.options,
    required this.onChanged,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final radius = BorderRadius.circular(tokens.controlRadius);

    return Padding(
      padding: padding ?? EdgeInsets.zero,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              fontSize: 12,
              color: tokens.textMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Container(
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: tokens.surface,
                borderRadius: radius,
                border: Border.all(
                  color: tokens.border,
                  width: tokens.borderWidth,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<T>(
                  value: value,
                  isDense: true,
                  dropdownColor: tokens.surface,
                  iconEnabledColor: tokens.textMuted,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                  items: [
                    for (final option in options)
                      DropdownMenuItem<T>(
                        value: option.value,
                        child: Text(
                          option.label,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (next) {
                    if (next != null) onChanged(next);
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
