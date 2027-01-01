import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/repositories/match_history_store.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/services/substitution_store.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _TestOutbox implements MatchOutbox {
  final List<Map<String, dynamic>> enqueuedJobs = [];
  final ValueNotifier<int> _pending = ValueNotifier(0);
  final ValueNotifier<int> _failed = ValueNotifier(0);
  final ValueNotifier<String?> _lastError = ValueNotifier(null);

  @override
  ValueListenable<int> get pending => _pending;
  @override
  ValueListenable<int> get failed => _failed;
  @override
  ValueListenable<String?> get lastError => _lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) async {
    enqueuedJobs.add(job);
    _pending.value = enqueuedJobs.length;
  }

  @override
  Future<void> flush() async {}
  @override
  Future<void> refreshCounts() async {}
  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => [];
  @override
  Future<void> retryFailed(String matchId) async {}
  @override
  Future<void> discardFailed(String matchId) async {}

  @override
  Future<void> removeByMatchId(String matchId) async {}
}

class _TestHistoryStore implements MatchHistoryStore {
  final List<Map<String, dynamic>> records;
  _TestHistoryStore([List<Map<String, dynamic>>? initial])
      : records = List<Map<String, dynamic>>.from(initial ?? const []);

  @override
  Future<void> appendToSession(
    String sessionId,
    Map<String, dynamic> record,
  ) async {
    records.add(record);
  }

  @override
  Future<bool> hasSession(String sessionId) async => records.isNotEmpty;

  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) async =>
      List<Map<String, dynamic>>.from(records);

  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {
    records.removeWhere((r) =>
        r['id']?.toString() == matchId || r['match_id']?.toString() == matchId);
  }
}

({
  _TestOutbox outbox,
  _TestHistoryStore history,
}) _setupServices({List<Map<String, dynamic>>? initialHistory}) {
  final outbox = _TestOutbox();
  final history = _TestHistoryStore(initialHistory);
  AppServices.instance = AppServices(
    features: AppFeatures.public(),
    groups: StubGroupsRepository(),
    members: StubMembershipRepository(),
    seasons: StubSeasonsRepository(),
    players: StubPlayersRepository(),
    playerAccounts: StubPlayerAccountRepository(),
    sessions: StubSessionsRepository(),
    matches: StubMatchesRepository(),
    sessionArrivals: StubSessionArrivalsRepository(),
    actionLogs: StubActionLogsRepository(),
    auth: StubAuthService(),
    permissions: StubPermissionService(),
    outbox: outbox,
    matchHistory: history,
    customBadges: StubCustomBadgesRepository(),
  );
  return (outbox: outbox, history: history);
}

void _configureTestView(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

  final prevOnError = FlutterError.onError;
  FlutterError.onError = (details) {
    if (details.exceptionAsString().contains('RenderFlex overflowed')) {
      return;
    }
    prevOnError?.call(details);
  };
  addTearDown(() => FlutterError.onError = prevOnError);
}

