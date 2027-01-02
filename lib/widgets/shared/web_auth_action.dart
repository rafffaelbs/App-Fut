import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../../screens/join_group_screen.dart';
import '../../screens/login_screen.dart';
import '../../screens/pending_approval_screen.dart';
import '../../services/pending_join_store.dart';
import '../../services/web_token_return_store.dart';
import '../../theme/app_theme_tokens.dart';

/// Botão "Entrar" (quando visitante) ou menu de conta (quando logado) no topo
/// do site. Não altera a tela inicial do site; apenas adiciona autenticação
/// opcional para votar e ver a retrospectiva individual.
class WebAuthAction extends StatefulWidget {
  final String groupId;
  final String groupName;
  final VoidCallback? onAuthChanged;

  const WebAuthAction({
    super.key,
    required this.groupId,
    required this.groupName,
    this.onAuthChanged,
  });

  @override
  State<WebAuthAction> createState() => _WebAuthActionState();
}

class _WebAuthActionState extends State<WebAuthAction> {
  Future<void> _openLogin() async {
    await WebTokenReturnStore.saveForOAuthReturn(
      WebTokenReturnStore.activeToken,
    );
    if (!mounted) return;
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          showCloseButton: true,
          googleRedirectTo: WebTokenReturnStore.buildOAuthRedirectUrl(),
        ),
      ),
    );
    if (loggedIn == true && mounted) {
      try {
        await AppServices.instance.playerAccounts.claimGhostProfiles();
      } catch (_) {}
      widget.onAuthChanged?.call();
      if (mounted) setState(() {});
    }
  }

  Future<void> _openAccountSheet() async {
    final services = AppServices.instance;
    final email = services.auth.currentUserEmail ?? '';
    final userId = services.auth.currentUserId;

    bool isMember = false;
    try {
      final membership = await services.members.getMyMembership(widget.groupId);
      isMember = membership != null;
    } catch (_) {
      isMember = false;
    }
    if (isMember) {
      await PendingJoinStore.clear(userId);
    }
    final pendingGroup = isMember ? null : await PendingJoinStore.read(userId);
    if (!mounted) return;

    final tokens = context.appTokens;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: tokens.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: tokens.accentSoft,
                    child: Icon(Icons.person_rounded, color: tokens.accentText),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          email.isNotEmpty ? email : 'Conta conectada',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isMember
                              ? 'Membro de ${widget.groupName}'
                              : pendingGroup != null
                                  ? 'Aguardando aprovação em $pendingGroup'
                                  : 'Ainda não é membro deste grupo',
                          style: TextStyle(
                            color: isMember ? tokens.success : tokens.textMuted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              if (!isMember && pendingGroup != null) ...[
                FilledButton.icon(
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openPendingApproval(pendingGroup);
                  },
                  icon: const Icon(Icons.hourglass_top_rounded, size: 18),
                  label: const Text('Ver status: Aguardando aprovação'),
                ),
                const SizedBox(height: 8),
              ] else if (!isMember) ...[
                FilledButton.icon(
                  key: const Key('web_account_join_code_button'),
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _openJoinWithCode();
                  },
                  icon: const Icon(Icons.group_add_rounded, size: 18),
                  label: const Text('Entrar no grupo com código'),
                ),
                const SizedBox(height: 8),
              ],
              OutlinedButton.icon(
                key: const Key('web_account_signout_button'),
                onPressed: () async {
                  Navigator.of(ctx).pop();
                  await PendingJoinStore.clear(userId);
                  await services.auth.signOut();
                  widget.onAuthChanged?.call();
                  if (mounted) setState(() {});
                },
                icon: Icon(Icons.logout_rounded, size: 18, color: tokens.error),
                label: Text('Sair', style: TextStyle(color: tokens.error)),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: tokens.border),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openJoinWithCode() async {
    final requestedGroup = await Navigator.push<String?>(
      context,
      MaterialPageRoute(
        builder: (_) => const JoinGroupScreen(
          defaultName: '',
          allowWhenReadOnly: true,
        ),
      ),
    );
    if (requestedGroup != null && requestedGroup.isNotEmpty && mounted) {
      await _openPendingApproval(requestedGroup);
    }
  }

  Future<void> _openPendingApproval(String groupName) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (pageCtx) => PendingApprovalScreen(
          groupName: groupName,
          userEmail: AppServices.instance.auth.currentUserEmail,
          onRefresh: () async {
            final messenger = ScaffoldMessenger.of(pageCtx);
            final nav = Navigator.of(pageCtx);
            try {
              await AppServices.instance.playerAccounts.claimGhostProfiles();
              final m = await AppServices.instance.members
                  .getMyMembership(widget.groupId);
              if (m != null) {
                await PendingJoinStore.clear(
                  AppServices.instance.auth.currentUserId,
                );
                widget.onAuthChanged?.call();
                nav.pop();
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Entrada aprovada! Você já faz parte do grupo.'),
                  ),
                );
                return;
              }
            } catch (_) {}
            messenger.showSnackBar(
              const SnackBar(
                content: Text('Ainda aguardando aprovação do organizador.'),
              ),
            );
          },
          onSignOut: () async {
            final nav = Navigator.of(pageCtx);
            final userId = AppServices.instance.auth.currentUserId;
            await PendingJoinStore.clear(userId);
            await AppServices.instance.auth.signOut();
            widget.onAuthChanged?.call();
            nav.pop();
          },
        ),
      ),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final auth = AppServices.instance.auth;

    return StreamBuilder<bool>(
      stream: auth.signedInChanges,
      initialData: auth.isSignedIn,
      builder: (context, snapshot) {
        final signedIn = snapshot.data ?? auth.isSignedIn;
        if (!signedIn) {
          return Padding(
            padding: const EdgeInsets.only(right: 10, left: 2),
            child: Center(
              child: SizedBox(
                height: 34,
                child: FilledButton.icon(
                  key: const Key('web_header_login_button'),
                  onPressed: _openLogin,
                  icon: const Icon(Icons.login_rounded, size: 15),
                  label: const Text(
                    'Entrar',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        return IconButton(
          key: const Key('web_header_account_button'),
          icon: Icon(Icons.account_circle, color: tokens.headerText),
          tooltip: 'Minha conta',
          onPressed: _openAccountSheet,
        );
      },
    );
  }
}
