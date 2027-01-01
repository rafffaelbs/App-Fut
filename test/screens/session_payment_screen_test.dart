import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/prefs/prefs_session_payments_repository.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/session_payment_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/services/session_confirmed_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/utils/pix_brcode_generator.dart';

import '../helpers/test_app_services.dart';

void main() {
  final sampleSession = SessionModel(
    id: 'sess-1',
    groupId: 'grp-1',
    title: 'Futsal 05/12 Sábado',
    sessionDate: DateTime(2026, 12, 5),
    playerCount: 5,
  );

  final samplePlayers = [
    PlayerModel(id: 'p1', name: 'Ana'),
    PlayerModel(id: 'p2', name: 'Beto'),
    PlayerModel(id: 'p3', name: 'Caio'),
  ];

  Widget wrapWithTheme(Widget home) {
    return MaterialApp(
      theme: AppTheme.darkTheme,
      home: home,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SessionConfirmedStore.save('sess-1', [
      {'id': 'p1', 'name': 'Ana'},
      {'id': 'p2', 'name': 'Beto'},
      {'id': 'p3', 'name': 'Caio'},
    ]);
  });

  testWidgets('admin abre Pagamento via SessionsScreen, marca pago/isento, cola lista e gera devedores',
      (tester) async {
    final paymentsRepo = PrefsSessionPaymentsRepository();
    setupTestAppServices(
      features: const AppFeatures.personal(),
      permissions: StubPermissionService(adminResult: true),
      sessions: StubSessionsRepository(sessions: [sampleSession]),
      players: StubPlayersRepository(players: samplePlayers),
      sessionPayments: paymentsRepo,
    );

    await tester.pumpWidget(wrapWithTheme(const SessionsScreen(groupId: 'grp-1')));
    await tester.pumpAndSettle();

    // Abre menu ⋮ da pelada -> Pagamento
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    expect(find.text('Pagamento'), findsOneWidget);
    await tester.tap(find.text('Pagamento'));
    await tester.pumpAndSettle();

    // Tela de Pagamento carregou confirmados (rola para baixo pois "Dados do Pix" inicia aberto)
    expect(find.text('Futsal 05/12 Sábado'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Beto'), findsOneWidget);
    expect(find.text('Caio'), findsOneWidget);

    // Marca Ana como paga (primeiro Checkbox)
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(find.text('Pago ✅'), findsOneWidget);

    // Marca Caio como isento com motivo
    final isentoButtons = find.widgetWithText(TextButton, 'Isento');
    await tester.tap(isentoButtons.last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Goleiro');
    await tester.tap(find.text('Marcar isento'));
    await tester.pumpAndSettle();
    expect(find.text('Isento: Goleiro'), findsOneWidget);

    // Cola lista com valor 💸 e chave Pix + ✅ no Beto
    await tester.tap(find.byTooltip('Colar lista'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Futsal 05/12 Sábado\n💸 12,50\nPix: chave@exemplo.com\n(Ana Silva)\n1. Ana ✅\n2. Beto ✅\n3. Caio',
    );
    await tester.tap(find.text('Ler e pré-visualizar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Prévia antes de aplicar'), findsOneWidget);
    expect(find.textContaining('Valor detectado: R\$ 12,50'), findsOneWidget);
    expect(find.textContaining('Chave Pix: chave@exemplo.com'), findsOneWidget);

    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    // Agora Ana e Beto estão pagos, Caio isento -> gera devedores
    await tester.tap(find.text('Enviar devedores'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Todo mundo já pagou! ✅'), findsOneWidget);

    // Fecha bottom sheet
    Navigator.of(tester.element(find.textContaining('Todo mundo já pagou!'))).pop();
    await tester.pumpAndSettle();

    // Desmarca Beto para verificar mensagem com devedor
    await tester.tap(find.byType(Checkbox).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enviar devedores'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Falta pagar:'), findsOneWidget);
    expect(find.textContaining('1. Beto'), findsOneWidget);
    expect(find.textContaining('Total faltante: R\$ 12,50'), findsOneWidget);

    // Confere persistência no PrefsSessionPaymentsRepository
    final saved = await paymentsRepo.load('sess-1');
    expect(saved, isNotNull);
    expect(saved!.perPersonCents, 1250);
    expect(saved.pixKey, 'chave@exemplo.com');
  });

  testWidgets('não-admin no app pessoal NÃO vê opção Pagamento', (tester) async {
    setupTestAppServices(
      features: const AppFeatures.personal(),
      permissions: StubPermissionService(adminResult: false),
      sessions: StubSessionsRepository(sessions: [sampleSession]),
      players: StubPlayersRepository(players: samplePlayers),
      sessionPayments: PrefsSessionPaymentsRepository(),
    );

    await tester.pumpWidget(wrapWithTheme(const SessionsScreen(groupId: 'grp-1')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.text('Pagamento'), findsNothing);
  });

  testWidgets('site webReadonly NÃO vê opção Pagamento', (tester) async {
    setupTestAppServices(
      features: const AppFeatures.webReadonly(),
      permissions: StubPermissionService(adminResult: false),
      sessions: StubSessionsRepository(sessions: [sampleSession]),
      players: StubPlayersRepository(players: samplePlayers),
      sessionPayments: null,
    );

    await tester.pumpWidget(wrapWithTheme(const SessionsScreen(groupId: 'grp-1')));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.text('Pagamento'), findsNothing);
  });

  testWidgets('permite escolher tipo explícito Telefone para chave de 11 dígitos ambígua',
      (tester) async {
    final paymentsRepo = PrefsSessionPaymentsRepository();
    setupTestAppServices(
      features: const AppFeatures.personal(),
      permissions: StubPermissionService(adminResult: true),
      sessions: StubSessionsRepository(sessions: [sampleSession]),
      players: StubPlayersRepository(players: samplePlayers),
      sessionPayments: paymentsRepo,
    );

    await tester.pumpWidget(
      wrapWithTheme(
        SessionPaymentScreen(groupId: 'grp-1', session: sampleSession),
      ),
    );
    await tester.pumpAndSettle();

    // 11987654374 é fictício, válido como CPF e com formato DDD + 9 dígitos
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '12,50');
    await tester.enterText(fields.at(1), '11987654374');
    await tester.enterText(fields.at(2), 'Ana Silva');
    await tester.enterText(fields.at(3), 'Recife');

    // Seleciona explicitamente Telefone no dropdown
    final typeDropdown = find.byType(DropdownButtonFormField<PixKeyType>);
    await tester.ensureVisible(typeDropdown);
    await tester.pumpAndSettle();
    await tester.tap(typeDropdown);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Telefone').last);
    await tester.pumpAndSettle();

    final saveBtn = find.text('Salvar dados do Pix');
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    final saved = await paymentsRepo.load('sess-1');
    expect(saved, isNotNull);
    expect(saved!.pixKeyType, PixKeyType.phone);

    final sendDebtorsBtn = find.text('Enviar devedores');
    await tester.ensureVisible(sendDebtorsBtn);
    await tester.pumpAndSettle();
    await tester.tap(sendDebtorsBtn);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('26360014br.gov.bcb.pix0114+5511987654374'),
      findsOneWidget,
    );
  });
}
