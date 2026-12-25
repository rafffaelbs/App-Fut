/// Exceção amigável lançada em erros de exportação, validação ou importação
/// do banco SQLite local (`.db`).
class BackupException implements Exception {
  const BackupException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Resultado da validação somente leitura de um arquivo de backup (`.db`).
class BackupValidationResult {
  const BackupValidationResult({
    required this.isValid,
    this.schemaVersion,
    this.errorMessage,
    this.missingTables = const <String>[],
  });

  final bool isValid;
  final int? schemaVersion;
  final String? errorMessage;
  final List<String> missingTables;
}

/// Resultado da importação bem-sucedida de um arquivo de backup (`.db`).
class BackupImportResult {
  const BackupImportResult({
    required this.safetyBackupPath,
    required this.importedSchemaVersion,
  });

  /// Caminho do backup automático do banco anterior salvo antes da troca.
  final String safetyBackupPath;

  /// Valor de `PRAGMA user_version` encontrado no arquivo importado.
  final int importedSchemaVersion;
}

/// Serviço de exportação, validação e importação do banco local (`.db`).
///
/// Disponível apenas no app público offline; permanece `null` nos flavors
/// personal e web somente leitura.
abstract class BackupService {
  /// Exporta o banco atual para um arquivo `.db` íntegro (usando `VACUUM INTO`)
  /// e devolve o caminho do arquivo gerado.
  Future<String> exportBackup({String? destinationPath});

  /// Abre [path] em modo somente leitura (sem modificar o arquivo) e verifica
  /// integridade (`PRAGMA integrity_check`), `PRAGMA user_version` e presença
  /// de todas as tabelas esperadas.
  Future<BackupValidationResult> validateBackup(String path);

  /// Valida [sourcePath], salva um backup automático do banco atual, fecha o
  /// banco, substitui o arquivo, reabre rodando migrações se necessário e
  /// limpa os caches locais derivados.
  ///
  /// Em caso de falha após o fechamento do banco, restaura automaticamente o
  /// backup de segurança e reabre o banco original.
  Future<BackupImportResult> importBackup(String sourcePath);
}
