import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import '../models/session_model.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/session_grouping.dart';
import '../widgets/session/session_delete_dialog.dart';
import '../widgets/session/session_form_sheet.dart';
import '../widgets/session/session_list_tile.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';
import '../services/admin_action_gate.dart';
import '../services/backup_reminder_service.dart';
import '../services/coringa_config_store.dart';
import '../utils/concurrent_edit_guard.dart';
import '../utils/duplicate_detector.dart';
import 'backup_screen.dart';
import 'live_queue_screen.dart';
import 'session_payment_screen.dart';
import 'tournament_dashboard_screen.dart';

class SessionsScreen extends StatefulWidget {
  final String groupId;

  const SessionsScreen({super.key, required this.groupId});

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  List<SessionModel> sessions = [];
  bool isLoading = true;
  bool _isAdmin = false;
  bool _showBackupReminder = false;
  int _loadGeneration = 0;
  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(_isAdmin);
  bool get _isPeladex =>
      AppServices.instance.features.hasDbExportImport &&
      !AppServices.instance.features.hasAuth &&
      AppServices.instance.backup != null;
  // sessionId -> confirmados (mapas de jogador, na ordem de chegada)
  Map<String, List<Map<String, dynamic>>> _participants = {};

  @override
  void initState() {
    super.initState();
    _loadSessions();
    _checkAdmin();
    _checkBackupReminder();
  }

  Future<void> _checkBackupReminder() async {
    if (!_isPeladex) {
      if (mounted && _showBackupReminder) {
        setState(() => _showBackupReminder = false);
      }
      return;
    }
    try {
      final lastBackup = await BackupReminderService.getLastBackupExportedAt();
      final matches =
          await AppServices.instance.matches.getMatchesByGroup(widget.groupId);
      final shouldShow = BackupReminderService.shouldShowReminder(
        lastBackupAt: lastBackup,
        matches: matches,
      );
      if (mounted) setState(() => _showBackupReminder = shouldShow);
    } catch (_) {
      if (mounted) setState(() => _showBackupReminder = false);
    }
  }

  Future<void> _checkAdmin() async {
    // Fail-safe: erro na checagem (ex.: sem internet e sem valor guardado) = não é admin.
    bool isAdmin = false;
    try {
      isAdmin = await AppServices.instance.permissions.isAdmin(widget.groupId);
    } catch (_) {
      isAdmin = false;
    }
    if (mounted) setState(() => _isAdmin = isAdmin);
  }

