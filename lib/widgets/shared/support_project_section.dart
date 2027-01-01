import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/support_config.dart';
import '../../services/external_url_launcher.dart';
import '../../theme/app_theme_tokens.dart';

/// Seção discreta "Apoie o projeto" exibida somente no Peladex.
///
/// Quando [pixKey] e [syncFormUrl] estão ambos vazios, não renderiza nada.
class SupportProjectSection extends StatelessWidget {
  final String pixKey;
  final String syncFormUrl;
  final Future<bool> Function(String url)? onOpenUrl;

  const SupportProjectSection({
    super.key,
    this.pixKey = kSupportPixKey,
    this.syncFormUrl = kSupportSyncFormUrl,
    this.onOpenUrl,
  });

  bool get hasContent =>
      pixKey.trim().isNotEmpty || syncFormUrl.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final cleanPix = pixKey.trim();
    final cleanUrl = syncFormUrl.trim();
    if (cleanPix.isEmpty && cleanUrl.isEmpty) {
      return const SizedBox.shrink();
    }

    final tokens = context.appTokens;
    return Container(
      key: const ValueKey('support_project_section'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
                child: Icon(
                  Icons.favorite_outline,
                  color: tokens.accentText,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Apoie o projeto',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'O Peladex continua gratuito e sem internet. Se quiser apoiar ou entrar na lista de interesse da sincronização:',
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (cleanPix.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 12),
            Text(
              'Chave Pix',
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              cleanPix,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              key: const ValueKey('support_copy_pix_button'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: cleanPix));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chave Pix copiada!')),
                );
              },
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copiar Pix'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.accentText,
                side: BorderSide(color: tokens.accent),
              ),
            ),
          ],
          if (cleanUrl.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 12),
            Text(
              'Lista de interesse na sincronização',
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            SelectableText(
              cleanUrl,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('support_copy_link_button'),
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: cleanUrl));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Link copiado!')),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 16),
                  label: const Text('Copiar link'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.accentText,
                    side: BorderSide(color: tokens.accent),
                  ),
                ),
                FilledButton.icon(
                  key: const ValueKey('support_open_link_button'),
                  onPressed: () async {
                    final opener = onOpenUrl ?? ExternalUrlLauncher.openUrl;
                    final opened = await opener(cleanUrl);
                    if (!context.mounted) return;
                    if (!opened) {
                      await Clipboard.setData(ClipboardData(text: cleanUrl));
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Não foi possível abrir o navegador. Link copiado!',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.open_in_new, size: 16),
                  label: const Text('Abrir no navegador'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
