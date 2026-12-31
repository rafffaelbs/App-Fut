import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/supabase/matches_repository.dart';
import 'package:app_do_fut/data/supabase/readonly/token_live_queue_service.dart';
import 'package:app_do_fut/domain/services/live_queue_service.dart';
import 'package:app_do_fut/models/match_extras.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/live_queue_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/services/match_state_store.dart';
import 'package:app_do_fut/services/troca_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/widgets/history/history_widgets.dart';

import '../helpers/test_app_services.dart';

class _FakeLiveQueueService implements LiveQueueService {
  final LiveQueueSnapshot? snapshot;
  final Object? error;
  int callCount = 0;

  _FakeLiveQueueService({this.snapshot, this.error});

  @override
  Future<LiveQueueSnapshot?> fetchLiveQueue(String groupId) async {
    callCount++;
    if (error != null) throw error!;
    return snapshot;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('MatchExtras — montagem e leitura', () {
    test('retorna null quando não há trocas nem coringas', () {
      expect(MatchExtras.buildMap(), isNull);
      expect(MatchExtras.buildMap(subs: const [], coringaIds: const []), isNull);
    });

    test('monta formato v1 com subs enxuto e coringas sem duplicatas', () {
      final map = MatchExtras.buildMap(
        subs: const [
          TrocaRecord(
            outId: 'p1',
            outName: 'Ana',
            inId: 'p2',
            inName: 'Beto',
            team: 'red',
            isGoalkeeper: false,
            minute: '03:15',
          ),
        ],
        coringaIds: const ['c1', 'c1', 'c2', ''],
      );

      expect(map, isNotNull);
      expect(map!['v'], 1);
      expect(map['coringas'], ['c1', 'c2']);
      expect(map['subs'], [
        {
          'out': 'p1',
          'in': 'p2',
          'team': 'red',
          'gk': false,
          'min': '03:15',
        },
      ]);

      final parsed = MatchExtras.fromDynamic(map);
      expect(parsed.subs.length, 1);
      expect(parsed.subs.first.outId, 'p1');
      expect(parsed.subs.first.inId, 'p2');
      expect(parsed.subs.first.minute, '03:15');
      expect(parsed.coringaIds, {'c1', 'c2'});
    });

    test('partida antiga sem extras parseia sem erro', () {
      final match = MatchModel.fromMap({
        'id': 'm-old',
        'session_id': 's1',
        'score_red': 2,
        'score_white': 1,
      });
      expect(match.extras, isNull);
      expect(match.extraSubstitutions, isEmpty);
      expect(match.extraCoringaIds, isEmpty);
    });

    test('MatchModel lê extras de Map ou String JSON', () {
      final fromMap = MatchModel.fromMap({
        'id': 'm1',
        'session_id': 's1',
        'extras': {
          'v': 1,
          'subs': [
            {'out': 'a', 'in': 'b', 'team': 'white', 'gk': true, 'min': '04:00'},
          ],
          'coringas': ['c1'],
        },
      });
      expect(fromMap.extraSubstitutions.length, 1);
      expect(fromMap.extraSubstitutions.first.isGoalkeeper, isTrue);
      expect(fromMap.extraCoringaIds, {'c1'});

      final fromStr = MatchModel.fromMap({
        'id': 'm2',
        'session_id': 's1',
        'extras': '{"v":1,"subs":[],"coringas":["c2"]}',
      });
      expect(fromStr.extraCoringaIds, {'c2'});
    });
  });

  group('SupabaseMatchesRepository — fallback PGRST204 para coluna extras', () {
    test('reenvia sem extras quando servidor devolve PGRST204 citando extras',
        () async {
      final payloads = <Map<String, dynamic>>[];

      await SupabaseMatchesRepository.upsertMatchWithExtrasFallback(
        {
          'id': 'm1',
          'session_id': 's1',
          'extras': {'v': 1, 'subs': [], 'coringas': ['c1']},
        },
        (payload) async {
          payloads.add(Map<String, dynamic>.from(payload));
          if (payload.containsKey('extras')) {
            throw const PostgrestException(
              message:
                  "Could not find the 'extras' column of 'matches' in the schema cache",
              code: 'PGRST204',
            );
          }
        },
      );

      expect(payloads.length, 2);
      expect(payloads[0].containsKey('extras'), isTrue);
      expect(payloads[1].containsKey('extras'), isFalse);
      expect(payloads[1]['id'], 'm1');
    });

    test('não engole erro diferente de PGRST204/extras', () async {
      await expectLater(
        SupabaseMatchesRepository.upsertMatchWithExtrasFallback(
          {
            'id': 'm1',
            'extras': {'v': 1},
          },
          (_) async {
            throw const PostgrestException(
              message: 'permission denied',
              code: '42501',
            );
          },
        ),
        throwsA(isA<PostgrestException>()),
      );
    });
  });

  group('LiveSessionExtras e recuperação de rascunho', () {
    test('roundtrip de LiveSessionExtras e persistência de goleiros no MatchStateStore',
        () async {
      final extras = const LiveSessionExtras(
        coringaEnabled: true,
        maxPerTeam: 2,
        coringas: ['c1', 'c2'],
        resting: ['c2'],
        pending: ['p5'],
        gkRed: 'g1',
        gkWhite: 'g2',
      );
      final parsed = LiveSessionExtras.fromDynamic(extras.toJson());
      expect(parsed, isNotNull);
      expect(parsed!.coringaEnabled, isTrue);
      expect(parsed.maxPerTeam, 2);
      expect(parsed.coringas, ['c1', 'c2']);
      expect(parsed.resting, ['c2']);
      expect(parsed.pending, ['p5']);
      expect(parsed.gkRed, 'g1');
      expect(parsed.gkWhite, 'g2');

      final store = MatchStateStore('sess-rec');
      await store.writeRecoveredDraft(
        presentPlayers: [
          {'id': 'g1', 'name': 'Goleiro Red'},
          {'id': 'g2', 'name': 'Goleiro White'},
        ],
        teamRed: [
          {'id': 'g1', 'name': 'Goleiro Red'},
        ],
        teamWhite: [
          {'id': 'g2', 'name': 'Goleiro White'},
        ],
        activeGkRed: {'id': 'g1', 'name': 'Goleiro Red'},
        activeGkWhite: {'id': 'g2', 'name': 'Goleiro White'},
        firstGkRed: {'id': 'g1', 'name': 'Goleiro Red'},
        firstGkWhite: {'id': 'g2', 'name': 'Goleiro White'},
      );
      final prefs = await SharedPreferences.getInstance();
      final snap = store.readSnapshot(prefs);
      expect(snap.activeGkRed?['id'], 'g1');
      expect(snap.activeGkWhite?['id'], 'g2');
      expect(snap.firstGkRed?['id'], 'g1');
      expect(snap.firstGkWhite?['id'], 'g2');
    });
  });

  group('Fila de agora — cálculo e RPC get_group_live', () {
    test('calcula times, goleiros, fila normal, fila de coringas e descanso', () {
      final snap = LiveQueueSnapshot.fromRpcResponse({
        'session': {
          'id': 's1',
          'title': 'Pelada de Quinta',
          'live_extras': {
            'v': 1,
            'coringa_enabled': true,
            'max_per_team': 1,
            'coringas': ['c1', 'c2', 'c3', 'id_fantasma'],
            'resting': ['c3'],
            'pending': [],
            'gk_red': 'g1',
            'gk_white': 'g2',
          },
        },
        'updated_at': '2026-12-31T18:30:00Z',
        'arrivals': [
          {'player_id': 'g1', 'name': 'Dida', 'arrival_order': 1, 'desistiu': false, 'team': 'red', 'is_goalkeeper': true},
          {'player_id': 'p1', 'name': 'João', 'arrival_order': 2, 'desistiu': false, 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'c1', 'name': 'Coringa Campo', 'arrival_order': 3, 'desistiu': false, 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'g2', 'name': 'Marcos', 'arrival_order': 4, 'desistiu': false, 'team': null, 'is_goalkeeper': true},
          {'player_id': 'p2', 'name': 'Pedro', 'arrival_order': 5, 'desistiu': false, 'team': 'white', 'is_goalkeeper': false},
          {'player_id': 'q1', 'name': 'Fila 1', 'arrival_order': 6, 'desistiu': false, 'team': null, 'is_goalkeeper': false},
          {'player_id': 'c2', 'name': 'Coringa Fila', 'arrival_order': 7, 'desistiu': false, 'team': null, 'is_goalkeeper': false},
          {'player_id': 'c3', 'name': 'Coringa Descanso', 'arrival_order': 8, 'desistiu': false, 'team': null, 'is_goalkeeper': false},
          {'player_id': 'd1', 'name': 'Desistiu', 'arrival_order': 9, 'desistiu': true, 'team': null, 'is_goalkeeper': false},
          {'player_id': 'q2', 'name': 'Fila 2', 'arrival_order': 10, 'desistiu': false, 'team': null, 'is_goalkeeper': false},
        ],
      });

      expect(snap, isNotNull);
      expect(snap!.sessionTitle, 'Pelada de Quinta');
      expect(snap.gkRed?.id, 'g1');
      expect(snap.gkWhite?.id, 'g2');
      expect(snap.teamRed.map((p) => p.id), ['g1', 'p1', 'c1']);
      expect(snap.teamWhite.map((p) => p.id), ['p2']);
      // g2 é goleiro em campo (gk_white), então NÃO entra na fila!
      // d1 desistiu, então NÃO entra na fila!
      expect(snap.normalQueue.map((p) => p.id), ['q1', 'q2']);
      expect(snap.coringaQueue.map((p) => p.id), ['c2']);
      expect(snap.restingCoringas.map((p) => p.id), ['c3']);
      // id_fantasma não está em arrivals, então é ignorado.
      expect(snap.coringaIds, {'c1', 'c2', 'c3'});
    });

    test('TokenLiveQueueService chama apenas get_group_live e trata session null',
        () async {
      String? calledToken;
      final svc = TokenLiveQueueService(
        token: 'tok-123',
        rpcCaller: (t) async {
          calledToken = t;
          return {'session': null};
        },
      );
      final res = await svc.fetchLiveQueue('g1');
      expect(calledToken, 'tok-123');
      expect(res, isNull);
    });
  });

  group('UI — Histórico com coringa, LiveQueueScreen e botão na SessionsScreen',
      () {
    testWidgets('HistoryMatchCard exibe selo Coringa vindo de MatchModel.extras',
        (tester) async {
      final players = {
        'p1': PlayerModel(id: 'p1', name: 'Carlos'),
        'c1': PlayerModel(id: 'c1', name: 'Enzo'),
      };
      final matchModel = MatchModel(
        id: 'm1',
        sessionId: 's1',
        teamAScore: 2,
        teamBScore: 1,
        lineups: [
          MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'c1', team: 'red'),
        ],
        extras: {
          'v': 1,
          'subs': const [],
          'coringas': ['c1'],
        },
      );
      final view = HistoryViewBuilder.build([matchModel], players).first;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            const AppThemeSelection(
              style: AppStyle.sumula,
              color: AppThemeColor.azul,
              mode: ThemeMode.dark,
            ),
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: HistoryMatchCard(match: view, playersById: players),
            ),
          ),
        ),
      );
      // Expande o card para ver as escalações
      await tester.tap(find.text('JOGO 1'));
      await tester.pumpAndSettle();

