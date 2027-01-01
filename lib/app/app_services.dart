import 'app_features.dart';
import '../domain/repositories/action_logs_repository.dart';
import '../domain/repositories/conflicts_repository.dart';
import '../domain/repositories/custom_badges_repository.dart';
import '../domain/repositories/groups_repository.dart';
import '../domain/repositories/match_history_store.dart';
import '../domain/repositories/matches_repository.dart';
import '../domain/repositories/membership_repository.dart';
import '../domain/repositories/player_account_repository.dart';
import '../domain/repositories/player_photos_repository.dart';
import '../domain/repositories/players_repository.dart';
import '../domain/repositories/seasons_repository.dart';
import '../domain/repositories/session_arrivals_repository.dart';
import '../domain/repositories/session_payments_repository.dart';
import '../domain/repositories/sessions_repository.dart';
import '../domain/repositories/share_link_repository.dart';
import '../domain/repositories/voting_repository.dart';
import '../domain/services/auth_service.dart';
import '../domain/services/backup_service.dart';
import '../domain/services/diagnostics_service.dart';
import '../domain/services/live_queue_service.dart';
import '../domain/services/match_outbox.dart';
import '../domain/services/permission_service.dart';

/// Guarda as implementações ativas (interfaces) do app.
/// Definido uma vez na inicialização (bootstrap_*.dart).
class AppServices {
  AppServices({
    required this.features,
    required this.groups,
    required this.members,
    required this.seasons,
    required this.players,
    required this.playerAccounts,
    required this.sessions,
    required this.matches,
    required this.sessionArrivals,
    required this.actionLogs,
    required this.auth,
    required this.permissions,
    required this.outbox,
    required this.matchHistory,
    required this.customBadges,
    this.diagnostics,
    this.backup,
    this.shareLinks,
    this.liveQueue,
    this.conflicts,
    this.playerPhotos,
    this.sessionPayments,
    this.voting,
  });

  static AppServices? _instance;

  static bool get isInitialized => _instance != null;

  static AppServices get instance {
    final i = _instance;
    if (i == null) {
      throw StateError('AppServices.instance não foi inicializado.');
    }
    return i;
  }

  static set instance(AppServices value) => _instance = value;

  final AppFeatures features;
  final GroupsRepository groups;
  final MembershipRepository members;
  final SeasonsRepository seasons;
  final PlayersRepository players;
  final PlayerAccountRepository playerAccounts;
  final SessionsRepository sessions;
  final MatchesRepository matches;
  final SessionArrivalsRepository sessionArrivals;
  final ActionLogsRepository actionLogs;
  final AuthService auth;
  final PermissionService permissions;

  final MatchOutbox outbox;
  final MatchHistoryStore matchHistory;
  final CustomBadgesRepository customBadges;

  final DiagnosticsService? diagnostics;
  final BackupService? backup;
  final ShareLinkRepository? shareLinks;
  final LiveQueueService? liveQueue;
  final ConflictsRepository? conflicts;
  final PlayerPhotosRepository? playerPhotos;
  final SessionPaymentsRepository? sessionPayments;
  final VotingRepository? voting;
}
