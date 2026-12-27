import 'dart:async';

/// Controle **em memória** de queda de internet (sem `SharedPreferences`).
///
/// Quando uma busca ao servidor falha por falta de rede (`SocketException`,
/// `Failed host lookup`, `ClientException`) ou timeout, evita que cada tela e
/// repositório seguinte espere os ~7 s de retry interno do cliente HTTP.
///
/// Após [cooldown] (ou na primeira resposta online bem-sucedida), volta a
/// tentar a rede normalmente. A fila `MatchOutbox` NÃO usa este controle.
class OfflineCooldown {
  OfflineCooldown._();

  static const Duration cooldown = Duration(seconds: 10);
  static DateTime? _offlineUntil;

  static bool get isOffline {
    final until = _offlineUntil;
    if (until == null) return false;
    if (DateTime.now().isAfter(until)) {
      _offlineUntil = null;
      return false;
    }
    return true;
  }

  static void markOnline() {
    _offlineUntil = null;
  }

  static void markOffline([Duration duration = cooldown]) {
    _offlineUntil = DateTime.now().add(duration);
  }

  static bool isNetworkError(Object error) {
    if (error is TimeoutException) return true;
    final msg = error.toString().toLowerCase();
    return msg.contains('socketexception') ||
        msg.contains('failed host lookup') ||
        msg.contains('network is unreachable') ||
        msg.contains('connection refused') ||
        msg.contains('connection reset') ||
        msg.contains('clientexception');
  }

  static void recordError(Object error) {
    if (isNetworkError(error)) {
      markOffline();
    }
  }

  /// Limpa o estado em memória (para testes).
  static void reset() {
    _offlineUntil = null;
  }
}
