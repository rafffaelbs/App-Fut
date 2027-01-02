import 'package:flutter/material.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/screens/web/home_dashboard_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/screens/join_group_screen.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/services/admin_action_gate.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:app_do_fut/services/last_group_store.dart';
import 'package:app_do_fut/services/pending_join_store.dart';
import 'package:app_do_fut/services/team_style_manager.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/widgets/shared/app_confirm_dialog.dart';
import 'package:app_do_fut/widgets/shared/group_form_sheet.dart';
import 'package:app_do_fut/widgets/shared/group_menu_drawer.dart';
import 'package:app_do_fut/widgets/shared/notifications_sheet.dart';
import 'package:app_do_fut/widgets/shared/app_appearance_section.dart';
import 'package:app_do_fut/widgets/shared/app_page_header.dart';
import 'package:app_do_fut/widgets/shared/app_theme_background.dart';
import 'package:app_do_fut/widgets/shared/outbox_status_action.dart';
import 'package:app_do_fut/widgets/shared/web_auth_action.dart';

class GroupDashboardScreen extends StatefulWidget {
  final String groupId;
  final String groupName;
  final String? teamStyleLeft;
  final String? teamStyleRight;
  final bool fromCache;
  final String? suggestedName;
  final void Function(BuildContext context)? onSwitchGroup;
  final void Function(GroupModel created)? onGroupCreated;

  const GroupDashboardScreen({
    super.key,
    required this.groupId,
    required this.groupName,
    this.teamStyleLeft,
    this.teamStyleRight,
    this.fromCache = false,
    this.suggestedName,
    this.onSwitchGroup,
    this.onGroupCreated,
  });

  @override
  State<GroupDashboardScreen> createState() => _GroupDashboardScreenState();
}

class _GroupDashboardScreenState extends State<GroupDashboardScreen> {
  int _currentIndex = 0;
  bool _isAdmin = false;
  bool _checkingAdmin = true;
  String? _myPlayerId;
  String? _myPlayerName;
  int _unreadNotifs = 0;
  int _authRevision = 0;
  late String _groupName;

  @override
  void initState() {
    super.initState();
    _groupName = widget.groupName;
    _applyInitialTeamStyles();
    _checkAdmin();
    _loadUserProfileAndNotifs();
    _syncGroupTeamStyles();
    DashboardStore.instance.status.addListener(_onDashboardStatusChange);
    // Carga inicial: puxa elenco, peladas, histórico e calcula as notas uma
    // vez. Roda em segundo plano; a pelada usa esse snapshot local.
    GroupBootstrap.instance.prefetch(widget.groupId, force: true);
  }

  @override
  void dispose() {
    DashboardStore.instance.status.removeListener(_onDashboardStatusChange);
    super.dispose();
  }

  void _onDashboardStatusChange() {
    if (DashboardStore.instance.status.value == DashboardStatus.ready) {
      _updateUnreadCount();
    }
  }

  Future<void> _loadUserProfileAndNotifs() async {
    if (kIsWeb || !AppServices.instance.features.hasAuth) return;
    try {
      final membership =
          await AppServices.instance.members.getMyMembership(widget.groupId);
      if (membership != null && mounted) {
        setState(() {
          _myPlayerId = membership.playerId;
          _myPlayerName =
              membership.player?.name ?? membership.player?.displayName;
        });
        await _updateUnreadCount();
      }
    } catch (_) {}
  }

