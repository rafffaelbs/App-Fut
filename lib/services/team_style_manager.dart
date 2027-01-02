import 'dart:convert';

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

  /// Chave local que marca uma alteração de uniforme ainda não enviada para
  /// o grupo [groupId]. Separada das chaves `team_style_left`/`team_style_right`
  /// para não renomear nem alterar nenhuma chave existente.
  static String pendingKeyForGroup(String groupId) =>
      'team_style_pending_$groupId';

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

  /// Retorna o uniforme pendente de envio para [groupId], ou `null` se não
  /// houver pendência salva.
  Future<({String left, String right})?> getPendingSync(String groupId) async {
    if (groupId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(pendingKeyForGroup(groupId));
      if (raw == null || raw.trim().isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final left = decoded['left']?.toString().trim() ?? '';
      final right = decoded['right']?.toString().trim() ?? '';
      if (left.isEmpty || right.isEmpty) return null;
      return (left: left, right: right);
    } catch (_) {
      return null;
    }
  }

  /// Indica se existe uma alteração de uniforme pendente para [groupId].
  Future<bool> hasPendingSync(String groupId) async =>
      await getPendingSync(groupId) != null;

  /// Salva o uniforme pendente de envio para [groupId].
  Future<void> markPendingSync(
    String groupId, {
    required String left,
    required String right,
  }) async {
    if (groupId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        pendingKeyForGroup(groupId),
        jsonEncode({'left': left, 'right': right}),
      );
    } catch (_) {}
  }

  /// Remove a marcação de pendência de uniforme para [groupId].
  Future<void> clearPendingSync(String groupId) async {
    if (groupId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(pendingKeyForGroup(groupId));
    } catch (_) {}
  }

  /// Tenta reenviar o uniforme pendente de [groupId], se houver.
  /// Retorna `true` se não havia pendência ou se o reenvio deu certo.
  /// Em caso de falha, mantém a pendência para uma próxima tentativa.
  Future<bool> flushPendingForGroup(
    String groupId, {
    required Future<void> Function(
      String groupId, {
      required String left,
      required String right,
    }) send,
  }) async {
    final pending = await getPendingSync(groupId);
    if (pending == null) return true;
    try {
      await send(groupId, left: pending.left, right: pending.right);
      await clearPendingSync(groupId);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Aplica uniformes vindos do grupo (Supabase ou snapshot da web).
  ///
  /// Se [groupId] for informado e houver alteração pendente para esse grupo,
  /// NÃO sobrescreve o uniforme local com o valor antigo vindo do grupo.
  /// Se um lado vier nulo ou vazio, mantém o valor atual (não sobrescreve).
  /// Quando [persist] é true, também grava nas chaves locais
  /// (`team_style_left` / `team_style_right`) para funcionar sem internet.
  Future<void> applyFromGroup({
    String? groupId,
    String? left,
    String? right,
    bool persist = true,
  }) async {
    if (groupId != null &&
        groupId.isNotEmpty &&
        await hasPendingSync(groupId)) {
      return;
    }

    final cleanLeft = left?.trim();
    final cleanRight = right?.trim();
    final hasLeft = cleanLeft != null && cleanLeft.isNotEmpty;
    final hasRight = cleanRight != null && cleanRight.isNotEmpty;
    if (!hasLeft && !hasRight) return;

    if (!_loaded) {
      await load();
    }

    final nextLeft =
        hasLeft ? TeamStyle.decode(cleanLeft, fallback: _left) : _left;
    final nextRight =
        hasRight ? TeamStyle.decode(cleanRight, fallback: _right) : _right;

    final changed = nextLeft != _left || nextRight != _right;
    _loaded = true;
    _left = nextLeft;
    _right = nextRight;
    if (changed) {
      notifyListeners();
    }
    if (persist) {
      if (hasLeft) await _save(leftKey, _left);
      if (hasRight) await _save(rightKey, _right);
    }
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
