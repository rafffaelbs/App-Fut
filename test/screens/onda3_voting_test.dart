import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/voting_repository.dart';
import 'package:app_do_fut/models/season_model.dart';
import 'package:app_do_fut/models/voting_models.dart';
import 'package:app_do_fut/screens/manage_voting_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/screens/vote_screen.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/utils/votes_csv_exporter.dart';
import 'package:app_do_fut/widgets/shared/vote_entry_card.dart';

import '../helpers/test_app_services.dart';

class _FakeVotingRepository implements VotingRepository {
  VoteState state;
  bool failCast = false;
  final List<Map<String, dynamic>> castCalls = [];
  final List<String> removeCalls = [];
  final List<Map<String, dynamic>> createCalls = [];
  final List<String> closeCalls = [];
  List<ExportedVoteRow> exportedRows;

  _FakeVotingRepository({
    required this.state,
    this.exportedRows = const [],
  });

  @override
  Future<VoteState> getVoteState(String groupId) async => state;

  @override
  Future<void> castVote({
    required String periodId,
    required String targetPlayerId,
    required int pac,
    required int sho,
    required int pas,
    required int dri,
    required int def,
    required int phy,
    String obs = '',
  }) async {
    if (failCast) throw Exception('offline');
    castCalls.add({
      'periodId': periodId,
      'target': targetPlayerId,
      'pac': pac,
      'sho': sho,
      'pas': pas,
      'dri': dri,
      'def': def,
      'phy': phy,
      'obs': obs,
    });
  }

  @override
  Future<void> removeVote({
    required String periodId,
    required String targetPlayerId,
  }) async {
    removeCalls.add(targetPlayerId);
  }

  @override
  Future<String> createVotePeriod({
    required String groupId,
    required String title,
    required List<String> seasonIds,
    String? baseSeasonId,
    int minGames = 20,
    int days = 7,
  }) async {
    createCalls.add({
      'groupId': groupId,
      'title': title,
      'seasonIds': seasonIds,
      'baseSeasonId': baseSeasonId,
      'minGames': minGames,
      'days': days,
    });
    return 'period-new';
  }

  @override
  Future<void> closeVotePeriod(String periodId) async {
    closeCalls.add(periodId);
  }

  @override
  Future<List<ExportedVoteRow>> exportVotes(String periodId) async =>
      exportedRows;
}

class _FakeSeasonsRepo extends StubSeasonsRepository {
  final List<SeasonModel> items;
  _FakeSeasonsRepo(this.items);

  @override
  Future<List<SeasonModel>> getSeasons(String groupId) async => items;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Widget wrap(Widget home) => MaterialApp(
        theme: AppTheme.darkTheme,
        home: home,
      );

  group('Onda 3 — Exportador CSV de votos', () {
    test(
      'gera UTF-8 com BOM, cabeçalho exato, aspas, desambiguação de nomes repetidos e proteção contra fórmula',
      () {
        const rows = [
          ExportedVoteRow(
            votanteId: 'aaaa1111-0000-0000-0000-000000000001',
            votante: 'João Silva',
            jogadorId: 'p-1',
            jogador: 'Carlos',
            pac: 80,
            sho: 75,
            pas: 78,
            dri: 82,
            def: 65,
            phy: 70,
            obs: '=SUM(A1:A2)',
          ),
          ExportedVoteRow(
            votanteId: 'bbbb2222-0000-0000-0000-000000000002',
            votante: 'João Silva',
            jogadorId: 'p-2',
            jogador: 'Mateus',
            pac: 70,
            sho: 72,
            pas: 74,
            dri: 76,
            def: 78,
            phy: 80,
            obs: '+cmd',
          ),
          ExportedVoteRow(
            votanteId: 'cccc3333-0000-0000-0000-000000000003',
            votante: 'Ana Paula',
            jogadorId: 'p-1',
            jogador: 'Carlos',
            pac: 85,
            sho: 80,
            pas: 79,
            dri: 84,
            def: 60,
            phy: 71,
            obs: '@teste "bom"',
          ),
        ];

        final files = VotesCsvExporter.buildFilesByVoter(rows);
        expect(files.length, 3);
        expect(files.containsKey('votos_ana_paula.csv'), isTrue);
        expect(files.containsKey('votos_joao_silva_aaaa1111.csv'), isTrue);
        expect(files.containsKey('votos_joao_silva_bbbb2222.csv'), isTrue);

        final joao1 = files['votos_joao_silva_aaaa1111.csv']!;
        expect(joao1.startsWith(VotesCsvExporter.utf8Bom), isTrue);
        final lines1 = joao1.substring(1).trim().split('\n');
        expect(
          lines1.first,
          'votante_id,votante,jogador_id,jogador,pac,sho,pas,dri,def,phy,obs',
        );
        expect(lines1[1], contains('"\'=SUM(A1:A2)"'));

        final ana = files['votos_ana_paula.csv']!;
        expect(ana, contains('"\'@teste ""bom"""'));

        expect(VotesCsvExporter.sanitizeFormula('-10'), "'-10");
        expect(VotesCsvExporter.sanitizeFormula('normal'), 'normal');
      },
    );
  });

