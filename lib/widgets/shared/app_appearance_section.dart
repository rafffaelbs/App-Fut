import 'package:flutter/material.dart';

import '../../services/theme_manager.dart';
import '../../theme/app_theme_tokens.dart';
import 'app_card.dart';
import 'app_sheet_drag_handle.dart';

/// Abre a escolha de aparência numa folha inferior, para quem não tem
/// Configurações (site e membro comum do app).
Future<void> showAppearanceSheet(
  BuildContext context, {
  String storageLabel = 'neste aparelho',
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    constraints: const BoxConstraints(maxWidth: 480),
    // O Builder lê o tema de dentro da folha, para ela mudar na hora.
    builder: (_) => Builder(
      builder: (context) => Material(
        color: context.appTokens.bg,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.appTokens.cardRadius),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppSheetDragHandle(),
                AppAppearanceSection(storageLabel: storageLabel),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// Escolha de modo (claro/escuro), cor e estilo. Usada nas Configurações do
/// app e no ícone de paleta.
class AppAppearanceSection extends StatelessWidget {
  /// Onde a escolha fica guardada, para o texto de ajuda.
  final String storageLabel;

  const AppAppearanceSection({super.key, this.storageLabel = 'neste aparelho'});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return ValueListenableBuilder<AppThemeSelection>(
      valueListenable: ThemeManager.instance.listenable,
      builder: (context, selection, _) {
        return AppCard(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                    child: Icon(
                      Icons.color_lens_outlined,
                      color: tokens.accentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estilo, Cor e Modo',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'As alterações valem na hora e ficam salvas $storageLabel.',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(color: tokens.border, height: 1),
              const SizedBox(height: 12),
              Text(
                'Modo',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text('Escuro'),
                      icon: Icon(Icons.dark_mode_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text('Claro'),
                      icon: Icon(Icons.light_mode_outlined, size: 16),
                    ),
                  ],
                  selected: {
                    selection.isDark ? ThemeMode.dark : ThemeMode.light,
                  },
                  onSelectionChanged: (set) {
                    if (set.isNotEmpty) {
                      ThemeManager.instance.setMode(set.first);
                    }
                  },
                  style: ButtonStyle(
                    minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
                    fixedSize: const WidgetStatePropertyAll(Size.fromHeight(48)),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    visualDensity: VisualDensity.standard,
                    shape: WidgetStateProperty.all(
                      RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.controlRadius),
                      ),
                    ),
                    backgroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return tokens.accent;
                      }
                      return tokens.surfaceAlt;
                    }),
                    foregroundColor: WidgetStateProperty.resolveWith((states) {
                      if (states.contains(WidgetState.selected)) {
                        return tokens.onAccent;
                      }
                      return tokens.textMuted;
                    }),
                    side: WidgetStateProperty.all(
                      BorderSide(color: tokens.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Cor',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in AppThemeColor.values)
                    ChoiceChip(
                      key: ValueKey('theme_color_${c.id}'),
                      label: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: c == AppThemeColor.pretoBranco
                                  ? null
                                  : c.palette.main,
                              gradient: c == AppThemeColor.pretoBranco
                                  ? const LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      stops: [0.5, 0.5],
                                      colors: [
                                        Color(0xFF111827),
                                        Color(0xFFFFFFFF),
                                      ],
                                    )
                                  : null,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: c == AppThemeColor.pretoBranco
                                    ? (tokens.isDark
                                        ? Colors.white.withValues(alpha: 0.75)
                                        : const Color(0xFF475569))
                                    : Colors.white.withValues(alpha: 0.7),
                                width: 1,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(c.label, style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                      selected: selection.color == c,
                      selectedColor: tokens.accentSoft,
                      backgroundColor: tokens.surfaceAlt,
                      side: BorderSide(
                        color: selection.color == c
                            ? tokens.accent
                            : tokens.border,
                        width: selection.color == c ? 1.5 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                      ),
                      labelStyle: TextStyle(
                        color: selection.color == c
                            ? tokens.accentText
                            : tokens.textPrimary,
                        fontWeight: selection.color == c
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      onSelected: (_) => ThemeManager.instance.setColor(c),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Estilo',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in AppStyle.values)
                    ChoiceChip(
                      key: ValueKey('theme_style_${s.id}'),
                      label: Text(s.label, style: const TextStyle(fontSize: 12)),
                      selected: selection.style == s,
                      selectedColor: tokens.accentSoft,
                      backgroundColor: tokens.surfaceAlt,
                      side: BorderSide(
                        color: selection.style == s
                            ? tokens.accent
                            : tokens.border,
                        width: selection.style == s ? 1.5 : 1,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.chipRadius),
                      ),
                      labelStyle: TextStyle(
                        color: selection.style == s
                            ? tokens.accentText
                            : tokens.textPrimary,
                        fontWeight: selection.style == s
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                      onSelected: (_) => ThemeManager.instance.setStyle(s),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                selection.style.description,
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
            ],
          ),
        );
      },
    );
  }
}
