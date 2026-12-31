import 'package:flutter/material.dart';
import '../shared/app_confirm_dialog.dart';

/// Shows the confirmation dialog for deleting a session.
/// Returns `true` if the user confirmed the deletion.
Future<bool> showSessionDeleteDialog(BuildContext context) {
  return showAppConfirmDialog(
    context,
    title: "Excluir Pelada?",
    message: "Tem certeza que deseja excluir esta pelada?",
    confirmLabel: "Excluir",
    cancelLabel: "Cancelar",
    destructive: true,
  );
}