import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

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
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        'Editar jogador',
        style: TextStyle(color: AppColors.textWhite),
      ),
      content: TextField(
        controller: controller,
        style: const TextStyle(color: Colors.white),
        decoration: const InputDecoration(
          labelText: 'Nome',
          labelStyle: TextStyle(color: Colors.white54),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(
            'Cancelar',
            style: TextStyle(color: Colors.white54),
          ),
        ),
        TextButton(
          onPressed: () async {
            final newName = controller.text.trim();
            if (newName.isEmpty) return;
            await onSave(newName);
            if (isOwnerMounted() && ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text(
            'Salvar',
            style: TextStyle(
              color: AppColors.accentBlue,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
  );
}
