import 'package:shared_preferences/shared_preferences.dart';

import '../models/match_model.dart';

/// Chave nova em `SharedPreferences` para guardar a data/hora do último
/// backup (.db) gerado no Peladex.
const String kPrefLastBackupExportedAt = 'last_backup_exported_at_v1';

/// Orientação exibida ao exportar o backup no Peladex.
const String kBackupGoogleDriveHint =
    'Para guardar fora do celular, escolha o Google Drive na lista.';

/// Nota exibida junto da data do último backup gerado.
const String kBackupUnverifiedNote =
    'O app não tem como saber se o arquivo foi mesmo salvo fora do celular.';

/// Quantidade de dias sem backup para exibir o aviso discreto (se houver
/// partida nova desde o último backup).
const int kBackupReminderThresholdDays = 14;

/// Utilitário local para registrar e consultar o último backup gerado no Peladex.
///
/// Sem login do Google e sem internet: guarda apenas a data/hora local da
/// última exportação gerada pelo usuário.
class BackupReminderService {
  const BackupReminderService._();

  static Future<DateTime?> getLastBackupExportedAt() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(kPrefLastBackupExportedAt);
    if (raw == null || raw.trim().isEmpty) return null;
    return DateTime.tryParse(raw.trim());
  }

  static Future<DateTime> recordBackupExported([DateTime? when]) async {
    final timestamp = when ?? DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      kPrefLastBackupExportedAt,
      timestamp.toIso8601String(),
    );
    return timestamp;
  }

  /// Retorna `true` quando deve exibir o aviso discreto de backup:
  /// - Precisa haver ao menos 1 partida registrada;
  /// - Se nunca gerou backup (`lastBackupAt == null`), retorna `true`;
  /// - Caso contrário, exige **>= 14 dias** desde `lastBackupAt` E ao menos
  ///   uma partida mais recente que `lastBackupAt`.
  static bool shouldShowReminder({
    required DateTime? lastBackupAt,
    required List<MatchModel> matches,
    DateTime? now,
    int thresholdDays = kBackupReminderThresholdDays,
  }) {
    if (matches.isEmpty) return false;
    if (lastBackupAt == null) return true;

    final refNow = now ?? DateTime.now();
    if (refNow.difference(lastBackupAt).inDays < thresholdDays) {
      return false;
    }

    for (final match in matches) {
      final matchDate = match.endTime ?? match.startTime;
      if (matchDate != null && matchDate.isAfter(lastBackupAt)) {
        return true;
      }
    }
    return false;
  }

  /// Formata `dt` como `dd/MM/yyyy às HH:mm`.
  static String formatDateTime(DateTime dt) {
    final local = dt.toLocal();
    final dd = local.day.toString().padLeft(2, '0');
    final mm = local.month.toString().padLeft(2, '0');
    final yyyy = local.year.toString().padLeft(4, '0');
    final hh = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$dd/$mm/$yyyy às $hh:$min';
  }
}
