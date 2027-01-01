import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/utils/coringa_calculator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _SilentOutbox implements MatchOutbox {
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
  Future<void> enqueue(Map<String, dynamic> job) async {}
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

AppServices _buildServices() => AppServices(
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
      outbox: _SilentOutbox(),
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

Map<String, dynamic> _p(
  String id,
  String name, {
  double rating = 7.0,
  bool coringa = false,
  bool skipped = false,
}) =>
    {
      'id': id,
      'name': name,
      'rating': rating,
      'overall': rating * 10,
      if (coringa) kCoringaField: true,
      if (skipped) 'fila_pulado': true,
    };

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

  /// Executa um fim de partida completo na MatchScreen e retorna o estado
  /// salvo de jogadores normais em `present_players`, suas marcas `fila_pulado`,
  /// e os IDs finais dos dois times.
  Future<
      ({
        List<String> normalPresentIds,
        Set<String> skippedIds,
        List<String> redIds,
        List<String> whiteIds,
      })> runExitScenario(
    WidgetTester tester, {
    required String sessionId,
    required bool coringaEnabled,
    required int scoreRed,
    required int scoreWhite,
    required List<Map<String, dynamic>> present,
    required List<Map<String, dynamic>> red,
    required List<Map<String, dynamic>> white,
    String? manualOptionTitle,
    String? expectedPreviewContains,
  }) async {
    const groupId = 'grp-r1';
    final gk1 = _p('gk1', 'Goleiro1');
    final gk2 = _p('gk2', 'Goleiro2');

    final allPlayers = [...present, gk1, gk2];
    final startTs =
        DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode(allPlayers),
      'present_players_$sessionId': jsonEncode(present),
      'team_red_$sessionId': jsonEncode(red),
      'team_white_$sessionId': jsonEncode(white),
      'score_red_$sessionId': scoreRed,
      'score_white_$sessionId': scoreWhite,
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
      'require_gk': false,
      'queue_balance_enabled': true,
      'coringa_enabled_$sessionId': coringaEnabled,
      'coringa_max_per_team_$sessionId': 1,
    });

    AppServices.instance = _buildServices();

    await tester.pumpWidget(
      MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    // Vai para a aba PARTIDA.
    await tester.tap(find.text('PARTIDA'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Abre Súmula e encerra a partida para abrir o diálogo de confirmação.
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Ver Súmula'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.tap(find.text('Encerrar Partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    if (manualOptionTitle != null) {
      await tester.tap(find.text('Alterar na Mão'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(manualOptionTitle));
      await tester.pumpAndSettle();
    }

    if (expectedPreviewContains != null) {
      expect(find.textContaining(expectedPreviewContains), findsWidgets);
    }

    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final prefs = await SharedPreferences.getInstance();
    final savedPresent = (jsonDecode(
      prefs.getString('present_players_$sessionId')!,
    ) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final savedRed = (jsonDecode(
      prefs.getString('team_red_$sessionId')!,
    ) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final savedWhite = (jsonDecode(
      prefs.getString('team_white_$sessionId')!,
    ) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    final normalSaved = CoringaCalculator.normalPlayers(
      savedPresent,
      coringaEnabled: coringaEnabled,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    return (
      normalPresentIds: normalSaved.map((p) => p['id'].toString()).toList(),
      skippedIds: normalSaved
          .where((p) => p['fila_pulado'] == true)
          .map((p) => p['id'].toString())
          .toSet(),
      redIds: savedRed.map((p) => p['id'].toString()).toList(),
      whiteIds: savedWhite.map((p) => p['id'].toString()).toList(),
    );
  }

  group('R1 — fila de normais e fila_pulado com coringa ligado', () {
    testWidgets(
        'sai um time: ordem da fila normal e fila_pulado ficam iguais ao coringa desligado',
        (tester) async {
      ignoreKnownScoreboardOverflow(tester);

      // Vermelho fica em campo com média 9.0 (r1=9, r2=9).
      // Branco sai (w1=7, w2=6).
      // Fila: q1=5.0, q2=5.0, q3=9.5 -> QueueBalancer pula q2 (ou q1) para
      // pegar q3 e equilibrar contra o Vermelho, marcando fila_pulado!
      final r1 = _p('r1', 'R1', rating: 9.0);
      final r2 = _p('r2', 'R2', rating: 9.0);
      final w1 = _p('w1', 'W1', rating: 7.0);
      final w2 = _p('w2', 'W2', rating: 6.0);
      final q1 = _p('q1', 'Q1', rating: 5.0);
      final q2 = _p('q2', 'Q2', rating: 5.0);
      final q3 = _p('q3', 'Q3', rating: 9.5);
      final c1 = _p('c1', 'Coringa1', rating: 7.0, coringa: true);

      final withoutCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-one-off',
        coringaEnabled: false,
        scoreRed: 2,
        scoreWhite: 0,
        present: [r1, r2, w1, w2, q1, q2, q3],
        red: [r1, r2],
        white: [w1, w2],
      );

      final withCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-one-on',
        coringaEnabled: true,
        scoreRed: 2,
        scoreWhite: 0,
        present: [r1, r2, w1, w2, q1, q2, q3, c1],
        red: [r1, r2],
        white: [w1, w2, c1],
        expectedPreviewContains: 'Coringa1',
      );

      // Quem saiu (w1, w2) foi para o fim da fila normal (entre si a ordem usa
      // interleaveLeavers aleatório), e quem não saiu mantém exatamente a mesma
      // ordem e marca fila_pulado que com o coringa desligado.
      expect(withCoringa.normalPresentIds.sublist(0, 5),
          withoutCoringa.normalPresentIds.sublist(0, 5));
      expect(withCoringa.normalPresentIds.sublist(5).toSet(), {'w1', 'w2'});
      expect(withCoringa.normalPresentIds.sublist(5).toSet(),
          withoutCoringa.normalPresentIds.sublist(5).toSet());
      expect(withCoringa.skippedIds, isNotEmpty);
      expect(withCoringa.skippedIds, withoutCoringa.skippedIds);
      // Coringa previsto na prévia efetivamente entrou em um dos times.
      expect(
        [...withCoringa.redIds, ...withCoringa.whiteIds],
        contains('c1'),
      );
    });

    testWidgets(
        'saem os dois: ordem da fila normal e fila_pulado ficam iguais ao coringa desligado',
        (tester) async {
      ignoreKnownScoreboardOverflow(tester);

      final r1 = _p('r1', 'R1', rating: 8.0);
      final r2 = _p('r2', 'R2', rating: 6.0);
      final w1 = _p('w1', 'W1', rating: 7.5);
      final w2 = _p('w2', 'W2', rating: 6.5);
      final q1 = _p('q1', 'Q1', rating: 9.5);
      final q2 = _p('q2', 'Q2', rating: 9.5);
      final q3 = _p('q3', 'Q3', rating: 9.5);
      final q4 = _p('q4', 'Q4', rating: 5.0);
      final q5 = _p('q5', 'Q5', rating: 9.5);
      final c1 = _p('c1', 'Coringa1', rating: 7.0, coringa: true);

      final withoutCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-both-off',
        coringaEnabled: false,
        scoreRed: 1,
        scoreWhite: 1,
        present: [r1, r2, w1, w2, q1, q2, q3, q4, q5],
        red: [r1, r2],
        white: [w1, w2],
      );

      final withCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-both-on',
        coringaEnabled: true,
        scoreRed: 1,
        scoreWhite: 1,
        present: [r1, r2, w1, w2, q1, q2, q3, q4, q5, c1],
        red: [r1, r2, c1],
        white: [w1, w2],
        expectedPreviewContains: 'Coringa1',
      );

      // Todos os 4 que saíram estão nas 4 últimas posições da fila normal, e
      // quem não saiu mantém exatamente a mesma ordem e marca fila_pulado que
      // com o coringa desligado.
      expect(withCoringa.normalPresentIds.sublist(0, 5),
          withoutCoringa.normalPresentIds.sublist(0, 5));
      expect(
        withCoringa.normalPresentIds.sublist(5).toSet(),
        {'r1', 'r2', 'w1', 'w2'},
      );
      expect(
        withCoringa.normalPresentIds.sublist(5).toSet(),
        withoutCoringa.normalPresentIds.sublist(5).toSet(),
      );
      expect(withCoringa.skippedIds, withoutCoringa.skippedIds);
      expect(
        [...withCoringa.redIds, ...withCoringa.whiteIds],
        contains('c1'),
      );
    });

    testWidgets(
        'dividir vencedor: ordem da fila normal fica igual ao coringa desligado',
        (tester) async {
      ignoreKnownScoreboardOverflow(tester);

      final r1 = _p('r1', 'R1', rating: 8.5);
      final r2 = _p('r2', 'R2', rating: 7.5);
      final w1 = _p('w1', 'W1', rating: 7.0);
      final w2 = _p('w2', 'W2', rating: 6.0);
      final q1 = _p('q1', 'Q1', rating: 7.0);
      final q2 = _p('q2', 'Q2', rating: 6.5);
      final q3 = _p('q3', 'Q3', rating: 8.0);
      final c1 = _p('c1', 'Coringa1', rating: 7.0, coringa: true);

      final withoutCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-split-off',
        coringaEnabled: false,
        scoreRed: 2,
        scoreWhite: 0,
        present: [r1, r2, w1, w2, q1, q2, q3],
        red: [r1, r2],
        white: [w1, w2],
        manualOptionTitle: 'Dividir o Time Vencedor (Vermelho)',
      );

      final withCoringa = await runExitScenario(
        tester,
        sessionId: 'r1-split-on',
        coringaEnabled: true,
        scoreRed: 2,
        scoreWhite: 0,
        present: [r1, r2, w1, w2, q1, q2, q3, c1],
        red: [r1, r2],
        white: [w1, w2, c1],
        manualOptionTitle: 'Dividir o Time Vencedor (Vermelho)',
        expectedPreviewContains: 'Coringa1',
      );

      // Perdedores (w1, w2) foram para o fim da fila normal.
      expect(
        withCoringa.normalPresentIds.sublist(5),
        ['w1', 'w2'],
      );
      expect(withCoringa.normalPresentIds, withoutCoringa.normalPresentIds);
      expect(
        [...withCoringa.redIds, ...withCoringa.whiteIds],
        contains('c1'),
      );
    });
  });
}
