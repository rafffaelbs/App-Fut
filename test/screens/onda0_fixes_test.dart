import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/prefs/prefs_session_payments_repository.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/models/session_payment_model.dart';
import 'package:app_do_fut/screens/history_screen.dart';
import 'package:app_do_fut/screens/session_payment_screen.dart';
import 'package:app_do_fut/services/admin_action_gate.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/utils/pix_brcode_generator.dart';

import '../helpers/test_app_services.dart';

class _GuardedOutbox implements MatchOutbox, MatchOutboxDeletionGuard {
  final ValueNotifier<int> pendingNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> failedNotifier = ValueNotifier<int>(0);
  final ValueNotifier<String?> lastErrorNotifier = ValueNotifier<String?>(null);

  final List<String> beginCalls = [];
  final List<String> cancelCalls = [];
  final List<String> removedIds = [];
  Completer<void>? blockBegin;

  @override
  ValueListenable<int> get pending => pendingNotifier;

  @override
  ValueListenable<int> get failed => failedNotifier;

  @override
  ValueListenable<String?> get lastError => lastErrorNotifier;

  @override
  Future<void> beginDeleteMatch(String matchId) async {
    beginCalls.add(matchId);
    if (blockBegin != null) {
      await blockBegin!.future;
    }
  }

  @override
  void cancelDeleteMatch(String matchId) {
    cancelCalls.add(matchId);
  }

  @override
  Future<void> removeByMatchId(String matchId) async {
    removedIds.add(matchId);
  }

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
}

class _AlwaysApproveAuthenticator implements DeviceAuthenticator {
  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<bool> authenticate({required String localizedReason}) async => true;
}

class _TrackingMatchesRepository extends StubMatchesRepository {
  _TrackingMatchesRepository({super.matches, this.failOnDelete = false});

  final bool failOnDelete;
  final List<String> deletedIds = [];

