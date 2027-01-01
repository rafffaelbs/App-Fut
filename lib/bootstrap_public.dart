import 'package:flutter/widgets.dart';

import 'app/app_features.dart';
import 'app/app_services.dart';
import 'data/local/app_database.dart';
import 'data/local/local_action_logs_repository.dart';
import 'data/local/local_auth_service.dart';
import 'data/local/local_backup_service.dart';
import 'data/local/local_custom_badges_repository.dart';
import 'data/local/local_groups_repository.dart';
import 'data/local/local_match_history_store.dart';
import 'data/local/local_match_outbox.dart';
import 'data/local/local_matches_repository.dart';
import 'data/local/local_membership_repository.dart';
import 'data/local/local_permission_service.dart';
import 'data/local/local_player_account_repository.dart';
import 'data/local/local_player_photos_repository.dart';
import 'data/local/local_players_repository.dart';
import 'data/local/local_seasons_repository.dart';
import 'data/local/local_session_arrivals_repository.dart';
import 'data/local/local_session_payments_repository.dart';
import 'data/local/local_sessions_repository.dart';
import 'domain/services/backup_service.dart';

/// Mantém a referência ao [AppDatabase] ativo do app público offline.
///
/// Permite que recursos como Backup/Importação (T11) acessem, fechem e
/// reabram o banco SQLite local sem acoplar telas à inicialização.
class PublicAppState {
  PublicAppState._();

  static AppDatabase? _database;

  static bool get isInitialized => _database != null;

  static AppDatabase get database {
    final db = _database;
    if (db == null) {
      throw StateError('PublicAppState.database não foi inicializado.');
    }
    return db;
  }

  static set database(AppDatabase value) => _database = value;

  /// Fecha o banco ativo (se houver) e limpa a referência.
  static Future<void> closeDatabase() async {
    final db = _database;
    _database = null;
    if (db != null) {
      await db.close();
    }
  }
}

/// Inicializa o banco SQLite local (drift) e monta [AppServices.instance]
/// com todas as implementações locais do app público ("Peladex").
///
/// Aceita um [database] opcional para testes com banco em memória
/// (`AppDatabase.forTesting(NativeDatabase.memory())`).
Future<AppDatabase> bootstrapPublic({
  AppDatabase? database,
  BackupService? backupService,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = database ?? AppDatabase();
  PublicAppState.database = db;

  const auth = LocalAuthService();
  const permissions = LocalPermissionService();
  const actionLogs = LocalActionLogsRepository();

  final groups = LocalGroupsRepository(
    db,
    currentUserIdProvider: () => auth.currentUserId,
  );
  final seasons = LocalSeasonsRepository(db);
  final players = LocalPlayersRepository(db);
  final sessions = LocalSessionsRepository(db);
  final sessionArrivals = LocalSessionArrivalsRepository(db);
  final matches = LocalMatchesRepository(db);
  final outbox = LocalMatchOutbox(matchesRepository: matches);
  final matchHistory = LocalMatchHistoryStore(db);
  final customBadges = LocalCustomBadgesRepository(db);
  final members = LocalMembershipRepository(
    db,
    playersRepository: players,
    currentUserIdProvider: () => auth.currentUserId,
  );
  const playerAccounts = LocalPlayerAccountRepository();
  final backup =
      backupService ??
      LocalBackupService(
        databaseProvider: () => PublicAppState.database,
        closeDatabase: PublicAppState.closeDatabase,
        reopenDatabase: () async {
          await bootstrapPublic();
        },
      );

  AppServices.instance = AppServices(
    features: const AppFeatures.public(),
    groups: groups,
    members: members,
    seasons: seasons,
    players: players,
    playerAccounts: playerAccounts,
    sessions: sessions,
    matches: matches,
    sessionArrivals: sessionArrivals,
    actionLogs: actionLogs,
    auth: auth,
    permissions: permissions,
    outbox: outbox,
    matchHistory: matchHistory,
    customBadges: customBadges,
    diagnostics: null,
    backup: backup,
    playerPhotos: LocalPlayerPhotosRepository(db),
    sessionPayments: LocalSessionPaymentsRepository(db),
  );

  return db;
}
