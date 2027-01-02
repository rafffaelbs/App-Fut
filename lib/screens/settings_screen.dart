import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/constants.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../services/avatar_style_manager.dart';
import '../services/team_style_manager.dart';
import '../models/team_style.dart';
import '../widgets/shared/team_kit_icon.dart';
import '../constants/support_config.dart';
import '../widgets/shared/app_appearance_section.dart';
import '../widgets/shared/support_project_section.dart';
import 'manage_badges_screen.dart';
import 'admin_debug_screen.dart';
import 'backup_screen.dart';
import 'manage_members_screen.dart';
import 'manage_seasons_screen.dart';
import 'manage_voting_screen.dart';
import 'manage_join_requests_screen.dart';
import 'manage_formations_screen.dart';
import 'action_logs_screen.dart';
import 'conflicts_screen.dart';
import 'share_link_screen.dart';
import '../domain/services/auth_service.dart';
import '../services/admin_action_gate.dart';
import '../services/screen_wakelock_service.dart';
import '../widgets/shared/google_auth_helpers.dart';
import '../widgets/shared/google_g_icon.dart';

class SettingsScreen extends StatefulWidget {
  final String groupId;
  final bool isAdmin;
  final String supportPixKey;
  final String supportSyncFormUrl;
  final Future<bool> Function(String url)? onOpenSupportUrl;

