import 'package:flutter/material.dart';

import 'app_theme_tokens.dart';

/// Construtor de temas do App do Fut (7 estilos × 7 cores × 2 modos = 98 combinações).
/// Usa fontes empacotadas em `assets/fonts/` (100% offline):
/// Súmula (Oswald + Inter), Estádio (Barlow Condensed + Inter),
/// Suave (Plus Jakarta Sans), Várzea (Archivo Black + Space Grotesk),
/// Figurinha (Baloo 2 + Nunito Sans), Jornal (Source Serif 4),
/// Vidro (Plus Jakarta Sans).
class AppTheme {
  static const uiFont = 'Inter';
  static const numberFont = 'Oswald';

  /// Algarismos tabulares: placar e notas não "pulam".
  static const tabularFigures = [FontFeature.tabularFigures()];

  /// Estilo para números (placar, OVR, notas). Nunca abaixo de 10sp.
  static TextStyle number({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color color = const Color(0xFFF1F5F9),
  }) {
    assert(fontSize >= 10, 'Nenhum texto abaixo de 10sp');
    return TextStyle(
      fontFamily: numberFont,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      fontFeatures: tabularFigures,
    );
  }

  /// Getter compatível com referências antigas (Súmula + Azul + Escuro).
  static ThemeData get dark => build(AppThemeSelection.personalDefault);

  /// Alias de compatibilidade.
  static ThemeData get darkTheme => dark;

  /// Constrói um [ThemeData] Material 3 completo para a seleção informada.
  static ThemeData build(AppThemeSelection selection) {
    final tokens = AppThemeTokens.fromSelection(selection);
    final isDark = tokens.isDark;
    final brightness = tokens.brightness;

    final scheme = ColorScheme.fromSeed(
      seedColor: tokens.accent,
      brightness: brightness,
    ).copyWith(
      primary: tokens.accent,
      onPrimary: tokens.onAccent,
      secondary: tokens.accentText,
      onSecondary: isDark ? const Color(0xFF0C1016) : Colors.white,
      primaryContainer: tokens.accentSoft,
      onPrimaryContainer: tokens.accentText,
      surface: tokens.surface,
      surfaceContainerHighest: tokens.surfaceAlt,
      onSurface: tokens.textPrimary,
      onSurfaceVariant: tokens.textMuted,
      outline: tokens.border,
      outlineVariant: tokens.border,
      error: tokens.error,
      onError: Colors.white,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: tokens.bodyFontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: tokens.bg,
    );

    final borderShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.cardRadius),
      side: BorderSide(color: tokens.border, width: tokens.borderWidth),
    );

    final controlShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
    );

    return base.copyWith(
      extensions: [tokens],
      textTheme: base.textTheme.apply(
        fontFamily: tokens.bodyFontFamily,
        bodyColor: tokens.textPrimary,
        displayColor: tokens.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.headerBg == Colors.transparent
            ? tokens.surface
            : tokens.headerBg,
        foregroundColor: tokens.headerText,
        iconTheme: IconThemeData(color: tokens.headerText),
        actionsIconTheme: IconThemeData(color: tokens.headerText),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: tokens.displayStyle(
          fontSize: tokens.style == AppStyle.estadio ? 24 : 20,
          color: tokens.headerText,
        ),
      ),
      cardTheme: CardThemeData(
        color: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: borderShape,
        margin: EdgeInsets.zero,
      ),
      dividerTheme: DividerThemeData(
        color: tokens.border,
        thickness: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: borderShape,
        titleTextStyle: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          color: tokens.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          color: tokens.textMuted,
          fontSize: 14,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.cardRadius),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: tokens.accentSoft,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        type: BottomNavigationBarType.fixed,
        backgroundColor: tokens.surface,
        selectedItemColor: tokens.accentText,
        unselectedItemColor: tokens.textMuted,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: tokens.accent,
        foregroundColor: tokens.onAccent,
        shape: controlShape,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: tokens.surfaceAlt,
        selectedColor: tokens.accentSoft,
        side: BorderSide(color: tokens.border, width: 1),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.chipRadius),
        ),
        labelStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 12,
          fontFamily: tokens.bodyFontFamily,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surfaceAlt,
        hintStyle: TextStyle(color: tokens.textMuted),
        labelStyle: TextStyle(color: tokens.textMuted),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(color: tokens.accent, width: 1.5),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.onAccent,
          elevation: 0,
          shape: controlShape,
          textStyle: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: tokens.onAccent,
          shape: controlShape,
          textStyle: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: tokens.accentText,
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          shape: controlShape,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.accentText,
          shape: controlShape,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.onAccent;
          return tokens.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.surfaceAlt;
        }),
        trackOutlineColor: WidgetStateProperty.all(tokens.border),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? tokens.surfaceAlt : const Color(0xFF0F172A),
        contentTextStyle: const TextStyle(color: Colors.white),
        shape: controlShape,
      ),
    );
  }
}
