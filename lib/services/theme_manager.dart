import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../theme/app_theme_tokens.dart';

/// Chaves NOVAS de SharedPreferences para o sistema de temas (SH1).
/// Nenhuma chave existente foi renomeada ou alterada.
class ThemePrefsKeys {
  const ThemePrefsKeys._();

  static const style = 'app_theme_style_v1';
  static const color = 'app_theme_color_v1';
  static const mode = 'app_theme_mode_v1';
}

/// Gerenciador singleton do tema ativo (Estilo + Cor + Modo).
/// Atualiza a UI imediatamente via [selectionNotifier] e persiste em
/// SharedPreferences.
class ThemeManager {
  ThemeManager._();

  static final ThemeManager instance = ThemeManager._();

  final ValueNotifier<AppThemeSelection> selectionNotifier =
      ValueNotifier<AppThemeSelection>(AppThemeSelection.personalDefault);

  AppThemeSelection _defaultSelection = AppThemeSelection.personalDefault;

  AppThemeSelection get current => selectionNotifier.value;
  ValueListenable<AppThemeSelection> get listenable => selectionNotifier;

  /// Inicializa com o padrão do flavor e restaura a escolha salva, se houver.
  Future<void> init({
    required AppThemeSelection defaultSelection,
    bool persist = true,
  }) async {
    _defaultSelection = defaultSelection;
    if (!persist) {
      selectionNotifier.value = defaultSelection;
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final style = AppStyle.fromId(
      prefs.getString(ThemePrefsKeys.style),
      fallback: defaultSelection.style,
    );
    final color = AppThemeColor.fromId(
      prefs.getString(ThemePrefsKeys.color),
      fallback: defaultSelection.color,
    );
    final modeStr = prefs.getString(ThemePrefsKeys.mode);
    final mode = modeStr == 'light'
        ? ThemeMode.light
        : modeStr == 'dark'
            ? ThemeMode.dark
            : defaultSelection.mode;

    selectionNotifier.value = AppThemeSelection(
      style: style,
      color: color,
      mode: mode,
    );
  }

  Future<void> setStyle(AppStyle style) async {
    final next = selectionNotifier.value.copyWith(style: style);
    selectionNotifier.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ThemePrefsKeys.style, style.id);
  }

  Future<void> setColor(AppThemeColor color) async {
    final next = selectionNotifier.value.copyWith(color: color);
    selectionNotifier.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(ThemePrefsKeys.color, color.id);
  }

  Future<void> setMode(ThemeMode mode) async {
    final normalized =
        mode == ThemeMode.light ? ThemeMode.light : ThemeMode.dark;
    final next = selectionNotifier.value.copyWith(mode: normalized);
    selectionNotifier.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      ThemePrefsKeys.mode,
      normalized == ThemeMode.light ? 'light' : 'dark',
    );
  }

  /// Restaura o estado em memória para testes unitários.
  @visibleForTesting
  void resetForTest({
    AppThemeSelection defaultSelection = AppThemeSelection.personalDefault,
  }) {
    _defaultSelection = defaultSelection;
    selectionNotifier.value = _defaultSelection;
  }
}