  group('Onda 3 — Telas de Votação', () {
    final openPeriod = VotePeriod(
      id: 'per-1',
      title: 'Votação 2027.1',
      opensAt: DateTime(2027, 1, 1),
      closesAt: DateTime(2027, 1, 8),
      open: true,
    );

    final closedPeriod = VotePeriod(
      id: 'per-1',
      title: 'Votação 2027.1',
      opensAt: DateTime(2027, 1, 1),
      closesAt: DateTime(2027, 1, 2),
      open: false,
    );

    testWidgets(
      'VoteEntryCard aparece só quando período aberto + canVote, e abre VoteScreen',
      (tester) async {
        final voting = _FakeVotingRepository(
          state: VoteState(
            isManager: false,
            playerId: 'me',
            period: openPeriod,
            canVote: true,
            targets: const [
              VoteTarget(id: 'p1', name: 'Carlos'),
              VoteTarget(id: 'p2', name: 'Mateus'),
            ],
            myVotes: const [],
          ),
        );
        setupTestAppServices(
          features: const AppFeatures.personal(),
          voting: voting,
        );

        await tester.pumpWidget(
          wrap(const Scaffold(body: VoteEntryCard(groupId: 'grp-1'))),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('vote_entry_card')), findsOneWidget);
        expect(find.text('Votação 2027.1'), findsOneWidget);

        await tester.tap(find.byKey(const Key('vote_entry_card')));
        await tester.pumpAndSettle();
        expect(find.byType(VoteScreen), findsOneWidget);

        // Sem permissão de votar -> escondido
        voting.state = VoteState(
          isManager: false,
          period: openPeriod,
          canVote: false,
        );
        await tester.pumpWidget(
          wrap(const Scaffold(body: VoteEntryCard(groupId: 'grp-2'))),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('vote_entry_card')), findsNothing);
      },
    );

