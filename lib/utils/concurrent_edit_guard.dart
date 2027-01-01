import 'package:flutter/material.dart';

/// Resultado da escolha do usuário diante de uma edição simultânea (SH6 2.3).
enum ConcurrentEditChoice {
  reloadNewVersion,
  overwrite,
  cancel,
}

/// Exibe o diálogo padrão quando outro admin alterou o mesmo item enquanto
/// o usuário editava.
Future<ConcurrentEditChoice> showConcurrentEditDialog(
  BuildContext context, {
  String itemLabel = 'isto',
}) async {
  final result = await showDialog<ConcurrentEditChoice>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Alteração simultânea'),
      content: Text(
        'Outra pessoa alterou $itemLabel enquanto você editava. '
        'O que deseja fazer?',
      ),
      actions: [
        TextButton(
          onPressed: () =>
              Navigator.of(ctx).pop(ConcurrentEditChoice.reloadNewVersion),
          child: const Text('Ver a versão nova'),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(ctx).pop(ConcurrentEditChoice.overwrite),
          child: const Text('Salvar por cima'),
        ),
      ],
    ),
  );
  return result ?? ConcurrentEditChoice.cancel;
}

/// Exibe aviso quando o item foi excluído por outro admin durante a edição.
Future<void> showItemDeletedWhileEditingDialog(
  BuildContext context, {
  String itemLabel = 'Este item',
}) async {
  await showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Item excluído'),
      content: Text(
        '$itemLabel foi excluído por outro admin enquanto você editava.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}
