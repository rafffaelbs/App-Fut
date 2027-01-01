import 'dart:typed_data';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:app_do_fut/screens/year_retrospective_screen.dart';
import 'package:app_do_fut/widgets/shared/player_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _RetroMatchesRepository extends StubMatchesRepository {
  final List<MatchModel> _matches;
  _RetroMatchesRepository(this._matches);

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async => _matches;

  @override
  Future<List<MatchModel>> getCachedMatchesByGroup(String groupId) async =>
      _matches;
}

class _RetroSessionsRepository extends StubSessionsRepository {
  final List<SessionModel> _sessions;
  _RetroSessionsRepository(this._sessions);

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async =>
      _sessions;

  @override
  Future<List<SessionModel>> getCachedSessionsByGroup(String groupId) async =>
      _sessions;
}

class _FakePlayerAccounts implements PlayerAccountRepository {
  final List<PlayerModel> myPlayers;
  final bool shouldThrow;

  _FakePlayerAccounts({this.myPlayers = const [], this.shouldThrow = false});

  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => const [];

  @override
  Future<List<PlayerModel>> getMyPlayers() async {
    if (shouldThrow) throw Exception('offline');
    return myPlayers;
  }
}

void main() {
  final ana = PlayerModel(id: 'p1', name: 'Ana');
  final beto = PlayerModel(id: 'p2', name: 'Beto');
  final caio = PlayerModel(id: 'p3', name: 'Caio');
  final players = [ana, beto, caio];

  final sessions = [
    SessionModel(
      id: 's26',
      groupId: 'g1',
      title: 'Pelada de 2026',
      sessionDate: DateTime(2026, 6, 15),
    ),
    SessionModel(
      id: 's27',
      groupId: 'g1',
      title: 'Pelada de 2027',
      sessionDate: DateTime(2027, 1, 2),
    ),
  ];

  final matches = [
    MatchModel(
      id: 'm26',
      sessionId: 's26',
      startTime: DateTime(2026, 6, 15, 20, 0),
      teamAScore: 3,
      teamBScore: 0,
      lineups: [
        MatchLineupModel(
          matchId: 'm26',
          playerId: 'p1',
          team: 'red',
          isGoalkeeper: true,
          player: ana,
        ),
        MatchLineupModel(matchId: 'm26', playerId: 'p2', team: 'red', player: beto),
        MatchLineupModel(matchId: 'm26', playerId: 'p3', team: 'white', player: caio),
      ],
      events: const [
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p2',
          assistPlayerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
      ],
    ),
    MatchModel(
      id: 'm27',
      sessionId: 's27',
      startTime: DateTime(2027, 1, 2, 20, 0),
      teamAScore: 2,
      teamBScore: 0,
      lineups: [
        MatchLineupModel(matchId: 'm27', playerId: 'p3', team: 'red', player: caio),
        MatchLineupModel(matchId: 'm27', playerId: 'p1', team: 'white', player: ana),
      ],
      events: const [
        MatchEventModel(
          matchId: 'm27',
          playerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm27',
          playerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
      ],
    ),
  ];

  void configureServices({
    AppFeatures features = const AppFeatures.personal(),
    bool isAdmin = true,
    List<PlayerModel> myPlayers = const [],
    bool playerAccountsThrow = false,
    bool tutorialSeen = true,
    List<PlayerModel>? overridePlayers,
  }) {
    SharedPreferences.setMockInitialValues({
      if (tutorialSeen) kRetrospectiveTutorialSeenKey: true,
    });
    setupTestAppServices(
      features: features,
      permissions: StubPermissionService(adminResult: isAdmin),
      playerAccounts: _FakePlayerAccounts(
        myPlayers: myPlayers,
        shouldThrow: playerAccountsThrow,
      ),
      players: StubPlayersRepository(players: overridePlayers ?? players),
      matches: _RetroMatchesRepository(matches),
      sessions: _RetroSessionsRepository(sessions),
    );
  }

  setUp(() {
    configureServices();
  });

  testWidgets(
    'SeasonStatsScreen -> abre Retrospectiva -> escolhe ano 2026 -> ve Top 3 com PlayerImage',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const SeasonStatsScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();

      final openBtn = find.byKey(const Key('open_retrospective_button'));
      expect(openBtn, findsOneWidget);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.text('Compartilhar'), findsOneWidget);

      await tester.tap(find.byKey(const Key('retro_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026').last);
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2026'), findsOneWidget);
      expect(find.text('Temporada 2026'), findsOneWidget);

      await tester.drag(
        find.byKey(const Key('retro_story_pageview')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Top 3 do Ano'), findsOneWidget);
      expect(find.text('ARTILHARIA (GOLS)'), findsOneWidget);
      expect(find.text('ASSISTÊNCIAS'), findsOneWidget);
      expect(find.text('PARTICIPAÇÕES (G+A)'), findsOneWidget);
      expect(find.byType(PlayerImage), findsWidgets);
    },
  );

  testWidgets(
    'PlayerDetailScreen (admin pessoal) -> abre Retrospectiva focada no jogador com goleiro e ranking',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Ana',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openBtn =
          find.byKey(const Key('open_player_retrospective_button'));
      expect(openBtn, findsOneWidget);
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.text('Compartilhar'), findsOneWidget);
      expect(find.byKey(const Key('retro_player_dropdown')), findsOneWidget);

      await tester.tap(find.byKey(const Key('retro_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026').last);
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsWidgets);
      expect(find.text('NOTA MÉDIA'), findsOneWidget);
      expect(find.text('JOGOS NO GOL'), findsOneWidget);
      expect(find.text('SEM SOFRER GOL'), findsOneWidget);
      expect(find.text('CLEAN SHEETS'), findsNothing);
    },
  );

  group('Ano padrao (clock)', () {
    testWidgets('em janeiro abre o ano anterior', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
            clock: () => DateTime(2027, 1, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2026'), findsOneWidget);
    });

    testWidgets('em outros meses abre o ano atual', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
            clock: () => DateTime(2027, 6, 15),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2027'), findsOneWidget);
    });

    testWidgets('sem partidas no ano padrao cai no ano mais recente',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
            clock: () => DateTime(2028, 5, 10),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2027'), findsOneWidget);
    });
  });

  group('Permissoes YearRetrospectiveScreen', () {
    testWidgets('membro comum com vinculo ve grupo e so o proprio jogador sem dropdown',
        (tester) async {
      configureServices(isAdmin: false, myPlayers: [ana]);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_scope_segmented')), findsOneWidget);
      await tester.tap(find.text('Jogador'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_player_dropdown')), findsNothing);
      expect(find.text('Ana'), findsOneWidget);
    });

    testWidgets('membro comum sem vinculo ve so o grupo', (tester) async {
      configureServices(isAdmin: false, myPlayers: const []);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_scope_segmented')), findsNothing);
      expect(find.byKey(const Key('retro_player_dropdown')), findsNothing);
    });

    testWidgets('membro comum offline/erro em getMyPlayers ve so o grupo',
        (tester) async {
      configureServices(isAdmin: false, playerAccountsThrow: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_scope_segmented')), findsNothing);
      expect(find.byKey(const Key('retro_player_dropdown')), findsNothing);
    });

    testWidgets(
      'site readonly libera aba Grupo e Jogador com "Escolha seu nome" e busca sem acento',
      (tester) async {
        final joao = PlayerModel(id: 'p4', name: 'João Pedro');
        configureServices(
          features: const AppFeatures.webReadonly(),
          isAdmin: true,
          overridePlayers: [...players, joao],
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: YearRetrospectiveScreen(
              groupId: 'g1',
              initialYear: 2026,
              initialMatches: matches,
              initialPlayers: [...players, joao],
              initialSessions: sessions,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_scope_segmented')), findsOneWidget);
        expect(find.byKey(const Key('retro_appbar_share_button')), findsOneWidget);

        await tester.tap(find.text('Jogador'));
        await tester.pumpAndSettle();

        expect(find.text('Escolha seu nome'), findsOneWidget);
        expect(find.byKey(const Key('retro_player_dropdown')), findsNothing);
        expect(find.byKey(const Key('retro_player_search_field')), findsOneWidget);

        // Busca ignorando acentos e maiúsculas
        await tester.enterText(
          find.byKey(const Key('retro_player_search_field')),
          'joao',
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_pick_player_p4')), findsOneWidget);
        expect(find.byKey(const Key('retro_pick_player_p1')), findsNothing);

        // Limpa busca e escolhe Ana
        await tester.enterText(
          find.byKey(const Key('retro_player_search_field')),
          'ANA',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('retro_pick_player_p1')));
        await tester.pumpAndSettle();

        expect(find.text('Escolha seu nome'), findsNothing);
        expect(find.text('Ana'), findsWidgets);
        expect(find.byKey(const Key('retro_change_player_button')), findsOneWidget);
        expect(find.byKey(const Key('retro_appbar_share_button')), findsOneWidget);

        // Trocar volta para o seletor
        await tester.tap(find.byKey(const Key('retro_change_player_button')));
        await tester.pumpAndSettle();
        expect(find.text('Escolha seu nome'), findsOneWidget);
      },
    );

    testWidgets('Peladex ve grupo e dropdown de qualquer jogador',
        (tester) async {
      configureServices(features: const AppFeatures.public(), isAdmin: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_scope_segmented')), findsOneWidget);
      await tester.tap(find.text('Jogador'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('retro_player_dropdown')), findsOneWidget);
    });
  });

  group('Permissoes botao Retrospectiva em PlayerDetailScreen', () {
    testWidgets('membro comum no proprio perfil ve o botao', (tester) async {
      configureServices(isAdmin: false, myPlayers: [ana]);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Ana',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('open_player_retrospective_button')),
        findsOneWidget,
      );
    });

    testWidgets('membro comum no perfil de outro jogador NAO ve o botao',
        (tester) async {
      configureServices(isAdmin: false, myPlayers: [ana]);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p2',
            initialPlayerName: 'Beto',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('open_player_retrospective_button')),
        findsNothing,
      );
    });

    testWidgets('membro comum sem vinculo/offline NAO ve o botao',
        (tester) async {
      configureServices(isAdmin: false, playerAccountsThrow: true);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Ana',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('open_player_retrospective_button')),
        findsNothing,
      );
    });

    testWidgets('site readonly VE o botao', (tester) async {
      configureServices(
        features: const AppFeatures.webReadonly(),
        isAdmin: false,
      );
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Ana',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('open_player_retrospective_button')),
        findsOneWidget,
      );
    });

    testWidgets('Peladex sempre ve o botao', (tester) async {
      configureServices(features: const AppFeatures.public(), isAdmin: false);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p2',
            initialPlayerName: 'Beto',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('open_player_retrospective_button')),
        findsOneWidget,
      );
    });
  });

  group('Compartilhar (Este slide e Retrospectiva completa)', () {
    testWidgets('Este slide gera 1 imagem sem botoes ou seletores',
        (tester) async {
      final capturedWidgets = <Widget>[];
      List<Uint8List>? sharedImages;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
            onCaptureSlide: (widget, _) async {
              capturedWidgets.add(widget);
              return Uint8List.fromList([1, 2, 3]);
            },
            onShareImages: (images, {required filePrefix, required text}) async {
              sharedImages = images;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('retro_share_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('retro_share_current_option')), findsOneWidget);
      expect(find.byKey(const Key('retro_share_all_option')), findsOneWidget);

      await tester.tap(find.byKey(const Key('retro_share_current_option')));
      await tester.pumpAndSettle();

      expect(capturedWidgets.length, 1);
      expect(sharedImages?.length, 1);

      // Renderiza o widget exportado e garante que nao tem botoes nem dropdowns
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(child: capturedWidgets.first),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(RetrospectiveExportCard), findsOneWidget);
      expect(find.byType(ElevatedButton), findsNothing);
      expect(find.byType(IconButton), findsNothing);
      expect(find.byType(DropdownButton<int>), findsNothing);
      expect(find.byType(SegmentedButton<RetrospectiveScope>), findsNothing);
    });

    testWidgets('Retrospectiva completa gera todos os slides de uma vez',
        (tester) async {
      final capturedWidgets = <Widget>[];
      List<Uint8List>? sharedImages;

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
            onCaptureSlide: (widget, _) async {
              capturedWidgets.add(widget);
              return Uint8List.fromList([1, 2, 3]);
            },
            onShareImages: (images, {required filePrefix, required text}) async {
              sharedImages = images;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('retro_share_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('retro_share_all_option')));
      await tester.pumpAndSettle();

      expect(capturedWidgets.length, greaterThanOrEqualTo(3));
      expect(sharedImages?.length, capturedWidgets.length);
    });
  });

  group('Tutorial Como funciona', () {
    testWidgets('abre na 1a vez, nao reabre na 2a e reabre pelo botao ?',
        (tester) async {
      configureServices(
        features: const AppFeatures.personal(),
        isAdmin: true,
        tutorialSeen: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Abre automaticamente na 1ª visita com texto do app
      expect(find.text('Como funciona'), findsOneWidget);
      expect(find.text('Onde abrir'), findsOneWidget);
      expect(find.text('Pelo link do grupo'), findsNothing);

      await tester.tap(find.byKey(const Key('retro_tutorial_close_button')));
      await tester.pumpAndSettle();
      expect(find.text('Como funciona'), findsNothing);

      // Na 2ª abertura (mesmas prefs), não abre sozinho
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            key: const ValueKey('second_open'),
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Como funciona'), findsNothing);

      // Reabre pelo botão de ajuda (?)
      await tester.tap(find.byKey(const Key('retro_help_button')));
      await tester.pumpAndSettle();
      expect(find.text('Como funciona'), findsOneWidget);
      expect(find.text('Onde abrir'), findsOneWidget);
    });

    testWidgets('exibe texto especifico para o site (isReadOnly)',
        (tester) async {
      configureServices(
        features: const AppFeatures.webReadonly(),
        isAdmin: false,
        tutorialSeen: false,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Como funciona'), findsOneWidget);
      expect(find.text('Pelo link do grupo'), findsOneWidget);
      expect(find.text('Entre para ver a sua'), findsAtLeastNWidgets(1));
      expect(find.text('Compartilhar ou baixar'), findsOneWidget);
      expect(find.text('Onde abrir'), findsNothing);
    });
  });

  testWidgets('omissao de dados vazios: jogador de linha sem gol nao mostra Sem sofrer gol nem Gols',
      (tester) async {
    final zeroGoalMatch = MatchModel(
      id: 'm_zero',
      sessionId: 's_zero',
      startTime: DateTime(2026, 7, 1, 20, 0),
      teamAScore: 0,
      teamBScore: 0,
      lineups: [
        MatchLineupModel(matchId: 'm_zero', playerId: 'p2', team: 'red', player: beto),
        MatchLineupModel(matchId: 'm_zero', playerId: 'p3', team: 'white', player: caio),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: YearRetrospectiveScreen(
          groupId: 'g1',
          initialPlayerId: 'p2',
          initialYear: 2026,
          initialMatches: [zeroGoalMatch],
          initialPlayers: [beto, caio],
          initialSessions: [
            SessionModel(
              id: 's_zero',
              groupId: 'g1',
              title: 'Zero a Zero',
              sessionDate: DateTime(2026, 7, 1),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('JOGOS NO GOL'), findsNothing);
    expect(find.text('SEM SOFRER GOL'), findsNothing);
    expect(find.text('CLEAN SHEETS'), findsNothing);
    expect(find.text('GOLS'), findsNothing);
    expect(find.text('ASSISTÊNCIAS'), findsNothing);
    expect(find.text('Suas Conquistas'), findsNothing);
  });

  group('Resumo final e exportacao 9:16', () {
    testWidgets('ultimo slide do grupo e Resumo de 2026 com todos os campos',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialGroupName: 'Fut da Quarta',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Avança até o último slide pelo botão "Próximo slide"
      final nextBtn = find.widgetWithIcon(IconButton, Icons.chevron_right);
      for (var i = 0; i < 10; i++) {
        final button = tester.widget<IconButton>(nextBtn);
        if (button.onPressed == null) break;
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
      }

      expect(find.text('Resumo de 2026'), findsOneWidget);
      expect(find.text('Fut da Quarta'), findsOneWidget);
      expect(find.text('PELADAS'), findsOneWidget);
      expect(find.text('PARTIDAS'), findsOneWidget);
      expect(find.text('GOLS'), findsOneWidget);
      expect(find.text('MÉDIA/JOGO'), findsOneWidget);
      expect(find.text('3,0/jogo'), findsOneWidget);
      expect(find.text('ARTILHEIRO'), findsOneWidget);
      expect(find.text('LÍDER DE ASSISTÊNCIAS'), findsOneWidget);
      expect(find.text('LÍDER DE G+A'), findsOneWidget);
      expect(find.text('MELHOR DUPLA'), findsOneWidget);
      expect(find.text('MAIOR SEQUÊNCIA'), findsOneWidget);
      expect(find.byType(PlayerImage), findsWidgets);
    });

    testWidgets(
        'ultimo slide do jogador e Resumo de 2026 com foto, stats, ranking, dupla e goleiro',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialPlayerId: 'p1',
            initialYear: 2026,
            initialMatches: matches,
            initialPlayers: players,
            initialSessions: sessions,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final nextBtn = find.widgetWithIcon(IconButton, Icons.chevron_right);
      for (var i = 0; i < 10; i++) {
        final button = tester.widget<IconButton>(nextBtn);
        if (button.onPressed == null) break;
        await tester.tap(nextBtn);
        await tester.pumpAndSettle();
      }

      expect(find.text('Resumo de 2026'), findsOneWidget);
      expect(find.text('Ana'), findsWidgets);
      expect(find.byType(PlayerImage), findsWidgets);
      expect(find.text('JOGOS'), findsOneWidget);
      expect(find.text('V / E / D'), findsOneWidget);
      expect(find.text('1/0/0'), findsOneWidget);
      expect(find.text('GOLS'), findsOneWidget);
      expect(find.text('G+A'), findsOneWidget);
      expect(find.text('NOTA MÉDIA'), findsOneWidget);
      expect(find.text('MELHOR DUPLA'), findsOneWidget);
      expect(find.text('JOGOS NO GOL'), findsOneWidget);
      expect(find.text('SEM SOFRER GOL'), findsOneWidget);
      expect(find.text('CLEAN SHEETS'), findsNothing);
      expect(find.textContaining('Clean sheet'), findsNothing);
    });

    testWidgets(
        'RetrospectiveExportCard com nomes muito compridos renderiza em exatamente 360x640 (1080x1920 em 3x) sem overflow',
        (tester) async {
      final longAna = PlayerModel(
        id: 'p1',
        name: 'Ana Carolina Fernandes de Albuquerque da Silva Santos',
      );
      final longBeto = PlayerModel(
        id: 'p2',
        name: 'Beto Henrique Vasconcelos Oliveira de Souza Junior',
      );
      final longCaio = PlayerModel(
        id: 'p3',
        name: 'Caio Eduardo Mendonca Ribeiro da Costa Pereira',
      );
      final longMatches = [
        MatchModel(
          id: 'm_long',
          sessionId: 's26',
          startTime: DateTime(2026, 6, 15, 20, 0),
          teamAScore: 3,
          teamBScore: 0,
          lineups: [
            MatchLineupModel(
              matchId: 'm_long',
              playerId: 'p1',
              team: 'red',
              isGoalkeeper: true,
              player: longAna,
            ),
            MatchLineupModel(
              matchId: 'm_long',
              playerId: 'p2',
              team: 'red',
              player: longBeto,
            ),
            MatchLineupModel(
              matchId: 'm_long',
              playerId: 'p3',
              team: 'white',
              player: longCaio,
            ),
          ],
          events: const [
            MatchEventModel(
              matchId: 'm_long',
              playerId: 'p1',
              assistPlayerId: 'p2',
              eventType: 'goal',
              team: 'red',
            ),
            MatchEventModel(
              matchId: 'm_long',
              playerId: 'p2',
              assistPlayerId: 'p3',
              eventType: 'goal',
              team: 'red',
            ),
            MatchEventModel(
              matchId: 'm_long',
              playerId: 'p1',
              eventType: 'goal',
              team: 'red',
            ),
          ],
        ),
      ];

      final capturedWidgets = <Widget>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: YearRetrospectiveScreen(
            groupId: 'g1',
            initialGroupName:
                'Grupo Oficial dos Amigos do Futebol de Quarta a Noite',
            initialYear: 2026,
            initialMatches: longMatches,
            initialPlayers: [longAna, longBeto, longCaio],
            initialSessions: sessions,
            onCaptureSlide: (widget, _) async {
              capturedWidgets.add(widget);
              return Uint8List.fromList([1, 2, 3]);
            },
            onShareImages: (images, {required filePrefix, required text}) async {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('retro_share_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('retro_share_all_option')));
      await tester.pumpAndSettle();

      expect(kRetrospectiveExportSize, const Size(360, 640));
      expect(kRetrospectiveExportPixelRatio, 3.0);
      expect(
        Size(
          kRetrospectiveExportSize.width * kRetrospectiveExportPixelRatio,
          kRetrospectiveExportSize.height * kRetrospectiveExportPixelRatio,
        ),
        const Size(1080, 1920),
      );
      expect(capturedWidgets, isNotEmpty);

      for (final card in capturedWidgets) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.dark(),
            home: Scaffold(
              body: Center(
                child: OverflowBox(
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: card,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final size = tester.getSize(find.byType(RetrospectiveExportCard));
        expect(size, const Size(360, 640));
        expect(tester.takeException(), isNull);
      }
    });
  });
}