  Future<void> _updateUnreadCount() async {
    if (_myPlayerId == null) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSeenStr =
          prefs.getString('last_seen_notif_${widget.groupId}_$_myPlayerId');
      final lastSeen =
          lastSeenStr != null ? DateTime.tryParse(lastSeenStr) : null;
      final updates = DashboardStore.instance.data?.updates ?? [];
      final myUpdates =
          updates.where((u) => u.playerId == _myPlayerId).toList();
      int unread = 0;
      for (final u in myUpdates) {
        if (lastSeen == null || u.date.isAfter(lastSeen)) {
          unread++;
        }
      }
      if (mounted) {
        setState(() => _unreadNotifs = unread);
      }
    } catch (_) {}
  }

  void _openNotifications() {
    if (_myPlayerId == null) return;
    final updates = DashboardStore.instance.data?.updates ?? [];
    final myUpdates =
        updates.where((u) => u.playerId == _myPlayerId).toList();
    NotificationsSheet.show(
      context: context,
      groupId: widget.groupId,
      myPlayerId: _myPlayerId!,
      playerName: _myPlayerName ?? 'Você',
      myUpdates: myUpdates,
      onCleared: () {
        if (mounted) setState(() => _unreadNotifs = 0);
      },
    );
  }

  void _applyInitialTeamStyles() {
    if (widget.teamStyleLeft == null && widget.teamStyleRight == null) return;
    TeamStyleManager.instance.applyFromGroup(
      groupId: widget.groupId,
      left: widget.teamStyleLeft,
      right: widget.teamStyleRight,
      persist: !AppServices.instance.features.isReadOnly,
    );
  }

  Future<void> _syncGroupTeamStyles() async {
    final features = AppServices.instance.features;
    if (!features.hasAuth || features.isReadOnly) return;
    try {
      final mgr = TeamStyleManager.instance;
      if (await mgr.hasPendingSync(widget.groupId)) {
        final flushed = await mgr.flushPendingForGroup(
          widget.groupId,
          send: (groupId, {required left, required right}) async {
            await AppServices.instance.groups.updateGroupTeamStyles(
              groupId,
              left: left,
              right: right,
            );
          },
        );
        if (!flushed) {
          // Continua pendente: não sobrescreve o uniforme local.
          return;
        }
      }
      final groups = await AppServices.instance.groups.getMyGroups();
      for (final g in groups) {
        if (g.id == widget.groupId) {
          await mgr.applyFromGroup(
            groupId: widget.groupId,
            left: g.teamStyleLeft,
            right: g.teamStyleRight,
          );
          break;
        }
      }
    } catch (_) {}
  }

  Future<void> _refreshGroup() async {
    await Future.wait([
      _syncGroupTeamStyles(),
      DashboardStore.instance.ensure(widget.groupId, force: true),
    ]);
  }

  Future<void> _checkAdmin() async {
    // Fail-safe: qualquer erro na checagem = não é admin = sem engrenagem.
    bool isAdmin = false;
    try {
      isAdmin = await AppServices.instance.permissions.isAdmin(widget.groupId);
    } catch (_) {
      isAdmin = false;
    }
    if (mounted) {
      setState(() {
        _isAdmin = isAdmin;
        _checkingAdmin = false;
      });
    }
  }

  /// Abre a tela de perfil (a mesma usada no Elenco/Ranking) já com o
  /// jogador do usuário logado, sem precisar passar pela lista do Elenco.
  Future<void> _openMyProfile() async {
    final membership = await AppServices.instance.members.getMyMembership(widget.groupId);
    if (!mounted) return;

    if (membership == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não encontramos seu perfil de jogador neste grupo.')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PlayerDetailScreen(
          groupId: widget.groupId,
          playerId: membership.playerId,
          initialPlayerName: membership.player?.name,
          playerIcon: membership.player?.avatarUrl,
        ),
      ),
    );
  }

  void _switchGroup() {
    if (widget.onSwitchGroup != null) {
      widget.onSwitchGroup!(context);
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  Future<void> _openJoinWithCode() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => JoinGroupScreen(defaultName: widget.suggestedName ?? ''),
      ),
    );
  }

  Future<void> _createGroup() async {
    if (AppServices.instance.features.isReadOnly) return;
    final name = await showGroupFormSheet(context);
    if (name == null || !mounted) return;
    try {
      final created = await AppServices.instance.groups.createGroup(
        name: name,
        adminPlayerName: widget.suggestedName,
      );
      await LastGroupStore.save(
        AppServices.instance.auth.currentUserId,
        created.id,
      );
      if (!mounted) return;
      if (widget.onGroupCreated != null) {
        widget.onGroupCreated!(created);
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => GroupDashboardScreen(
              groupId: created.id,
              groupName: created.name,
              suggestedName: widget.suggestedName,
              onSwitchGroup: widget.onSwitchGroup,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _editGroup() async {
    if (!AppServices.instance.features.canAdminister(_isAdmin)) return;
    final confirmed = await confirmAdminAction(
      context,
      motivo: 'editar grupo',
    );
    if (!confirmed || !mounted) return;
    final newName = await showGroupFormSheet(context, initialName: _groupName);
    if (newName == null || !mounted) return;
    try {
      final updated = await AppServices.instance.groups.updateGroup(
        GroupModel(id: widget.groupId, name: newName),
      );
      if (mounted) {
        setState(() => _groupName = updated.name);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _deleteGroup() async {
    if (!AppServices.instance.features.canAdminister(_isAdmin)) return;
    final confirmed = await confirmAdminAction(
      context,
      motivo: 'excluir grupo',
    );
    if (!confirmed || !mounted) return;
    final sure = await showAppConfirmDialog(
      context,
      title: 'Excluir Grupo?',
      message: 'Tem certeza? Isso removerá o grupo e todos os dados associados.',
      confirmLabel: 'Excluir',
      destructive: true,
    );
    if (!sure || !mounted) return;
    try {
      await AppServices.instance.groups.deleteGroup(widget.groupId);
      final userId = AppServices.instance.auth.currentUserId;
      final saved = await LastGroupStore.read(userId);
      if (saved == widget.groupId) {
        await LastGroupStore.clear(userId);
      }
      if (!mounted) return;
      _switchGroup();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // A aba "Início" é a primeira (site e app). Fica viva (Offstage) para não
    // ser recriada ao trocar de aba.
    final List<Widget> screens = [
      const SizedBox.shrink(),
      SessionsScreen(groupId: widget.groupId), 
      PlayersScreen(groupId: widget.groupId),
      SeasonStatsScreen(groupId: widget.groupId),
    ];

    final tokens = context.appTokens;
    final features = AppServices.instance.features;
    final showGroupMenu = features.hasAuth && !features.isReadOnly;
    final List<String> titles = ["Início", "Peladas", "Elenco", "Estatísticas"];
    final rawTitle = titles[_currentIndex];
    final displayTitle = tokens.formatTitle(rawTitle);

    return Scaffold(
      backgroundColor: tokens.bg,
      drawer: showGroupMenu
          ? GroupMenuDrawer(
              groupName: _groupName,
              isAdmin: _isAdmin,
              onSwitchGroup: _switchGroup,
              onJoinWithCode: _openJoinWithCode,
              onCreateGroup: _createGroup,
              onEditGroup: _editGroup,
              onDeleteGroup: _deleteGroup,
              onSignOut: () async {
                final userId = AppServices.instance.auth.currentUserId;
                await PendingJoinStore.clear(userId);
                await AppServices.instance.auth.signOut();
              },
            )
          : null,
      appBar: AppBar(
        backgroundColor: appHeaderBackgroundColor(tokens),
        flexibleSpace: appHeaderFlexibleSpace(tokens),
        shape: appHeaderShape(tokens),
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          displayTitle,
          style: tokens.displayStyle(
            fontSize: 20,
            color: tokens.headerText,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(
            tokens.headerBorderWidth > 0 ? tokens.headerBorderWidth : 3,
          ),
          child: ValueListenableBuilder<BootstrapStatus>(
            valueListenable: GroupBootstrap.instance.status,
            builder: (context, st, child) => st == BootstrapStatus.loading
                ? LinearProgressIndicator(
                    minHeight: 3,
                    color: tokens.accent,
                    backgroundColor: Colors.transparent,
                  )
                : st == BootstrapStatus.offline
                    ? Container(height: 3, color: tokens.warning)
                    : (buildAppHeaderBottomBar(tokens) ??
                        const SizedBox.shrink()),
          ),
        ),
        actions: [
          if (showGroupMenu)
            OutboxStatusAction(iconColor: tokens.headerText),
          // Sem Configurações (site e membro comum), a aparência fica num
          // ícone discreto aqui.
          if (AppServices.instance.features.isReadOnly ||
              (!_checkingAdmin &&
                  !AppServices.instance.features.canAdminister(_isAdmin)))
            IconButton(
              icon: Icon(Icons.palette_outlined, color: tokens.headerText),
              tooltip: 'Aparência',
              onPressed: () => showAppearanceSheet(
                context,
                storageLabel: AppServices.instance.features.isReadOnly
                    ? 'neste navegador'
                    : 'neste aparelho',
              ),
            ),
          if (AppServices.instance.features.isReadOnly)
            WebAuthAction(
              groupId: widget.groupId,
              groupName: _groupName,
              onAuthChanged: () {
                if (mounted) {
                  setState(() => _authRevision++);
                }
              },
            ),
          if (!kIsWeb && AppServices.instance.features.hasAuth && _myPlayerId != null)
            IconButton(
              icon: Badge(
                isLabelVisible: _unreadNotifs > 0,
                label: Text('$_unreadNotifs', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                backgroundColor: tokens.error,
                child: Icon(Icons.notifications_outlined, color: tokens.headerText),
              ),
              tooltip: 'Notificações',
              onPressed: _openNotifications,
            ),
          if (AppServices.instance.features.hasAuth)
            IconButton(
              icon: Icon(Icons.account_circle, color: tokens.headerText),
              tooltip: 'Meu Perfil',
              onPressed: _openMyProfile,
            ),
          // Engrenagem (Peladas / Elenco / Estatísticas): só admin vê (se features permitir).
          if (!_checkingAdmin && AppServices.instance.features.canAdminister(_isAdmin))
            IconButton(
              icon: Icon(Icons.settings, color: tokens.headerText),
              tooltip: 'Configurações',
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => SettingsScreen(
                      groupId: widget.groupId,
                      isAdmin: _isAdmin,
                    ),
                  ),
                );
                if (mounted) {
                  _syncGroupTeamStyles();
                }
              },
            ),
        ],
      ),

      body: AppThemeBackground(
        child: Column(
          children: [
            if (showGroupMenu &&
                (widget.fromCache || AppServices.instance.groups.lastLoadFromCache))
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                color: tokens.warning.withValues(alpha: 0.16),
                child: Text(
                  'Sem conexão. Mostrando dados salvos.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
              ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Offstage(
                    offstage: _currentIndex != 0,
                    child: HomeDashboardScreen(
                      key: ValueKey('home_$_authRevision'),
                      groupId: widget.groupId,
                      groupName: _groupName,
                      onRefresh: _refreshGroup,
                    ),
                  ),
                  if (_currentIndex != 0) screens[_currentIndex],
                ],
              ),
            ),
          ],
        ),
      ),

      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border(
            top: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
        ),
        child: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          showSelectedLabels: true,
          showUnselectedLabels: true,
          backgroundColor: tokens.surface,
          elevation: 0,
          selectedItemColor: tokens.accent,
          unselectedItemColor: tokens.textMuted,
          selectedLabelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          unselectedLabelStyle: const TextStyle(fontSize: 12),
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: "Início"),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_month),
              label: "Peladas",
            ),
            BottomNavigationBarItem(icon: Icon(Icons.groups), label: "Elenco"),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: "Estatísticas"),
          ],
        ),
      ),
    );
  }
}
