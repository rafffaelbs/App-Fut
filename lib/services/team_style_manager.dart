import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/team_style.dart';

/// Guarda como cada lado (esquerda/direita) deve aparecer: cor e uniforme.
/// Preferência deste aparelho (SharedPreferences / navegador no site).
///
/// Esquerda = time 'red' (Vermelho) no banco; direita = 'white' (Branco).
/// Os padrões reproduzem exatamente o visual antigo (camisa vermelha x
/// camisa branca).
class TeamStyleManager extends ChangeNotifier {
  TeamStyleManager._();
  static final TeamStyleManager instance = TeamStyleManager._();

  static const String leftKey = 'team_style_left';
  static const String rightKey = 'team_style_right';

  TeamStyle _left = TeamStyle.defaultLeft;
  TeamStyle _right = TeamStyle.defaultRight;
  bool _loaded = false;

  TeamStyle get left {
    _ensureLoaded();
    return _left;
  }

  TeamStyle get right {
    _ensureLoaded();
    return _right;
  }

  /// Estilo de um time pelo código interno ('red'/'white') ou pelo nome salvo
  /// nos lances da partida ('Vermelho'/'Branco'). Qualquer coisa que não seja
  /// "branco/white" é o lado esquerdo (igual ao resto do app).
  TeamStyle styleOf(String? team) => isRightTeam(team) ? right : left;

  /// Estilo pelo lado da tela.
  TeamStyle bySide({required bool isLeft}) => isLeft ? left : right;

  static bool isRightTeam(String? team) {
    final t = (team ?? '').toLowerCase();
    return t == 'white' || t == 'branco' || t == 'team b';
  }

  void _ensureLoaded() {
    if (!_loaded) {
      _loaded = true; // evita carregar várias vezes
      load();
    }
  }

  Future<void> load() async {
    _loaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final l = TeamStyle.decode(prefs.getString(leftKey),
          fallback: TeamStyle.defaultLeft);
      final r = TeamStyle.decode(prefs.getString(rightKey),
          fallback: TeamStyle.defaultRight);
      if (l != _left || r != _right) {
        _left = l;
        _right = r;
        notifyListeners();
      }
    } catch (_) {}
  }

  Future<void> setLeft(TeamStyle style) async {
    _loaded = true;
    _left = style;
    notifyListeners();
    await _save(leftKey, style);
  }

  Future<void> setRight(TeamStyle style) async {
    _loaded = true;
    _right = style;
    notifyListeners();
    await _save(rightKey, style);
  }

  /// Troca os dois lados de lugar.
  Future<void> swapSides() async {
    _loaded = true;
    final l = _left;
    _left = _right;
    _right = l;
    notifyListeners();
    await _save(leftKey, _left);
    await _save(rightKey, _right);
  }

  Future<void> resetToDefault() async {
    _loaded = true;
    _left = TeamStyle.defaultLeft;
    _right = TeamStyle.defaultRight;
    notifyListeners();
    await _save(leftKey, _left);
    await _save(rightKey, _right);
  }

  Future<void> _save(String key, TeamStyle style) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, style.encode());
    } catch (_) {}
  }

  @visibleForTesting
  void resetForTest() {
    _left = TeamStyle.defaultLeft;
    _right = TeamStyle.defaultRight;
    _loaded = false;
    notifyListeners();
  }
}
