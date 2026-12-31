import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/shared/app_card.dart';
import 'package:app_do_fut/widgets/shared/app_confirm_dialog.dart';
import 'package:app_do_fut/widgets/shared/app_page_header.dart';
import 'package:app_do_fut/widgets/shared/app_period_filter.dart';
import 'package:app_do_fut/widgets/shared/app_player_list_row.dart';
import 'package:app_do_fut/widgets/shared/app_podium_card.dart';
import 'package:app_do_fut/widgets/shared/app_segmented_tabs.dart';
import 'package:app_do_fut/widgets/shared/app_sort_dropdown.dart';
import 'package:app_do_fut/widgets/shared/app_state_views.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SH2 — Componentes compartilhados', () {
    for (final style in AppStyle.values) {
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        testWidgets(
          'renderiza todos os componentes sem overflow (${style.id} / ${mode.name})',
          (tester) async {
            tester.view.physicalSize = const Size(390, 900);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(tester.view.reset);

            final selection = AppThemeSelection(
              style: style,
              color: AppThemeColor.verde,
              mode: mode,
            );

            await tester.pumpWidget(
              MaterialApp(
                theme: AppTheme.build(selection),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const AppPageHeader(
                          title: 'Estatísticas',
                          subtitle: 'Temporada 2026',
                        ),
                        Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              AppSegmentedTabs<int>(
                                items: const [
                                  AppTabItem(value: 0, label: 'Individual'),
                                  AppTabItem(
                                    value: 1,
                                    label: 'Times & Parcerias',
                                  ),
                                ],
                                selected: 0,
                                onChanged: (_) {},
                              ),
                              const SizedBox(height: 12),
                              AppPeriodFilter<String>(
                                options: const [
                                  AppPeriodOption(
                                    value: 'season',
                                    label: 'Temporada',
                                  ),
                                  AppPeriodOption(value: 'month', label: 'Mês'),
                                  AppPeriodOption(
                                    value: 'last',
                                    label: 'Última pelada',
                                  ),
                                ],
                                selected: 'season',
                                onChanged: (_) {},
                              ),
                              const SizedBox(height: 12),
                              const AppPodiumRow(
                                second: AppPodiumCard(
                                  place: 2,
                                  name: 'Jogador B',
                                  score: '8.1',
                                  height: 145,
                                ),
                                first: AppPodiumCard(
                                  place: 1,
                                  name: 'Jogador A',
                                  score: '8.7',
                                  height: 168,
                                ),
                                third: AppPodiumCard(
                                  place: 3,
                                  name: 'Jogador C',
                                  score: '7.8',
                                  height: 135,
                                ),
                              ),
                              const SizedBox(height: 12),
                              AppSortDropdown<String>(
                                value: 'rating',
                                options: const [
                                  AppSortOption(
                                    value: 'rating',
                                    label: 'Nota média',
                                  ),
                                  AppSortOption(
                                    value: 'goals',
                                    label: 'Gols',
                                  ),
                                ],
                                onChanged: (_) {},
                              ),
                              const SizedBox(height: 12),
                              AppCard(
                                padding: EdgeInsets.zero,
                                child: Column(
                                  children: [
                                    AppPlayerListRow(
                                      rank: '4',
                                      name: 'Jogador D',
                                      subtitle: '18 jogos · 9 G · 4 A',
                                      pillValue: '7.4',
                                      pillColor:
                                          AppThemeTokens.ratingPillColor(7.4),
                                    ),
                                    AppPlayerListRow(
                                      rank: '5',
                                      name: 'Jogador E',
                                      subtitle: '21 jogos · 6 G · 7 A',
                                      pillValue: '8.8',
                                      pillColor:
                                          AppThemeTokens.ratingPillColor(8.8),
                                      showDivider: false,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              const AppLoadingState(message: 'Carregando...'),
                              const AppEmptyState(
                                title: 'Sem dados',
                                subtitle: 'Nenhuma partida registrada.',
                              ),
                              AppErrorState(
                                message: 'Erro de conexão',
                                onRetry: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
            await tester.pump();

            expect(find.text('ESTATÍSTICAS'.toLowerCase()), findsNothing);
            expect(find.text('Individual'), findsOneWidget);
            expect(find.text('Jogador A'), findsOneWidget);
            expect(find.text('Tentar de novo'), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }

    testWidgets('showAppConfirmDialog retorna true/false corretamente',
        (tester) async {
      bool? confirmed;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(AppThemeSelection.personalDefault),
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  confirmed = await showAppConfirmDialog(
                    context,
                    title: 'Excluir?',
                    message: 'Essa ação não pode ser desfeita.',
                    confirmLabel: 'Excluir',
                    destructive: true,
                  );
                },
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(confirmed, isFalse);

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(confirmed, isTrue);
    });
  });
}
