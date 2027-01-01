import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/domain/services/backup_service.dart';
import 'package:app_do_fut/screens/backup_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/theme/neutral_theme.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeBackupService implements BackupService {
  int exportCalls = 0;
  int importCalls = 0;
  String? lastImportedPath;
  String exportReturnPath = '/tmp/pelada_raiz_backup_test.db';
  BackupException? importError;

  @override
  Future<String> exportBackup({String? destinationPath}) async {
    exportCalls++;
    return destinationPath ?? exportReturnPath;
  }

  @override
  Future<BackupValidationResult> validateBackup(String path) async {
    return const BackupValidationResult(isValid: true, schemaVersion: 1);
  }

  @override
  Future<BackupImportResult> importBackup(String sourcePath) async {
    importCalls++;
    lastImportedPath = sourcePath;
    if (importError != null) throw importError!;
    return const BackupImportResult(
      safetyBackupPath: '/tmp/safety.db',
      importedSchemaVersion: 1,
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late _FakeBackupService fakeBackup;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    fakeBackup = _FakeBackupService();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await bootstrapPublic(database: db, backupService: fakeBackup);
  });

  tearDown(() async {
    await PublicAppState.closeDatabase();
  });

  testWidgets(
    'SettingsScreen mostra Backup do Banco (.db) somente quando hasDbExportImport e backup != null',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: const SettingsScreen(groupId: 'g1', isAdmin: true),
        ),
      );
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();

      await tester.scrollUntilVisible(
        find.text('Backup do Banco (.db)'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Backup do Banco (.db)'), findsOneWidget);

      // Desliga hasDbExportImport (flavor personal) -> entrada some.
      final current = AppServices.instance;
      AppServices.instance = AppServices(
        features: const AppFeatures.personal(),
        groups: current.groups,
        members: current.members,
        seasons: current.seasons,
        players: current.players,
        playerAccounts: current.playerAccounts,
        sessions: current.sessions,
        matches: current.matches,
        sessionArrivals: current.sessionArrivals,
        actionLogs: current.actionLogs,
        auth: current.auth,
        permissions: current.permissions,
        outbox: current.outbox,
        matchHistory: current.matchHistory,
        customBadges: current.customBadges,
        backup: null,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: const SettingsScreen(groupId: 'g1', isAdmin: true),
        ),
      );
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('Backup do Banco (.db)'), findsNothing);
    },
  );

  testWidgets(
    'BackupScreen mostra aviso entre partidas, exporta e exige confirmação antes de importar',
    (tester) async {
      String? sharedPath;
      var reloadCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: BackupScreen(
            pickBackupFilePath: () async => '/tmp/escolhido.db',
            shareBackupFile: (path) async {
              sharedPath = path;
            },
            onImportCompleted: () {
              reloadCalled = true;
            },
          ),
        ),
      );

      expect(
        find.text(
          'Faça exportar/importar apenas entre partidas '
          '(o estado da partida em andamento não entra no backup).',
        ),
        findsOneWidget,
      );

      // T4-04: Exportar usa botão preenchido; Importar usa contorno de atenção.
      expect(
        find.descendant(
          of: find.byKey(const Key('backup_export_button')),
          matching: find.text('Exportar banco (.db)'),
        ),
        findsOneWidget,
      );
      expect(
        tester.widget(find.byKey(const Key('backup_export_button'))),
        isA<FilledButton>(),
      );
      expect(
        tester.widget(find.byKey(const Key('backup_import_button'))),
        isA<OutlinedButton>(),
      );

      // Testa exportação
      await tester.tap(find.byKey(const Key('backup_export_button')));
      await tester.pumpAndSettle();

      expect(fakeBackup.exportCalls, 1);
      expect(sharedPath, fakeBackup.exportReturnPath);

      // Testa importação cancelada no diálogo de confirmação
      await tester.ensureVisible(find.byKey(const Key('backup_import_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('backup_import_button')));
      await tester.pumpAndSettle();

      expect(find.text('Substituir dados atuais?'), findsOneWidget);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();

      expect(fakeBackup.importCalls, 0);
      expect(reloadCalled, isFalse);

      // Testa importação confirmada
      await tester.tap(find.byKey(const Key('backup_import_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Importar e substituir'));
      await tester.pumpAndSettle();

      expect(fakeBackup.importCalls, 1);
      expect(fakeBackup.lastImportedPath, '/tmp/escolhido.db');
      expect(reloadCalled, isTrue);
    },
  );
}
