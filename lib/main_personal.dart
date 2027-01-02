import 'dart:async';
import 'package:app_do_fut/constants/app_colors.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/widgets/player/fifa_card.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/login_screen.dart';
import 'package:app_do_fut/screens/complete_profile_screen.dart';
import 'package:app_do_fut/screens/join_group_screen.dart';
import 'package:app_do_fut/screens/pending_approval_screen.dart';
import 'package:app_do_fut/screens/welcome_theme_screen.dart';
import 'package:app_do_fut/services/last_group_store.dart';
import 'package:app_do_fut/services/pending_join_store.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/widgets/shared/app_card.dart';
import 'package:app_do_fut/widgets/shared/app_confirm_dialog.dart';
import 'package:app_do_fut/widgets/shared/group_form_sheet.dart';
import 'package:app_do_fut/widgets/shared/outbox_status_action.dart';
import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_personal.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/services/admin_action_gate.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';

// Global route observer for tracking navigation
final RouteObserver routeObserver = RouteObserver();

void main() async {
  await bootstrapPersonal();
  await ThemeManager.instance.init(
    defaultSelection: AppThemeSelection.personalDefault,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppThemeSelection>(
      valueListenable: ThemeManager.instance.listenable,
      builder: (context, selection, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Pelada Manager',
          theme: AppTheme.build(selection),
          navigatorObservers: [routeObserver],
          builder: (context, child) {
            FifaCard.precache(context); // swirl decodificado uma vez
            return child ?? const SizedBox.shrink();
          },
          home: const AuthGate(),
        );
      },
    );
  }
}

/// Resultado da verificação de perfil do usuário logado.
enum ProfileCheckResult {
  hasProfile,
  noProfile,
  failed,
}

/// Avalia se o usuário atual possui cadastro de jogador vinculado.
/// Em caso de falha de conexão/RPC, retorna [ProfileCheckResult.failed].
/// Retorna [ProfileCheckResult.noProfile] somente se a busca sucedeu e veio vazia.
Future<ProfileCheckResult> checkUserProfile({
  PlayerAccountRepository? playerAccounts,
}) async {
  final accounts = playerAccounts ?? AppServices.instance.playerAccounts;
  try {
    // Automatically links "ghost" players with the same email.
    await accounts.claimGhostProfiles();
    final myPlayers = await accounts.getMyPlayers();
    return myPlayers.isNotEmpty
        ? ProfileCheckResult.hasProfile
        : ProfileCheckResult.noProfile;
  } catch (e) {
    debugPrint('Error checking profile: $e');
    return ProfileCheckResult.failed;
  }
}

/// Atualiza as contagens da fila e, havendo usuário logado e itens pendentes,
/// dispara o envio em segundo plano engolindo erros.
Future<void> triggerOutboxFlush({
  AuthService? auth,
  MatchOutbox? outbox,
}) async {
  final authService = auth ?? AppServices.instance.auth;
  final outboxService = outbox ?? AppServices.instance.outbox;
  try {
    await outboxService.refreshCounts();
    if (authService.isSignedIn && outboxService.pending.value > 0) {
      await outboxService.flush();
    }
  } catch (e) {
    debugPrint('Error flushing outbox: $e');
  }
}

/// Decides what to show based on auth + profile-completion state:
/// not logged in -> LoginScreen; logged in but no player profile linked ->
/// CompleteProfileScreen; otherwise -> HomePage ("Meus Grupos").
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> with WidgetsBindingObserver {
  StreamSubscription<void>? _authErrorSub;
  Object? _lastShownAuthError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _authErrorSub = AppServices.instance.auth.authStateUpdates.listen(
      (_) {},
      onError: _handleAuthStreamError,
    );
  }

  @override
  void dispose() {
    _authErrorSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _handleAuthStreamError(Object error, StackTrace _) {
    if (!mounted) return;
    if (identical(error, _lastShownAuthError)) return;
    _lastShownAuthError = error;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final tokens = context.appTokens;
    final message =
        error is AppAuthException ? error.message : error.toString();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: tokens.error,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(triggerOutboxFlush());
      unawaited(AppServices.instance.auth.refreshSession());
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<bool>(
      stream: AppServices.instance.auth.signedInChanges,
      initialData: AppServices.instance.auth.isSignedIn,
      builder: (context, snapshot) {
        final isSignedIn =
            snapshot.data ?? AppServices.instance.auth.isSignedIn;
        final userId = AppServices.instance.auth.currentUserId;
        if (!isSignedIn || userId == null) {
          return const LoginScreen();
        }
        return _ProfileCheck(key: ValueKey(userId));
      },
    );
  }
}

