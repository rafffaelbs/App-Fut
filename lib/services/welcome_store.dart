import 'package:shared_preferences/shared_preferences.dart';

/// Controla se o usuário já passou pela tela de boas-vindas com escolha de tema (SH4).
///
/// Quem já usa o app (já tem tema salvo em `app_theme_style_v1`) não vê.
class WelcomeStore {
  static const String prefsKey = 'welcome_seen_v1';
  static const String _themeStyleKey = 'app_theme_style_v1';

  static Future<bool> shouldShowWelcome() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(prefsKey) == true) return false;
    if (prefs.containsKey(_themeStyleKey)) {
      await prefs.setBool(prefsKey, true);
      return false;
    }
    return true;
  }

  static Future<void> markSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(prefsKey, true);
  }
}
