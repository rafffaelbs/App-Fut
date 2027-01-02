import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../domain/services/auth_service.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_segmented_tabs.dart';
import '../widgets/shared/google_auth_helpers.dart';
import '../widgets/shared/google_g_icon.dart';

class LoginScreen extends StatefulWidget {
  final String? googleRedirectTo;
  final bool showCloseButton;
  final VoidCallback? onAuthenticated;

  const LoginScreen({
    super.key,
    this.googleRedirectTo,
    this.showCloseButton = false,
    this.onAuthenticated,
  });

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();
  bool _isLoading = false;
  bool _isGoogleLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSignUp = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    final tokens = context.appTokens;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: tokens.error,
      ),
    );
  }

  Future<void> _handleSubmit() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    if (email.isEmpty || password.isEmpty) {
      _showError('Preencha e-mail e senha.');
      return;
    }
    if (_isSignUp) {
      if (password.length < 6) {
        _showError('A senha deve ter pelo menos 6 caracteres.');
        return;
      }
      if (password != _confirmPasswordController.text.trim()) {
        _showError('As senhas não conferem.');
        return;
      }
    }

    setState(() => _isLoading = true);
    try {
      if (_isSignUp) {
        await AppServices.instance.auth.signUp(email, password);
      } else {
        await AppServices.instance.auth.signIn(email, password);
      }
      widget.onAuthenticated?.call();
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context, true);
      }
    } on AppAuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Não foi possível entrar agora. Tente novamente.');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogleSignIn() async {
    setState(() => _isGoogleLoading = true);
    try {
      await AppServices.instance.auth.signInWithGoogle(
        redirectTo: widget.googleRedirectTo,
      );
      if (mounted && AppServices.instance.auth.isSignedIn) {
        widget.onAuthenticated?.call();
        if (Navigator.canPop(context)) {
          Navigator.pop(context, true);
        }
      }
    } on AppAuthException catch (e) {
      _showError(e.message);
    } catch (_) {
      // Cancelar no navegador volta ao app sem erro
    } finally {
      if (mounted) setState(() => _isGoogleLoading = false);
    }
  }

  InputDecoration _inputDecoration(
    AppThemeTokens tokens, {
    required String label,
    required String hint,
    required IconData prefixIcon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: TextStyle(color: tokens.textMuted, fontSize: 13),
      hintStyle: TextStyle(
        color: tokens.textMuted.withValues(alpha: 0.7),
        fontSize: 14,
      ),
      prefixIcon: Icon(prefixIcon, color: tokens.textMuted, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: tokens.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        borderSide: BorderSide(color: tokens.accent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final busy = _isLoading || _isGoogleLoading;
    final showGoogle = isGoogleAuthSupported;

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: widget.showCloseButton
          ? AppBar(
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: IconThemeData(color: tokens.textPrimary),
            )
          : null,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  widget.showCloseButton ? 8 : 28,
                  20,
                  24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                            border: Border.all(
                              color: tokens.border,
                              width: tokens.borderWidth,
                            ),
                          ),
                          child: Image.asset(
                            'assets/images/logo.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tokens.formatTitle('Peladex PRO'),
                                style: tokens.displayStyle(
                                  fontSize: 24,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              Text(
                                'Organize sua pelada, notas e ranking',
                                style: TextStyle(
                                  fontFamily: tokens.bodyFontFamily,
                                  fontSize: 13,
                                  color: tokens.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    AppSegmentedTabs<bool>(
                      selected: _isSignUp,
                      onChanged: (val) {
                        if (busy) return;
                        setState(() => _isSignUp = val);
                      },
                      items: const [
                        AppTabItem(value: false, label: 'Entrar'),
                        AppTabItem(value: true, label: 'Criar conta'),
                      ],
                    ),
                    const SizedBox(height: 16),

                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            _isSignUp ? 'Crie sua conta' : 'Acesse sua conta',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _isSignUp
                                ? (showGoogle
                                    ? 'Use o Google ou um e-mail para entrar em um grupo.'
                                    : 'Use seu e-mail e senha para criar uma conta e entrar em um grupo.')
                                : 'Entre para ver seus grupos, sua carta e votar nas notas.',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              height: 1.4,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 18),

                          if (showGoogle) ...[
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: OutlinedButton(
                                key: const Key('login_google_button'),
                                onPressed: busy ? null : _handleGoogleSignIn,
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: tokens.surfaceAlt,
                                  foregroundColor: tokens.textPrimary,
                                  side: BorderSide(
                                    color: tokens.border,
                                    width: tokens.borderWidth,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      tokens.controlRadius,
                                    ),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                ),
                                child: _isGoogleLoading
                                    ? SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: tokens.accent,
                                        ),
                                      )
                                    : Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          const GoogleGIcon(size: 18),
                                          const SizedBox(width: 12),
                                          Flexible(
                                            child: Text(
                                              _isSignUp
                                                  ? 'Criar conta com Google'
                                                  : 'Entrar com Google',
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontFamily:
                                                    tokens.bodyFontFamily,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                                color: tokens.textPrimary,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                            const SizedBox(height: 16),

                            Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: tokens.border,
                                    height: 1,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  child: Text(
                                    'ou com e-mail',
                                    style: TextStyle(
                                      fontFamily: tokens.bodyFontFamily,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: tokens.textMuted,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: tokens.border,
                                    height: 1,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                          ],

                          TextField(
                            key: const Key('login_email_field'),
                            controller: _emailController,
                            enabled: !busy,
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: _inputDecoration(
                              tokens,
                              label: 'E-mail',
                              hint: 'seuemail@exemplo.com',
                              prefixIcon: Icons.email_outlined,
                            ),
                          ),
                          const SizedBox(height: 12),

                          TextField(
                            key: const Key('login_password_field'),
                            controller: _passwordController,
                            enabled: !busy,
                            obscureText: _obscurePassword,
                            textInputAction: _isSignUp
                                ? TextInputAction.next
                                : TextInputAction.done,
                            onSubmitted: _isSignUp ? null : (_) => _handleSubmit(),
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: _inputDecoration(
                              tokens,
                              label: 'Senha',
                              hint: _isSignUp
                                  ? 'Mínimo de 6 caracteres'
                                  : 'Sua senha',
                              prefixIcon: Icons.lock_outline_rounded,
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscurePassword
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                  color: tokens.textMuted,
                                  size: 20,
                                ),
                                onPressed: () => setState(
                                  () => _obscurePassword = !_obscurePassword,
                                ),
                              ),
                            ),
                          ),

                          if (_isSignUp) ...[
                            const SizedBox(height: 12),
                            TextField(
                              key: const Key('login_confirm_password_field'),
                              controller: _confirmPasswordController,
                              enabled: !busy,
                              obscureText: _obscureConfirmPassword,
                              textInputAction: TextInputAction.done,
                              onSubmitted: (_) => _handleSubmit(),
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 14,
                              ),
                              decoration: _inputDecoration(
                                tokens,
                                label: 'Confirmar senha',
                                hint: 'Repita a senha',
                                prefixIcon: Icons.lock_outline_rounded,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscureConfirmPassword
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    color: tokens.textMuted,
                                    size: 20,
                                  ),
                                  onPressed: () => setState(
                                    () => _obscureConfirmPassword =
                                        !_obscureConfirmPassword,
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            height: 48,
                            child: FilledButton(
                              key: const Key('login_submit_button'),
                              onPressed: busy ? null : _handleSubmit,
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.accent,
                                foregroundColor: tokens.onAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.controlRadius,
                                  ),
                                ),
                              ),
                              child: _isLoading
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: tokens.onAccent,
                                      ),
                                    )
                                  : Text(
                                      _isSignUp ? 'Criar conta' : 'Entrar',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (_isSignUp || showGoogle) ...[
                      const SizedBox(height: 14),
                      Text(
                        _isSignUp
                            ? 'Se você já jogava em um grupo com o mesmo e-mail, seu perfil é ligado automaticamente.'
                            : 'Já usava e-mail e senha? Você pode conectar o Google depois em Configurações.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          fontSize: 12,
                          height: 1.4,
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
