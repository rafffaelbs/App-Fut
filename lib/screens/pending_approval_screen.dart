import 'package:flutter/material.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';

/// Estado fixo exibido depois de enviar um pedido de entrada em um grupo.
class PendingApprovalScreen extends StatelessWidget {
  final String groupName;
  final String? userEmail;
  final bool isRefreshing;
  final VoidCallback onRefresh;
  final VoidCallback onSignOut;

  const PendingApprovalScreen({
    super.key,
    required this.groupName,
    this.userEmail,
    this.isRefreshing = false,
    required this.onRefresh,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final email = userEmail?.trim() ?? '';

    return Scaffold(
      backgroundColor: tokens.bg,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                color: tokens.warning.withValues(alpha: 0.14),
                                borderRadius:
                                    BorderRadius.circular(tokens.cardRadius),
                                border: Border.all(
                                  color: tokens.warning.withValues(alpha: 0.4),
                                  width: tokens.borderWidth,
                                ),
                              ),
                              child: Icon(
                                Icons.hourglass_top_rounded,
                                color: tokens.warning,
                                size: 32,
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            tokens.formatTitle('Aguardando aprovação'),
                            textAlign: TextAlign.center,
                            style: tokens.displayStyle(
                              fontSize: 22,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Seu pedido para entrar em "$groupName" foi enviado. Assim que um organizador aprovar, toque em Atualizar.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 14,
                              height: 1.45,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              key: const Key('pending_approval_refresh_button'),
                              onPressed: isRefreshing ? null : onRefresh,
                              icon: isRefreshing
                                  ? SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: tokens.onAccent,
                                      ),
                                    )
                                  : const Icon(Icons.refresh_rounded, size: 20),
                              label: const Text(
                                'Atualizar',
                                style: TextStyle(
                                  fontSize: 15,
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
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              key: const Key('pending_approval_signout_button'),
                              onPressed: isRefreshing ? null : onSignOut,
                              icon: Icon(
                                Icons.logout_rounded,
                                size: 18,
                                color: tokens.textMuted,
                              ),
                              label: Text(
                                'Sair',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.textMuted,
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
                      ),
                    ),
                    if (email.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Enviado com a conta $email',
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
          ),
        ),
      ),
    );
  }
}