Future<void> _pumpMatchScreen(
  WidgetTester tester, {
  required String sessionId,
  required String groupId,
  int totalPlayers = 2,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: MatchScreen(
        tournamentName: 'Pelada Teste',
        tournamentId: sessionId,
        totalPlayers: totalPlayers,
        groupId: groupId,
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

Future<void> _finishCurrentMatchViaUi(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.stop));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));

  await tester.tap(find.text('Ver Súmula'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 200));

  await tester.tap(find.text('Encerrar Partida'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets(
      '1. _isReadyToStart com coringa ligado conta apenas jogadores normais em cada time',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-1';
    const groupId = 'grp-fix-1';
    final n1 = {'id': 'n1', 'name': 'Normal 1', 'rating': 7.0};
    final n2 = {'id': 'n2', 'name': 'Normal 2', 'rating': 7.0};
    final n3 = {'id': 'n3', 'name': 'Normal 3', 'rating': 7.0};
    final n4 = {'id': 'n4', 'name': 'Normal 4', 'rating': 7.0};
    final c1 = {'id': 'c1', 'name': 'Coringa 1', 'rating': 6.0, 'coringa': true};

    // Caso A: 2 normais + 1 coringa no vermelho (3 total) e 2 normais no branco -> PRONTO.
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([n1, n2, n3, n4, c1]),
      'present_players_$sessionId': jsonEncode([n1, n2, n3, n4, c1]),
      'team_red_$sessionId': jsonEncode([n1, n2, c1]),
      'team_white_$sessionId': jsonEncode([n3, n4]),
      'is_running_$sessionId': false,
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    expect(find.byIcon(Icons.play_arrow), findsOneWidget);

    // Tocar play deve iniciar a partida (botão vira pause).
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byIcon(Icons.pause), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // Caso B: 1 normal + 1 coringa no vermelho (2 total, mas só 1 normal) -> NÃO pronto.
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([n1, n3, n4, c1]),
      'present_players_$sessionId': jsonEncode([n1, n3, n4, c1]),
      'team_red_$sessionId': jsonEncode([n1, c1]),
      'team_white_$sessionId': jsonEncode([n3, n4]),
      'is_running_$sessionId': false,
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    // Não iniciou: continua com play_arrow e não mudou para pause.
    expect(find.byIcon(Icons.pause), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '2. SnackBar da substituição usa persist: false, fecha ao encerrar partida e impede Desfazer depois',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-2';
    const groupId = 'grp-fix-2';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.5};
    final p2 = {'id': 'p2', 'name': 'Bruno', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Carlos', 'rating': 7.2};
    final p4 = {'id': 'p4', 'name': 'Daniel', 'rating': 6.8};
    final p5 = {'id': 'p5', 'name': 'Eduardo', 'rating': 7.1};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, p5]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, p5]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    await tester.tap(find.text('PARTIDA'));
    await tester.pumpAndSettle();

    // Faz substituição: Alice -> Eduardo.
    await tester.tap(find.text('Alice'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substituir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eduardo'));
    await tester.pumpAndSettle();

    // Confere persist: false no SnackBar e guarda callback de Desfazer.
    final snackFinder = find.byType(SnackBar);
    expect(snackFinder, findsOneWidget);
    final snackBar = tester.widget<SnackBar>(snackFinder);
    expect(snackBar.persist, isFalse);
    final undoCallback = snackBar.action!.onPressed;

    // Encerra a partida: SnackBar precisa ser fechado imediatamente.
    await _finishCurrentMatchViaUi(tester);
    expect(find.byType(SnackBar), findsNothing);

    // Mesmo disparando o callback de Desfazer após encerrar, não restaura Alice.
    undoCallback();
    await tester.pump();
    final prefs = await SharedPreferences.getInstance();
    final savedRed =
        (jsonDecode(prefs.getString('team_red_$sessionId') ?? '[]') as List)
            .map((e) => e['id'])
            .toList();
    expect(savedRed, contains('p5'));
    expect(savedRed, isNot(contains('p1')));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '3. Descanso de coringa vale só para a partida seguinte e limpa coringa_descansando depois dela',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-3';
    const groupId = 'grp-fix-3';
    final n1 = {'id': 'n1', 'name': 'N1', 'rating': 7.5};
    final n2 = {'id': 'n2', 'name': 'N2', 'rating': 7.0};
    final n3 = {'id': 'n3', 'name': 'N3', 'rating': 7.2};
    final n4 = {'id': 'n4', 'name': 'N4', 'rating': 6.8};
    final c1 = {'id': 'c1', 'name': 'Coringa1', 'rating': 6.0, 'coringa': true};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([n1, n2, n3, n4, c1]),
      'present_players_$sessionId': jsonEncode([n1, n2, n3, n4, c1]),
      'team_red_$sessionId': jsonEncode([n1, n2, c1]),
      'team_white_$sessionId': jsonEncode([n3, n4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);

    // Partida 1: marca "Coringas descansam na próxima" e confirma.
    await _finishCurrentMatchViaUi(tester);
    await tester.tap(find.text('Coringas descansam na próxima'));
    await tester.pump();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    // Fecha qualquer diálogo de resumo pós-confirmação que esteja aberto.
    while (find.byType(Dialog).evaluate().isNotEmpty) {
      final btns = find.descendant(
        of: find.byType(Dialog),
        matching: find.byWidgetPredicate(
          (w) => w is ElevatedButton || w is TextButton || w is FilledButton,
        ),
      );
      if (btns.evaluate().isEmpty) break;
      await tester.tap(btns.last);
      await tester.pumpAndSettle();
    }

    final prefs = await SharedPreferences.getInstance();
    final presentAfter1 =
        (jsonDecode(prefs.getString('present_players_$sessionId')!) as List)
            .cast<Map<String, dynamic>>();
    final c1After1 = presentAfter1.firstWhere((p) => p['id'] == 'c1');
    expect(c1After1['coringa_descansando'], isTrue);

    final redAfter1 =
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final whiteAfter1 =
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    expect([...redAfter1, ...whiteAfter1], isNot(contains('c1')));

    // Inicia e encerra a Partida 2 SEM marcar descanso.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await _finishCurrentMatchViaUi(tester);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    final presentAfter2 =
        (jsonDecode(prefs.getString('present_players_$sessionId')!) as List)
            .cast<Map<String, dynamic>>();
    final c1After2 = presentAfter2.firstWhere((p) => p['id'] == 'c1');
    expect(c1After2['coringa_descansando'], isNot(isTrue));

    final redAfter2 =
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final whiteAfter2 =
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    // Coringa voltou a campo para a partida seguinte!
    expect([...redAfter2, ...whiteAfter2], contains('c1'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '3b. Descanso marcado por jogador antes do fim vale na partida seguinte e limpa depois dela',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-3b';
    const groupId = 'grp-fix-3b';
    final n1 = {'id': 'n1', 'name': 'N1', 'rating': 7.5};
    final n2 = {'id': 'n2', 'name': 'N2', 'rating': 7.0};
    final n3 = {'id': 'n3', 'name': 'N3', 'rating': 7.2};
    final n4 = {'id': 'n4', 'name': 'N4', 'rating': 6.8};
    final c1 = {'id': 'c1', 'name': 'CoringaCampo', 'rating': 6.0, 'coringa': true};
    final c2 = {'id': 'c2', 'name': 'CoringaFila', 'rating': 6.0, 'coringa': true};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([n1, n2, n3, n4, c1, c2]),
      'present_players_$sessionId': jsonEncode([n1, n2, n3, n4, c1, c2]),
      'team_red_$sessionId': jsonEncode([n1, n2, c1]),
      'team_white_$sessionId': jsonEncode([n3, n4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);

    // Marca "Descansar na próxima" individualmente para CoringaFila na aba PRÓXIMOS.
    await tester.tap(find.text('PRÓXIMOS'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('CoringaFila'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Descansar na próxima'));
    await tester.pumpAndSettle();

    // Encerra a Partida 1 SEM marcar a caixa geral de descanso no diálogo.
    await _finishCurrentMatchViaUi(tester);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    while (find.byType(Dialog).evaluate().isNotEmpty) {
      final btns = find.descendant(
        of: find.byType(Dialog),
        matching: find.byWidgetPredicate(
          (w) => w is ElevatedButton || w is TextButton || w is FilledButton,
        ),
      );
      if (btns.evaluate().isEmpty) break;
      await tester.tap(btns.last);
      await tester.pumpAndSettle();
    }

    final prefs = await SharedPreferences.getInstance();
    final redAfter1 =
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final whiteAfter1 =
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    // CoringaFila NÃO entrou na Partida 2 (descanso individual respeitado!).
    expect([...redAfter1, ...whiteAfter1], isNot(contains('c2')));
    final presentAfter1 =
        (jsonDecode(prefs.getString('present_players_$sessionId')!) as List)
            .cast<Map<String, dynamic>>();
    expect(
      presentAfter1.firstWhere((p) => p['id'] == 'c2')['coringa_descansando'],
      isTrue,
    );

    // Inicia e encerra a Partida 2 (descanso de 1 partida já foi cumprido).
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await _finishCurrentMatchViaUi(tester);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    final presentAfter2 =
        (jsonDecode(prefs.getString('present_players_$sessionId')!) as List)
            .cast<Map<String, dynamic>>();
    final c2After2 = presentAfter2.firstWhere((p) => p['id'] == 'c2');
    expect(c2After2['coringa_descansando'], isNot(isTrue));

    final redAfter2 =
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final whiteAfter2 =
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    // Após cumprir 1 partida de descanso, CoringaFila volta a entrar na Partida 3!
    expect([...redAfter2, ...whiteAfter2], contains('c2'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '4. _drawPool tira coringas antes de pegar os primeiros totalPlayers*2',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-4';
    const groupId = 'grp-fix-4';
    final c1 = {'id': 'c1', 'name': 'Coringa1', 'rating': 6.0, 'coringa': true};
    final n1 = {'id': 'n1', 'name': 'Normal1', 'rating': 7.5};
    final c2 = {'id': 'c2', 'name': 'Coringa2', 'rating': 6.0, 'coringa': true};
    final n2 = {'id': 'n2', 'name': 'Normal2', 'rating': 7.2};
    final n3 = {'id': 'n3', 'name': 'Normal3', 'rating': 7.1};
    final n4 = {'id': 'n4', 'name': 'Normal4', 'rating': 6.9};

    // Coringas estão entre os 4 primeiros da ordem de chegada!
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([c1, n1, c2, n2, n3, n4]),
      'present_players_$sessionId': jsonEncode([c1, n1, c2, n2, n3, n4]),
      'team_red_$sessionId': jsonEncode([]),
      'team_white_$sessionId': jsonEncode([]),
      'is_running_$sessionId': false,
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
    });

    await _pumpMatchScreen(
      tester,
      sessionId: sessionId,
      groupId: groupId,
      totalPlayers: 2,
    );

    // Abre menu de ações -> Sortear Times -> "Sortear os 4 primeiros".
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sorteio Nivelado'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sortear os 4 primeiros'));
    await tester.pumpAndSettle();

    // O diálogo de sugestões deve incluir TODOS os 4 jogadores normais (Normal1..4)
    // e nenhum coringa (buscando dentro do Dialog, ignorando a aba de fundo).
    final dialogFinder = find.byType(Dialog);
    expect(dialogFinder, findsOneWidget);
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Normal1')),
      findsWidgets,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Normal2')),
      findsWidgets,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Normal3')),
      findsWidgets,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Normal4')),
      findsWidgets,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Coringa1')),
      findsNothing,
    );
    expect(
      find.descendant(of: dialogFinder, matching: find.textContaining('Coringa2')),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '5. _swapCoringaWithNext registra o substituído como na troca normal (SH8)',
      (tester) async {
    _configureTestView(tester);
    _setupServices();

    const sessionId = 'sess-fix-5';
    const groupId = 'grp-fix-5';
    final n1 = {'id': 'n1', 'name': 'Normal1', 'rating': 7.5};
    final n2 = {'id': 'n2', 'name': 'Normal2', 'rating': 7.0};
    final n3 = {'id': 'n3', 'name': 'Normal3', 'rating': 7.2};
    final n4 = {'id': 'n4', 'name': 'Normal4', 'rating': 6.8};
    final c1 = {'id': 'c1', 'name': 'Coringa1', 'rating': 6.0, 'coringa': true};
    final c2 = {'id': 'c2', 'name': 'Coringa2', 'rating': 6.0, 'coringa': true};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([n1, n2, n3, n4, c1, c2]),
      'present_players_$sessionId': jsonEncode([n1, n2, n3, n4, c1, c2]),
      'team_red_$sessionId': jsonEncode([n1, n2, c1]),
      'team_white_$sessionId': jsonEncode([n3, n4]),
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'coringa_enabled_$sessionId': true,
      'coringa_max_per_team_$sessionId': 1,
      'show_tactical_pitch': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    await tester.tap(find.text('PARTIDA'));
    await tester.pumpAndSettle();

    // Toca em Coringa1 -> "Trocar coringa".
    await tester.tap(find.text('Coringa1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar coringa'));
    await tester.pumpAndSettle();

    // Coringa1 deve estar gravado no SubstitutionStore e SnackBar de Desfazer exibido.
    final prefs = await SharedPreferences.getInstance();
    final subbed = SubstitutionStore.readCurrent(prefs, sessionId);
    expect(subbed.map((e) => e.playerId), ['c1']);
    expect(subbed.single.team, 'red');
    expect(find.text('Desfazer'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '6. _splitWinner passa excludedByMatch em countOutfieldGames',
      (tester) async {
    _configureTestView(tester);
    const sessionId = 'sess-fix-6';
    const groupId = 'grp-fix-6';
    final p1 = {'id': 'p1', 'name': 'Win1', 'rating': 7.5};
    final p2 = {'id': 'p2', 'name': 'Win2', 'rating': 7.4};
    final p3 = {'id': 'p3', 'name': 'LoseSubbed', 'rating': 7.0};
    final p4 = {'id': 'p4', 'name': 'LosePlayed', 'rating': 7.0};
    final p5 = {'id': 'p5', 'name': 'Queue1', 'rating': 7.0};

    // Histórico local com 2 partidas anteriores:
    // p3 aparece em m1 e m2, mas foi substituído em ambas (excludedByMatch -> 0 jogos).
    // p4 aparece em m1 (1 jogo contado).
    // Na partida atual (empate 1x1), ambos ganham +1 -> p3 tem 1 jogo, p4 tem 2 jogos.
    // Ao escolher Dividir o Vermelho (p1, p2) no empate, _splitWinner roda sem
    // precomputedEntering e precisa escolher p3 (menos jogos) para voltar junto com p5.
    final histM1 = {
      'match_id': 'm1',
      'date': DateTime.now().subtract(const Duration(minutes: 20)).toIso8601String(),
      'players': {
        'red': [p1, p3],
        'white': [p2, p4],
      },
    };
    final histM2 = {
      'match_id': 'm2',
      'date': DateTime.now().subtract(const Duration(minutes: 10)).toIso8601String(),
      'players': {
        'red': [p1, p3],
        'white': [p2, p5],
      },
    };
    _setupServices(initialHistory: [histM1, histM2]);

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, p5]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, p5]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 1,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'subbed_out_by_match_$sessionId': jsonEncode({
        'm1': ['p3'],
        'm2': ['p3'],
      }),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);

    // Encerra partida empatada -> troca opção para "Dividir um dos Times" -> escolhe Time Vermelho.
    await _finishCurrentMatchViaUi(tester);
    await tester.tap(find.text('Alterar na Mão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dividir um dos Times'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();

    // No diálogo de escolha qual time dividir, escolhe o lado esquerdo (Vermelho).
    await tester.tap(find.textContaining('Vermelho').last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final redAfter =
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final whiteAfter =
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => e['id'])
            .toList();
    final inFieldAfter = {...redAfter, ...whiteAfter};

    // p3 (excluído em m1 e m2) voltou; p4 (com mais jogos contados) saiu!
    expect(inFieldAfter, contains('p3'));
    expect(inFieldAfter, isNot(contains('p4')));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '7. Goleiro que entra por "Substituir" consta na escalação gravada',
      (tester) async {
    _configureTestView(tester);
    final svc = _setupServices();

    const sessionId = 'sess-fix-7';
    const groupId = 'grp-fix-7';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.5};
    final p2 = {'id': 'p2', 'name': 'Bruno', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Carlos', 'rating': 7.2};
    final p4 = {'id': 'p4', 'name': 'Daniel', 'rating': 6.8};
    final gk1 = {'id': 'gk1', 'name': 'Goleiro Um', 'rating': 7.0};
    final gk2 = {'id': 'gk2', 'name': 'Goleiro Dois', 'rating': 7.0};
    final gkW = {'id': 'gkW', 'name': 'Goleiro Branco', 'rating': 7.0};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, gk1, gk2, gkW]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, gk1, gk2, gkW]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'active_gk_red_$sessionId': jsonEncode(gk1),
      'first_gk_red_$sessionId': jsonEncode(gk1),
      'active_gk_white_$sessionId': jsonEncode(gkW),
      'first_gk_white_$sessionId': jsonEncode(gkW),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    await tester.tap(find.text('PARTIDA'));
    await tester.pumpAndSettle();

    // Toca em Goleiro Um -> Substituir -> Goleiro Dois.
    await tester.tap(find.text('Goleiro Um'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substituir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goleiro Dois'));
    await tester.pumpAndSettle();

    // Encerra a partida e verifica a escalação gravada no outbox e histórico local.
    await _finishCurrentMatchViaUi(tester);

    expect(svc.outbox.enqueuedJobs.length, 1);
    final matchId = svc.outbox.enqueuedJobs.single['match_id'] as String;
    final lineups =
        (svc.outbox.enqueuedJobs.single['lineups'] as List).cast<Map<String, dynamic>>();

    // Quem entrou (gk2) é gravado como goleiro; quem saiu (gk1) entra como linha
    // do mesmo time (is_goalkeeper: false), sem repetir jogador.
    final gk2Rows = lineups.where((l) => l['player_id'] == 'gk2').toList();
    expect(gk2Rows.length, 1);
    expect(gk2Rows.single['team'], 'red');
    expect(gk2Rows.single['is_goalkeeper'], isTrue);

    final gk1Rows = lineups.where((l) => l['player_id'] == 'gk1').toList();
    expect(gk1Rows.length, 1);
    expect(gk1Rows.single['team'], 'red');
    expect(gk1Rows.single['is_goalkeeper'], isFalse);

    // Histórico local: gk2 em gk_red e gk1 na lista de linha do vermelho (sem repetir).
    final localPlayers =
        svc.history.records.single['players'] as Map<String, dynamic>;
    expect((localPlayers['gk_red'] as Map)['id'], 'gk2');
    final localRedIds = (localPlayers['red'] as List)
        .map((e) => (e as Map)['id'])
        .toList();
    expect(localRedIds.where((id) => id == 'gk1').length, 1);
    expect(localRedIds, isNot(contains('gk2')));

    // E gk1 continua fora da regra de completar time (SH9) via SubstitutionStore.
    final prefs = await SharedPreferences.getInstance();
    final excludedByMatch = SubstitutionStore.readByMatch(prefs, sessionId);
    expect(excludedByMatch[matchId], contains('gk1'));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      '8. Histórico local usa o mesmo matchId da fila de envio',
      (tester) async {
    _configureTestView(tester);
    final svc = _setupServices();

    const sessionId = 'sess-fix-8';
    const groupId = 'grp-fix-8';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.5};
    final p2 = {'id': 'p2', 'name': 'Bruno', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Carlos', 'rating': 7.2};
    final p4 = {'id': 'p4', 'name': 'Daniel', 'rating': 6.8};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 2,
      'score_white_$sessionId': 1,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId':
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String(),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    await _pumpMatchScreen(tester, sessionId: sessionId, groupId: groupId);
    await _finishCurrentMatchViaUi(tester);

    expect(svc.outbox.enqueuedJobs.length, 1);
    expect(svc.history.records.length, 1);
    final outboxMatchId = svc.outbox.enqueuedJobs.single['match_id'];
    final localMatchId = svc.history.records.single['match_id'];
    expect(localMatchId, isNotNull);
    expect(localMatchId, equals(outboxMatchId));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
