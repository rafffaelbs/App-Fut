import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

/// Diálogo para editar o nome do jogador.
Future<void> showPlayerEditNameDialog({
  required BuildContext context,
  required String currentName,
  required Future<void> Function(String newName) onSave,
  required bool Function() isOwnerMounted,
}) async {
  final controller = TextEditingController(text: currentName);
  await showDialog(
    context: context,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          'Editar jogador',
          style: TextStyle(color: tokens.textPrimary),
        ),
        content: TextField(
          controller: controller,
          style: TextStyle(color: tokens.textPrimary),
          decoration: InputDecoration(
            labelText: 'Nome',
            labelStyle: TextStyle(color: tokens.textMuted),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancelar',
              style: TextStyle(color: tokens.textMuted),
            ),
          ),
          TextButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isEmpty) return;
              await onSave(newName);
              if (isOwnerMounted() && ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(
              'Salvar',
              style: TextStyle(
                color: tokens.accentText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
}
