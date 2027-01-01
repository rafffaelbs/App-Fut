import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/backup_service.dart';
import 'package:app_do_fut/domain/services/live_queue_service.dart';
import 'package:app_do_fut/models/match_extras.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/screens/backup_screen.dart';
import 'package:app_do_fut/screens/live_queue_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/backup_reminder_service.dart';
import 'package:app_do_fut/theme/neutral_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _FakeBackupService implements BackupService {
  int exportCalls = 0;

  @override
  Future<String> exportBackup({String? destinationPath}) async {
    exportCalls++;
    return destinationPath ?? '/tmp/peladex_fake_backup.db';
  }

  @override
  Future<BackupValidationResult> validateBackup(String path) async {
    return const BackupValidationResult(isValid: true, schemaVersion: 1);
  }

  @override
  Future<BackupImportResult> importBackup(String sourcePath) async {
    return const BackupImportResult(
      safetyBackupPath: '/tmp/safety.db',
      importedSchemaVersion: 1,
    );
  }
}

class _StubMatchesWithList extends StubMatchesRepository {
  final List<MatchModel> list;

  _StubMatchesWithList(this.list);

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async => list;
}

class _SequencedLiveQueueService implements LiveQueueService {
  int calls = 0;
  final List<Object?> responses;

  _SequencedLiveQueueService(this.responses);

  @override
  Future<LiveQueueSnapshot?> fetchLiveQueue(String groupId) async {
    final idx = calls < responses.length ? calls : responses.length - 1;
    calls++;
    final value = responses[idx];
    if (value is Exception) throw value;
    return value as LiveQueueSnapshot?;
  }
}