  Future<void> _loadSessions() async {
    final generation = ++_loadGeneration;
    final hadExistingData = sessions.isNotEmpty;
    if (!hadExistingData) {
      setState(() => isLoading = true);
    }

    // 1. Mostra o cache local na hora (sem esperar a rede).
    if (!hadExistingData) {
      try {
        final cached = await AppServices.instance.sessions
            .getCachedSessionsByGroup(widget.groupId);
        if (!mounted || generation != _loadGeneration) return;
        if (cached != null) {
          setState(() {
            sessions = cached;
            isLoading = false;
          });
        }
      } catch (e) {
        debugPrint('Error reading cached sessions: $e');
      }
    }

    // 2. Atualiza em segundo plano pela rede; falha não apaga a lista.
    try {
      final fetched = await AppServices.instance.sessions
          .getSessionsByGroup(widget.groupId);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        sessions = fetched;
        isLoading = false;
      });
      await _loadParticipants(fetched);
    } catch (e) {
      debugPrint('Error loading sessions: $e');
    } finally {
      if (mounted && generation == _loadGeneration && isLoading) {
        setState(() => isLoading = false);
      }
    }
  }

  /// Avatares dos confirmados são decorativos: falha (offline) não bloqueia a lista.
  Future<void> _loadParticipants(List<SessionModel> fetched) async {
    try {
      final idsBySession = await AppServices.instance.sessionArrivals
          .getPlayerIdsBySessions(fetched.map((s) => s.id).toList());
      if (idsBySession.isEmpty) return;
      final players =
          await AppServices.instance.players.getPlayersByGroup(widget.groupId);
      final byId = {
        for (final p in players) p.id: {...p.toMap(), ...p.cosmeticsToMap()},
      };
      if (!mounted) return;
      setState(() {
        _participants = {
          for (final e in idsBySession.entries)
            e.key: [
              for (final id in e.value)
                if (byId[id] != null) byId[id]!,
            ],
        };
      });
    } catch (e) {
      debugPrint('Error loading session participants: $e');
    }
  }

  Future<void> _openSessionForm({SessionModel? existing}) async {
    final initialCoringaConfig =
        existing != null ? await CoringaConfigStore.load(existing.id) : null;
    if (!mounted) return;
    CoringaConfig? pendingCoringaConfig;

    await showSessionFormSheet(
      context,
      existing: existing,
      initialCoringaConfig: initialCoringaConfig,
      onCoringaConfigSubmit: (config) {
        pendingCoringaConfig = config;
      },
      onSubmit: (SessionModel session) async {
        // Gets the current season to link to the session
        final currentSeason = await AppServices.instance.seasons
            .getCurrentSeason(widget.groupId);

        final model = SessionModel(
          id: existing?.id ?? session.id,
          groupId: widget.groupId,
          seasonId: currentSeason?.id,
          title: session.title,
          sessionDate: session.dateTime ?? DateTime.now(),
          status: session.isLive
              ? SessionModel.statusInProgress
              : SessionModel.statusFinished,
          durationMinutes: session.durationMinutes,
          winLimit: (session.winLimit ?? 0) > 0 ? session.winLimit : null,
          playerCount: session.playerCount,
          streakAction: session.streakAction,
          draftMode: session.draftMode,
        );

        try {
          final SessionModel savedSession;
          if (existing == null) {
            final dupSession = DuplicateDetector.findDuplicateSessionDate(
              model.sessionDate,
              sessions,
            );
            if (dupSession != null && mounted) {
              final proceed = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Pelada na mesma data'),
                  content: Text(
                    'Já existe uma pelada nesta data (${dupSession.title}). Criar mesmo assim?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      child: const Text('Cancelar'),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      child: const Text('Criar mesmo assim'),
                    ),
                  ],
                ),
              );
              if (proceed != true || !mounted) return;
            }
            savedSession =
                await AppServices.instance.sessions.createSession(model);
          } else {
            if (AppServices.instance.features.hasCloudDraftSync) {
              final remote =
                  await AppServices.instance.sessions.getSessionById(existing.id);
              if (remote != null) {
                final changed = remote.title != existing.title ||
                    remote.durationMinutes != existing.durationMinutes ||
                    remote.winLimit != existing.winLimit;
                if (changed && mounted) {
                  final choice = await showConcurrentEditDialog(
                    context,
                    itemLabel: 'esta pelada',
                  );
                  if (choice != ConcurrentEditChoice.overwrite) {
                    if (choice == ConcurrentEditChoice.reloadNewVersion) {
                      await _loadSessions();
                    }
                    return;
                  }
                }
              }
            }
            savedSession = await AppServices.instance.sessions
                .updateSession(model.copyWith(id: existing.id));
          }
          if (pendingCoringaConfig != null) {
            await CoringaConfigStore.save(
              savedSession.id,
              pendingCoringaConfig!,
            );
          }
          await _loadSessions();
        } catch (e) {
          debugPrint('Error saving session: $e');
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                  content: Text(friendlyError(e,
                      acao: existing == null
                          ? 'criar a pelada'
                          : 'salvar a pelada')),
                  duration: const Duration(seconds: 6)),
            );
          }
        }
      },
    );
  }

  Future<void> _confirmDeleteSession(SessionModel session) async {
    final gateConfirmed = await confirmAdminAction(context, motivo: 'excluir pelada');
    if (!gateConfirmed || !mounted) return;

    final bool confirmed = await showSessionDeleteDialog(context);
    if (!confirmed) return;

    setState(() => isLoading = true);
    try {
      await AppServices.instance.sessions.deleteSession(session.id);
      await _loadSessions();
    } catch (e) {
      debugPrint('Error deleting session: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(friendlyError(e, acao: 'excluir a pelada')),
              duration: const Duration(seconds: 6),
            ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Widget _buildTile(SessionModel item) {
    final canManagePayment =
        _canAdminister && AppServices.instance.sessionPayments != null;
    return SessionListTile(
      session: item,
      participants: _participants[item.id] ?? const [],
      showActions: _canAdminister,
      onOpen: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TournamentDashboardScreen(
              groupId: widget.groupId,
              tournamentId: item.id,
              tournamentName: item.title,
              totalPlayers: item.playerCount,
            ),
          ),
        );
      },
      onPayment: canManagePayment
          ? () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SessionPaymentScreen(
                    groupId: widget.groupId,
                    session: item,
                  ),
                ),
              );
            }
          : null,
      onEdit: _canAdminister ? () => _openSessionForm(existing: item) : null,
      onDelete: _canAdminister ? () => _confirmDeleteSession(item) : null,
    );
  }

  Widget _buildBackupReminderBanner(AppThemeTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: AppCard(
        key: const ValueKey('sessions_backup_reminder_banner'),
        padding: EdgeInsets.zero,
        color: tokens.warning.withValues(alpha: 0.10),
        borderColor: tokens.warning.withValues(alpha: 0.45),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => BackupScreen(groupId: widget.groupId),
                ),
              );
              _checkBackupReminder();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.backup_outlined, color: tokens.warning, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Há partidas novas sem backup recente. Toque para exportar.',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right, color: tokens.textMuted, size: 18),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLiveQueueBanner(AppThemeTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: AppCard(
        padding: EdgeInsets.zero,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          child: InkWell(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LiveQueueScreen(groupId: widget.groupId),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.chipRadius),
                    ),
                    child: Icon(
                      Icons.queue_outlined,
                      color: tokens.accentText,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fila de agora',
                          style: TextStyle(
                            fontFamily: tokens.bodyFontFamily,
                            color: tokens.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Ver times em campo e ordem da fila ao vivo',
                          style: TextStyle(
                            fontFamily: tokens.bodyFontFamily,
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    color: tokens.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final groups = groupSessionsByMonth(sessions);
    final hasLiveQueue = AppServices.instance.liveQueue != null;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: isLoading && sessions.isEmpty
          ? const AppLoadingState()
          : RefreshIndicator(
              color: tokens.accent,
              backgroundColor: tokens.surface,
              onRefresh: _loadSessions,
              child: sessions.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (hasLiveQueue) _buildLiveQueueBanner(tokens),
                        if (_showBackupReminder && _isPeladex)
                          _buildBackupReminderBanner(tokens),
                        const _EmptySessions(),
                      ],
                    )
                  : CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (hasLiveQueue)
                          SliverToBoxAdapter(
                            child: _buildLiveQueueBanner(tokens),
                          ),
                        if (_showBackupReminder && _isPeladex)
                          SliverToBoxAdapter(
                            child: _buildBackupReminderBanner(tokens),
                          ),
                        for (final group in groups)
                          SliverMainAxisGroup(
                            slivers: [
                              SliverPersistentHeader(
                                pinned: true,
                                delegate: _MonthHeaderDelegate(group.title),
                              ),
                              SliverPadding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 8),
                                sliver: SliverList.builder(
                                  itemCount: group.sessions.length,
                                  itemBuilder: (_, i) =>
                                      _buildTile(group.sessions[i]),
                                ),
                              ),
                            ],
                          ),
                        // margem para o botão flutuante não cobrir o último card
                        const SliverToBoxAdapter(child: SizedBox(height: 72)),
                      ],
                    ),
            ),
      floatingActionButton: _canAdminister
          ? FloatingActionButton.extended(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              onPressed: () => _openSessionForm(),
              icon: Icon(Icons.add, color: tokens.onAccent),
              label: const Text('Nova pelada'),
            )
          : null,
    );
  }
}

class _MonthHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;

  const _MonthHeaderDelegate(this.title);

  static const double _height = 40;

  @override
  double get minExtent => _height;
  @override
  double get maxExtent => _height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final tokens = context.appTokens;
    return Container(
      height: _height,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.bg,
        border: Border(
          bottom: BorderSide(
            color: overlapsContent ? tokens.border : Colors.transparent,
          ),
        ),
      ),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontFamily: tokens.bodyFontFamily,
          color: tokens.textMuted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(_MonthHeaderDelegate old) => old.title != title;
}

class _EmptySessions extends StatelessWidget {
  const _EmptySessions();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(top: MediaQuery.of(context).size.height * 0.2),
      child: const AppEmptyState(
        icon: Icons.sports_soccer,
        title: 'Nenhuma pelada criada neste grupo.',
        subtitle: 'Puxe para atualizar ou crie a primeira no botão +.',
      ),
    );
  }
}
