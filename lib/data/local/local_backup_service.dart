import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/services/backup_service.dart';
import '../../services/dashboard_store.dart';
import '../../services/group_bootstrap.dart';
import 'app_database.dart';
import 'imported_cache_cleaner.dart';

/// Implementação SQLite/drift de [BackupService] para o app público offline.
///
/// Regras de segurança:
/// - Exportação usa `VACUUM INTO ?` (nunca copia o arquivo `.db` aberto).
/// - Validação abre o arquivo em modo somente leitura (`enableMigrations: false`
///   e `PRAGMA query_only = ON`) sem tocar no banco atual nem modificar o arquivo.
/// - Importação cria um backup automático datado antes de fechar o banco e,
///   se qualquer passo após o fechamento falhar, restaura esse backup e reabre
///   o banco mantendo o aplicativo funcional.
class LocalBackupService implements BackupService {
  /// Conjunto das 10 tabelas obrigatórias no schema do app público.
  static const Set<String> expectedTables = <String>{
    'groups',
    'group_members',
    'players',
    'seasons',
    'sessions',
    'session_arrivals',
    'matches',
    'match_lineups',
    'match_events',
    'custom_badges',
  };

  /// Cabeçalho mágico padrão dos arquivos SQLite 3 (`"SQLite format 3\0"`).
  static const List<int> _sqliteMagicHeader = <int>[
    0x53, 0x51, 0x4C, 0x69, 0x74, 0x65, 0x20, 0x66,
    0x6F, 0x72, 0x6D, 0x61, 0x74, 0x20, 0x33, 0x00,
  ];

  LocalBackupService({
    required AppDatabase Function() databaseProvider,
    required Future<void> Function() closeDatabase,
    required Future<void> Function() reopenDatabase,
    Future<File> Function()? databaseFileProvider,
    Future<Directory> Function()? exportDirectoryProvider,
    Future<Directory> Function()? safetyBackupDirectoryProvider,
    Future<void> Function()? clearCaches,
    int? supportedSchemaVersion,
    DateTime Function()? clock,
    @visibleForTesting Future<void> Function()? onBeforeReopen,
  }) : _databaseProvider = databaseProvider,
       _closeDatabase = closeDatabase,
       _reopenDatabase = reopenDatabase,
       _databaseFileProvider = databaseFileProvider ?? _defaultDatabaseFile,
       _exportDirectoryProvider =
           exportDirectoryProvider ?? getTemporaryDirectory,
       _safetyBackupDirectoryProvider = safetyBackupDirectoryProvider,
       _clearCaches = clearCaches ?? clearImportedCaches,
       _supportedSchemaVersion = supportedSchemaVersion,
       _clock = clock ?? DateTime.now,
       _onBeforeReopen = onBeforeReopen;

  final AppDatabase Function() _databaseProvider;
  final Future<void> Function() _closeDatabase;
  final Future<void> Function() _reopenDatabase;
  final Future<File> Function() _databaseFileProvider;
  final Future<Directory> Function() _exportDirectoryProvider;
  final Future<Directory> Function()? _safetyBackupDirectoryProvider;
  final Future<void> Function() _clearCaches;
  final int? _supportedSchemaVersion;
  final DateTime Function() _clock;
  final Future<void> Function()? _onBeforeReopen;

  static Future<File> _defaultDatabaseFile() async {
    final docsDir = await getApplicationDocumentsDirectory();
    return File(p.join(docsDir.path, AppDatabase.databaseFileName));
  }

  @override
  Future<String> exportBackup({String? destinationPath}) async {
    final targetPath = destinationPath ?? await _buildDefaultExportPath();
    final targetFile = File(targetPath);

    await targetFile.parent.create(recursive: true);
    if (await targetFile.exists()) {
      await targetFile.delete();
    }

    try {
      final db = _databaseProvider();
      await db.customStatement('VACUUM INTO ?', [targetPath]);
    } catch (e) {
      throw BackupException('Não foi possível exportar o banco de dados: $e');
    }

    if (!await targetFile.exists()) {
      throw const BackupException(
        'A exportação foi concluída, mas o arquivo de backup não foi gerado.',
      );
    }

    return targetPath;
  }

