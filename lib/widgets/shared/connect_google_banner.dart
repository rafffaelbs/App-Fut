import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../../domain/services/auth_service.dart';
import '../../services/google_link_prompt_store.dart';
import '../../theme/app_theme_tokens.dart';
import 'app_card.dart';
import 'google_auth_helpers.dart';
import 'google_g_icon.dart';

/// Aviso na tela inicial para contas que ainda não conectaram o Google.
/// Só aparece no app pessoal (`hasAuth && !isReadOnly && !kIsWeb`).
class ConnectGoogleBanner extends StatefulWidget {
  const ConnectGoogleBanner({super.key});

  @override
  State<ConnectGoogleBanner> createState() => _ConnectGoogleBannerState();
}

class _ConnectGoogleBannerState extends State<ConnectGoogleBanner>
    with WidgetsBindingObserver {
  bool _visible = false;
  bool _connecting = false;
  bool _wasLinked = false;
  StreamSubscription<void>? _authSub;

  @override
  void initState() {
    super.initState();
    _wasLinked = AppServices.instance.auth.hasGoogleIdentity;
    WidgetsBinding.instance.addObserver(this);
    _authSub = AppServices.instance.auth.authStateUpdates.listen(
      (_) => _handleAuthStateUpdate(),
      onError: _handleAuthStateError,
    );
    _evaluateVisibility();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _isCurrentRoute => ModalRoute.of(context)?.isCurrent ?? true;

  Future<void> _handleAuthStateUpdate() async {
    final nowLinked = AppServices.instance.auth.hasGoogleIdentity;
    await _evaluateVisibility();
    if (!mounted) return;
    if (nowLinked && !_wasLinked) {
      _wasLinked = true;
      setState(() {
        _connecting = false;
        _visible = false;
      });
      if (_isCurrentRoute) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Conta Google conectada!')),
        );
      }
    } else if (_connecting) {
      setState(() => _connecting = false);
    }
  }

  void _handleAuthStateError(Object error, StackTrace _) {
    // Erros vindos do stream são exibidos uma única vez na raiz do app (AuthGate)
    // para evitar reexibição de erros antigos do ReplaySubject.
    if (!mounted) return;
    if (_connecting) {
      setState(() => _connecting = false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshAfterReturn();
    }
  }

  Future<void> _refreshAfterReturn() async {
    await AppServices.instance.auth.refreshSession();
    await _handleAuthStateUpdate();
  }

  Future<void> _evaluateVisibility() async {
    final features = AppServices.instance.features;
    final auth = AppServices.instance.auth;
    if (kIsWeb ||
        !isGoogleAuthSupported ||
        !features.hasAuth ||
        features.isReadOnly ||
        !auth.isSignedIn ||
        auth.hasGoogleIdentity) {
      if (mounted && _visible) setState(() => _visible = false);
      return;
    }

    final show = await GoogleLinkPromptStore.shouldShow(auth.currentUserId);
    if (mounted) {
      setState(() => _visible = show);
    }
  }

  Future<void> _connect() async {
    final confirmed = await confirmConnectGoogle(
      context,
      email: AppServices.instance.auth.currentUserEmail,
    );
    if (!confirmed || !mounted) return;
    setState(() => _connecting = true);
    try {
      await AppServices.instance.auth.linkGoogleIdentity();
      await AppServices.instance.auth.refreshSession();
      await _handleAuthStateUpdate();
    } on AppAuthException catch (e) {
      if (!mounted) return;
      final tokens = context.appTokens;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: tokens.error,
        ),
      );
    } catch (_) {
      // Cancelar no navegador volta ao app sem erro
    } finally {
      if (mounted) setState(() => _connecting = false);
    }
  }

  Future<void> _snooze() async {
    await GoogleLinkPromptStore.snooze(AppServices.instance.auth.currentUserId);
    if (mounted) setState(() => _visible = false);
  }

  Future<void> _dismissForever() async {
    await GoogleLinkPromptStore.dismissForever(
      AppServices.instance.auth.currentUserId,
    );
    if (mounted) setState(() => _visible = false);
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox.shrink();
    final tokens = context.appTokens;

    return AppCard(
      key: const Key('connect_google_banner'),
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  border: Border.all(
                    color: tokens.border,
                    width: tokens.borderWidth,
                  ),
                ),
                child: const Center(child: GoogleGIcon(size: 20)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Conectar com o Google',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Entre com um toque sem precisar digitar senha. Seu jogador e seu histórico continuam iguais.',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 13,
                        height: 1.4,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 44,
            child: FilledButton(
              key: const Key('connect_google_banner_connect'),
              onPressed: _connecting ? null : _connect,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              child: _connecting
                  ? SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.onAccent,
                      ),
                    )
                  : const Text(
                      'Conectar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  key: const Key('connect_google_banner_later'),
                  onPressed: _connecting ? null : _snooze,
                  child: Text(
                    'Mais tarde',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: TextButton(
                  key: const Key('connect_google_banner_never'),
                  onPressed: _connecting ? null : _dismissForever,
                  child: Text(
                    'Não exibir mais',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
