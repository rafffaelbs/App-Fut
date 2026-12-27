import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../constants/app_colors.dart';
import '../utils/constants.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../services/avatar_style_manager.dart';
import '../services/team_style_manager.dart';
import '../models/team_style.dart';
import '../widgets/shared/team_kit_icon.dart';
import 'manage_badges_screen.dart';
import 'admin_debug_screen.dart';
import 'backup_screen.dart';
import 'manage_members_screen.dart';
import 'manage_seasons_screen.dart';
import 'manage_join_requests_screen.dart';
import 'manage_formations_screen.dart';
import 'share_link_screen.dart';
import '../services/admin_action_gate.dart';

class SettingsScreen extends StatefulWidget {
  final String groupId;
  final bool isAdmin;

  const SettingsScreen({
    super.key,
    required this.groupId,
    this.isAdmin = false,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isLoading = true;

  // Preferências simples
  bool _showRadar = true;
  bool _confirmTimerEnabled = true;
  bool _queueBalanceEnabled = kDefaultQueueBalanceEnabled;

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

  @override
  void initState() {
    super.initState();
    _loadPreferences();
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

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.accentBlue,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: AppColors.textDim, fontSize: 12),
          ),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textDim),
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
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Material(
        color: Colors.transparent,
        child: SwitchListTile(
          activeThumbColor: AppColors.accentBlue,
          secondary: Icon(icon, color: AppColors.accentBlue, size: 22),
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(color: AppColors.textDim, fontSize: 12),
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.textWhite,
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
              backgroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return AppColors.accentBlue;
                }
                return AppColors.deepBlue;
              }),
              foregroundColor: WidgetStateProperty.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return AppColors.textDim;
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarStyleSection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.palette_outlined, color: AppColors.accentBlue, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destaque de Rating nos Ícones',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Escolha se os avatares usam auréola externa, fundo colorido pelo rating ou sem destaque.',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(color: AppColors.borderSubtle, height: 1),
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
          const Text(
            'Atalhos rápidos:',
            style: TextStyle(color: AppColors.textDim, fontSize: 11, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ActionChip(
                label: const Text('Fundo no Ranking, Auréola na Partida', style: TextStyle(fontSize: 11)),
                backgroundColor: AppColors.deepBlue,
                side: const BorderSide(color: AppColors.borderSubtle),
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
                label: const Text('Tudo Fundo', style: TextStyle(fontSize: 11)),
                backgroundColor: AppColors.deepBlue,
                side: const BorderSide(color: AppColors.borderSubtle),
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
                label: const Text('Tudo Auréola', style: TextStyle(fontSize: 11)),
                backgroundColor: AppColors.deepBlue,
                side: const BorderSide(color: AppColors.borderSubtle),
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
                label: const Text('Desligar Tudo', style: TextStyle(fontSize: 11)),
                backgroundColor: AppColors.deepBlue,
                side: const BorderSide(color: AppColors.borderSubtle),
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
    final isDevice = _adminGateMode == AdminGatePrefs.modeDevice;
    final isPassword = _adminGateMode == AdminGatePrefs.modePassword;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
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
                    color: AppColors.accentBlue.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.shield_outlined, color: AppColors.accentBlue, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Confirmação de Ações',
                        style: TextStyle(
                          color: AppColors.textWhite,
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Exige confirmação para ações destrutivas (excluir, editar ou limpar dados).',
                        style: TextStyle(color: AppColors.textDim, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: AppColors.borderSubtle, height: 1),
          ListTile(
            leading: Icon(
              isDevice ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isDevice ? AppColors.accentBlue : Colors.white54,
            ),
            title: const Text(
              'Usar autenticação do aparelho (recomendado)',
              style: TextStyle(color: AppColors.textWhite, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Usa a digital, reconhecimento facial ou PIN do celular para autorizar.',
              style: TextStyle(color: AppColors.textDim, fontSize: 12),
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
              isPassword ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: isPassword ? AppColors.accentBlue : Colors.white54,
            ),
            title: const Text(
              'Usar senha',
              style: TextStyle(color: AppColors.textWhite, fontSize: 14, fontWeight: FontWeight.w600),
            ),
            subtitle: const Text(
              'Usa uma senha numérica de 4 dígitos ou mais cadastrada no aplicativo.',
              style: TextStyle(color: AppColors.textDim, fontSize: 12),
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
            const Divider(color: AppColors.borderSubtle, height: 1),
            ListTile(
              leading: const Icon(Icons.password, color: AppColors.accentBlue, size: 20),
              title: const Text(
                'Trocar senha',
                style: TextStyle(color: AppColors.textWhite, fontSize: 14, fontWeight: FontWeight.w600),
              ),
              subtitle: const Text(
                'Altera a senha de administrador configurada neste celular.',
                style: TextStyle(color: AppColors.textDim, fontSize: 12),
              ),
              trailing: const Icon(Icons.chevron_right, color: AppColors.textDim),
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
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.headerBlue,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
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
                      color: AppColors.borderSubtle,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(Icons.help_outline, color: AppColors.accentBlue, size: 22),
                    SizedBox(width: 8),
                    Text(
                      'Resumo das Configurações',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Guia rápido das principais opções deste aparelho:',
                  style: TextStyle(color: AppColors.textDim, fontSize: 13),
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
                  description:
                      'Define a cor e o tipo (camisa, colete ou sem camisa) de cada lado na partida, no histórico e nas estatísticas deste aparelho.',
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
                      backgroundColor: AppColors.accentBlue,
                      foregroundColor: Colors.white,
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
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.accentBlue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: const TextStyle(
                    color: AppColors.textDim,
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

  @override
  Widget build(BuildContext context) {
    final features = AppServices.instance.features;
    final canAdmin = features.canAdminister(widget.isAdmin);

    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      appBar: AppBar(
        backgroundColor: AppColors.headerBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Configurações',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          IconButton(
            key: const ValueKey('settings_help_button'),
            icon: const Icon(Icons.help_outline, color: Colors.white),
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
                if (canAdmin) ...[
                  _buildSectionHeader('Customizações & Gestão'),
                  _buildNavigationTile(
                    icon: Icons.workspace_premium,
                    iconColor: Colors.amber,
                    title: (!features.hasCosmetics && !features.hasGoalSounds)
                        ? 'Troféus e Insígnias'
                        : 'Gerenciamento de Customizáveis',
                    subtitle: (!features.hasCosmetics && !features.hasGoalSounds)
                        ? 'Gerencie insígnias personalizadas do grupo'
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
                  if (features.hasAdminDebug)
                    _buildNavigationTile(
                      icon: Icons.terminal,
                      iconColor: AppColors.highlightGreen,
                      title: 'Admin & Debug Cache',
                      subtitle: 'Ferramentas de diagnóstico, inspeção de cache e testes de conexão.',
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
                  if (features.hasMembershipManagement)
                    _buildNavigationTile(
                      icon: Icons.admin_panel_settings,
                      iconColor: AppColors.highlightGreen,
                      title: 'Gerenciar Membros',
                      subtitle: 'Veja os membros do grupo e defina quem é administrador.',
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
                    iconColor: AppColors.accentBlue,
                    title: 'Gerenciar Temporadas',
                    subtitle: 'Crie, encerre e consulte o histórico das temporadas do grupo.',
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
                  _buildNavigationTile(
                    icon: Icons.sports_soccer,
                    iconColor: AppColors.highlightGreen,
                    title: 'Formações Táticas Padrão',
                    subtitle: 'Escolha a formação padrão do campo tático para cada tamanho de time (4x4 a 11x11).',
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
                  if (features.hasMembershipManagement)
                    _buildNavigationTile(
                      icon: Icons.how_to_reg,
                      iconColor: AppColors.highlightGreen,
                      title: 'Solicitações de Entrada',
                      subtitle: 'Aprove ou recuse pedidos de novos jogadores para entrar no grupo.',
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
                      iconColor: AppColors.accentBlue,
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
                  if (features.hasDbExportImport &&
                      AppServices.instance.backup != null)
                    _buildNavigationTile(
                      icon: Icons.backup_outlined,
                      iconColor: AppColors.accentBlue,
                      title: 'Backup do Banco (.db)',
                      subtitle: 'Exportar ou importar os dados locais do aparelho',
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const BackupScreen(),
                          ),
                        );
                      },
                    ),
                  _buildSectionHeader('Segurança do Administrador'),
                  _buildAdminSecuritySection(),
                ],

                _buildSectionHeader('Preferências do Aplicativo'),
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

                _buildSectionHeader('Comportamentos Padrão da Partida'),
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
                _buildPitchDisplayFormatCard(),
                _buildSectionHeader('Uniformes dos Times'),
                _buildTeamStyleCard(),
              ],
            ),
    );
  }

  // ───────────── Uniformes dos times (cor + camisa/colete/sem camisa) ─────────────

  Widget _buildTeamStyleCard() {
    final mgr = TeamStyleManager.instance;
    return ListenableBuilder(
      listenable: mgr,
      builder: (context, _) {
        final left = mgr.left;
        final right = mgr.right;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Escolha a cor e o uniforme de cada lado. Vale para a partida, '
                'o histórico e as estatísticas deste aparelho. Os dados salvos '
                'não mudam, só como aparecem.',
                style: TextStyle(color: AppColors.textDim, fontSize: 12),
              ),
              const SizedBox(height: 14),
              _teamStylePreview(left, right),
              if (left.sameLookAs(right)) ...[
                const SizedBox(height: 10),
                Row(
                  children: const [
                    Icon(Icons.warning_amber_rounded,
                        color: AppColors.warning, size: 16),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Os dois lados estão iguais. Mude um deles para '
                        'conseguir diferenciar.',
                        style:
                            TextStyle(color: AppColors.warning, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              const Divider(color: AppColors.borderSubtle, height: 1),
              const SizedBox(height: 12),
              _teamStyleEditor('Lado esquerdo', left, mgr.setLeft),
              const SizedBox(height: 14),
              _teamStyleEditor('Lado direito', right, mgr.setRight),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  OutlinedButton.icon(
                    onPressed: mgr.swapSides,
                    icon: const Icon(Icons.swap_horiz, size: 18),
                    label: const Text('Inverter lados'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.accentBlue,
                      side: const BorderSide(color: AppColors.accentBlue),
                    ),
                  ),
                  TextButton(
                    onPressed: mgr.resetToDefault,
                    child: const Text('Restaurar padrão',
                        style: TextStyle(color: AppColors.textDim)),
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
    Widget side(TeamStyle s, {required bool alignLeft}) {
      final label = Flexible(
        child: Text(
          s.fullLabel,
          maxLines: 2,
          textAlign: alignLeft ? TextAlign.left : TextAlign.right,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textWhite,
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
        color: AppColors.deepBlue,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          side(left, alignLeft: true),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text('x',
                style: TextStyle(color: AppColors.textDim, fontSize: 14)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: AppColors.textWhite,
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
                selectedColor: AppColors.accentBlue,
                backgroundColor: AppColors.deepBlue,
                labelStyle: TextStyle(
                  color: current.kit == kit ? Colors.white : AppColors.textDim,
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
                                ? AppColors.accentBlue
                                : AppColors.whiteTeamBorder
                                    .withValues(alpha: 0.5),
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
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Este uniforme não usa cor.',
              style: TextStyle(color: AppColors.textDim, fontSize: 11),
            ),
          ),
      ],
    );
  }

  Widget _buildPitchDisplayFormatCard() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentBlue.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.style_outlined, color: AppColors.accentBlue, size: 22),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Visualização no Campo Tático',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Escolha como os jogadores aparecem no campinho: em chips circulares com foto ou em cards estilo FIFA.',
                      style: TextStyle(color: AppColors.textDim, fontSize: 12),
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
                backgroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return AppColors.accentBlue;
                  }
                  return AppColors.deepBlue;
                }),
                foregroundColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.selected)) {
                    return Colors.white;
                  }
                  return AppColors.textDim;
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
