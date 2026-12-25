import 'package:flutter/material.dart';

/// Paleta escura neutra do app público **Pelada Raiz**.
///
/// Inspiração geral em apps de placar/estatísticas esportivas (superfícies
/// grafite escuras, alto contraste de leitura e acento verde de gramado),
/// com identidade própria e independente de `AppColors` / `AppTheme`.
class NeutralColors {
  const NeutralColors._();

  // --- Fundos e Superfícies ---
  static const background = Color(0xFF0E1114);
  static const surface = Color(0xFF161B20);
  static const surfaceSubtle = Color(0xFF1E252C);
  static const surfaceElevated = Color(0xFF252E37);

  // --- Contornos e Divisores ---
  static const borderSubtle = Color(0xFF2B343E);
  static const borderFocused = Color(0xFF10B981);

  // --- Acentos e Interatividade ---
  static const primary = Color(0xFF10B981);
  static const primaryLight = Color(0xFF34D399);
  static const onPrimary = Color(0xFF04140D);

  // --- Tipografia ---
  static const textPrimary = Color(0xFFF3F4F6);
  static const textMuted = Color(0xFF9CA3AF);
  static const textDim = Color(0xFF6B7280);

  // --- Semânticas ---
  static const success = Color(0xFF22C55E);
  static const warning = Color(0xFFEAB308);
  static const danger = Color(0xFFEF4444);
}

/// Tema escuro neutro do app público **Pelada Raiz**.
///
/// Usa as mesmas fontes locais (`Inter` para UI e `Oswald` para números)
/// empacotadas no projeto para funcionar 100% offline.
class NeutralTheme {
  const NeutralTheme._();

  static const appName = 'Pelada Raiz';
  static const uiFont = 'Inter';
  static const numberFont = 'Oswald';

  /// Algarismos tabulares: placar e notas não "pulam".
  static const tabularFigures = [FontFeature.tabularFigures()];

  /// Estilo para números (placar, OVR, notas). Nunca abaixo de 10sp.
  static TextStyle number({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color color = NeutralColors.textPrimary,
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

  static ThemeData get dark {
    final scheme = ColorScheme.fromSeed(
      seedColor: NeutralColors.primary,
      brightness: Brightness.dark,
    ).copyWith(
      primary: NeutralColors.primary,
      onPrimary: NeutralColors.onPrimary,
      secondary: NeutralColors.primaryLight,
      onSecondary: NeutralColors.onPrimary,
      surface: NeutralColors.surface,
      surfaceContainerHighest: NeutralColors.surfaceSubtle,
      onSurface: NeutralColors.textPrimary,
      onSurfaceVariant: NeutralColors.textMuted,
      outline: NeutralColors.borderSubtle,
      outlineVariant: NeutralColors.borderSubtle,
      error: NeutralColors.danger,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: uiFont,
      colorScheme: scheme,
      scaffoldBackgroundColor: NeutralColors.background,
    );

    return base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: uiFont,
        bodyColor: NeutralColors.textPrimary,
        displayColor: NeutralColors.textPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: NeutralColors.surface,
        foregroundColor: NeutralColors.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      cardTheme: const CardThemeData(
        color: NeutralColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      dividerTheme: const DividerThemeData(
        color: NeutralColors.borderSubtle,
        thickness: 1,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: NeutralColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: NeutralColors.surfaceElevated,
        surfaceTintColor: Colors.transparent,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: NeutralColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: NeutralColors.primary.withValues(alpha: 0.18),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: NeutralColors.primary,
        foregroundColor: NeutralColors.onPrimary,
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: NeutralColors.surfaceSubtle,
        side: BorderSide(color: NeutralColors.borderSubtle),
        labelStyle: TextStyle(color: NeutralColors.textPrimary, fontSize: 12),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: NeutralColors.surfaceSubtle,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: NeutralColors.borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: NeutralColors.borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: NeutralColors.borderFocused),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: NeutralColors.primary,
          foregroundColor: NeutralColors.onPrimary,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: NeutralColors.primary,
          foregroundColor: NeutralColors.onPrimary,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: NeutralColors.primaryLight),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: NeutralColors.surfaceElevated,
        contentTextStyle: TextStyle(color: NeutralColors.textPrimary),
      ),
    );
  }
}
