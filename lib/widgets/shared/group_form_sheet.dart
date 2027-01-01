import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import 'app_sheet_drag_handle.dart';

/// Bottom sheet padronizado (com `AppThemeTokens`) para criar ou editar grupo.
/// Retorna o nome confirmado (já com `trim()`), ou `null` se cancelado.
Future<String?> showGroupFormSheet(
  BuildContext context, {
  String? initialName,
}) {
  final isEditing = initialName != null;
  final controller = TextEditingController(text: initialName ?? '');

  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.appTokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.appTokens.cardRadius),
      ),
    ),
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
          left: 24,
          right: 24,
          top: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: AppSheetDragHandle()),
            const SizedBox(height: 12),
            Text(
              isEditing ? 'Editar Grupo' : 'Novo Grupo de Futebol',
              style: tokens.displayStyle(
                fontSize: 20,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: controller,
              autofocus: true,
              style: TextStyle(color: tokens.textPrimary),
              decoration: InputDecoration(
                labelText: 'Nome do Grupo',
                hintText: 'Ex: Futebol de Quinta',
                hintStyle: TextStyle(
                  color: tokens.textMuted.withValues(alpha: 0.7),
                ),
                labelStyle: TextStyle(color: tokens.textMuted),
                filled: true,
                fillColor: tokens.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(
                    color: tokens.border,
                    width: tokens.borderWidth,
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(
                    color: tokens.border,
                    width: tokens.borderWidth,
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(color: tokens.accent, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
                onPressed: () {
                  final trimmed = controller.text.trim();
                  if (trimmed.isEmpty) {
                    ScaffoldMessenger.of(ctx).showSnackBar(
                      const SnackBar(
                        content: Text('O nome do grupo não pode estar vazio!'),
                      ),
                    );
                    return;
                  }
                  Navigator.pop(ctx, trimmed);
                },
                child: Text(
                  isEditing ? 'SALVAR ALTERAÇÕES' : 'CRIAR GRUPO',
                  style: TextStyle(
                    color: tokens.onAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}