    testWidgets(
      'VoteScreen: salvar, pular, validar 6 notas e manter digitado quando offline',
      (tester) async {
        final voting = _FakeVotingRepository(
          state: VoteState(
            isManager: false,
            playerId: 'me',
            period: openPeriod,
            canVote: true,
            targets: const [
              VoteTarget(id: 'p1', name: 'Carlos'),
              VoteTarget(id: 'p2', name: 'Mateus'),
            ],
            myVotes: const [],
          ),
        );
        setupTestAppServices(
          features: const AppFeatures.personal(),
          voting: voting,
        );

        await tester.pumpWidget(wrap(const VoteScreen(groupId: 'grp-1')));
        await tester.pumpAndSettle();

        expect(find.text('Carlos'), findsOneWidget);
        expect(find.text('0 de 2'), findsOneWidget);

        // Pular vai para o próximo jogador
        await tester.ensureVisible(find.byKey(const Key('vote_skip_button')));
        await tester.tap(find.byKey(const Key('vote_skip_button')));
        await tester.pumpAndSettle();
        expect(find.text('Mateus'), findsOneWidget);

        // Tentar salvar sem as 6 notas não chama castVote
        await tester.ensureVisible(find.byKey(const Key('vote_save_button')));
        await tester.tap(find.byKey(const Key('vote_save_button')));
        await tester.pumpAndSettle();
        expect(voting.castCalls, isEmpty);

        // Preenche as 6 notas e observação
        await tester.enterText(find.byKey(const Key('vote_field_pac')), '80');
        await tester.enterText(find.byKey(const Key('vote_field_sho')), '75');
        await tester.enterText(find.byKey(const Key('vote_field_pas')), '78');
        await tester.enterText(find.byKey(const Key('vote_field_dri')), '82');
        await tester.enterText(find.byKey(const Key('vote_field_def')), '65');
        await tester.enterText(find.byKey(const Key('vote_field_phy')), '70');
        await tester.enterText(
          find.byKey(const Key('vote_field_obs')),
          'Bom chute',
        );

        // Simula falha de internet: não apaga o que foi digitado
        voting.failCast = true;
        await tester.ensureVisible(find.byKey(const Key('vote_save_button')));
        await tester.tap(find.byKey(const Key('vote_save_button')));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('vote_field_pac')))
              .controller
              ?.text,
          '80',
        );
        expect(
          tester
              .widget<TextField>(find.byKey(const Key('vote_field_obs')))
              .controller
              ?.text,
          'Bom chute',
        );

        // Agora salva online e avança para Carlos
        voting.failCast = false;
        await tester.tap(find.byKey(const Key('vote_save_button')));
        await tester.pumpAndSettle();
        expect(voting.castCalls.length, 1);
        expect(voting.castCalls.first['target'], 'p2');
        expect(find.text('1 de 2'), findsOneWidget);
        expect(find.text('Carlos'), findsOneWidget);
      },
    );

    testWidgets(
      'SettingsScreen mostra Gerenciar votação apenas para isManager e ManageVotingScreen exporta CSV',
      (tester) async {
        Map<String, String>? sharedFiles;
        final voting = _FakeVotingRepository(
          state: VoteState(
            isManager: false,
            period: closedPeriod,
            progress: const [VoterProgress(name: 'Ana', count: 2)],
          ),
          exportedRows: const [
            ExportedVoteRow(
              votanteId: 'v-1',
              votante: 'Ana',
              jogadorId: 'p-1',
              jogador: 'Carlos',
              pac: 80,
              sho: 75,
              pas: 78,
              dri: 82,
              def: 65,
              phy: 70,
              obs: 'ok',
            ),
          ],
        );

        setupTestAppServices(
          features: const AppFeatures.personal(),
          permissions: StubPermissionService(adminResult: true),
          voting: voting,
          seasons: _FakeSeasonsRepo([
            SeasonModel(
              id: 's-1',
              groupId: 'grp-1',
              name: 'Verão 2027',
              startDate: DateTime(2027, 1, 1),
              endDate: DateTime(2027, 3, 1),
              isActive: true,
            ),
          ]),
        );

        // Sem isManager: não vê Gerenciar votação
        await tester.pumpWidget(
          wrap(
            const SettingsScreen(
              key: ValueKey('non-manager'),
              groupId: 'grp-1',
              isAdmin: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Gerenciar votação'), findsNothing);

        // Com isManager: vê Gerenciar votação
        voting.state = VoteState(
          isManager: true,
          period: closedPeriod,
          progress: const [VoterProgress(name: 'Ana', count: 2)],
        );
        await tester.pumpWidget(
          wrap(
            const SettingsScreen(
              key: ValueKey('manager'),
              groupId: 'grp-1',
              isAdmin: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text('Gerenciar votação'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Gerenciar votação'), findsOneWidget);

        // Na ManageVotingScreen com período fechado, Baixar votos gera CSV
        await tester.pumpWidget(
          wrap(
            ManageVotingScreen(
              groupId: 'grp-1',
              onShareFiles: (files, {subject}) async {
                sharedFiles = files;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Baixar votos (.csv)'), findsOneWidget);
        await tester.tap(find.byKey(const Key('manage_voting_export_button')));
        await tester.pumpAndSettle();

        expect(sharedFiles, isNotNull);
        expect(sharedFiles!.keys, ['votos_ana.csv']);
      },
    );
  });
}
