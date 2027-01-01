import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../constants/app_colors.dart';
import '../../theme/app_theme_tokens.dart';

/// Indicador de itens pendentes / com erro na fila de envio (outbox),
/// exibido na AppBar da HomePage e da GroupDashboardScreen (app pessoal).
class OutboxStatusAction extends StatelessWidget {
  final Color? iconColor;

  const OutboxStatusAction({super.key, this.iconColor});

  void _showStatusDialog(
    BuildContext context,
    int pendingCount,
    int failedCount,
  ) {
    final tokens = context.appTokens;
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            'Envio de partidas',
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pendingCount > 0)
                Text(
                  '$pendingCount item(ns) aguardando envio (peladas, jogadores ou partidas)',
                  style: TextStyle(color: tokens.textPrimary, fontSize: 14),
                ),
              if (failedCount > 0)
                Text(
                  '$failedCount item(ns) com problema',
                  style: const TextStyle(color: AppColors.danger, fontSize: 14),
                ),
              const SizedBox(height: 12),
              Text(
                'Abra a pelada para ver os detalhes e tentar de novo',
                style: TextStyle(color: tokens.textMuted, fontSize: 13),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text('OK', style: TextStyle(color: tokens.accentText)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: AppServices.instance.outbox.pending,
      builder: (context, pendingCount, _) {
        return ValueListenableBuilder<int>(
          valueListenable: AppServices.instance.outbox.failed,
          builder: (context, failedCount, _) {
            final total = pendingCount + failedCount;
            if (total == 0) return const SizedBox.shrink();

            if (failedCount > 0) {
              return IconButton(
                tooltip: 'Partidas com problema: $failedCount'
                    '${pendingCount > 0 ? ' (aguardando envio: $pendingCount)' : ''}',
                icon: Badge(
                  backgroundColor: AppColors.danger,
                  textColor: AppColors.textWhite,
                  label: Text('$total'),
                  child: const Icon(
                    Icons.cloud_off_outlined,
                    color: AppColors.danger,
                  ),
                ),
                onPressed: () => _showStatusDialog(
                  context,
                  pendingCount,
                  failedCount,
                ),
              );
            }

            return IconButton(
              tooltip: 'Aguardando envio: $pendingCount',
              icon: Badge(
                label: Text('$pendingCount'),
                child: Icon(Icons.cloud_upload_outlined, color: iconColor),
              ),
              onPressed: () => _showStatusDialog(
                context,
                pendingCount,
                failedCount,
              ),
            );
          },
        );
      },
    );
  }
}
