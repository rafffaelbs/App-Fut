import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/year_retrospective_screen.dart';
import 'package:app_do_fut/services/web_token_return_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';

import '../helpers/test_app_services.dart';

class _FakePlayerAccounts implements PlayerAccountRepository {
  final List<PlayerModel> myPlayers;
  _FakePlayerAccounts(this.myPlayers);

  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => myPlayers;

  @override
  Future<List<PlayerModel>> getMyPlayers() async => myPlayers;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final players = [
    PlayerModel(id: 'p1', name: 'Carlos Silva'),
    PlayerModel(id: 'p2', name: 'Mateus Costa'),
  ];

  final sessions = [
    SessionModel(
      id: 's1',
      groupId: 'grp-1',
      title: 'Pelada #1',
      sessionDate: DateTime(2026, 6, 15),
      playerCount: 5,
    ),
  ];

  final matches = [
    MatchModel(
      id: 'm1',
      sessionId: 's1',
      teamAScore: 2,
      teamBScore: 1,
      lineups: [
        MatchLineupModel(
          id: 1,
          matchId: 'm1',
          playerId: 'p1',
          team: 'A',
          isGoalkeeper: false,
        ),
        MatchLineupModel(
          id: 2,
          matchId: 'm1',
          playerId: 'p2',
          team: 'B',
          isGoalkeeper: false,
        ),
      ],
      events: [
        MatchEventModel(
          id: 1,
          matchId: 'm1',
          eventType: 'goal',
          playerId: 'p1',
          team: 'A',
        ),
      ],
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({
      kRetrospectiveTutorialSeenKey: true,
    });
    WebTokenReturnStore.activeToken = null;
  });

  Widget wrap(Widget home) => MaterialApp(
        theme: AppTheme.darkTheme,
        home: home,
      );

  group('Onda 4 — Site: retorno OAuth, botão Entrar e Retrospectiva Opção A', () {
    test('WebTokenReturnStore salva, consome e monta URL com #/g/<token>', () async {
      await WebTokenReturnStore.saveForOAuthReturn('tok-abc-123');
      expect(await WebTokenReturnStore.consumeAfterOAuthReturn(), 'tok-abc-123');
      // Segunda leitura já vem vazia (consumido)
      expect(await WebTokenReturnStore.consumeAfterOAuthReturn(), isNull);

      final url = WebTokenReturnStore.buildOAuthRedirectUrl(
        baseUri: Uri.parse('https://app-fut-site.pages.dev/fut'),
        token: 'tok-abc-123',
      );
      expect(url, 'https://app-fut-site.pages.dev/#/g/tok-abc-123');
    });

    testWidgets(
      'Site (webReadonly): visitante vê botão Entrar no topo; logado vê conta sem engrenagem',
      (tester) async {
        // Visitante
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: null, userEmail: null),
        );
        await tester.pumpWidget(
          wrap(
            const GroupDashboardScreen(
              key: ValueKey('site-visitor'),
              groupId: 'grp-1',
              groupName: 'Pelada de Quinta',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('web_header_login_button')), findsOneWidget);
        expect(find.byIcon(Icons.settings), findsNothing);

        // Logado
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: 'u-1', userEmail: 'carlos@exemplo.com'),
          permissions: StubPermissionService(adminResult: true),
        );
        await tester.pumpWidget(
          wrap(
            const GroupDashboardScreen(
              key: ValueKey('site-logged'),
              groupId: 'grp-1',
              groupName: 'Pelada de Quinta',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('web_header_account_button')), findsOneWidget);
        // Mesmo admin logado no site NÃO vê engrenagem (isReadOnly == true)
        expect(find.byIcon(Icons.settings), findsNothing);
      },
    );

    testWidgets(
      'Retrospectiva no site (Opção A): visitante vê só Grupo + convite Entre para ver a sua',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: null, userEmail: null),
          permissions: StubPermissionService(adminResult: false),
        );

        await tester.pumpWidget(
          wrap(
            YearRetrospectiveScreen(
              groupId: 'grp-1',
              initialGroupName: 'Pelada de Quinta',
              initialYear: 2026,
              initialMatches: matches,
              initialPlayers: players,
              initialSessions: sessions,
              showTutorialOnFirstOpen: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_scope_segmented')), findsNothing);
        expect(
          find.byKey(const Key('retrospective_web_login_cta')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'Retrospectiva no site (Opção A): logado não-membro vê só Grupo (igual visitante)',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: 'u-stranger', userEmail: 'outro@ex.com'),
          permissions: StubPermissionService(adminResult: false),
          playerAccounts: _FakePlayerAccounts(const []),
        );

        await tester.pumpWidget(
          wrap(
            YearRetrospectiveScreen(
              groupId: 'grp-1',
              initialGroupName: 'Pelada de Quinta',
              initialYear: 2026,
              initialMatches: matches,
              initialPlayers: players,
              initialSessions: sessions,
              showTutorialOnFirstOpen: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_scope_segmented')), findsNothing);
      },
    );

    testWidgets(
      'Retrospectiva no site (Opção A): logado membro vê Grupo e sua própria aba Jogador (sem escolher outro)',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: 'u-1', userEmail: 'carlos@ex.com'),
          permissions: StubPermissionService(adminResult: false),
          playerAccounts: _FakePlayerAccounts([players.first]),
        );

        await tester.pumpWidget(
          wrap(
            YearRetrospectiveScreen(
              groupId: 'grp-1',
              initialGroupName: 'Pelada de Quinta',
              initialYear: 2026,
              initialMatches: matches,
              initialPlayers: players,
              initialSessions: sessions,
              showTutorialOnFirstOpen: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_scope_segmented')), findsOneWidget);
        await tester.tap(find.text('Jogador'));
        await tester.pumpAndSettle();

        // Membro comum vê apenas o próprio jogador, sem seletor de outros jogadores
        expect(find.byKey(const Key('retro_player_dropdown')), findsNothing);
      },
    );

    testWidgets(
      'Retrospectiva no site (Opção A): logado admin vê Grupo e pode escolher qualquer jogador',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          auth: StubAuthService(userId: 'u-admin', userEmail: 'admin@ex.com'),
          permissions: StubPermissionService(adminResult: true),
          playerAccounts: _FakePlayerAccounts([players.first]),
        );

        await tester.pumpWidget(
          wrap(
            YearRetrospectiveScreen(
              groupId: 'grp-1',
              initialGroupName: 'Pelada de Quinta',
              initialYear: 2026,
              initialMatches: matches,
              initialPlayers: players,
              initialSessions: sessions,
              showTutorialOnFirstOpen: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('retro_scope_segmented')), findsOneWidget);
        await tester.tap(find.text('Jogador'));
        await tester.pumpAndSettle();

        // Admin no site vê o seletor de nomes para escolher qualquer jogador
        expect(find.text('Carlos Silva'), findsAtLeastNWidgets(1));
        expect(find.text('Mateus Costa'), findsAtLeastNWidgets(1));
      },
    );
  });
}