/// Auto-claims any "ghost" player matching this user's e-mail, then routes
/// to CompleteProfileScreen (no player yet) or HomePage.
class _ProfileCheck extends StatefulWidget {
  const _ProfileCheck({super.key});

  @override
  State<_ProfileCheck> createState() => _ProfileCheckState();
}

class _ProfileCheckState extends State<_ProfileCheck> {
  bool _loading = true;
  ProfileCheckResult _result = ProfileCheckResult.failed;
  String? _pendingName;

  @override
  void initState() {
    super.initState();
    _check();
    // Dispara a sincronização de partidas pendentes da outbox em segundo plano após o login.
    unawaited(triggerOutboxFlush());
  }

  Future<void> _check() async {
    final result = await checkUserProfile();
    if (mounted) {
      setState(() {
        _result = result;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: AppColors.deepBlue,
        body: Center(
          child: CircularProgressIndicator(color: AppColors.accentBlue),
        ),
      );
    }

    if (_result == ProfileCheckResult.noProfile) {
      final email = AppServices.instance.auth.currentUserEmail ?? '';
      return CompleteProfileScreen(
        initialEmail: email,
        onDone: (name) {
          // The player itself is only created when the person creates or joins
          // a group (players needs to exist linked to a group_members).
          // We store the chosen name and move on to Home, which uses that
          // name as a suggestion in both flows.
          setState(() {
            _pendingName = name;
            _result = ProfileCheckResult.hasProfile; // moves on to Home; the group will create the player
          });
        },
      );
    }

    return HomePage(suggestedName: _pendingName);
  }
}


class HomePage extends StatefulWidget {
  final String? suggestedName;
  final bool autoOpenGroup;

  const HomePage({
    super.key,
    this.suggestedName,
    this.autoOpenGroup = true,
  });

  @override
  State createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<GroupModel> groups = [];
  bool isLoading = true;
  bool _hasConnectionError = false;
  bool _autoOpened = false;
  GroupModel? _activeGroup;
  bool _activeGroupFromCache = false;
  bool _openedFromGroupList = false;
  String? _pendingApprovalGroupName;
  Map<String, bool> _groupAdminStatus = {};

  @override
  void initState() {
    super.initState();
    _loadGroups().then((_) => _maybeShowWelcome());
  }

  void _openGroup(GroupModel group, {bool fromList = false}) {
    final fromCache = AppServices.instance.groups.lastLoadFromCache;
    unawaited(
      LastGroupStore.save(
        AppServices.instance.auth.currentUserId,
        group.id,
      ),
    );
    setState(() {
      _activeGroup = group;
      _activeGroupFromCache = fromCache;
      _openedFromGroupList = fromList;
    });
  }

  Future<void> _maybeShowWelcome() async {
    if (!mounted) return;
    final show = await WelcomeStore.shouldShowWelcome();
    if (!show || !mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (ctx) => WelcomeThemeScreen(
          onContinue: () => Navigator.of(ctx).pop(),
        ),
      ),
    );
  }

  Future<void> _refreshPendingApproval(String? userId) async {
    final pending = await PendingJoinStore.read(userId);
    if (!mounted) return;
    if (pending != _pendingApprovalGroupName) {
      setState(() => _pendingApprovalGroupName = pending);
    }
  }

  Future<void> _signOut() async {
    final userId = AppServices.instance.auth.currentUserId;
    await PendingJoinStore.clear(userId);
    if (mounted && _pendingApprovalGroupName != null) {
      setState(() => _pendingApprovalGroupName = null);
    }
    await AppServices.instance.auth.signOut();
  }