  @override
  Future<void> deleteMatch(String matchId) async {
    if (failOnDelete) {
      throw Exception('erro simulado ao apagar');
    }
    deletedIds.add(matchId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      WelcomeStore.prefsKey: true,
    });
  });

  group('Onda 0 — Correções', () {
    testWidgets(
      '1. HomePage: ao tocar num grupo da lista, voltar do Android retorna à lista de grupos',
      (tester) async {
        final group1 = GroupModel(id: 'grp-1', name: 'Pelada de Terça');
        final group2 = GroupModel(id: 'grp-2', name: 'Pelada de Quinta');

        setupTestAppServices(
          features: const AppFeatures.personal(),
          groups: StubGroupsRepository(groups: [group1, group2]),
          permissions: StubPermissionService(adminResult: true),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const HomePage(autoOpenGroup: false),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Meus Grupos'), findsOneWidget);
        expect(find.text('Pelada de Terça'), findsOneWidget);

        // Toca no primeiro grupo da lista
        await tester.tap(find.text('Pelada de Terça'));
        await tester.pumpAndSettle();

        // Entrou no dashboard do grupo (não mostra mais 'Meus Grupos')
        expect(find.text('Meus Grupos'), findsNothing);

        // Simula botão voltar do Android
        final popped = await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();

        expect(popped, isTrue);
        expect(find.text('Meus Grupos'), findsOneWidget);
        expect(find.text('Pelada de Terça'), findsOneWidget);
        expect(find.text('Pelada de Quinta'), findsOneWidget);
      },
    );

    testWidgets(
      '2. SessionPaymentScreen: colar lista com nova chave Pix reseta Tipo da chave Pix para Automático',
      (tester) async {
        final paymentsRepo = PrefsSessionPaymentsRepository();
        await paymentsRepo.save(
          const SessionPaymentData(
            sessionId: 'sess-pix',
            pixKey: '11999998888',
            pixKeyType: PixKeyType.phone,
            receiverName: 'Organizador Antigo',
            entries: [
              SessionPaymentEntry(playerId: 'p1', name: 'Ana'),
            ],
          ),
        );

        final session = SessionModel(
          id: 'sess-pix',
          groupId: 'grp-1',
          title: 'Pelada Sábado',
          sessionDate: DateTime(2027, 1, 9),
          playerCount: 5,
        );

        setupTestAppServices(
          features: const AppFeatures.personal(),
          permissions: StubPermissionService(adminResult: true),
          players: StubPlayersRepository(
            players: [PlayerModel(id: 'p1', name: 'Ana')],
          ),
          sessionPayments: paymentsRepo,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: SessionPaymentScreen(
              groupId: 'grp-1',
              session: session,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Inicialmente o tipo salvo é Telefone
        expect(find.text('Telefone'), findsOneWidget);

        // Cola uma nova lista com chave de e-mail
        await tester.tap(find.byTooltip('Colar lista'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(TextField).last,
          'Pelada Sábado\n💸 15,00\nPix: nova@exemplo.com\n1. Ana ✅',
        );
        await tester.tap(find.text('Ler e pré-visualizar'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Aplicar'));
        await tester.pumpAndSettle();

        // Dropdown deve ter voltado para Automático e o repositório salvo como auto
        expect(find.text('Automático'), findsOneWidget);
        final saved = await paymentsRepo.load('sess-pix');
        expect(saved, isNotNull);
        expect(saved!.pixKey, 'nova@exemplo.com');
        expect(saved.pixKeyType, PixKeyType.auto);
      },
    );

    testWidgets(
      '3. HistoryScreen: Limpar histórico aguarda MatchOutboxDeletionGuard antes de apagar',
      (tester) async {
        final completer = Completer<void>();
        final outbox = _GuardedOutbox()..blockBegin = completer;
        final matchesRepo = _TrackingMatchesRepository(
          matches: [
            MatchModel(
              id: 'match-clear-1',
              sessionId: 'sess-clear',
              teamAScore: 2,
              teamBScore: 1,
              lineups: const [],
              events: const [],
            ),
          ],
        );

        setupTestAppServices(
          features: const AppFeatures.personal(),
          matches: matchesRepo,
          outbox: outbox,
          permissions: StubPermissionService(adminResult: true),
        );

        SharedPreferences.setMockInitialValues({
          WelcomeStore.prefsKey: true,
          AdminGatePrefs.mode: AdminGatePrefs.modeDevice,
        });
        final prevGate = AdminActionGate.instance;
        AdminActionGate.instance = AdminActionGate(
          authenticator: _AlwaysApproveAuthenticator(),
        );
        addTearDown(() => AdminActionGate.instance = prevGate);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const HistoryScreen(
              groupId: 'grp-1',
              tournamentId: 'sess-clear',
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Abre menu ⋮ -> Limpar histórico -> Limpar
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Limpar histórico'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Limpar'));
        await tester.pump();

        // beginDeleteMatch foi chamado, mas deleteMatch ainda aguarda o flush
        expect(outbox.beginCalls, ['match-clear-1']);
        expect(matchesRepo.deletedIds, isEmpty);

        // Libera o guard
        completer.complete();
        await tester.pumpAndSettle();

        expect(matchesRepo.deletedIds, ['match-clear-1']);
        expect(outbox.removedIds, ['match-clear-1']);
        expect(outbox.cancelCalls, isEmpty);
      },
    );

    testWidgets(
      '3b. HistoryScreen: Limpar histórico libera MatchOutboxDeletionGuard se deleteMatch falhar',
      (tester) async {
        final outbox = _GuardedOutbox();
        final matchesRepo = _TrackingMatchesRepository(
          failOnDelete: true,
          matches: [
            MatchModel(
              id: 'match-clear-err',
              sessionId: 'sess-clear-err',
              teamAScore: 1,
              teamBScore: 0,
              lineups: const [],
              events: const [],
            ),
          ],
        );

        setupTestAppServices(
          features: const AppFeatures.personal(),
          matches: matchesRepo,
          outbox: outbox,
          permissions: StubPermissionService(adminResult: true),
        );

        SharedPreferences.setMockInitialValues({
          WelcomeStore.prefsKey: true,
          AdminGatePrefs.mode: AdminGatePrefs.modeDevice,
        });
        final prevGate = AdminActionGate.instance;
        AdminActionGate.instance = AdminActionGate(
          authenticator: _AlwaysApproveAuthenticator(),
        );
        addTearDown(() => AdminActionGate.instance = prevGate);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const HistoryScreen(
              groupId: 'grp-1',
              tournamentId: 'sess-clear-err',
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Limpar histórico'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Limpar'));
        await tester.pumpAndSettle();

        expect(outbox.beginCalls, ['match-clear-err']);
        expect(outbox.cancelCalls, ['match-clear-err']);
        expect(outbox.removedIds, isEmpty);
      },
    );
  });
}