  @override
  Future<BackupValidationResult> validateBackup(String path) async {
    final file = File(path);
    if (!await file.exists()) {
      return const BackupValidationResult(
        isValid: false,
        errorMessage: 'Arquivo de backup não encontrado.',
      );
    }

    if (!await _hasValidSqliteHeader(file)) {
      return const BackupValidationResult(
        isValid: false,
        errorMessage:
            'O arquivo selecionado não é um banco de dados SQLite válido ou está corrompido.',
      );
    }

    final executor = NativeDatabase(
      file,
      enableMigrations: false,
      setup: (rawDb) {
        rawDb.execute('PRAGMA query_only = ON;');
      },
    );

    try {
      await executor.ensureOpen(_ReadOnlyExecutorUser());

      // a) PRAGMA integrity_check == 'ok'
      final integrityRows = await executor.runSelect(
        'PRAGMA integrity_check',
        const <Object?>[],
      );
      final integrityOk =
          integrityRows.length == 1 &&
          integrityRows.first.values.isNotEmpty &&
          integrityRows.first.values.first?.toString().toLowerCase() == 'ok';
      if (!integrityOk) {
        return const BackupValidationResult(
          isValid: false,
          errorMessage:
              'O arquivo de backup está corrompido (falha na verificação de integridade).',
        );
      }

      // b) PRAGMA user_version <= schemaVersion atual
      final versionRows = await executor.runSelect(
        'PRAGMA user_version',
        const <Object?>[],
      );
      final rawVersion = versionRows.isNotEmpty &&
              versionRows.first.values.isNotEmpty
          ? versionRows.first.values.first
          : 0;
      final userVersion = rawVersion is num ? rawVersion.toInt() : 0;
      final maxVersion =
          _supportedSchemaVersion ?? _databaseProvider().schemaVersion;

      if (userVersion > maxVersion) {
        return BackupValidationResult(
          isValid: false,
          schemaVersion: userVersion,
          errorMessage:
              'Este backup foi criado por uma versão mais nova do aplicativo '
              '(versão do banco $userVersion; suportada até $maxVersion). '
              'Atualize o aplicativo antes de importar.',
        );
      }

      // c) Todas as 10 tabelas esperadas existem
      final tableRows = await executor.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
        const <Object?>[],
      );
      final foundTables = tableRows
          .map((row) => row['name']?.toString())
          .whereType<String>()
          .toSet();

      final missingTables = expectedTables.difference(foundTables).toList()
        ..sort();
      if (missingTables.isNotEmpty) {
        return BackupValidationResult(
          isValid: false,
          schemaVersion: userVersion,
          missingTables: missingTables,
          errorMessage:
              'O arquivo selecionado não possui todas as tabelas esperadas do '
              'aplicativo (ausentes: ${missingTables.join(', ')}).',
        );
      }

      // d) PRAGMA foreign_key_check (nenhuma violação de chave estrangeira)
      final fkRows = await executor.runSelect(
        'PRAGMA foreign_key_check',
        const <Object?>[],
      );
      if (fkRows.isNotEmpty) {
        final affectedTables = fkRows
            .map(
              (row) => row['table']?.toString() ??
                  (row.values.isNotEmpty ? row.values.first?.toString() : null),
            )
            .whereType<String>()
            .toSet()
            .toList()
          ..sort();
        final tablesDetail = affectedTables.isNotEmpty
            ? ' (tabelas: ${affectedTables.join(', ')})'
            : '';
        return BackupValidationResult(
          isValid: false,
          schemaVersion: userVersion,
          errorMessage:
              'O arquivo de backup possui dados inconsistentes '
              '(violação de integridade referencial / chave estrangeira)'
              '$tablesDetail.',
        );
      }

      return BackupValidationResult(
        isValid: true,
        schemaVersion: userVersion,
      );
    } catch (e) {
      return BackupValidationResult(
        isValid: false,
        errorMessage:
            'Não foi possível ler o arquivo de backup (arquivo inválido ou corrompido): $e',
      );
    } finally {
      try {
        await executor.close();
      } catch (_) {
        // Ignora erro ao fechar conexão de leitura de um arquivo já inválido.
      }
    }
  }

  @override
  Future<BackupImportResult> importBackup(String sourcePath) async {
    // a) Valida antes de tocar no banco atual.
    final validation = await validateBackup(sourcePath);
    if (!validation.isValid) {
      throw BackupException(
        validation.errorMessage ?? 'Arquivo de backup inválido.',
      );
    }

    final dbFile = await _databaseFileProvider();
    if (p.canonicalize(sourcePath) == p.canonicalize(dbFile.path)) {
      throw const BackupException(
        'O arquivo selecionado já é o banco de dados em uso.',
      );
    }

    await dbFile.parent.create(recursive: true);

    // b) Cria backup automático datado do banco atual.
    final safetyDir = _safetyBackupDirectoryProvider != null
        ? await _safetyBackupDirectoryProvider()
        : dbFile.parent;
    await safetyDir.create(recursive: true);

    final safetyBackupPath = p.join(
      safetyDir.path,
      'app_do_fut_pre_import_${_formatTimestamp(_clock())}.db',
    );
    final safetyBackupFile = File(safetyBackupPath);
    if (await safetyBackupFile.exists()) {
      await safetyBackupFile.delete();
    }

    var hasSafetyBackup = false;
    if (await dbFile.exists()) {
      try {
        await _databaseProvider().customStatement(
          'VACUUM INTO ?',
          [safetyBackupPath],
        );
        hasSafetyBackup = await safetyBackupFile.exists();
      } catch (_) {
        await dbFile.copy(safetyBackupPath);
        hasSafetyBackup = await safetyBackupFile.exists();
      }
    }

    // c) Fecha o banco atual antes de manipular arquivos no disco.
    await _closeDatabase();

    final stagingFile = File('${dbFile.path}.importing');
    try {
      // d) Remove arquivos auxiliares -wal / -shm / -journal e substitui o .db.
      await _deleteAuxiliaryFiles(dbFile.path);
      if (await stagingFile.exists()) {
        await stagingFile.delete();
      }

      await File(sourcePath).copy(stagingFile.path);
      if (await dbFile.exists()) {
        await dbFile.delete();
      }
      await stagingFile.rename(dbFile.path);

      if (_onBeforeReopen != null) {
        await _onBeforeReopen();
      }

      // e) Reabre o banco (rodando migrações automaticamente se user_version
      // for mais antigo) e remonta AppServices.
      await _reopenDatabase();
      // Força abertura real do LazyDatabase dentro do try/catch.
      await _databaseProvider().customSelect('SELECT 1').get();

      // f) Limpa caches locais derivados de elenco/snapshot.
      await _clearCaches();
      DashboardStore.instance.invalidate();
      GroupBootstrap.instance.invalidateAll();

      // g) Mantém apenas as 3 cópias pré-importação mais recentes.
      await _pruneOldSafetyBackups(safetyDir);

      return BackupImportResult(
        safetyBackupPath: safetyBackupPath,
        importedSchemaVersion: validation.schemaVersion ?? 0,
      );
    } catch (error) {
      // g) Falha após o fechamento: restaura o backup automático e reabre o banco.
      try {
        await _closeDatabase();
      } catch (_) {
        // Segue com a restauração mesmo se o banco não chegou a abrir.
      }

      try {
        if (await stagingFile.exists()) {
          await stagingFile.delete();
        }
        await _deleteAuxiliaryFiles(dbFile.path);

        if (hasSafetyBackup && await safetyBackupFile.exists()) {
          if (await dbFile.exists()) {
            await dbFile.delete();
          }
          await safetyBackupFile.copy(dbFile.path);
        }

        await _reopenDatabase();
        await _databaseProvider().customSelect('SELECT 1').get();
      } catch (restoreError) {
        throw BackupException(
          'A importação falhou ($error) e houve erro ao restaurar o backup '
          'automático ($restoreError).',
        );
      }

      throw BackupException(
        'Não foi possível concluir a importação. O banco anterior foi '
        'restaurado automaticamente. Detalhes: $error',
      );
    }
  }

  Future<String> _buildDefaultExportPath() async {
    final dir = await _exportDirectoryProvider();
    final stamp = _formatTimestamp(_clock());
    return p.join(dir.path, 'pelada_raiz_backup_$stamp.db');
  }

  Future<bool> _hasValidSqliteHeader(File file) async {
    try {
      final length = await file.length();
      if (length < _sqliteMagicHeader.length) return false;
      final raf = await file.open(mode: FileMode.read);
      try {
        final bytes = await raf.read(_sqliteMagicHeader.length);
        if (bytes.length < _sqliteMagicHeader.length) return false;
        for (var i = 0; i < _sqliteMagicHeader.length; i++) {
          if (bytes[i] != _sqliteMagicHeader[i]) return false;
        }
        return true;
      } finally {
        await raf.close();
      }
    } catch (_) {
      return false;
    }
  }

  Future<void> _pruneOldSafetyBackups(
    Directory safetyDir, {
    int keepCount = 3,
  }) async {
    try {
      if (!await safetyDir.exists()) return;
      final backups = <File>[];
      await for (final entity in safetyDir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (name.startsWith('app_do_fut_pre_import_') &&
            name.endsWith('.db')) {
          backups.add(entity);
        }
      }
      if (backups.length <= keepCount) return;
      backups.sort(
        (a, b) => p.basename(b.path).compareTo(p.basename(a.path)),
      );
      for (final oldBackup in backups.skip(keepCount)) {
        try {
          if (await oldBackup.exists()) {
            await oldBackup.delete();
          }
        } catch (_) {
          // Falha ao limpar cópia antiga não deve invalidar importação concluída.
        }
      }
    } catch (_) {
      // Falha ao listar diretório de backup não deve invalidar importação concluída.
    }
  }

  Future<void> _deleteAuxiliaryFiles(String dbPath) async {
    for (final suffix in const <String>['-wal', '-shm', '-journal']) {
      final aux = File('$dbPath$suffix');
      if (await aux.exists()) {
        await aux.delete();
      }
    }
  }

  String _formatTimestamp(DateTime dt) {
    String two(int v) => v.toString().padLeft(2, '0');
    String three(int v) => v.toString().padLeft(3, '0');
    return '${dt.year}${two(dt.month)}${two(dt.day)}_'
        '${two(dt.hour)}${two(dt.minute)}${two(dt.second)}_${three(dt.millisecond)}';
  }
}

class _ReadOnlyExecutorUser extends QueryExecutorUser {
  _ReadOnlyExecutorUser();

  @override
  int get schemaVersion => 1;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