  Future<void> _openJoinGroupScreen() async {
    final requestedGroupName = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            JoinGroupScreen(defaultName: widget.suggestedName ?? ''),
      ),
    );
    if (requestedGroupName != null &&
        requestedGroupName.isNotEmpty &&
        mounted) {
      setState(() => _pendingApprovalGroupName = requestedGroupName);
    }
    await _loadGroups();
  }

  // --- PERSISTENCE: LOAD ---
  Future _loadGroups() async {
    setState(() {
      isLoading = true;
      _hasConnectionError = false;
    });
    try {
      final fetchedGroups = await AppServices.instance.groups.getMyGroups();
      Map<String, bool> adminMap = {};
      try {
        final entries = await Future.wait(
          fetchedGroups.map((g) async {
            try {
              final isAdmin = await AppServices.instance.permissions.isAdmin(g.id);
              return MapEntry(g.id, isAdmin);
            } catch (_) {
              return MapEntry(g.id, false);
            }
          }),
        );
        adminMap = Map.fromEntries(entries);
      } catch (_) {
        adminMap = {};
      }
      final userId = AppServices.instance.auth.currentUserId;
      if (fetchedGroups.isNotEmpty) {
        unawaited(PendingJoinStore.clear(userId));
      } else {
        unawaited(_refreshPendingApproval(userId));
      }
      if (!mounted) return;
      setState(() {
        groups = fetchedGroups;
        _groupAdminStatus = adminMap;
        if (fetchedGroups.isNotEmpty) {
          _pendingApprovalGroupName = null;
        }
      });

      if (widget.autoOpenGroup && !_autoOpened && fetchedGroups.isNotEmpty) {
        GroupModel? target;
        if (fetchedGroups.length == 1) {
          target = fetchedGroups.first;
        } else {
          final lastId = await LastGroupStore.read(
            AppServices.instance.auth.currentUserId,
          );
          if (lastId != null) {
            for (final g in fetchedGroups) {
              if (g.id == lastId) {
                target = g;
                break;
              }
            }
          }
        }
        if (target != null && mounted) {
          _autoOpened = true;
          _openGroup(target);
        }
      }
    } catch (e) {
      debugPrint("Error loading groups: $e");
      if (mounted) {
        setState(() {
          _hasConnectionError = true;
        });
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // --- UNIFIED DIALOG: CREATE OR EDIT ---
  Future<void> _showGroupDialog({int? index}) async {
    if (AppServices.instance.features.isReadOnly) return;
    final bool isEditing = index != null;
    final group = isEditing ? groups[index] : null;

    final name = await showGroupFormSheet(
      context,
      initialName: isEditing ? group!.name : null,
    );
    if (name == null || !mounted) return;

    setState(() => isLoading = true);
    try {
      if (isEditing) {
        final updatedGroup = group!.copyWith(name: name);
        await AppServices.instance.groups.updateGroup(updatedGroup);
      } else {
        await AppServices.instance.groups.createGroup(
          name: name,
          adminPlayerName: widget.suggestedName,
        );
      }
      await _loadGroups();
    } catch (e) {
      debugPrint('Error saving group: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _deleteGroup(int index) async {
    if (AppServices.instance.features.isReadOnly) return;
    final sure = await showAppConfirmDialog(
      context,
      title: 'Excluir Grupo?',
      message: 'Tem certeza? Isso removerá o grupo e todos os dados associados.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!sure || !mounted) return;

    setState(() => isLoading = true);
    try {
      final deletedId = groups[index].id;
      await AppServices.instance.groups.deleteGroup(deletedId);
      final userId = AppServices.instance.auth.currentUserId;
      final saved = await LastGroupStore.read(userId);
      if (saved == deletedId) {
        await LastGroupStore.clear(userId);
      }
      await _loadGroups();
    } catch (e) {
      debugPrint('Error deleting group: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // --- DRAWER HELPERS ---

  Widget _buildDrawerTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.controlRadius),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
        ),
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: tokens.accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(tokens.controlRadius),
          ),
          child: Icon(icon, color: tokens.accentText, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(color: tokens.textMuted, fontSize: 12),
        ),
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: tokens.textMuted.withValues(alpha: 0.5),
          size: 20,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = _activeGroup;
    if (active != null) {
      return PopScope(
        canPop: !_openedFromGroupList,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          setState(() {
            _activeGroup = null;
            _openedFromGroupList = false;
            _autoOpened = true;
          });
          unawaited(_loadGroups());
        },
        child: GroupDashboardScreen(
          key: ValueKey(active.id),
          groupId: active.id,
          groupName: active.name,
          teamStyleLeft: active.teamStyleLeft,
          teamStyleRight: active.teamStyleRight,
          fromCache: _activeGroupFromCache,
          suggestedName: widget.suggestedName,
          onSwitchGroup: (_) {
            setState(() {
              _activeGroup = null;
              _openedFromGroupList = false;
              _autoOpened = true;
            });
            unawaited(_loadGroups());
          },
          onGroupCreated: (created) {
            setState(() {
              _activeGroup = created;
              _activeGroupFromCache = false;
              _openedFromGroupList = false;
              _autoOpened = true;
            });
          },
        ),
      );
    }

    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,

      drawer: Drawer(
        backgroundColor: tokens.bg,
        width: MediaQuery.of(context).size.width * 0.8,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
              decoration: BoxDecoration(
                color: tokens.headerGradient == null ? tokens.headerBg : null,
                gradient: tokens.headerGradient,
                border: Border(
                  bottom: BorderSide(
                    color: tokens.headerBorderWidth > 0
                        ? tokens.headerBorderColor
                        : tokens.border,
                    width: tokens.headerBorderWidth > 0
                        ? tokens.headerBorderWidth
                        : tokens.borderWidth,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      color: tokens.headerText.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: tokens.headerText.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: Image.asset(
                      'assets/images/logo.png',
                      width: 44,
                      height: 44,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'App do Fut',
                    style: tokens.displayStyle(
                      fontSize: 22,
                      color: tokens.headerText,
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 20,
                ),
                children: [
                  if (AppServices.instance.features.hasMembershipManagement)
                    _buildDrawerTile(
                      icon: Icons.group_add_rounded,
                      title: 'Entrar com código',
                      subtitle: 'Solicitar entrada com um código de convite',
                      onTap: () {
                        Navigator.pop(context);
                        _openJoinGroupScreen();
                      },
                    ),
                  _buildDrawerTile(
                    icon: Icons.logout_rounded,
                    title: 'Sair',
                    subtitle: AppServices.instance.auth.currentUserEmail ?? '',
                    onTap: () async {
                      Navigator.pop(context);
                      await _signOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),

      appBar: AppBar(
        backgroundColor:
            tokens.headerGradient == null ? tokens.headerBg : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(decoration: BoxDecoration(gradient: tokens.headerGradient))
            : null,
        iconTheme: IconThemeData(color: tokens.headerText),
        elevation: 0,
        title: Text(
          tokens.formatTitle('Meus Grupos'),
          style: tokens.displayStyle(
            fontSize: 20,
            color: tokens.headerText,
          ),
        ),
        centerTitle: true,
        actions: [
          OutboxStatusAction(iconColor: tokens.headerText),
        ],
      ),

      body: isLoading
          ? Center(
              child: CircularProgressIndicator(color: tokens.accent),
            )
          : groups.isEmpty && _pendingApprovalGroupName != null
          ? PendingApprovalScreen(
              groupName: _pendingApprovalGroupName!,
              userEmail: AppServices.instance.auth.currentUserEmail,
              isRefreshing: isLoading,
              onRefresh: () async {
                final messenger = ScaffoldMessenger.of(context);
                await _loadGroups();
                if (mounted &&
                    groups.isEmpty &&
                    _pendingApprovalGroupName != null) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Ainda aguardando aprovação do organizador.'),
                    ),
                  );
                }
              },
              onSignOut: _signOut,
            )
          : groups.isEmpty
          ? Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 60,
                                height: 60,
                                decoration: BoxDecoration(
                                  color: tokens.accentSoft,
                                  borderRadius:
                                      BorderRadius.circular(tokens.cardRadius),
                                  border: Border.all(
                                    color: tokens.border,
                                    width: tokens.borderWidth,
                                  ),
                                ),
                                child: Icon(
                                  Icons.groups_rounded,
                                  color: tokens.accentText,
                                  size: 32,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Você ainda não está em nenhum grupo',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: tokens.bodyFontFamily,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Peça o código de convite ao organizador ou crie um novo grupo para a sua pelada.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontFamily: tokens.bodyFontFamily,
                                fontSize: 13,
                                height: 1.45,
                                color: tokens.textMuted,
                              ),
                            ),
                            if (_hasConnectionError) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Sem conexão.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: tokens.warning),
                              ),
                            ] else if (AppServices
                                .instance.groups.lastLoadFromCache) ...[
                              const SizedBox(height: 10),
                              Text(
                                'Sem conexão. Mostrando dados salvos.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: tokens.textMuted),
                              ),
                            ],
                            const SizedBox(height: 22),
                            if (AppServices
                                .instance.features.hasMembershipManagement)
                              SizedBox(
                                height: 48,
                                child: FilledButton.icon(
                                  onPressed: _openJoinGroupScreen,
                                  icon: Icon(
                                    Icons.group_add_rounded,
                                    size: 20,
                                    color: tokens.onAccent,
                                  ),
                                  label: const Text(
                                    'Entrar com código de convite',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: tokens.accent,
                                      foregroundColor: tokens.onAccent,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(
                                          tokens.controlRadius,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            if (!AppServices.instance.features.isReadOnly) ...[
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 48,
                                child: OutlinedButton.icon(
                                  key: const Key('empty_create_group_button'),
                                  onPressed: () => _showGroupDialog(),
                                  icon: Icon(
                                    Icons.add_rounded,
                                    size: 20,
                                    color: tokens.accentText,
                                  ),
                                  label: Text(
                                    'Criar meu grupo',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: tokens.accentText,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(
                                      color: tokens.border,
                                      width: tokens.borderWidth,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        tokens.controlRadius,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if ((AppServices.instance.auth.currentUserEmail ?? '')
                          .isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Text(
                          'Conectado como ${AppServices.instance.auth.currentUserEmail}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: tokens.bodyFontFamily,
                            fontSize: 12,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            )
          : Column(
              children: [
                if (AppServices.instance.groups.lastLoadFromCache)
                  Padding(
                    padding: const EdgeInsets.only(top: 12, bottom: 4),
                    child: Text(
                      "Sem conexão. Mostrando dados salvos.",
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: groups.length,
                    itemBuilder: (context, index) {
                      final group = groups[index];

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        child: Material(
                          color: tokens.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.cardRadius),
                            side: BorderSide(
                              color: tokens.border,
                              width: tokens.borderWidth,
                            ),
                          ),
                          elevation: 0,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(tokens.cardRadius),
                            onTap: () => _openGroup(group, fromList: true),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              leading: CircleAvatar(
                                backgroundColor: tokens.accent,
                                child: Icon(
                                  Icons.groups,
                                  color: tokens.onAccent,
                                ),
                              ),
                              title: Text(
                                group.name,
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                              subtitle: Text(
                                "Toque para ver elenco e jogos",
                                style: TextStyle(
                                  color: tokens.textMuted,
                                  fontSize: 13,
                                ),
                              ),
                              trailing: !AppServices.instance.features.canAdminister(
                                      _groupAdminStatus[group.id] ?? false)
                                  ? null
                                  : PopupMenuButton(
                                      icon: Icon(
                                        Icons.more_vert,
                                        color: tokens.textMuted,
                                      ),
                                      color: tokens.surface,
                                      onSelected: (value) async {
                                        if (value == 'edit') {
                                          final confirmed = await confirmAdminAction(
                                            context,
                                            motivo: 'editar grupo',
                                          );
                                          if (!confirmed || !context.mounted) return;
                                          _showGroupDialog(index: index);
                                        }
                                        if (value == 'delete') {
                                          final confirmed = await confirmAdminAction(
                                            context,
                                            motivo: 'excluir grupo',
                                          );
                                          if (!confirmed || !context.mounted) return;
                                          _deleteGroup(index);
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Text(
                                            'Editar',
                                            style: TextStyle(color: tokens.textPrimary),
                                          ),
                                        ),
                                        PopupMenuItem(
                                          value: 'delete',
                                          child: Text(
                                            'Excluir',
                                            style: TextStyle(color: tokens.error),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

      floatingActionButton: AppServices.instance.features.isReadOnly ||
              (groups.isEmpty && _pendingApprovalGroupName != null)
          ? null
          : FloatingActionButton(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              elevation: 4,
              shape: const CircleBorder(),
              onPressed: () => _showGroupDialog(),
              child: Icon(Icons.add, color: tokens.onAccent, size: 30),
            ),
    );
  }
}
