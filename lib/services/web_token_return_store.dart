import 'package:shared_preferences/shared_preferences.dart';

/// Guarda temporariamente o token do grupo (`#/g/<token>`) no navegador antes
/// de redirecionar para o login do Google, para restaurar o grupo caso o
/// retorno do OAuth perca o fragmento da URL.
///
/// O token nunca é gravado no repositório; fica apenas no armazenamento local
/// do navegador durante o fluxo de login.
class WebTokenReturnStore {
  static const String _key = 'web_oauth_return_token_v1';

  /// Token ativo da sessão web atual em memória (usado para montar redirectTo).
  static String? activeToken;

  static Future<void> saveForOAuthReturn(String? token) async {
    final clean = token?.trim() ?? '';
    if (clean.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, clean);
    } catch (_) {}
  }

  /// Lê e apaga o token salvo antes do redirecionamento OAuth.
  static Future<String?> consumeAfterOAuthReturn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_key)?.trim();
      if (saved == null || saved.isEmpty) return null;
      await prefs.remove(_key);
      return saved;
    } catch (_) {
      return null;
    }
  }

  /// Monta a URL de retorno do OAuth preservando `#/g/<token>` quando possível.
  static String? buildOAuthRedirectUrl({Uri? baseUri, String? token}) {
    final uri = baseUri ?? Uri.base;
    if (!uri.hasScheme || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    final cleanToken = (token ?? activeToken)?.trim() ?? '';
    final origin = uri.origin;
    if (cleanToken.isEmpty) {
      return '$origin/';
    }
    return '$origin/#/g/$cleanToken';
  }
}
