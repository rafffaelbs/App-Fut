import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';

import 'app_confirm_dialog.dart';

/// Login e vinculação com Google só funcionam no Android e no site.
/// No computador (Linux/Windows/macOS) e iOS os botões ficam escondidos.
bool get isGoogleAuthSupported =>
    kIsWeb || defaultTargetPlatform == TargetPlatform.android;

/// Pede confirmação explícita antes de iniciar a vinculação com o Google.
Future<bool> confirmConnectGoogle(
  BuildContext context, {
  required String? email,
}) {
  final trimmed = email?.trim() ?? '';
  final message = trimmed.isNotEmpty
      ? 'Conectar o Google à conta $trimmed?'
      : 'Conectar o Google à sua conta atual?';
  return showAppConfirmDialog(
    context,
    title: 'Conectar com o Google',
    message: message,
    cancelLabel: 'Cancelar',
    confirmLabel: 'Continuar',
  );
}
