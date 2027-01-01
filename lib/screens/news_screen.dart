import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../constants/news_data.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/open_link.dart';
import '../widgets/shared/app_card.dart';

/// "Novidades": o que mudou em cada versão, da mais nova para a mais antiga.
class NewsScreen extends StatelessWidget {
  final NewsApp app;

  const NewsScreen({super.key, required this.app});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final docUrl = technicalDocUrl(app);

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerGradient == null
            ? tokens.headerBg
            : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(
                decoration: BoxDecoration(gradient: tokens.headerGradient),
              )
            : null,
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          tokens.formatTitle('Novidades'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : BoxDecoration(color: tokens.bg),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final release in newsFor(app))
                  _releaseCard(tokens, release),
                if (docUrl != null) _docCard(context, tokens, docUrl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _releaseCard(AppThemeTokens tokens, AppNews release) {
    return AppCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            release.title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (release.period != null)
            Text(
              release.period!,
              style: TextStyle(color: tokens.textMuted, fontSize: 12),
            ),
          const SizedBox(height: 6),
          for (final item in release.items)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('•  ', style: TextStyle(color: tokens.accentText)),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 14,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _docCard(BuildContext context, AppThemeTokens tokens, String url) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Documento técnico',
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'O registro detalhado das mudanças, no GitHub.',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          SelectableText(
            url,
            style: TextStyle(color: tokens.accentText, fontSize: 12),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: Icon(
                canOpenLinks ? Icons.open_in_new : Icons.copy,
                size: 18,
                color: tokens.accentText,
              ),
              label: Text(
                canOpenLinks ? 'Abrir' : 'Copiar endereço',
                style: TextStyle(color: tokens.accentText),
              ),
              onPressed: () async {
                if (canOpenLinks) {
                  openLink(url);
                  return;
                }
                await Clipboard.setData(ClipboardData(text: url));
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Endereço copiado.')),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
