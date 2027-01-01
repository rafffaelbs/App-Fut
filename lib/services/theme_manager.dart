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

  bool _modeFollowsDevice = false;

  AppThemeSelection get current => selectionNotifier.value;
  ValueListenable<AppThemeSelection> get listenable => selectionNotifier;

  /// Inicializa com o padrão do flavor e restaura a escolha salva, se houver.
  ///
  /// Com [deviceBrightness] (usado pelo site), enquanto a pessoa não escolher
  /// claro ou escuro o modo acompanha o do aparelho.
  Future<void> init({
    required AppThemeSelection defaultSelection,
    bool persist = true,
    Brightness? deviceBrightness,
  }) async {
    _defaultSelection = defaultSelection;
    _modeFollowsDevice = false;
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
            : deviceBrightness != null
                ? _modeFor(deviceBrightness)
                : defaultSelection.mode;
    _modeFollowsDevice =
        deviceBrightness != null && modeStr != 'light' && modeStr != 'dark';

    selectionNotifier.value = AppThemeSelection(
      style: style,
      color: color,
      mode: mode,
    );
  }

  static ThemeMode _modeFor(Brightness brightness) =>
      brightness == Brightness.light ? ThemeMode.light : ThemeMode.dark;

  /// Acompanha a troca de claro/escuro do aparelho sem gravar nada.
  /// Não faz nada depois que a pessoa escolhe um modo.
  void followDeviceBrightness(Brightness brightness) {
    if (!_modeFollowsDevice) return;
    selectionNotifier.value =
        selectionNotifier.value.copyWith(mode: _modeFor(brightness));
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
    _modeFollowsDevice = false;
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
    _modeFollowsDevice = false;
    selectionNotifier.value = _defaultSelection;
  }
}
