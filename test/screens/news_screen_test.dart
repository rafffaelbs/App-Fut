import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/constants/news_data.dart';
import 'package:app_do_fut/screens/news_screen.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Palavras que só fazem sentido no app pessoal ou no site dele.
const _proibidasNoPeladex = [
  'login',
  'admin',
  'nuvem',
  'supabase',
  'enzo',
  'grupo do',
  'site',
  'link',
  'pedido de entrada',
  'notifica',
  'github',
  'firebase',
  'sincroniz',
];

String _textos(NewsApp app) => [
  for (final r in newsFor(app)) ...[r.title, r.period ?? '', ...r.items],
].join('\n').toLowerCase();

void main() {
  test('cada distribuição é reconhecida pelas features', () {
    expect(newsAppFor(const AppFeatures.personal()), NewsApp.pessoal);
    expect(newsAppFor(const AppFeatures.public()), NewsApp.peladex);
    expect(newsAppFor(const AppFeatures.webReadonly()), NewsApp.site);
  });

  test('Peladex não cita nada que é só do app pessoal', () {
    final texto = _textos(NewsApp.peladex);
    expect(texto, isNotEmpty);
    for (final palavra in _proibidasNoPeladex) {
      expect(texto, isNot(contains(palavra)), reason: palavra);
    }
    expect(technicalDocUrl(NewsApp.peladex), isNull);
  });

  test('cada app mostra só o que é dele', () {
    expect(_textos(NewsApp.peladex), contains('primeira versão do peladex'));
    expect(_textos(NewsApp.pessoal), contains('peladex pro'));
    expect(
      _textos(NewsApp.pessoal),
      isNot(contains('primeira versão do peladex')),
    );
    expect(_textos(NewsApp.site), isNot(contains('peladex')));
    expect(_textos(NewsApp.site), contains('ícone de paleta'));
    expect(_textos(NewsApp.peladex), isNot(contains('ícone de paleta')));
    // Antes do Peladex e do site existirem, não há versão antiga para eles.
    final versoesPeladex = newsFor(NewsApp.peladex).map((r) => r.title);
    expect(versoesPeladex, isNot(contains('Versão 1.0.0')));
    expect(newsFor(NewsApp.pessoal).last.title, 'Versão 1.0.0');
  });

  Future<void> pump(
    WidgetTester tester,
    NewsApp app, {
    AppThemeSelection? theme,
  }) async {
    tester.view.physicalSize = const Size(390, 8000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme == null ? null : AppTheme.build(theme),
        home: NewsScreen(app: app),
      ),
    );
  }

  testWidgets('pessoal mostra o documento técnico; Peladex não', (
    tester,
  ) async {
    await pump(tester, NewsApp.pessoal);
    expect(find.text('Documento técnico'), findsOneWidget);
    expect(find.text(technicalDocUrl(NewsApp.pessoal)!), findsOneWidget);

    await pump(tester, NewsApp.peladex);
    expect(find.text('Documento técnico'), findsNothing);
  });

  testWidgets('Versão 1.3.0 aparece corretamente em cada app', (tester) async {
    // App pessoal
    await pump(tester, NewsApp.pessoal);
    expect(find.text('Versão 1.3.0'), findsOneWidget);
    expect(find.textContaining('último grupo usado'), findsOneWidget);
    expect(find.textContaining('Modo placar'), findsOneWidget);
    expect(find.textContaining('sem placares'), findsOneWidget);
    expect(find.textContaining('opção "Completo"'), findsOneWidget);
    expect(find.textContaining('tutorial "Como funciona"'), findsOneWidget);
    expect(find.textContaining('botão na tela inicial'), findsOneWidget);
    expect(find.textContaining('30 segundos'), findsOneWidget);
    expect(find.textContaining('Google Drive'), findsNothing);
    expect(find.textContaining('planilha modelo'), findsNothing);
    expect(find.textContaining('60 segundos'), findsNothing);
    expect(find.textContaining('direto pelo navegador'), findsNothing);

    // Peladex
    await pump(tester, NewsApp.peladex);
    expect(find.text('Versão 1.3.0'), findsOneWidget);
    expect(find.textContaining('Som de gol local'), findsOneWidget);
    expect(find.textContaining('Google Drive'), findsOneWidget);
    expect(find.textContaining('planilha modelo'), findsOneWidget);
    expect(find.textContaining('sem placares'), findsOneWidget);
    expect(find.textContaining('opção "Completo"'), findsOneWidget);
    expect(find.textContaining('tutorial "Como funciona"'), findsOneWidget);
    expect(find.textContaining('botão na tela inicial'), findsOneWidget);
    expect(find.textContaining('último grupo usado'), findsNothing);
    expect(find.textContaining('30 segundos'), findsNothing);
    expect(find.textContaining('60 segundos'), findsNothing);
    expect(find.textContaining('direto pelo navegador'), findsNothing);

    // Site
    await pump(tester, NewsApp.site);
    expect(find.text('Versão 1.3.0'), findsOneWidget);
    expect(find.textContaining('60 segundos'), findsOneWidget);
    expect(
      find.textContaining('Retrospectiva do ano do grupo e de qualquer jogador'),
      findsOneWidget,
    );
    expect(find.textContaining('busca por nome'), findsOneWidget);
    expect(find.textContaining('sem precisar de login'), findsOneWidget);
    expect(find.textContaining('botão na tela inicial'), findsOneWidget);
    expect(find.textContaining('tutorial "Como funciona"'), findsOneWidget);
    expect(find.textContaining('direto pelo navegador'), findsOneWidget);
    expect(find.textContaining('Google Drive'), findsNothing);
    expect(find.textContaining('Modo placar'), findsNothing);
    expect(find.textContaining('30 segundos'), findsNothing);
  });

  testWidgets('abre em todos os estilos, claro e escuro', (tester) async {
    for (final style in AppStyle.values) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await pump(
          tester,
          NewsApp.pessoal,
          theme: AppThemeSelection(
            style: style,
            color: AppThemeColor.verde,
            mode: mode,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: '$style $mode');
      }
    }
  });
}
