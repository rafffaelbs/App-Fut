import 'package:flutter/widgets.dart';

import 'app/app_features.dart';
import 'app/app_services.dart';
import 'data/prefs/prefs_custom_badges_repository.dart';
import 'data/prefs/prefs_match_history_store.dart';
import 'data/prefs/prefs_session_payments_repository.dart';
import 'data/supabase/action_logs_repository.dart';
import 'data/supabase/group_members_repository.dart';
import 'data/supabase/groups_repository.dart';
import 'data/supabase/matches_repository.dart';
import 'data/supabase/players_repository.dart';
import 'data/supabase/seasons_repository.dart';
import 'data/supabase/session_arrivals_repository.dart';
import 'data/supabase/sessions_repository.dart';
import 'data/supabase/supabase_auth_service.dart';
import 'data/supabase/supabase_config.dart';
import 'data/supabase/supabase_diagnostics_service.dart';
import 'data/supabase/combined_outbox.dart';
import 'data/supabase/supabase_match_outbox.dart';
import 'data/supabase/supabase_setup_outbox.dart';
import 'data/supabase/cached_permission_service.dart';
import 'data/supabase/supabase_permission_service.dart';
import 'data/supabase/supabase_share_link_repository.dart';
import 'data/supabase/supabase_live_queue_service.dart';
import 'data/supabase/supabase_conflicts_repository.dart';
import 'data/supabase/supabase_player_photos_repository.dart';
import 'data/supabase/supabase_voting_repository.dart';

/// Inicializa o Supabase e monta o [AppServices] com as implementações Supabase*.
Future<void> bootstrapPersonal() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();

  final client = SupabaseConfig.client;
  final auth = SupabaseAuthService();
  final permissions = SupabasePermissionService();

  final actionLogs = SupabaseActionLogsRepository(client: client);
  final members = SupabaseGroupMembersRepository(
    client: client,
    permissions: permissions,
    logsRepo: actionLogs,
  );
  // Fila de jogadores/peladas criados sem internet (pending_setup_v1).
  final setupOutbox = SupabaseSetupOutbox(logsRepo: actionLogs);
  final players = SupabasePlayersRepository(
    client: client,
    permissions: permissions,
    logsRepo: actionLogs,
    setupOutbox: setupOutbox,
  );
  final matches = SupabaseMatchesRepository(
    client: client,
    logsRepo: actionLogs,
  );
  final conflicts = SupabaseConflictsRepository(client: client);
  // Ordem do envio: jogadores -> peladas -> partidas.
  final outbox = CombinedOutbox(
    setup: setupOutbox,
    matches: SupabaseMatchOutbox(
      matchesRepository: matches,
      conflictsRepository: conflicts,
      uploaderNameResolver: (groupId) async {
        final m = await members.getMyMembership(groupId);
        return m?.player?.name;
      },
    ),
  );
  final diagnostics = SupabaseDiagnosticsService(client: client);
  final shareLinks = SupabaseShareLinkRepository(
    client: client,
    logsRepo: actionLogs,
  );

  final matchHistory = PrefsMatchHistoryStore();
  final customBadges = PrefsCustomBadgesRepository();

  AppServices.instance = AppServices(
    features: const AppFeatures.personal(),
    groups: SupabaseGroupsRepository(
      client: client,
      permissions: permissions,
      logsRepo: actionLogs,
    ),
    members: members,
    seasons: SupabaseSeasonsRepository(
      client: client,
      permissions: permissions,
      logsRepo: actionLogs,
    ),
    players: players,
    playerAccounts: players,
    sessions: SupabaseSessionsRepository(
      client: client,
      setupOutbox: setupOutbox,
      logsRepo: actionLogs,
    ),
    matches: matches,
    sessionArrivals: SupabaseSessionArrivalsRepository(client: client),
    actionLogs: actionLogs,
    auth: auth,
    // Só a tela usa o cache do "sou admin" (offline); os repositórios acima
    // continuam com a checagem estrita no servidor.
    permissions: CachedPermissionService(permissions),
    outbox: outbox,
    matchHistory: matchHistory,
    customBadges: customBadges,
    diagnostics: diagnostics,
    shareLinks: shareLinks,
    liveQueue: SupabaseLiveQueueService(client: client),
    conflicts: conflicts,
    playerPhotos: SupabasePlayerPhotosRepository(client: client),
    sessionPayments: PrefsSessionPaymentsRepository(),
    voting: SupabaseVotingRepository(client: client),
  );
}
