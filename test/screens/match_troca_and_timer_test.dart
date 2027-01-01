import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/screens/match/match_summary_and_exit_dialogs.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/services/troca_store.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/widgets/match/match_events_panel.dart';
import 'package:app_do_fut/widgets/match/match_tab.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _RecordingOutbox implements MatchOutbox {
  final List<Map<String, dynamic>> jobs = [];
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
    jobs.add(job);
    _pending.value = jobs.length;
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

AppServices _buildServices(MatchOutbox outbox) => AppServices(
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
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

void main() {
  void ignoreKnownScoreboardOverflow(WidgetTester tester) {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details
          .exceptionAsString()
          .contains('RenderFlex overflowed by 23 pixels')) {
        return;
      }
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);
  }

  testWidgets(
      'Regra do cronômetro: troca ANTES de iniciar não grava TrocaStore nem conta jogo para quem saiu',
      (tester) async {
    ignoreKnownScoreboardOverflow(tester);

    const sessionId = 'sess-pre-start';
    const groupId = 'grp-pre-start';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
    final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
    final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};
    final p5 = {'id': 'p5', 'name': 'Eva', 'rating': 7.0};
    final gk1 = {'id': 'gk1', 'name': 'Goleiro1', 'rating': 7.0};
    final gk2 = {'id': 'gk2', 'name': 'Goleiro2', 'rating': 7.0};

    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, p5, gk1, gk2]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, p5, gk1, gk2]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 0,
      'score_white_$sessionId': 0,
      'match_events_$sessionId': jsonEncode([]),
      'is_overtime_$sessionId': false,
      'seconds_played_$sessionId': 0,
      'is_running_$sessionId': false,
      'red_streak_$sessionId': 0,
      'white_streak_$sessionId': 0,
      'active_gk_red_$sessionId': jsonEncode(gk1),
      'active_gk_white_$sessionId': jsonEncode(gk2),
      'first_gk_red_$sessionId': jsonEncode(gk1),
      'first_gk_white_$sessionId': jsonEncode(gk2),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    final outbox = _RecordingOutbox();
    AppServices.instance = _buildServices(outbox);

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Vai para a aba PARTIDA.
    await tester.tap(find.text('PARTIDA'));
    await tester.pumpAndSettle();

    // Antes de iniciar o cronômetro, toca em Alice -> substitui por Eva.
    await tester.tap(
      find.descendant(of: find.byType(MatchTab), matching: find.text('Alice')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eva').last);
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(TrocaStore.readCurrent(prefs, sessionId), isEmpty);

    // Inicia o cronômetro depois da troca e finaliza a partida.
    await tester.tap(find.byIcon(Icons.play_arrow));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Ver Súmula'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Encerrar Partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(outbox.jobs.length, 1);
    final lineups = outbox.jobs.single['lineups'] as List<Map<String, dynamic>>;
    final lineupIds = lineups.map((l) => l['player_id']).toSet();
    // Alice saiu ANTES do cronômetro iniciar -> não ganha o jogo!
    expect(lineupIds.contains('p1'), isFalse);
    // Eva entrou antes do início e terminou em campo -> ganha o jogo.
    expect(lineupIds.contains('p5'), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets(
      'Troca após iniciar grava no TrocaStore, sobrevive reabertura, não vai pro outbox e Desfazer apaga',
      (tester) async {
    ignoreKnownScoreboardOverflow(tester);

    const sessionId = 'sess-running';
    const groupId = 'grp-running';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
    final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
    final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};
    final p5 = {'id': 'p5', 'name': 'Eva', 'rating': 7.0};
    final p6 = {'id': 'p6', 'name': 'Fabio', 'rating': 7.0};
    final gk1 = {'id': 'gk1', 'name': 'Goleiro1', 'rating': 7.0};
    final gk2 = {'id': 'gk2', 'name': 'Goleiro2', 'rating': 7.0};

    final startTs =
        DateTime.now().subtract(const Duration(seconds: 90)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, p5, p6, gk1, gk2]),
      'present_players_$sessionId':
          jsonEncode([p1, p2, p3, p4, p5, p6, gk1, gk2]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'match_events_$sessionId': jsonEncode([]),
      'is_overtime_$sessionId': false,
      'seconds_played_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId': startTs,
      'red_streak_$sessionId': 0,
      'white_streak_$sessionId': 0,
      'active_gk_red_$sessionId': jsonEncode(gk1),
      'active_gk_white_$sessionId': jsonEncode(gk2),
      'first_gk_red_$sessionId': jsonEncode(gk1),
      'first_gk_white_$sessionId': jsonEncode(gk2),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    final outbox = _RecordingOutbox();
    AppServices.instance = _buildServices(outbox);

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('PARTIDA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 1) Substituir Alice por Eva com jogo rolando -> grava e Desfazer apaga.
    await tester.tap(
      find.descendant(of: find.byType(MatchTab), matching: find.text('Alice')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Substituir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Eva').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final prefs = await SharedPreferences.getInstance();
    expect(TrocaStore.readCurrent(prefs, sessionId).length, 1);
    expect(TrocaStore.readCurrent(prefs, sessionId).first.outId, 'p1');
    expect(TrocaStore.readCurrent(prefs, sessionId).first.inId, 'p5');

    // Desfazer apaga o registro do TrocaStore.
    await tester.tap(find.text('Desfazer'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(TrocaStore.readCurrent(prefs, sessionId), isEmpty);

    // 2) Faz novamente Alice -> Eva (agora mantém) e troca goleiro Goleiro1 -> Fabio.
    await tester.tap(
      find.descendant(of: find.byType(MatchTab), matching: find.text('Alice')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Substituir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Eva').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(
      find.descendant(
          of: find.byType(MatchTab), matching: find.text('Goleiro1')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Trocar goleiro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Fabio').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final savedCurrent = TrocaStore.readCurrent(prefs, sessionId);
    expect(savedCurrent.length, 2);
    expect(savedCurrent[0].outId, 'p1');
    expect(savedCurrent[0].inId, 'p5');
    expect(savedCurrent[0].isGoalkeeper, isFalse);
    expect(savedCurrent[1].outId, 'gk1');
    expect(savedCurrent[1].inId, 'p6');
    expect(savedCurrent[1].isGoalkeeper, isTrue);

    // 3) Fecha e abre a MatchScreen: trocas continuam lá!
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Abre Súmula: mostra "Alice → Eva" e "Goleiro1 → Fabio" somente leitura.
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Ver Súmula'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Alice → Eva'), findsOneWidget);
    expect(find.text('Goleiro1 → Fabio'), findsOneWidget);
    // Somente leitura: nenhum botão de editar ou deletar (não há eventos reais).
    expect(find.byIcon(Icons.delete_outline), findsNothing);
    expect(find.byIcon(Icons.edit), findsNothing);

    // 4) Encerra partida: salva trocas por matchId, limpa current, e não vai pro outbox!
    await tester.tap(find.text('Encerrar Partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(outbox.jobs.length, 1);
    final job = outbox.jobs.single;
    final matchId = job['match_id'] as String;
    // Eventos no outbox continuam vazios (troca não entra em matchEvents nem na fila).
    expect(job['events'], isEmpty);
    // Trocar goleiro não mudou estatísticas: gk1 segue como goleiro na escalação, p6 não entrou!
    final lineups = job['lineups'] as List<Map<String, dynamic>>;
    final lineupIds = lineups.map((l) => l['player_id']).toSet();
    expect(lineupIds.contains('p1'), isTrue); // Alice jogou e foi substituída
    expect(lineupIds.contains('p5'), isTrue); // Eva entrou
    expect(lineupIds.contains('gk1'), isTrue); // Goleiro1 começou no gol
    expect(lineupIds.contains('p6'), isFalse); // Fabio entrou via Trocar goleiro

    // TrocaStore gravou por matchId e limpou current.
    expect(TrocaStore.readCurrent(prefs, sessionId), isEmpty);
    final byMatch = TrocaStore.readByMatch(prefs, matchId);
    expect(byMatch.length, 2);
    expect(byMatch[0].outId, 'p1');
    expect(byMatch[1].outId, 'gk1');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('MatchEventsPanel e Súmula exibem troca A → B com minuto em leitura',
      (tester) async {
    const sub = TrocaRecord(
      outId: 'a',
      outName: 'Ana',
      inId: 'b',
      inName: 'Beto',
      team: 'red',
      isGoalkeeper: false,
      minute: '02:15',
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 400,
            height: 600,
            child: Stack(
              children: [
                Positioned.fill(
                  child: MatchEventsPanel(
                    events: const [
                      {
                        'type': 'goal',
                        'playerId': 'a',
                        'player': 'Ana',
                        'team': 'Vermelho',
                        'time': '01:00',
                      },
                    ],
                    substitutions: const [sub],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // No peek aparece o último item cronológico (a troca de 02:15).
    expect(find.text('Ana → Beto'), findsOneWidget);
    expect(find.text('02:15'), findsOneWidget);

    // Súmula com 1 gol e 1 troca: só 1 botão de delete (do gol, nunca da troca).
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showMatchSummaryDialog(
                context: context,
                getScoreRed: () => 1,
                getScoreWhite: () => 0,
                matchEvents: const [
                  {
                    'type': 'goal',
                    'playerId': 'a',
                    'player': 'Ana',
                    'team': 'Vermelho',
                    'time': '01:00',
                  },
                ],
                substitutions: const [sub],
                onEditAssist: (_, _) {},
                onDeleteEvent: (_) {},
                onFinishMatch: () {},
              ),
              child: const Text('Abrir Súmula'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Abrir Súmula'));
    await tester.pumpAndSettle();

    expect(find.text('Ana → Beto'), findsOneWidget);
    expect(find.text('02:15'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);
  });

  testWidgets(
      'R2: Trocar goleiro (A->B) e depois Substituir (B->C) mantém jogo de A e histórico mostra A -> B -> C',
      (tester) async {
    ignoreKnownScoreboardOverflow(tester);

    const sessionId = 'sess-r2-gk';
    const groupId = 'grp-r2-gk';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
    final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
    final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};
    final gkA = {'id': 'gkA', 'name': 'GoleiroA', 'rating': 7.0};
    final gkB = {'id': 'gkB', 'name': 'GoleiroB', 'rating': 7.0};
    final gkC = {'id': 'gkC', 'name': 'GoleiroC', 'rating': 7.0};
    final gkW = {'id': 'gkW', 'name': 'GoleiroW', 'rating': 7.0};

    final startTs =
        DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'players_$groupId':
          jsonEncode([p1, p2, p3, p4, gkA, gkB, gkC, gkW]),
      'present_players_$sessionId':
          jsonEncode([p1, p2, p3, p4, gkA, gkB, gkC, gkW]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 1,
      'score_white_$sessionId': 0,
      'match_events_$sessionId': jsonEncode([]),
      'is_overtime_$sessionId': false,
      'seconds_played_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId': startTs,
      'red_streak_$sessionId': 0,
      'white_streak_$sessionId': 0,
      'active_gk_red_$sessionId': jsonEncode(gkA),
      'active_gk_white_$sessionId': jsonEncode(gkW),
      'first_gk_red_$sessionId': jsonEncode(gkA),
      'first_gk_white_$sessionId': jsonEncode(gkW),
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
    });

    final outbox = _RecordingOutbox();
    AppServices.instance = _buildServices(outbox);

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('PARTIDA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Passo 1: "Trocar goleiro" GoleiroA -> GoleiroB.
    await tester.tap(
      find.descendant(
        of: find.byType(MatchTab),
        matching: find.text('GoleiroA'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Trocar goleiro'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('GoleiroB').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Passo 2: "Substituir" GoleiroB -> GoleiroC.
    await tester.tap(
      find.descendant(
        of: find.byType(MatchTab),
        matching: find.text('GoleiroB'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Substituir'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('GoleiroC').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Encerra a partida.
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Ver Súmula'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Encerrar Partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(outbox.jobs.length, 1);
    final job = outbox.jobs.single;
    final matchId = job['match_id'] as String;
    final lineups = job['lineups'] as List<Map<String, dynamic>>;
    final redLineup = lineups.where((l) => l['team'] == 'red').toList();
    final redIds = redLineup.map((l) => l['player_id']).toSet();

    // A começou em campo e continua contando o jogo na escalação gravada!
    expect(redIds.contains('gkA'), isTrue);
    expect(redIds.contains('gkB'), isTrue);
    expect(redIds.contains('gkC'), isTrue);

    final prefs = await SharedPreferences.getInstance();
    final savedTrocas = TrocaStore.readByMatch(prefs, matchId);
    expect(savedTrocas.length, 2);

    // Monta a linha do histórico com a escalação gravada + trocas salvas.
    final namesById = {
      'p1': 'Alice',
      'p2': 'Beto',
      'gkA': 'GoleiroA',
      'gkB': 'GoleiroB',
      'gkC': 'GoleiroC',
    };
    final historyRed = redLineup
        .map(
          (l) => HistoryPlayer(
            id: l['player_id'].toString(),
            name: namesById[l['player_id'].toString()] ?? 'Jogador',
            isGoalkeeper: l['is_goalkeeper'] == true,
          ),
        )
        .toList();

    final rows = buildHistoryLineupRows(
      team: 'red',
      lineup: historyRed,
      otherTeamLineup: const [],
      substitutions: savedTrocas,
    );
    final gkRow = rows.firstWhere((r) => r.isGoalkeeper);
    expect(
      gkRow.chain.map((p) => p.name).toList(),
      ['GoleiroA', 'GoleiroB', 'GoleiroC'],
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
