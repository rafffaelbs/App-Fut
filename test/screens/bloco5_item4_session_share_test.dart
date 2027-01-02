import 'dart:io';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/shared/player_image.dart';
import 'package:app_do_fut/widgets/shared/session_share_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  late Directory tempDir;
  final shareCalls = <MethodCall>[];

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    shareCalls.clear();
    tempDir = await Directory.systemTemp.createTemp('app_do_fut_share_test_');

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, (call) async {
      shareCalls.add(call);
      return 'dev.fluttercommunity.plus/share/success';
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (call) async {
      if (call.method == 'getTemporaryDirectory') {
        return tempDir.path;
      }
      return tempDir.path;
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(shareChannel, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, null);
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  void setupSampleSession() {
    final players = [
      const PlayerModel(id: 'p1', name: 'Ana'),
      const PlayerModel(id: 'p2', name: 'Beto'),
      const PlayerModel(id: 'p3', name: 'Caio'),
      const PlayerModel(id: 'g1p', name: 'Dani'),
    ];
    final matches = [
      MatchModel(
        id: 'm1',
        sessionId: 's1',
        teamAScore: 2,
        teamBScore: 1,
        startTime: DateTime(2026, 12, 19),
        lineups: const [
          MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'p2', team: 'white'),
          MatchLineupModel(matchId: 'm1', playerId: 'p3', team: 'red'),
          MatchLineupModel(
            matchId: 'm1',
            playerId: 'g1p',
            team: 'red',
            isGoalkeeper: true,
          ),
        ],
        events: const [
          MatchEventModel(
            matchId: 'm1',
            playerId: 'p1',
            assistPlayerId: 'p3',
            eventType: 'goal',
            team: 'red',
          ),
          MatchEventModel(
            matchId: 'm1',
            playerId: 'p1',
            eventType: 'goal',
            team: 'red',
          ),
          MatchEventModel(
            matchId: 'm1',
            playerId: 'p2',
            eventType: 'goal',
            team: 'white',
          ),
        ],
      ),
    ];

    setupTestAppServices(
      players: StubPlayersRepository(players: players),
      matches: StubMatchesRepository(matches: matches),
    );
  }

  testWidgets(
    'RankingScreen -> tocar compartilhar abre sheet com as 4 opções (incluindo Completo)',
    (tester) async {
      setupSampleSession();

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(
            groupId: 'g1',
            tournamentId: 's1',
            sessionTitle: 'Futsal Teste',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final shareBtn = find.byTooltip('Compartilhar ranking');
      expect(shareBtn, findsOneWidget);

      await tester.tap(shareBtn);
      await tester.pumpAndSettle();

      expect(find.text('Completo'), findsOneWidget);
      expect(find.text('Texto para o WhatsApp'), findsOneWidget);
      expect(find.text('Imagem completa'), findsOneWidget);
      expect(find.text('Cartão para stories'), findsOneWidget);
    },
  );

  testWidgets(
    'RankingScreen -> Texto para o WhatsApp usa novo formato sem placares e na ordem correta',
    (tester) async {
      setupSampleSession();

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(
            groupId: 'g1',
            tournamentId: 's1',
            sessionTitle: 'Futsal Teste',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Compartilhar ranking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Texto para o WhatsApp'));
      await tester.pumpAndSettle();

      expect(shareCalls, hasLength(1));
      expect(shareCalls.first.method, 'share');
      final text = (shareCalls.first.arguments as Map)['text'] as String;

      expect(text, contains('Futsal Teste'));
      expect(text, contains('19/12/2026'));
      expect(text, contains('1 partida'));
      expect(text, contains('3 gols'));
      expect(text, isNot(contains('Placares')));
      expect(text, isNot(contains('Vermelho')));

      final idxGa = text.indexOf('*G+A:*');
      final idxGoals = text.indexOf('*Gols:*');
      final idxAssists = text.indexOf('*Assistências:*');
      final idxRatings = text.indexOf('*Notas:*');
      final idxGk = text.indexOf('*Goleiros:*');

      expect(idxGa, greaterThan(-1));
      expect(idxGoals, greaterThan(idxGa));
      expect(idxAssists, greaterThan(idxGoals));
      expect(idxRatings, greaterThan(idxAssists));
      expect(idxGk, greaterThan(idxRatings));
    },
  );

  testWidgets(
    'RankingScreen -> Imagem completa envia o texto do resumo como legenda',
    (tester) async {
      setupSampleSession();

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(
            groupId: 'g1',
            tournamentId: 's1',
            sessionTitle: 'Futsal Teste',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Compartilhar ranking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Imagem completa'));
      for (var i = 0; i < 40 && shareCalls.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pump();

      expect(shareCalls, hasLength(1));
      expect(shareCalls.first.method, 'shareFiles');
      final args = shareCalls.first.arguments as Map;
      final paths = (args['paths'] as List).cast<String>();
      final text = args['text'] as String;

      expect(paths, hasLength(1));
      expect(paths.first, endsWith('ranking_completo_pelada.png'));
      expect(text, contains('Futsal Teste'));
      expect(text, contains('3 gols'));
      expect(text, contains('*G+A:*'));
      expect(text, isNot(contains('Placares')));
    },
  );

  testWidgets(
    'RankingScreen -> Completo envia as 2 imagens juntas com o texto do resumo como legenda',
    (tester) async {
      setupSampleSession();

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(
            groupId: 'g1',
            tournamentId: 's1',
            sessionTitle: 'Futsal Teste',
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Compartilhar ranking'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Completo'));
      for (var i = 0; i < 60 && shareCalls.isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
      }
      await tester.pump();

      expect(shareCalls, hasLength(1));
      expect(shareCalls.first.method, 'shareFiles');
      final args = shareCalls.first.arguments as Map;
      final paths = (args['paths'] as List).cast<String>();
      final text = args['text'] as String;

      expect(paths, hasLength(2));
      expect(paths[0], endsWith('ranking_completo_pelada.png'));
      expect(paths[1], endsWith('stories_pelada.png'));
      expect(text, contains('Futsal Teste'));
      expect(text, contains('3 gols'));
      expect(text, contains('*G+A:*'));
      expect(text, isNot(contains('Placares')));
    },
  );

  testWidgets(
    'SessionFullRankingShareImage renderiza todos os jogadores mesmo em lista grande',
    (tester) async {
      final tokens =
          AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);
      final leaderboard = List.generate(
        18,
        (i) => {
          'name': 'Jogador ${i + 1}',
          'games': 4,
          'wins': 2,
          'draws': 1,
          'losses': 1,
          'goals': 18 - i,
          'assists': i % 4,
          'nota': 9.0 - (i * 0.1),
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: SessionFullRankingShareImage(
              sessionName: 'Pelada Grande',
              sessionDate: DateTime(2026, 12, 19),
              matchCount: 6,
              leaderboard: leaderboard,
              tokens: tokens,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pelada Grande'), findsOneWidget);
      expect(find.text('J'), findsOneWidget);
      expect(find.text('V'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('G'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Nota'), findsOneWidget);

      // Todos os 18 jogadores devem estar presentes na árvore (sem corte).
      for (var i = 1; i <= 18; i++) {
        expect(find.text('Jogador $i'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'SessionStoriesShareCard é vertical 9:16 e exibe PlayerImage, total de gols, pódio e destaques',
    (tester) async {
      final tokens =
          AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);
      final leaderboard = [
        {'name': 'Ana', 'icon': '', 'goals': 5, 'assists': 1, 'nota': 9.2},
        {'name': 'Beto', 'icon': '', 'goals': 2, 'assists': 4, 'nota': 8.6},
        {'name': 'Caio', 'icon': '', 'goals': 1, 'assists': 2, 'nota': 8.0},
        {'name': 'Dani', 'icon': '', 'goals': 0, 'assists': 0, 'nota': 6.5},
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: Center(
              child: SessionStoriesShareCard(
                sessionName: 'Pelada Noturna',
                sessionDate: DateTime(2026, 12, 19),
                matchCount: 7,
                totalGoals: 19,
                leaderboard: leaderboard,
                tokens: tokens,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardSize = tester.getSize(find.byType(SessionStoriesShareCard));
      expect(cardSize.width, 360);
      expect(cardSize.height, 640);
      expect((cardSize.width / cardSize.height), closeTo(9 / 16, 0.001));

      // 3 avatares no pódio + 2 nos destaques (artilheiro e líder de assistências)
      expect(find.byType(PlayerImage), findsNWidgets(5));

      expect(find.text('PÓDIO'), findsOneWidget);
      expect(find.text('1º'), findsOneWidget);
      expect(find.text('2º'), findsOneWidget);
      expect(find.text('3º'), findsOneWidget);
      expect(find.text('Ana'), findsWidgets);
      expect(find.text('Beto'), findsWidgets);
      expect(find.text('Caio'), findsOneWidget);

      expect(find.text('PARTIDAS'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('GOLS'), findsOneWidget);
      expect(find.text('19'), findsOneWidget);

      expect(find.text('Artilheiro'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Líder de assistências'), findsOneWidget);
      expect(find.text('4'), findsOneWidget);
    },
  );

  testWidgets(
    'SessionStoriesShareCard exibe marca correta por flavor',
    (tester) async {
      final tokens =
          AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);
      final cases = <(AppFeatures, String)>[
        (const AppFeatures.personal(), 'PELADEX PRO'),
        (const AppFeatures.public(), 'PELADEX'),
        (const AppFeatures.webReadonly(), 'APP DO FUT'),
      ];

      for (final entry in cases) {
        setupTestAppServices(features: entry.$1);
        await tester.pumpWidget(
          MaterialApp(
            home: SingleChildScrollView(
              child: Center(
                child: SessionStoriesShareCard(
                  sessionName: 'Pelada',
                  sessionDate: DateTime(2026, 12, 19),
                  matchCount: 1,
                  totalGoals: 2,
                  leaderboard: const [],
                  tokens: tokens,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(entry.$2), findsOneWidget);
      }
    },
  );
}
