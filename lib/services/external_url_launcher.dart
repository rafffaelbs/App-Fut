import 'package:flutter/services.dart';

/// Abre URLs externas no navegador sem adicionar pacotes ao `pubspec.yaml`.
///
/// Usa `MethodChannel('app_do_fut/external_url')` no Android; se falhar ou
/// estiver fora do Android, copia o link para a área de transferência como
/// fallback seguro e retorna `false`.
class ExternalUrlLauncher {
  const ExternalUrlLauncher._();

  static const MethodChannel channel = MethodChannel('app_do_fut/external_url');

  static Future<bool> openUrl(String url) async {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return false;
    try {
      final result = await channel.invokeMethod<bool>(
        'openUrl',
        <String, dynamic>{'url': trimmed},
      );
      if (result == true) return true;
    } catch (_) {
      // Fallback seguro abaixo.
    }
    await Clipboard.setData(ClipboardData(text: trimmed));
    return false;
  }
}
