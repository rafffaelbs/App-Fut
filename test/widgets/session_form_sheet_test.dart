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
    await tester.tap(find.text('Coringa'));
    await tester.pumpAndSettle();

    expect(find.text('Máximo de coringas por time'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Máximo de coringas por time'),
      '2',
    );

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

  testWidgets('corrige máximo inválido ou zero para 1 ao salvar', (tester) async {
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
    await tester.enterText(
      find.widgetWithText(TextField, 'Máximo de coringas por time'),
      '0',
    );
    await tester.ensureVisible(find.text('CRIAR'));
    await tester.tap(find.text('CRIAR'));
    await tester.pumpAndSettle();

    expect(coringaConfig, const CoringaConfig(enabled: true, maxPerTeam: 1));
  });
}