  const SettingsScreen({
    super.key,
    required this.groupId,
    this.isAdmin = false,
    this.supportPixKey = kSupportPixKey,
    this.supportSyncFormUrl = kSupportSyncFormUrl,
    this.onOpenSupportUrl,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  bool _isLoading = true;

  // Preferências simples
  bool _showRadar = true;
  bool _confirmTimerEnabled = true;
  bool _queueBalanceEnabled = kDefaultQueueBalanceEnabled;
  bool _keepScreenOn = kDefaultKeepScreenOn;

  // Comportamentos padrão da partida
  bool _pitchHorizontal = true;
  bool _requireGk = kDefaultRequireGk;
  bool _useCards = false;

  // Estilos de rating no avatar
  AvatarRatingStyle _rankingStyle = AvatarRatingStyle.background;
  AvatarRatingStyle _dashboardStyle = AvatarRatingStyle.background;
  AvatarRatingStyle _statsStyle = AvatarRatingStyle.background;
  AvatarRatingStyle _matchStyle = AvatarRatingStyle.halo;

  // Segurança do administrador
  String _adminGateMode = AdminGatePrefs.modeDevice;
  bool _hasAdminPassword = false;
  int _pendingConflictsCount = 0;
  bool _linkingGoogle = false;
  bool _wasGoogleLinked = false;
  StreamSubscription<void>? _authSub;
  bool _isVoteManager = false;
  String? _teamStyleSyncError;

  bool get _savesTeamStyleToGroup =>
      AppServices.instance.features.hasAuth &&
      !AppServices.instance.features.isReadOnly;

  bool get _canSyncTeamStyleToGroup =>
      _savesTeamStyleToGroup &&
      AppServices.instance.features.canAdminister(widget.isAdmin);

  @override
  void initState() {
    super.initState();
    _wasGoogleLinked = AppServices.instance.auth.hasGoogleIdentity;
    WidgetsBinding.instance.addObserver(this);
    _authSub = AppServices.instance.auth.authStateUpdates.listen(
      (_) => _handleAuthStateUpdate(),
      onError: _handleAuthStateError,
    );
    _loadPendingConflicts();
    _loadVoteManagerStatus();
    _loadPreferences();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshGoogleLinkStatus());
    }
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _refreshGoogleLinkStatus() async {
    await AppServices.instance.auth.refreshSession();
    _handleAuthStateUpdate();
  }

  void _handleAuthStateUpdate() {
    if (!mounted) return;
    final nowLinked = AppServices.instance.auth.hasGoogleIdentity;
    setState(() => _linkingGoogle = false);
    if (nowLinked && !_wasGoogleLinked) {
      _wasGoogleLinked = true;
      if (_isCurrentRoute) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conta Google conectada!')),
        );
      }
    }
  }

  void _handleAuthStateError(Object error, StackTrace _) {
    // Erros vindos do stream são exibidos uma única vez na raiz do app (AuthGate)
    // para evitar reexibição de erros antigos do ReplaySubject.
    if (!mounted) return;
    if (_linkingGoogle) {
      setState(() => _linkingGoogle = false);
    }
  }

  Future<void> _loadVoteManagerStatus() async {
    final voting = AppServices.instance.voting;
    final features = AppServices.instance.features;
    if (voting == null || features.isReadOnly || !features.hasAuth) return;
    try {
      final state = await voting.getVoteState(widget.groupId);
      if (mounted) {
        setState(() => _isVoteManager = state.isManager);
      }
    } catch (_) {
      if (mounted) setState(() => _isVoteManager = false);
    }
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    await AvatarStyleManager.instance.load();
    final gate = AdminActionGate.instance;
    final gateMode = await gate.getMode();
    final hasPass = await gate.hasPasswordConfigured();

    if (!mounted) return;
    setState(() {
      _adminGateMode = gateMode;
      _hasAdminPassword = hasPass;
      _showRadar = prefs.getBool('show_radar_chart') ?? true;
      _confirmTimerEnabled = prefs.getBool(kPrefConfirmTimerEnabled) ?? true;
      _queueBalanceEnabled =
          prefs.getBool(kPrefQueueBalanceEnabled) ?? kDefaultQueueBalanceEnabled;
      _keepScreenOn =
          prefs.getBool(kPrefKeepScreenOn) ?? kDefaultKeepScreenOn;
      _pitchHorizontal = prefs.getBool('pitch_horizontal') ?? true;
      _requireGk = prefs.getBool('require_gk') ?? kDefaultRequireGk;
      _useCards = prefs.getBool('pitch_use_cards') ??
          (!(prefs.getBool('pitch_use_chips') ?? true));

      _rankingStyle = AvatarStyleManager.instance.rankingStyle;
      _dashboardStyle = AvatarStyleManager.instance.dashboardStyle;
      _statsStyle = AvatarStyleManager.instance.statsStyle;
      _matchStyle = AvatarStyleManager.instance.matchStyle;

      _isLoading = false;
    });
  }

  Widget _buildSectionHeader(String title, {String? subtitle}) {
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              color: tokens.accentText,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.1,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubsectionLabel(String title, {String? subtitle}) {
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNavigationTile({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          trailing: Icon(Icons.chevron_right, color: tokens.textMuted),
          onTap: onTap,
        ),
      ),
    );
  }

  Widget _buildSwitchCard({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required ValueChanged<bool> onChanged,
  }) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: SwitchListTile(
          activeThumbColor: tokens.accent,
          secondary: Icon(icon, color: tokens.accentText, size: 22),
          title: Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          value: value,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildAvatarStyleSelector(
    String label,
    AvatarRatingStyle current,
    ValueChanged<AvatarRatingStyle> onChanged,
  ) {
    final tokens = context.appTokens;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SegmentedButton<AvatarRatingStyle>(
            segments: const [
              ButtonSegment(
                value: AvatarRatingStyle.off,
                label: Text('Off', style: TextStyle(fontSize: 11)),
              ),
              ButtonSegment(
                value: AvatarRatingStyle.halo,
                label: Text('Auréola', style: TextStyle(fontSize: 11)),
              ),
              ButtonSegment(
                value: AvatarRatingStyle.background,
                label: Text('Fundo', style: TextStyle(fontSize: 11)),
              ),
            ],
            selected: {current},
            onSelectionChanged: (set) {
              if (set.isNotEmpty) onChanged(set.first);
            },
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return tokens.accent;
                }
                return tokens.surfaceAlt;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return tokens.onAccent;
                }
                return tokens.textMuted;
              }),
              side: WidgetStateProperty.all(BorderSide(color: tokens.border)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarStyleSection() {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
                child: Icon(
                  Icons.palette_outlined,
                  color: tokens.accentText,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destaque de Rating nos Ícones',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Escolha se os avatares usam auréola externa, fundo colorido pelo rating ou sem destaque.',
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: 10),
          _buildAvatarStyleSelector(
            'Ranking & Elenco',
            _rankingStyle,
            (val) async {
              setState(() => _rankingStyle = val);
              await AvatarStyleManager.instance.setStyle(AvatarContext.ranking, val);
            },
          ),
          _buildAvatarStyleSelector(
            'Dashboard (Início)',
            _dashboardStyle,
            (val) async {
              setState(() => _dashboardStyle = val);
              await AvatarStyleManager.instance.setStyle(AvatarContext.dashboard, val);
            },
          ),
          _buildAvatarStyleSelector(
            'Estatísticas',
            _statsStyle,
            (val) async {
              setState(() => _statsStyle = val);
              await AvatarStyleManager.instance.setStyle(AvatarContext.stats, val);
            },
          ),
          _buildAvatarStyleSelector(
            'Partida (Campo Tático)',
            _matchStyle,
            (val) async {
              setState(() => _matchStyle = val);
              await AvatarStyleManager.instance.setStyle(AvatarContext.match, val);
            },
          ),
          const SizedBox(height: 12),
          Text(
            'Atalhos rápidos:',
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                label: Text(
                  'Fundo no Ranking, Auréola na Partida',
                  style: TextStyle(fontSize: 11, color: tokens.textPrimary),
                ),
                backgroundColor: tokens.surfaceAlt,
                side: BorderSide(color: tokens.border),
                onPressed: () async {
                  await AvatarStyleManager.instance.applyPreset(
                    ranking: AvatarRatingStyle.background,
                    dashboard: AvatarRatingStyle.background,
                    stats: AvatarRatingStyle.background,
                    match: AvatarRatingStyle.halo,
                  );
                  setState(() {
                    _rankingStyle = AvatarRatingStyle.background;
                    _dashboardStyle = AvatarRatingStyle.background;
                    _statsStyle = AvatarRatingStyle.background;
                    _matchStyle = AvatarRatingStyle.halo;
                  });
                },
              ),
              ActionChip(
                label: Text(
                  'Tudo Fundo',
                  style: TextStyle(fontSize: 11, color: tokens.textPrimary),
                ),
                backgroundColor: tokens.surfaceAlt,
                side: BorderSide(color: tokens.border),
                onPressed: () async {
                  await AvatarStyleManager.instance.applyPreset(
                    ranking: AvatarRatingStyle.background,
                    dashboard: AvatarRatingStyle.background,
                    stats: AvatarRatingStyle.background,
                    match: AvatarRatingStyle.background,
                  );
                  setState(() {
                    _rankingStyle = AvatarRatingStyle.background;
                    _dashboardStyle = AvatarRatingStyle.background;
                    _statsStyle = AvatarRatingStyle.background;
                    _matchStyle = AvatarRatingStyle.background;
                  });
                },
              ),
              ActionChip(
                label: Text(
                  'Tudo Auréola',
                  style: TextStyle(fontSize: 11, color: tokens.textPrimary),
                ),
                backgroundColor: tokens.surfaceAlt,
                side: BorderSide(color: tokens.border),
                onPressed: () async {
                  await AvatarStyleManager.instance.applyPreset(
                    ranking: AvatarRatingStyle.halo,
                    dashboard: AvatarRatingStyle.halo,
                    stats: AvatarRatingStyle.halo,
                    match: AvatarRatingStyle.halo,
                  );
                  setState(() {
                    _rankingStyle = AvatarRatingStyle.halo;
                    _dashboardStyle = AvatarRatingStyle.halo;
                    _statsStyle = AvatarRatingStyle.halo;
                    _matchStyle = AvatarRatingStyle.halo;
                  });
                },
              ),
              ActionChip(
                label: Text(
                  'Desligar Tudo',
                  style: TextStyle(fontSize: 11, color: tokens.textPrimary),
                ),
                backgroundColor: tokens.surfaceAlt,
                side: BorderSide(color: tokens.border),
                onPressed: () async {
                  await AvatarStyleManager.instance.applyPreset(
                    ranking: AvatarRatingStyle.off,
                    dashboard: AvatarRatingStyle.off,
                    stats: AvatarRatingStyle.off,
                    match: AvatarRatingStyle.off,
                  );
                  setState(() {
                    _rankingStyle = AvatarRatingStyle.off;
                    _dashboardStyle = AvatarRatingStyle.off;
                    _statsStyle = AvatarRatingStyle.off;
                    _matchStyle = AvatarRatingStyle.off;
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAdminSecuritySection() {
    final tokens = context.appTokens;
    final isDevice = _adminGateMode == AdminGatePrefs.modeDevice;
    final isPassword = _adminGateMode == AdminGatePrefs.modePassword;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                    child: Icon(
                      Icons.shield_outlined,
                      color: tokens.accentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Confirmação de Ações',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Exige confirmação para ações destrutivas (excluir, editar ou limpar dados).',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Divider(color: tokens.border, height: 1),
            ListTile(
              leading: Icon(
                isDevice
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isDevice ? tokens.accent : tokens.textMuted,
              ),
              title: Text(
                'Usar autenticação do aparelho (recomendado)',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Usa a digital, reconhecimento facial ou PIN do celular para autorizar.',
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
              onTap: () async {
                if (isDevice) return;
                final confirmed = await confirmAdminAction(
                  context,
                  motivo: 'mudar para autenticação do aparelho',
                );
                if (!confirmed || !mounted) return;
                await AdminActionGate.instance.setMode(AdminGatePrefs.modeDevice);
                setState(() => _adminGateMode = AdminGatePrefs.modeDevice);
              },
            ),
            ListTile(
              leading: Icon(
                isPassword
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                color: isPassword ? tokens.accent : tokens.textMuted,
              ),
              title: Text(
                'Usar senha',
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: Text(
                'Usa uma senha numérica de 4 dígitos ou mais cadastrada no aplicativo.',
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
              onTap: () async {
                if (isPassword) return;
                final confirmed = await confirmAdminAction(
                  context,
                  motivo: 'mudar para autenticação por senha',
                );
                if (!confirmed || !mounted) return;
                if (!_hasAdminPassword) {
                  final created = await showAdminSetPasswordDialog(context);
                  if (created && mounted) {
                    setState(() {
                      _adminGateMode = AdminGatePrefs.modePassword;
                      _hasAdminPassword = true;
                    });
                  }
                } else {
                  await AdminActionGate.instance.setMode(AdminGatePrefs.modePassword);
                  if (mounted) setState(() => _adminGateMode = AdminGatePrefs.modePassword);
                }
              },
            ),
            if (_hasAdminPassword) ...[
              Divider(color: tokens.border, height: 1),
              ListTile(
                leading: Icon(Icons.password, color: tokens.accentText, size: 20),
                title: Text(
                  'Trocar senha',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Altera a senha de administrador configurada neste celular.',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                trailing: Icon(Icons.chevron_right, color: tokens.textMuted),
                onTap: () async {
                  final confirmed = await confirmAdminAction(
                    context,
                    motivo: 'trocar a senha de administrador',
                  );
                  if (!confirmed || !mounted) return;
                  final changed = await showAdminSetPasswordDialog(context, isReset: true);
                  if (changed && mounted) {
                    setState(() => _hasAdminPassword = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Senha de administrador alterada com sucesso!')),
                    );
                  }
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showSettingsHelpSheet(BuildContext context, {required bool showBackup}) {
    final tokens = context.appTokens;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Icon(Icons.help_outline, color: tokens.accentText, size: 22),
                    const SizedBox(width: 8),
                    Text(
                      'Resumo das Configurações',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Guia rápido das principais opções deste aparelho:',
                  style: TextStyle(color: tokens.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 16),
                _buildHelpItem(
                  icon: Icons.sports_handball,
                  title: 'Obrigatoriedade de Goleiro',
                  description:
                      'Ligado: a partida só começa depois de escolher um goleiro em cada time. Desligado: você pode jogar sem goleiro fixo.',
                ),
                _buildHelpItem(
                  icon: Icons.low_priority,
                  title: 'Fila Equilibrada',
                  description:
                      'Ligado: até 2 vagas podem ir para quem está um pouco atrás na fila para equilibrar os times (quem for pulado entra no próximo jogo). Desligado: a fila segue a ordem de chegada.',
                ),
                _buildHelpItem(
                  icon: Icons.checkroom,
                  title: 'Uniformes dos Times',
                  description: _savesTeamStyleToGroup
                      ? 'Define a cor e o tipo (camisa, colete ou sem camisa) de cada lado na partida, no histórico e nas estatísticas. Administradores salvam para todo o grupo.'
                      : 'Define a cor e o tipo (camisa, colete ou sem camisa) de cada lado na partida, no histórico e nas estatísticas deste aparelho.',
                ),
                if (showBackup)
                  _buildHelpItem(
                    icon: Icons.backup_outlined,
                    title: 'Backup do Banco (.db)',
                    description:
                        'Permite exportar ou importar os dados locais do grupo. Faça isso entre partidas, pois o placar em andamento não entra no arquivo.',
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                    ),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: const Text('Entendi'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHelpItem({
    required IconData icon,
    required String title,
    required String description,
  }) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.accentText, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _loadPendingConflicts() async {
    final repo = AppServices.instance.conflicts;
    if (repo == null) return;
    try {
      final count = await repo.countPending(widget.groupId);
      if (mounted) setState(() => _pendingConflictsCount = count);
    } catch (_) {}
  }

  Future<void> _handleLinkGoogle() async {
    if (_linkingGoogle) return;
    final confirmed = await confirmConnectGoogle(
      context,
      email: AppServices.instance.auth.currentUserEmail,
    );
    if (!confirmed || !mounted) return;
    setState(() => _linkingGoogle = true);
    try {
      await AppServices.instance.auth.linkGoogleIdentity();
      await AppServices.instance.auth.refreshSession();
      _handleAuthStateUpdate();
    } on AppAuthException catch (e) {
      if (mounted) {
        final tokens = context.appTokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: tokens.error),
        );
      }
    } catch (_) {
      // Cancelar no navegador volta ao app sem erro
    } finally {
      if (mounted) setState(() => _linkingGoogle = false);
    }
  }

  Widget _buildGoogleAccountTile() {
    final tokens = context.appTokens;
    final linked = AppServices.instance.auth.hasGoogleIdentity;
    return Container(
      key: const Key('settings_connect_google_tile'),
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tokens.surfaceAlt,
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(color: tokens.border, width: tokens.borderWidth),
            ),
            child: const Center(child: GoogleGIcon(size: 20)),
          ),
          title: Text(
            linked ? 'Conta Google conectada' : 'Conectar com o Google',
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            linked
                ? 'Você já pode entrar usando sua conta Google.'
                : 'Entre com um toque sem precisar digitar senha.',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          trailing: _linkingGoogle
              ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.accent,
                  ),
                )
              : linked
                  ? Icon(Icons.check_circle_rounded, color: tokens.success)
                  : Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
          onTap: (linked || _linkingGoogle) ? null : _handleLinkGoogle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final features = AppServices.instance.features;
    final canAdmin = features.canAdminister(widget.isAdmin);

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg == Colors.transparent
            ? tokens.surface
            : tokens.headerBg,
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          tokens.formatTitle('Configurações'),
          style: tokens.displayStyle(
            fontSize: tokens.style == AppStyle.estadio ? 24 : 20,
            color: tokens.headerText,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        flexibleSpace: tokens.headerGradient != null
            ? Container(
                decoration: BoxDecoration(gradient: tokens.headerGradient),
              )
            : null,
        bottom: tokens.headerBorderWidth > 0
            ? PreferredSize(
                preferredSize: Size.fromHeight(tokens.headerBorderWidth),
                child: Container(
                  height: tokens.headerBorderWidth,
                  color: tokens.headerBorderColor,
                ),
              )
            : null,
        actions: [
          IconButton(
            key: const ValueKey('settings_help_button'),
            icon: Icon(Icons.help_outline, color: tokens.headerText),
            tooltip: 'Ajuda das Configurações',
            onPressed: () => _showSettingsHelpSheet(
              context,
              showBackup: features.hasDbExportImport,
            ),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.only(bottom: 32),
              children: [
                // ── 1. PARTIDA (C1, C2, C5) ──────────────────────────────
                _buildSectionHeader('Partida'),
                _buildSubsectionLabel(
                  'Regras da partida',
                  subtitle: 'Valem para todas as peladas deste celular.',
                ),
                _buildSwitchCard(
                  icon: Icons.sports_handball,
                  title: 'Obrigatoriedade de Goleiro',
                  subtitle:
                      'Ligado: a partida só começa depois de escolher um goleiro em cada time. Desligado: você pode jogar sem goleiro fixo.',
                  value: _requireGk,
                  onChanged: (val) async {
                    setState(() => _requireGk = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('require_gk', val);
                  },
                ),
                _buildSwitchCard(
                  icon: Icons.low_priority,
                  title: 'Fila Equilibrada',
                  subtitle:
                      'Ligado: até 2 vagas podem ir para quem está um pouco atrás na fila para equilibrar os times (quem for pulado entra no próximo jogo). Desligado: a fila segue a ordem de chegada.',
                  value: _queueBalanceEnabled,
                  onChanged: (val) async {
                    setState(() => _queueBalanceEnabled = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(kPrefQueueBalanceEnabled, val);
                  },
                ),
                _buildSwitchCard(
                  icon: Icons.timer_outlined,
                  title: 'Timer de Proteção ao Encerrar',
                  subtitle:
                      'Ligado: bloqueia o botão Confirmar por 3 segundos ao encerrar a partida. Desligado: permite confirmar na hora.',
                  value: _confirmTimerEnabled,
                  onChanged: (val) async {
                    setState(() => _confirmTimerEnabled = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(kPrefConfirmTimerEnabled, val);
                  },
                ),
                _buildSwitchCard(
                  icon: Icons.wb_sunny_outlined,
                  title: 'Manter tela ligada na partida',
                  subtitle:
                      'Ligado: a tela não apaga enquanto a tela da partida ou o modo placar estiverem abertos. Desligado: segue o tempo normal do celular.',
                  value: _keepScreenOn,
                  onChanged: (val) async {
                    setState(() => _keepScreenOn = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(kPrefKeepScreenOn, val);
                    await ScreenWakelockService.instance.setEnabled(val);
                  },
                ),
                _buildSwitchCard(
                  icon: Icons.crop_landscape,
                  title: 'Campo Tático Horizontal',
                  subtitle:
                      'Ligado: exibe o campinho deitado (horizontal). Desligado: exibe o campinho em pé (vertical).',
                  value: _pitchHorizontal,
                  onChanged: (val) async {
                    setState(() => _pitchHorizontal = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('pitch_horizontal', val);
                  },
                ),
                _buildPitchDisplayFormatCard(),
                _buildSubsectionLabel('Uniformes dos Times'),
                _buildTeamStyleCard(),
                if (canAdmin)
                  _buildNavigationTile(
                    icon: Icons.sports_soccer,
                    iconColor: tokens.success,
                    title: 'Formações Táticas Padrão',
                    subtitle:
                        'Escolha a formação padrão do campo tático para cada tamanho de time (4x4 a 11x11).',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ManageFormationsScreen(groupId: widget.groupId),
                        ),
                      );
                    },
                  ),

                // ── 2. APARÊNCIA (C1) ────────────────────────────────────
                _buildSectionHeader('Aparência'),
                const AppAppearanceSection(),
                _buildAvatarStyleSection(),
                _buildSwitchCard(
                  icon: Icons.radar,
                  title: 'Exibir Gráfico Radar',
                  subtitle:
                      'Ligado: mostra o gráfico de atributos no perfil do jogador e no X1. Desligado: oculta o gráfico.',
                  value: _showRadar,
                  onChanged: (val) async {
                    setState(() => _showRadar = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('show_radar_chart', val);
                  },
                ),

                // ── CONTA (Onda 2: Conectar com o Google) ────────────────
                if (features.hasAuth &&
                    !features.isReadOnly &&
                    (isGoogleAuthSupported ||
                        (_isVoteManager &&
                            AppServices.instance.voting != null))) ...[
                  _buildSectionHeader('Conta'),
                  if (isGoogleAuthSupported) _buildGoogleAccountTile(),
                  if (_isVoteManager && AppServices.instance.voting != null)
                    _buildNavigationTile(
                      icon: Icons.how_to_vote_rounded,
                      iconColor: tokens.accentText,
                      title: 'Gerenciar votação',
                      subtitle:
                          'Abrir, acompanhar, fechar e baixar votos de notas do grupo.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) =>
                                ManageVotingScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                ],

                // ── 3. GRUPO (C1) ────────────────────────────────────────
                if (canAdmin) ...[
                  _buildSectionHeader('Grupo'),
                  _buildNavigationTile(
                    icon: Icons.workspace_premium,
                    iconColor: Colors.amber,
                    title: (!features.hasCosmetics && !features.hasGoalSounds)
                        ? 'Troféus e Insígnias'
                        : (!features.hasCosmetics && features.hasGoalSounds)
                            ? 'Troféus e Sons de Gol'
                            : 'Gerenciamento de Customizáveis',
                    subtitle: (!features.hasCosmetics && !features.hasGoalSounds)
                        ? 'Gerencie insígnias personalizadas do grupo'
                        : (!features.hasCosmetics && features.hasGoalSounds)
                            ? 'Configure troféus e áudios de gol locais do grupo.'
                            : !features.hasGoalSounds
                                ? 'Configure troféus e efeitos visuais do grupo.'
                                : 'Configure áudios de gol, troféus e efeitos visuais do grupo.',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ManageBadgesScreen(groupId: widget.groupId),
                        ),
                      );
                    },
                  ),
                  if (features.hasMembershipManagement)
                    _buildNavigationTile(
                      icon: Icons.admin_panel_settings,
                      iconColor: tokens.success,
                      title: 'Gerenciar Membros',
                      subtitle:
                          'Veja os membros do grupo e defina quem é administrador.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ManageMembersScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                  _buildNavigationTile(
                    icon: Icons.calendar_month,
                    iconColor: tokens.accentText,
                    title: 'Gerenciar Temporadas',
                    subtitle:
                        'Crie, encerre e consulte o histórico das temporadas do grupo.',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                              ManageSeasonsScreen(groupId: widget.groupId),
                        ),
                      );
                    },
                  ),
                  if (features.hasMembershipManagement)
                    _buildNavigationTile(
                      icon: Icons.how_to_reg,
                      iconColor: tokens.success,
                      title: 'Solicitações de Entrada',
                      subtitle:
                          'Aprove ou recuse pedidos de novos jogadores para entrar no grupo.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ManageJoinRequestsScreen(
                                groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                  if (AppServices.instance.shareLinks != null)
                    _buildNavigationTile(
                      icon: Icons.public,
                      iconColor: tokens.accentText,
                      title: 'Link do site',
                      subtitle:
                          'Gere, copie, gire ou desative o link somente leitura do grupo.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ShareLinkScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                  if (features.hasAuditLog)
                    _buildNavigationTile(
                      icon: Icons.history,
                      iconColor: tokens.accentText,
                      title: 'Registro de ações',
                      subtitle:
                          'Veja quem criou, editou ou excluiu itens no grupo.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ActionLogsScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                  if (AppServices.instance.conflicts != null)
                    _buildNavigationTile(
                      icon: Icons.merge_type,
                      iconColor: tokens.accentText,
                      title: _pendingConflictsCount > 0
                          ? 'Revisar conflitos ($_pendingConflictsCount pendente${_pendingConflictsCount > 1 ? 's' : ''})'
                          : 'Revisar conflitos',
                      subtitle:
                          'Partidas repetidas aguardando decisão e possíveis cadastros duplicados.',
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                ConflictsScreen(groupId: widget.groupId),
                          ),
                        );
                        _loadPendingConflicts();
                      },
                    ),

                  // ── 4. SEGURANÇA E DADOS (C1, T4-02) ───────────────────
                  _buildSectionHeader('Segurança e dados'),
                  _buildAdminSecuritySection(),
                  if (features.hasDbExportImport &&
                      AppServices.instance.backup != null)
                    _buildNavigationTile(
                      icon: Icons.backup_outlined,
                      iconColor: tokens.accentText,
                      title: 'Backup do Banco (.db)',
                      subtitle: 'Exportar ou importar os dados locais do aparelho',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                BackupScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                  if (features.hasAdminDebug)
                    _buildNavigationTile(
                      icon: Icons.terminal,
                      iconColor: tokens.success,
                      title: 'Admin & Debug Cache',
                      subtitle:
                          'Ferramentas de diagnóstico, inspeção de cache e testes de conexão.',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) =>
                                AdminDebugScreen(groupId: widget.groupId),
                          ),
                        );
                      },
                    ),
                ],
                if (features.hasDbExportImport &&
                    !features.hasAuth &&
                    (widget.supportPixKey.trim().isNotEmpty ||
                        widget.supportSyncFormUrl.trim().isNotEmpty)) ...[
                  _buildSectionHeader('Projeto'),
                  SupportProjectSection(
                    pixKey: widget.supportPixKey,
                    syncFormUrl: widget.supportSyncFormUrl,
                    onOpenUrl: widget.onOpenSupportUrl,
                  ),
                ],
              ],
            ),
    );
  }

  // ───────────── Uniformes dos times (cor + camisa/colete/sem camisa) ─────────────

  Future<void> _updateTeamStyle(Future<void> Function() applyLocal) async {
    final mgr = TeamStyleManager.instance;
    await applyLocal();
    if (!_canSyncTeamStyleToGroup) return;

    try {
      await AppServices.instance.groups.updateGroupTeamStyles(
        widget.groupId,
        left: mgr.left.encode(),
        right: mgr.right.encode(),
      );
      if (mounted && _teamStyleSyncError != null) {
        setState(() => _teamStyleSyncError = null);
      }
    } catch (_) {
      const msg =
          'Uniforme salvo neste aparelho, mas ainda não foi enviado para o grupo.';
      if (mounted) {
        setState(() => _teamStyleSyncError = msg);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(const SnackBar(content: Text(msg)));
      }
    }
  }

  Widget _buildTeamStyleCard() {
    final mgr = TeamStyleManager.instance;
    final helpText = !_savesTeamStyleToGroup
        ? 'Escolha a cor e o uniforme de cada lado. Vale para a partida, '
            'o histórico e as estatísticas deste aparelho. Os dados salvos '
            'não mudam, só como aparecem.'
        : _canSyncTeamStyleToGroup
            ? 'Escolha a cor e o uniforme de cada lado. Fica salvo para todo '
                'o grupo (partida, histórico e estatísticas). Os dados salvos '
                'não mudam, só como aparecem.'
            : 'Escolha a cor e o uniforme de cada lado. Apenas administradores '
                'alteram o uniforme para todo o grupo; aqui fica salvo neste '
                'aparelho.';
    return ListenableBuilder(
      listenable: mgr,
      builder: (context, _) {
        final tokens = context.appTokens;
        final left = mgr.left;
        final right = mgr.right;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            border: Border.all(color: tokens.border, width: tokens.borderWidth),
            boxShadow: tokens.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                helpText,
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
              if (_teamStyleSyncError != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.cloud_off_rounded,
                        color: tokens.warning, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _teamStyleSyncError!,
                        style: TextStyle(color: tokens.warning, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              _teamStylePreview(left, right),
              if (left.sameLookAs(right)) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.warning_amber_rounded,
                        color: tokens.warning, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Os dois lados estão iguais. Mude um deles para '
                        'conseguir diferenciar.',
                        style:
                            TextStyle(color: tokens.warning, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Divider(color: tokens.border, height: 1),
              const SizedBox(height: 12),
              _teamStyleEditor(
                'Lado esquerdo',
                left,
                (style) => _updateTeamStyle(() => mgr.setLeft(style)),
              ),
              const SizedBox(height: 14),
              _teamStyleEditor(
                'Lado direito',
                right,
                (style) => _updateTeamStyle(() => mgr.setRight(style)),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: () => _updateTeamStyle(mgr.swapSides),
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text('Inverter lados'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.accentText,
                      side: BorderSide(color: tokens.accent),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _updateTeamStyle(mgr.resetToDefault),
                    child: Text('Restaurar padrão',
                        style: TextStyle(color: tokens.textMuted)),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _teamStylePreview(TeamStyle left, TeamStyle right) {
    final tokens = context.appTokens;
    Widget side(TeamStyle s, {required bool alignLeft}) {
      final label = Flexible(
        child: Text(
          s.fullLabel,
          maxLines: 2,
          textAlign: alignLeft ? TextAlign.left : TextAlign.right,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
      final icon = TeamKitIcon(style: s, size: 36);
      return Expanded(
        child: Row(
          mainAxisAlignment:
              alignLeft ? MainAxisAlignment.start : MainAxisAlignment.end,
          children: alignLeft
              ? [icon, const SizedBox(width: 8), label]
              : [label, const SizedBox(width: 8), icon],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        children: [
          side(left, alignLeft: true),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text('x',
                style: TextStyle(color: tokens.textMuted, fontSize: 14)),
          ),
          side(right, alignLeft: false),
        ],
      ),
    );
  }

  Widget _teamStyleEditor(
    String title,
    TeamStyle current,
    Future<void> Function(TeamStyle) onChanged,
  ) {
    final tokens = context.appTokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final kit in TeamKit.values)
              ChoiceChip(
                key: ValueKey('kit_${title}_${kit.id}'),
                label: Text(kit.label, style: const TextStyle(fontSize: 12)),
                selected: current.kit == kit,
                selectedColor: tokens.accent,
                backgroundColor: tokens.surfaceAlt,
                side: BorderSide(
                  color: current.kit == kit ? tokens.accent : tokens.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                ),
                labelStyle: TextStyle(
                  color: current.kit == kit ? tokens.onAccent : tokens.textMuted,
                ),
                onSelected: (_) => onChanged(TeamStyle(kit, current.teamColor)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Opacity(
          opacity: current.kit.usesColor ? 1 : 0.35,
          child: IgnorePointer(
            ignoring: !current.kit.usesColor,
            child: Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final c in TeamColor.values)
                  Tooltip(
                    message: c.label,
                    child: GestureDetector(
                      key: ValueKey('color_${title}_${c.name}'),
                      onTap: () => onChanged(TeamStyle(current.kit, c)),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: c.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: current.teamColor == c
                                ? tokens.accent
                                : tokens.whiteTeamBorder
                                    .withValues(alpha: 0.7),
                            width: current.teamColor == c ? 3 : 1,
                          ),
                        ),
                        child: current.teamColor == c && current.kit.usesColor
                            ? Icon(
                                Icons.check,
                                size: 16,
                                color: c.color.computeLuminance() > 0.55
                                    ? const Color(0xff0f172a)
                                    : Colors.white,
                              )
                            : null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (!current.kit.usesColor)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'Este uniforme não usa cor.',
              style: TextStyle(color: tokens.textMuted, fontSize: 11),
            ),
          ),
      ],
    );
  }

  Widget _buildPitchDisplayFormatCard() {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: tokens.accentSoft,
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
                child: Icon(
                  Icons.style_outlined,
                  color: tokens.accentText,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visualização no Campo Tático',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Escolha como os jogadores aparecem no campinho: em chips circulares com foto ou em cards estilo FIFA.',
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Chips'),
                  icon: Icon(Icons.account_circle_outlined, size: 16),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Cards FIFA'),
                  icon: Icon(Icons.view_carousel_outlined, size: 16),
                ),
              ],
              selected: {_useCards},
              onSelectionChanged: (set) async {
                if (set.isNotEmpty) {
                  final val = set.first;
                  setState(() => _useCards = val);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('pitch_use_cards', val);
                  await prefs.setBool('pitch_use_chips', !val);
                }
              },
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                shape: WidgetStateProperty.all(
                  RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return tokens.accent;
                  }
                  return tokens.surfaceAlt;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return tokens.onAccent;
                  }
                  return tokens.textMuted;
                }),
                side: WidgetStateProperty.all(BorderSide(color: tokens.border)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
