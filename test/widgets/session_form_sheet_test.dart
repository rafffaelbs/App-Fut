import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/services/coringa_config_store.dart';
import 'package:app_do_fut/widgets/session/session_form_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host({
  SessionModel? existing,
  CoringaConfig? initialCoringaConfig,
  required ValueChanged<SessionModel> onSubmit,
  ValueChanged<CoringaConfig>? onCoringaConfigSubmit,
}) {
  return MaterialApp(
    home: Scaffold(
      body: Builder(
        builder: (context) => ElevatedButton(
          onPressed: () => showSessionFormSheet(
            context,
            existing: existing,
            initialCoringaConfig: initialCoringaConfig,
            onCoringaConfigSubmit: onCoringaConfigSubmit,
            onSubmit: onSubmit,
          ),
          child: const Text('Abrir'),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('esconde o modo draft ao criar e editar pelada', (tester) async {
    await tester.pumpWidget(_host(onSubmit: (_) {}));
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Draft (Capitães) - Beta'), findsNothing);
    expect(find.text('Modo de Formação de Times'), findsNothing);
    // C4: 3 blocos organizados
    expect(find.text('BÁSICO'), findsOneWidget);
    expect(find.text('PARTIDA'), findsOneWidget);
    expect(find.text('CORINGA'), findsOneWidget);
    expect(find.text('Coringa'), findsOneWidget);
  });

  testWidgets('permite ativar coringa e definir máximo por time ao criar pelada',
      (tester) async {
    SessionModel? submitted;
    CoringaConfig? coringaConfig;

    await tester.pumpWidget(
      _host(
        onSubmit: (s) => submitted = s,
        onCoringaConfigSubmit: (c) => coringaConfig = c,
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome (ex: Pelada 12/03)'),
      'Pelada Quinta',
    );
    await tester.ensureVisible(find.text('Coringa'));
    await tester.tap(find.text('Coringa'));
    await tester.pumpAndSettle();

    // C6: frase explicativa curta com coringa ligado
    expect(
      find.textContaining('fila separada para completar os times'),
      findsOneWidget,
    );
    // C3: botões − e + em vez de campo de digitar
    expect(find.text('Máximo de coringas por time'), findsOneWidget);
    expect(find.byKey(const Key('coringa_max_value')), findsOneWidget);
    expect(find.text('1'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('coringa_max_increment')));
    await tester.tap(find.byKey(const Key('coringa_max_increment')));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);

    await tester.ensureVisible(find.text('CRIAR'));
    await tester.tap(find.text('CRIAR'));
    await tester.pumpAndSettle();

    expect(submitted?.title, 'Pelada Quinta');
    expect(submitted?.draftMode, isFalse);
    expect(coringaConfig, const CoringaConfig(enabled: true, maxPerTeam: 2));
  });

  testWidgets('carrega config de coringa existente e preserva draftMode ao editar',
      (tester) async {
    SessionModel? submitted;
    CoringaConfig? coringaConfig;
    final existing = SessionModel(
      id: 's1',
      groupId: 'g1',
      title: 'Pelada Antiga',
      sessionDate: DateTime(2026, 12, 1),
      status: SessionModel.statusInProgress,
      playerCount: 5,
      durationMinutes: 10,
      winLimit: 3,
      streakAction: 'split',
      draftMode: true,
    );

    await tester.pumpWidget(
      _host(
        existing: existing,
        initialCoringaConfig: const CoringaConfig(enabled: true, maxPerTeam: 3),
        onSubmit: (s) => submitted = s,
        onCoringaConfigSubmit: (c) => coringaConfig = c,
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Draft (Capitães) - Beta'), findsNothing);
    expect(find.text('3'), findsAtLeastNWidgets(1));

    await tester.ensureVisible(find.text('SALVAR ALTERAÇÕES'));
    await tester.tap(find.text('SALVAR ALTERAÇÕES'));
    await tester.pumpAndSettle();

    expect(submitted?.id, 's1');
    expect(submitted?.draftMode, isTrue);
    expect(coringaConfig, const CoringaConfig(enabled: true, maxPerTeam: 3));
  });

  testWidgets('botão − não reduz máximo de coringas abaixo de 1 (C3)', (tester) async {
    CoringaConfig? coringaConfig;

    await tester.pumpWidget(
      _host(
        initialCoringaConfig: const CoringaConfig(enabled: true, maxPerTeam: 2),
        onSubmit: (_) {},
        onCoringaConfigSubmit: (c) => coringaConfig = c,
      ),
    );
    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Nome (ex: Pelada 12/03)'),
      'Pelada Teste',
    );
    await tester.ensureVisible(find.byKey(const Key('coringa_max_decrement')));
    await tester.tap(find.byKey(const Key('coringa_max_decrement')));
    await tester.pumpAndSettle();
    // Tentar reduzir de 1 não deve ir abaixo de 1
    await tester.tap(find.byKey(const Key('coringa_max_decrement')));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('CRIAR'));
    await tester.tap(find.text('CRIAR'));
    await tester.pumpAndSettle();

    expect(coringaConfig, const CoringaConfig(enabled: true, maxPerTeam: 1));
  });
}