      expect(find.text('Enzo'), findsOneWidget);
      expect(find.text('Coringa'), findsOneWidget);
    });

    testWidgets('SessionsScreen mostra botão Fila de agora só quando serviço existe',
        (tester) async {
      final fakeLive = _FakeLiveQueueService(snapshot: null);
      setupTestAppServices(
        features: const AppFeatures.personal(),
        liveQueue: fakeLive,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            const AppThemeSelection(
              style: AppStyle.estadio,
              color: AppThemeColor.verde,
              mode: ThemeMode.light,
            ),
          ),
          home: const SessionsScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fila de agora'), findsOneWidget);

      // No Peladex (liveQueue == null), o botão não aparece
      setupTestAppServices(
        features: const AppFeatures.public(),
        liveQueue: null,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            const AppThemeSelection(
              style: AppStyle.suave,
              color: AppThemeColor.azul,
              mode: ThemeMode.dark,
            ),
          ),
          home: const SessionsScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fila de agora'), findsNothing);
    });

    testWidgets('LiveQueueScreen renderiza nos 4 estilos (claro e escuro) e trata erro amigável',
        (tester) async {
      final snap = LiveQueueSnapshot.fromRaw(
        sessionId: 's1',
        sessionTitle: 'Pelada do INF',
        updatedAt: DateTime(2026, 12, 31, 20, 15),
        arrivals: const [
          LiveQueuePlayer(id: 'p1', name: 'Ana', arrivalOrder: 1, team: 'red', isGoalkeeper: true),
          LiveQueuePlayer(id: 'p2', name: 'Beto', arrivalOrder: 2, team: 'white'),
          LiveQueuePlayer(id: 'p3', name: 'Caio', arrivalOrder: 3),
          LiveQueuePlayer(id: 'c1', name: 'Davi', arrivalOrder: 4),
          LiveQueuePlayer(id: 'c2', name: 'Eva', arrivalOrder: 5),
        ],
        liveExtras: const LiveSessionExtras(
          coringaEnabled: true,
          maxPerTeam: 1,
          coringas: ['c1', 'c2'],
          resting: ['c2'],
          gkRed: 'p1',
        ),
      );

      setupTestAppServices(
        features: const AppFeatures.personal(),
        liveQueue: _FakeLiveQueueService(snapshot: snap),
      );

      for (final style in AppStyle.values) {
        for (final mode in const [ThemeMode.dark, ThemeMode.light]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.build(
                AppThemeSelection(
                  style: style,
                  color: AppThemeColor.azul,
                  mode: mode,
                ),
              ),
              home: const LiveQueueScreen(groupId: 'g1'),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Pelada do INF'), findsOneWidget);
          expect(find.text('Caio'), findsOneWidget);
          expect(find.text('Davi'), findsOneWidget);
          expect(find.text('Eva'), findsOneWidget);
        }
      }

      // Erro de rede -> mensagem amigável, sem stack trace/exceção crua
      setupTestAppServices(
        features: const AppFeatures.personal(),
        liveQueue: _FakeLiveQueueService(error: Exception('SocketException')),
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            const AppThemeSelection(
              style: AppStyle.varzea,
              color: AppThemeColor.vermelho,
              mode: ThemeMode.dark,
            ),
          ),
          home: const LiveQueueScreen(key: ValueKey('err'), groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Não foi possível carregar a fila agora'),
        findsOneWidget,
      );
    });
  });
}
