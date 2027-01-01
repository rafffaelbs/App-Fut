import 'dart:io';

import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/imported_cache_cleaner.dart';
import 'package:app_do_fut/data/local/local_backup_service.dart';
import 'package:app_do_fut/domain/services/backup_service.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  late Directory tempDir;
  late File activeDbFile;
  late Directory exportDir;
  late Directory safetyDir;
  AppDatabase? activeDb;

  Future<AppDatabase> openFileDatabase(File file) async {
    final db = AppDatabase.forTesting(NativeDatabase(file));
    await db.customSelect('SELECT 1').get();
    return db;
  }

  Future<void> initActiveDatabase() async {
    activeDb = await openFileDatabase(activeDbFile);
    await bootstrapPublic(database: activeDb);
  }

  Future<void> closeActiveDatabase() async {
    await PublicAppState.closeDatabase();
    activeDb = null;
  }

  LocalBackupService createService({
    Future<void> Function()? clearCaches,
    Future<void> Function()? onBeforeReopen,
    Future<void> Function()? customReopen,
    DateTime Function()? clock,
  }) {
    return LocalBackupService(
      databaseProvider: () => PublicAppState.database,
      closeDatabase: closeActiveDatabase,
      reopenDatabase: customReopen ?? initActiveDatabase,
      databaseFileProvider: () async => activeDbFile,
      exportDirectoryProvider: () async => exportDir,
      safetyBackupDirectoryProvider: () async => safetyDir,
      clearCaches: clearCaches ?? clearImportedCaches,
      onBeforeReopen: onBeforeReopen,
      clock: clock,
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    tempDir = await Directory.systemTemp.createTemp('pelada_raiz_backup_test_');
    activeDbFile = File(p.join(tempDir.path, AppDatabase.databaseFileName));
    exportDir = Directory(p.join(tempDir.path, 'exports'));
    safetyDir = Directory(p.join(tempDir.path, 'safety'));
    await initActiveDatabase();
  });

  tearDown(() async {
    await closeActiveDatabase();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test(
    'exportar (VACUUM INTO) e importar de volta devolve os mesmos dados e chama clearImportedCaches()',
    () async {
      // Popula dados originais no banco A.
      final createdGroup = await AppServices.instance.groups.createGroup(
        name: 'Pelada de Quinta',
        adminPlayerName: 'Carlos',
      );
      final renato = await AppServices.instance.players.createGhostPlayer(
        groupId: createdGroup.id,
        name: 'Renato',
      );
      await AppServices.instance.players.setGoalSound(
        playerId: renato.id,
        audioFileName: 'siuuuuu.mp3,ratinho.mp3',
        groupId: createdGroup.id,
      );
      await AppServices.instance.customBadges.saveCustomBadges(
        createdGroup.id,
        const <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'b1',
            'title': 'Artilheiro Raiz',
            'desc': 'Maior goleador',
            'icon': 'trophy.png',
          },
        ],
      );

      var clearCachesCalls = 0;
      final service = createService(
        clearCaches: () async {
          clearCachesCalls++;
          await clearImportedCaches();
        },
      );

      // Exporta usando VACUUM INTO.
      final exportedPath = await service.exportBackup();
      expect(await File(exportedPath).exists(), isTrue);

      final validation = await service.validateBackup(exportedPath);
      expect(validation.isValid, isTrue);
      expect(validation.schemaVersion, 4);

      // Altera completamente o banco ativo para simular dados diferentes.
      await closeActiveDatabase();
      await activeDbFile.delete();
      await initActiveDatabase();
      await AppServices.instance.groups.createGroup(
        name: 'Outro Grupo Temporário',
        adminPlayerName: 'Outro Dono',
      );

      // Grava chaves de cache e chaves protegidas no SharedPreferences.
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('players_${createdGroup.id}', '[{"id":"old"}]');
      await prefs.setString('ratings_snapshot_at_${createdGroup.id}', '2026');
      await prefs.setString('cache:groups:my:local-owner', '[]');
      await prefs.setString('present_players_s1', '["p1"]');
      await prefs.setBool('show_radar_chart', false);

      // Cria arquivos -wal e -shm falsos para confirmar limpeza antes da troca.
      final walFile = File('${activeDbFile.path}-wal');
      final shmFile = File('${activeDbFile.path}-shm');
      await walFile.writeAsString('stale-wal');
      await shmFile.writeAsString('stale-shm');

      // Importa o backup exportado.
      final importResult = await service.importBackup(exportedPath);
      expect(await File(importResult.safetyBackupPath).exists(), isTrue);
      expect(importResult.importedSchemaVersion, 4);
      expect(clearCachesCalls, 1);

      // Verifica que os dados originais foram restaurados exatamente.
      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.id, createdGroup.id);
      expect(groups.first.name, 'Pelada de Quinta');

      final players = await AppServices.instance.players.getPlayersByGroup(
        createdGroup.id,
      );
      expect(
        players.map((player) => player.name).toSet(),
        equals({'Carlos', 'Renato'}),
      );
      final restoredRenato =
          players.firstWhere((player) => player.name == 'Renato');
      expect(restoredRenato.goalSoundUrl, 'siuuuuu.mp3,ratinho.mp3');

      final badges = await AppServices.instance.customBadges.getCustomBadges(
        createdGroup.id,
      );
      expect(badges, hasLength(1));
      expect(badges.first['title'], 'Artilheiro Raiz');

      // Caches de elenco apagados; chaves de partida em andamento e preferências preservadas.
      expect(prefs.containsKey('players_${createdGroup.id}'), isFalse);
      expect(
        prefs.containsKey('ratings_snapshot_at_${createdGroup.id}'),
        isFalse,
      );
      expect(prefs.containsKey('cache:groups:my:local-owner'), isFalse);
      expect(prefs.getString('present_players_s1'), '["p1"]');
      expect(prefs.getBool('show_radar_chart'), isFalse);
    },
  );

  test(
    'arquivo corrompido é recusado e o banco atual permanece intacto',
    () async {
      await AppServices.instance.groups.createGroup(
        name: 'Grupo Intacto',
        adminPlayerName: 'Dono Original',
      );

      final service = createService();

      // Caso 1: arquivo de texto qualquer (não SQLite).
      final notSqliteFile = File(p.join(tempDir.path, 'corrompido_texto.db'));
      await notSqliteFile.writeAsString('isso nao e um banco sqlite valido');

      final validation1 = await service.validateBackup(notSqliteFile.path);
      expect(validation1.isValid, isFalse);

      await expectLater(
        () => service.importBackup(notSqliteFile.path),
        throwsA(isA<BackupException>()),
      );

      // Caso 2: cabeçalho SQLite válido, mas corpo corrompido.
      final validExport = await service.exportBackup(
        destinationPath: p.join(tempDir.path, 'para_corromper.db'),
      );
      final bytes = await File(validExport).readAsBytes();
      final corruptedBytes = List<int>.from(bytes);
      for (var i = 100; i < corruptedBytes.length && i < 4096; i++) {
        corruptedBytes[i] = 0xFF;
      }
      final corruptedSqliteFile = File(
        p.join(tempDir.path, 'sqlite_corrompido.db'),
      );
      await corruptedSqliteFile.writeAsBytes(corruptedBytes);

      final validation2 = await service.validateBackup(
        corruptedSqliteFile.path,
      );
      expect(validation2.isValid, isFalse);

      await expectLater(
        () => service.importBackup(corruptedSqliteFile.path),
        throwsA(isA<BackupException>()),
      );

      // Banco atual continua intacto.
      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.name, 'Grupo Intacto');
    },
  );

  test(
    'arquivo com user_version mais nova (schemaVersion + 1) é recusado com mensagem clara e banco permanece intacto',
    () async {
      await AppServices.instance.groups.createGroup(
        name: 'Grupo Atual',
        adminPlayerName: 'Dono',
      );

      final service = createService();
      final futureDbPath = await service.exportBackup(
        destinationPath: p.join(tempDir.path, 'futuro.db'),
      );

      // Eleva PRAGMA user_version para schemaVersion + 1 no arquivo exportado.
      final nextVersion = PublicAppState.database.schemaVersion + 1;
      final futureDb = AppDatabase.forTesting(NativeDatabase(File(futureDbPath)));
      try {
        await futureDb.customStatement('PRAGMA user_version = $nextVersion');
      } finally {
        await futureDb.close();
      }

      final bytesBefore = await File(futureDbPath).readAsBytes();
      final validation = await service.validateBackup(futureDbPath);
      final bytesAfter = await File(futureDbPath).readAsBytes();

      expect(validation.isValid, isFalse);
      expect(validation.schemaVersion, nextVersion);
      expect(
        validation.errorMessage,
        contains('versão mais nova'),
      );
      // Validação somente leitura não modifica o arquivo.
      expect(bytesAfter, equals(bytesBefore));

      await expectLater(
        () => service.importBackup(futureDbPath),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('versão mais nova'),
          ),
        ),
      );

      // Banco atual permanece intacto.
      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.name, 'Grupo Atual');
    },
  );

  test(
    'arquivo sem as tabelas esperadas é recusado e o banco atual permanece intacto',
    () async {
      await AppServices.instance.groups.createGroup(
        name: 'Grupo Seguro',
        adminPlayerName: 'Admin',
      );

      final service = createService();
      final incompletePath = p.join(tempDir.path, 'incompleto.db');

      // Cria um SQLite válido, mas com apenas uma tabela fora do schema completo.
      final executor = NativeDatabase(File(incompletePath), enableMigrations: false);
      try {
        await executor.ensureOpen(_TestExecutorUser());
        await executor.runCustom(
          'CREATE TABLE groups (id TEXT PRIMARY KEY, name TEXT NOT NULL)',
          const <Object?>[],
        );
        await executor.runCustom('PRAGMA user_version = 1', const <Object?>[]);
      } finally {
        await executor.close();
      }

      final validation = await service.validateBackup(incompletePath);
      expect(validation.isValid, isFalse);
      expect(validation.missingTables, isNotEmpty);
      expect(validation.missingTables, contains('players'));
      expect(validation.missingTables, contains('custom_badges'));

      await expectLater(
        () => service.importBackup(incompletePath),
        throwsA(isA<BackupException>()),
      );

      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.name, 'Grupo Seguro');
    },
  );

  test(
    'falha forçada após o fechamento restaura o backup automático e mantém os dados originais',
    () async {
      final originalGroup = await AppServices.instance.groups.createGroup(
        name: 'Pelada Original',
        adminPlayerName: 'João Original',
      );

      // Cria um segundo arquivo de backup válido com outro grupo.
      final otherDbFile = File(p.join(tempDir.path, 'outro_banco.db'));
      final otherDb = await openFileDatabase(otherDbFile);
      try {
        await otherDb.into(otherDb.groups).insert(
          GroupsCompanion.insert(
            id: 'g-importado',
            name: 'Grupo Que Falharia',
            createdAt: '2026-12-25T00:00:00Z',
          ),
        );
      } finally {
        await otherDb.close();
      }

      // Força uma falha logo após fechar o banco e substituir o arquivo.
      final service = createService(
        onBeforeReopen: () async {
          throw StateError('Falha simulada após fechamento do banco');
        },
      );

      await expectLater(
        () => service.importBackup(otherDbFile.path),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('restaurado automaticamente'),
          ),
        ),
      );

      // Banco original foi restaurado e reaberto funcionando normalmente.
      expect(PublicAppState.isInitialized, isTrue);
      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.id, originalGroup.id);
      expect(groups.first.name, 'Pelada Original');
    },
  );

  test(
    'após importações bem-sucedidas mantém apenas as 3 cópias app_do_fut_pre_import_*.db mais recentes',
    () async {
      await AppServices.instance.groups.createGroup(
        name: 'Grupo Base',
        adminPlayerName: 'Dono Base',
      );

      var tick = 0;
      DateTime fakeClock() => DateTime(2026, 12, 26, 10, 0, tick++);
      final service = createService(clock: fakeClock);

      final backupToImport = await service.exportBackup(
        destinationPath: p.join(tempDir.path, 'valido_para_reimportar.db'),
      );

      for (var i = 0; i < 5; i++) {
        await service.importBackup(backupToImport);
      }

      final remainingNames = safetyDir
          .listSync()
          .whereType<File>()
          .map((f) => p.basename(f.path))
          .where((name) => name.startsWith('app_do_fut_pre_import_'))
          .toList()
        ..sort();

      expect(remainingNames, hasLength(3));
      expect(
        remainingNames,
        equals(<String>[
          'app_do_fut_pre_import_20261226_100002_000.db',
          'app_do_fut_pre_import_20261226_100003_000.db',
          'app_do_fut_pre_import_20261226_100004_000.db',
        ]),
      );
    },
  );

  test(
    'arquivo com violação de chave estrangeira (PRAGMA foreign_key_check) é recusado e banco atual permanece intacto',
    () async {
      await AppServices.instance.groups.createGroup(
        name: 'Grupo Protegido FK',
        adminPlayerName: 'Admin FK',
      );

      final service = createService();
      final badFkPath = await service.exportBackup(
        destinationPath: p.join(tempDir.path, 'violacao_fk.db'),
      );

      // Injeta violação de chave estrangeira diretamente no arquivo de teste
      // com PRAGMA foreign_keys = OFF.
      final executor = NativeDatabase(
        File(badFkPath),
        enableMigrations: false,
        setup: (rawDb) {
          rawDb.execute('PRAGMA foreign_keys = OFF;');
        },
      );
      try {
        await executor.ensureOpen(_TestExecutorUser());
        await executor.runCustom(
          "INSERT INTO sessions (id, group_id, title, session_date) "
          "VALUES ('sess-orfa', 'grupo-inexistente', 'Pelada Órfã', '2026-12-26')",
          const <Object?>[],
        );
      } finally {
        await executor.close();
      }

      final validation = await service.validateBackup(badFkPath);
      expect(validation.isValid, isFalse);
      expect(validation.errorMessage, contains('chave estrangeira'));
      expect(validation.errorMessage, contains('sessions'));

      await expectLater(
        () => service.importBackup(badFkPath),
        throwsA(
          isA<BackupException>().having(
            (e) => e.message,
            'message',
            contains('chave estrangeira'),
          ),
        ),
      );

      // Banco atual permanece intacto.
      final groups = await AppServices.instance.groups.getMyGroups();
      expect(groups, hasLength(1));
      expect(groups.first.name, 'Grupo Protegido FK');
    },
  );
}

class _TestExecutorUser extends QueryExecutorUser {
  _TestExecutorUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
