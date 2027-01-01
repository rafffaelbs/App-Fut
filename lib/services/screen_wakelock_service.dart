import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';

/// Controla o bloqueio de tela ligada (`FLAG_KEEP_SCREEN_ON` no Android)
/// via [MethodChannel], sem pacotes externos.
///
/// Usa contagem de referências para que telas empilhadas (ex.: `MatchScreen`
/// abrindo `ScoreboardModeScreen`) mantenham a tela ligada até que a última
/// delas seja fechada. Fora do Android ou quando o canal não existe (testes),
/// falha silenciosamente.
class ScreenWakelockService {
  ScreenWakelockService._();

  static final ScreenWakelockService instance = ScreenWakelockService._();

  static const MethodChannel channel =
      MethodChannel('app_do_fut/keep_screen_on');

  int _holders = 0;
  bool _enabled = kDefaultKeepScreenOn;
  bool _nativeOn = false;

  /// Apenas para testes: informa quantas telas seguram o bloqueio agora.
  @visibleForTesting
  int get activeHolders => _holders;

  /// Apenas para testes: informa se o último estado pedido ao canal é ligado.
  @visibleForTesting
  bool get isNativeOn => _nativeOn;

  /// Apenas para testes: limpa estado interno entre casos.
  @visibleForTesting
  void resetForTest({bool enabled = kDefaultKeepScreenOn}) {
    _holders = 0;
    _enabled = enabled;
    _nativeOn = false;
  }

  Future<void> _syncNative() async {
    final shouldBeOn = _enabled && _holders > 0;
    if (shouldBeOn == _nativeOn) return;
    _nativeOn = shouldBeOn;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await channel.invokeMethod<bool>('setKeepScreenOn', {
        'enabled': shouldBeOn,
      });
    } on MissingPluginException {
      // Testes ou ambiente sem implementação nativa.
    } on PlatformException {
      // Não derruba a partida caso o canal falhe.
    }
  }

  /// Atualiza a preferência do usuário e aplica imediatamente se houver tela ativa.
  Future<void> setEnabled(bool enabled) async {
    _enabled = enabled;
    await _syncNative();
  }

  /// Solicita manter a tela ligada (incrementa o contador de telas ativas) e
  /// garante que a preferência salva em [SharedPreferences] seja respeitada.
  Future<void> acquire() async {
    _holders++;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(kPrefKeepScreenOn) ?? kDefaultKeepScreenOn;
    } catch (_) {
      // Mantém o último valor conhecido se SharedPreferences falhar.
    }
    await _syncNative();
  }

  /// Libera uma solicitação feita por [acquire]. Quando o contador volta a 0,
  /// desativa `FLAG_KEEP_SCREEN_ON`.
  Future<void> release() async {
    if (_holders > 0) _holders--;
    await _syncNative();
  }
}