LiveQueueSnapshot _makeLiveSnapshot({
  required String title,
  required DateTime updatedAt,
  required String queuePlayerName,
}) {
  return LiveQueueSnapshot.fromRaw(
    sessionId: 's1',
    sessionTitle: title,
    updatedAt: updatedAt,
    arrivals: [
      const LiveQueuePlayer(
        id: 'p1',
        name: 'Ana',
        arrivalOrder: 1,
        team: 'red',
        isGoalkeeper: true,
      ),
      const LiveQueuePlayer(
        id: 'p2',
        name: 'Beto',
        arrivalOrder: 2,
        team: 'white',
      ),
      LiveQueuePlayer(
        id: 'p3',
        name: queuePlayerName,
        arrivalOrder: 3,
      ),
    ],
    liveExtras: const LiveSessionExtras(
      coringaEnabled: false,
      maxPerTeam: 0,
      coringas: [],
      resting: [],
      gkRed: 'p1',
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Item 6 — Backup mais claro (Peladex)', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'BackupScreen mostra orientação do Google Drive, grava/exibe data do último backup e avisa após 14 dias com partida nova',
      (tester) async {
        final fakeNow = DateTime(2027, 1, 20, 10, 30);
        final oldBackup = DateTime(2027, 1, 1, 9, 0);
        final newMatch = MatchModel(
          id: 'm1',
          sessionId: 's1',
          startTime: DateTime(2027, 1, 10, 19, 0),
          endTime: DateTime(2027, 1, 10, 19, 10),
        );

        SharedPreferences.setMockInitialValues({
          kPrefLastBackupExportedAt: oldBackup.toIso8601String(),
        });

        setupTestAppServices(
          features: const AppFeatures.public(),
          matches: _StubMatchesWithList([newMatch]),
        );
        final base = AppServices.instance;
        final fakeBackup = _FakeBackupService();
        AppServices.instance = AppServices(
          features: base.features,
          groups: base.groups,
          members: base.members,
          seasons: base.seasons,
          players: base.players,
          playerAccounts: base.playerAccounts,
          sessions: base.sessions,
          matches: base.matches,
          sessionArrivals: base.sessionArrivals,
          actionLogs: base.actionLogs,
          auth: base.auth,
          permissions: base.permissions,
          outbox: base.outbox,
          matchHistory: base.matchHistory,
          customBadges: base.customBadges,
          backup: fakeBackup,
        );

        String? capturedShareText;

        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: BackupScreen(
              groupId: 'g1',
              nowProvider: () => fakeNow,
              shareBackupWithText: (path, text) async {
                capturedShareText = text;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining(kBackupGoogleDriveHint), findsOneWidget);
        expect(find.textContaining('01/01/2027 às 09:00'), findsOneWidget);
        expect(find.text(kBackupUnverifiedNote), findsOneWidget);
        expect(find.byKey(const Key('backup_overdue_warning')), findsOneWidget);

        await tester.tap(find.byKey(const Key('backup_export_button')));
        await tester.pumpAndSettle();

        expect(fakeBackup.exportCalls, 1);
        expect(capturedShareText, contains(kBackupGoogleDriveHint));
        expect(find.textContaining('20/01/2027 às 10:30'), findsOneWidget);
        expect(find.byKey(const Key('backup_overdue_warning')), findsNothing);
      },
    );

    test('shouldShowReminder respeita regra de 14 dias e partida nova', () {
      final now = DateTime(2027, 1, 20, 12, 0);
      final oldMatch = MatchModel(
        id: 'm1',
        sessionId: 's1',
        startTime: DateTime(2027, 1, 2, 18, 0),
        endTime: DateTime(2027, 1, 2, 18, 10),
      );
      final newMatch = MatchModel(
        id: 'm2',
        sessionId: 's1',
        startTime: DateTime(2027, 1, 15, 18, 0),
        endTime: DateTime(2027, 1, 15, 18, 10),
      );

      // Sem partidas -> nunca avisa.
      expect(
        BackupReminderService.shouldShowReminder(
          lastBackupAt: null,
          matches: const [],
          now: now,
        ),
        isFalse,
      );

      // Menos de 14 dias -> não avisa.
      expect(
        BackupReminderService.shouldShowReminder(
          lastBackupAt: DateTime(2027, 1, 10, 12, 0),
          matches: [newMatch],
          now: now,
        ),
        isFalse,
      );

      // >= 14 dias, mas sem partida nova desde o backup -> não avisa.
      expect(
        BackupReminderService.shouldShowReminder(
          lastBackupAt: DateTime(2027, 1, 3, 12, 0),
          matches: [oldMatch],
          now: now,
        ),
        isFalse,
      );

      // >= 14 dias e com partida nova -> avisa.
      expect(
        BackupReminderService.shouldShowReminder(
          lastBackupAt: DateTime(2027, 1, 3, 12, 0),
          matches: [newMatch],
          now: now,
        ),
        isTrue,
      );
    });

    testWidgets(
      'SessionsScreen mostra banner discreto de backup só no Peladex com partida nova sem backup',
      (tester) async {
        final match = MatchModel(
          id: 'm1',
          sessionId: 's1',
          startTime: DateTime(2027, 1, 10, 19, 0),
          endTime: DateTime(2027, 1, 10, 19, 10),
        );
        setupTestAppServices(
          features: const AppFeatures.public(),
          matches: _StubMatchesWithList([match]),
        );
        final base = AppServices.instance;
        AppServices.instance = AppServices(
          features: base.features,
          groups: base.groups,
          members: base.members,
          seasons: base.seasons,
          players: base.players,
          playerAccounts: base.playerAccounts,
          sessions: base.sessions,
          matches: base.matches,
          sessionArrivals: base.sessionArrivals,
          actionLogs: base.actionLogs,
          auth: base.auth,
          permissions: base.permissions,
          outbox: base.outbox,
          matchHistory: base.matchHistory,
          customBadges: base.customBadges,
          backup: _FakeBackupService(),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: const SessionsScreen(groupId: 'g1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('sessions_backup_reminder_banner')),
          findsOneWidget,
        );

        // No app pessoal, o banner não aparece.
        setupTestAppServices(
          features: const AppFeatures.personal(),
          matches: _StubMatchesWithList([match]),
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: const SessionsScreen(key: ValueKey('personal'), groupId: 'g1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('sessions_backup_reminder_banner')),
          findsNothing,
        );
      },
    );
  });

  group('Item 7 — Fila de agora atualiza sozinha', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets(
      'App pessoal atualiza a cada 30s, mantém últimos dados + horário em erro e pausa em background',
      (tester) async {
        final svc = _SequencedLiveQueueService([
          _makeLiveSnapshot(
            title: 'Pelada Teste',
            updatedAt: DateTime(2027, 1, 1, 20, 15),
            queuePlayerName: 'Caio',
          ),
          _makeLiveSnapshot(
            title: 'Pelada Teste',
            updatedAt: DateTime(2027, 1, 1, 20, 16),
            queuePlayerName: 'Davi',
          ),
          Exception('Sem internet'),
        ]);

        setupTestAppServices(
          features: const AppFeatures.personal(),
          liveQueue: svc,
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: LiveQueueScreen(groupId: 'g1'),
          ),
        );
        await tester.pumpAndSettle();

        expect(svc.calls, 1);
        expect(find.text('Caio'), findsOneWidget);
        expect(find.textContaining('20:15'), findsOneWidget);
        expect(find.textContaining('30s'), findsOneWidget);

        // Após 30s atualiza sozinho em silêncio.
        await tester.pump(const Duration(seconds: 30));
        await tester.pumpAndSettle();
        expect(svc.calls, 2);
        expect(find.text('Davi'), findsOneWidget);
        expect(find.textContaining('20:16'), findsOneWidget);

        // Na 3ª chamada (falha), mantém últimos dados e horário sem erro.
        await tester.pump(const Duration(seconds: 30));
        await tester.pumpAndSettle();
        expect(svc.calls, 3);
        expect(find.text('Davi'), findsOneWidget);
        expect(find.textContaining('20:16'), findsOneWidget);
        expect(
          find.textContaining('Não foi possível carregar a fila agora'),
          findsNothing,
        );

        // Em background, pausa as atualizações automáticas.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump(const Duration(seconds: 90));
        expect(svc.calls, 3);

        // Ao voltar para foreground, retoma o timer.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await tester.pump(const Duration(seconds: 30));
        expect(svc.calls, 4);
      },
    );

    testWidgets('Site (isReadOnly) atualiza a cada 60s', (tester) async {
      final svc = _SequencedLiveQueueService([
        _makeLiveSnapshot(
          title: 'Pelada Web',
          updatedAt: DateTime(2027, 1, 1, 21, 0),
          queuePlayerName: 'Lucas',
        ),
        _makeLiveSnapshot(
          title: 'Pelada Web',
          updatedAt: DateTime(2027, 1, 1, 21, 1),
          queuePlayerName: 'Marcos',
        ),
      ]);

      setupTestAppServices(
        features: const AppFeatures.webReadonly(),
        liveQueue: svc,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: LiveQueueScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(svc.calls, 1);
      expect(find.textContaining('60s'), findsOneWidget);

      // Com 30s ainda não atualiza no site.
      await tester.pump(const Duration(seconds: 30));
      expect(svc.calls, 1);

      // Com 60s atualiza.
      await tester.pump(const Duration(seconds: 30));
      await tester.pumpAndSettle();
      expect(svc.calls, 2);
      expect(find.text('Marcos'), findsOneWidget);
    });
  });

  group('Item 19 — Apoie o projeto (só Peladex)', () {
    String? copiedText;

    setUp(() {
      copiedText = null;
      SharedPreferences.setMockInitialValues({});
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copiedText = (call.arguments as Map)['text'] as String?;
        }
        return null;
      });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('Com ambas constantes vazias a área não aparece no Peladex',
        (tester) async {
      setupTestAppServices(features: const AppFeatures.public());

      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: const SettingsScreen(groupId: 'g1', isAdmin: true),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Apoie o projeto'), findsNothing);
      expect(
        find.byKey(const ValueKey('support_project_section')),
        findsNothing,
      );
    });

    testWidgets(
      'Com valores fictícios no Peladex exibe, copia Pix/link e chama abrir link',
      (tester) async {
        setupTestAppServices(features: const AppFeatures.public());
        String? openedUrl;

        tester.view.physicalSize = const Size(800, 4000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: SettingsScreen(
              groupId: 'g1',
              isAdmin: true,
              supportPixKey: 'pix-ficticio@exemplo.com',
              supportSyncFormUrl: 'https://exemplo.com/lista-sincronizacao',
              onOpenSupportUrl: (url) async {
                openedUrl = url;
                return true;
              },
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Apoie o projeto'), findsOneWidget);
        expect(find.text('pix-ficticio@exemplo.com'), findsOneWidget);
        expect(
          find.text('https://exemplo.com/lista-sincronizacao'),
          findsOneWidget,
        );

        await tester.tap(find.byKey(const ValueKey('support_copy_pix_button')));
        await tester.pump();
        expect(copiedText, 'pix-ficticio@exemplo.com');

        await tester.tap(find.byKey(const ValueKey('support_copy_link_button')));
        await tester.pump();
        expect(copiedText, 'https://exemplo.com/lista-sincronizacao');

        await tester.tap(find.byKey(const ValueKey('support_open_link_button')));
        await tester.pump();
        expect(openedUrl, 'https://exemplo.com/lista-sincronizacao');
      },
    );

    testWidgets('Não aparece no app pessoal nem no site mesmo com valores',
        (tester) async {
      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final features in const [
        AppFeatures.personal(),
        AppFeatures.webReadonly(),
      ]) {
        setupTestAppServices(features: features);
        await tester.pumpWidget(
          MaterialApp(
            home: SettingsScreen(
              key: ValueKey('s_${features.hasAuth}_${features.isReadOnly}'),
              groupId: 'g1',
              isAdmin: true,
              supportPixKey: 'pix-ficticio@exemplo.com',
              supportSyncFormUrl: 'https://exemplo.com/lista',
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(find.text('Apoie o projeto'), findsNothing);
      }
    });
  });
}
