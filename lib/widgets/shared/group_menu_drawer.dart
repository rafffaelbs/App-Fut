import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../theme/app_theme_tokens.dart';

/// Menu lateral temado (Item 16) exibido a partir do grupo no app pessoal.
/// Concentra as ações de grupo: Trocar de grupo, Entrar com código,
/// Criar grupo, Editar grupo (só admin), Excluir grupo (só admin) e Sair.
class GroupMenuDrawer extends StatelessWidget {
  final String groupName;
  final bool isAdmin;
  final VoidCallback onSwitchGroup;
  final VoidCallback? onJoinWithCode;
  final VoidCallback? onCreateGroup;
  final VoidCallback? onEditGroup;
  final VoidCallback? onDeleteGroup;
  final VoidCallback onSignOut;

  const GroupMenuDrawer({
    super.key,
    required this.groupName,
    required this.isAdmin,
    required this.onSwitchGroup,
    this.onJoinWithCode,
    this.onCreateGroup,
    this.onEditGroup,
    this.onDeleteGroup,
    required this.onSignOut,
  });

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
    bool destructive = false,
  }) {
    final tokens = context.appTokens;
    final fg = destructive ? tokens.error : tokens.textPrimary;
    final iconColor = destructive ? tokens.error : tokens.accentText;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 1),
      child: ListTile(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
        ),
        leading: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: (destructive ? tokens.error : tokens.accent)
                .withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(tokens.controlRadius),
          ),
          child: Icon(icon, color: iconColor, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(
            color: fg,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: (subtitle != null && subtitle.isNotEmpty)
            ? Text(
                subtitle,
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              )
            : null,
        trailing: Icon(
          Icons.chevron_right_rounded,
          color: tokens.textMuted.withValues(alpha: 0.5),
          size: 20,
        ),
        onTap: () {
          Navigator.of(context).pop();
          onTap();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final features = AppServices.instance.features;
    final canAdmin = features.canAdminister(isAdmin);
    final email = AppServices.instance.auth.currentUserEmail ?? '';

    return Drawer(
      backgroundColor: tokens.bg,
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(20, 40, 20, 16),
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
                CircleAvatar(
                  radius: 24,
                  backgroundColor: tokens.accent.withValues(alpha: 0.2),
                  child: Icon(Icons.groups, color: tokens.headerText, size: 28),
                ),
                const SizedBox(height: 14),
                Text(
                  groupName,
                  style: tokens.displayStyle(
                    fontSize: 20,
                    color: tokens.headerText,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (email.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    email,
                    style: TextStyle(
                      color: tokens.headerText.withValues(alpha: 0.75),
                      fontSize: 12,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: [
                _buildTile(
                  context,
                  icon: Icons.swap_horiz_rounded,
                  title: 'Trocar de grupo',
                  subtitle: 'Ver seus grupos',
                  onTap: onSwitchGroup,
                ),
                if (features.hasMembershipManagement && onJoinWithCode != null)
                  _buildTile(
                    context,
                    icon: Icons.group_add_rounded,
                    title: 'Entrar com código',
                    subtitle: 'Solicitar entrada com convite',
                    onTap: onJoinWithCode!,
                  ),
                if (!features.isReadOnly && onCreateGroup != null)
                  _buildTile(
                    context,
                    icon: Icons.add_circle_outline_rounded,
                    title: 'Criar grupo',
                    subtitle: 'Começar um novo grupo',
                    onTap: onCreateGroup!,
                  ),
                if (canAdmin && (onEditGroup != null || onDeleteGroup != null)) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Divider(color: tokens.border, height: 1),
                  ),
                  if (onEditGroup != null)
                    _buildTile(
                      context,
                      icon: Icons.edit_outlined,
                      title: 'Editar grupo',
                      subtitle: 'Alterar o nome do grupo',
                      onTap: onEditGroup!,
                    ),
                  if (onDeleteGroup != null)
                    _buildTile(
                      context,
                      icon: Icons.delete_outline_rounded,
                      title: 'Excluir grupo',
                      subtitle: 'Remover o grupo e seus dados',
                      onTap: onDeleteGroup!,
                      destructive: true,
                    ),
                ],
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  child: Divider(color: tokens.border, height: 1),
                ),
                _buildTile(
                  context,
                  icon: Icons.logout_rounded,
                  title: 'Sair',
                  subtitle: email,
                  onTap: onSignOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
