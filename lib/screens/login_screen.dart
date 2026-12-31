import 'package:flutter/material.dart';
import '../domain/services/auth_service.dart';
import '../theme/app_theme_tokens.dart';
import 'package:app_do_fut/app/app_services.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _isSignUp = false;

  Future<void> _handleSubmit() async {
    if (_emailController.text.trim().isEmpty || _passwordController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Por favor, preencha todos os campos.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (_isSignUp) {
        await AppServices.instance.auth.signUp(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      } else {
        await AppServices.instance.auth.signIn(
          _emailController.text.trim(),
          _passwordController.text.trim(),
        );
      }
      // AuthGate (main.dart) escuta signedInChanges e navega sozinho;
      // se essa tela tiver sido aberta como um push (ex: fluxo de sync),
      // fechamos ela também.
      if (mounted && Navigator.canPop(context)) Navigator.pop(context, true);
    } on AppAuthException catch (e) {
      String message = e.message;
      if (mounted) {
        final tokens = context.appTokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: tokens.error),
        );
      }
    } catch (e) {
      if (mounted) {
        final tokens = context.appTokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Ocorreu um erro: $e'), backgroundColor: tokens.error),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: tokens.textPrimary),
      ),
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: tokens.accentSoft,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.lock_person_rounded,
                    color: tokens.accentText,
                    size: 64,
                  ),
                ),
              ),
              const SizedBox(height: 40),
              Text(
                _isSignUp ? 'Criar Conta' : 'Entrar',
                style: tokens.displayStyle(
                  fontSize: 28,
                  color: tokens.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _isSignUp
                    ? 'Crie sua conta para participar ou administrar um grupo.'
                    : 'Faça login para ver seus grupos.',
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textMuted,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 40),

              // Email Field
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: tokens.textPrimary),
                decoration: InputDecoration(
                  hintText: 'E-mail',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  filled: true,
                  fillColor: tokens.surface,
                  prefixIcon: Icon(Icons.email_outlined, color: tokens.textMuted),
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
                ),
              ),
              const SizedBox(height: 16),

              // Password Field
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                style: TextStyle(color: tokens.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Senha',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  filled: true,
                  fillColor: tokens.surface,
                  prefixIcon: Icon(Icons.lock_outline_rounded, color: tokens.textMuted),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off : Icons.visibility,
                      color: tokens.textMuted,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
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
                ),
              ),
              const SizedBox(height: 40),

              // Login Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _handleSubmit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? CircularProgressIndicator(color: tokens.onAccent)
                      : Text(
                          _isSignUp ? 'CRIAR CONTA' : 'ENTRAR',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: _isLoading ? null : () => setState(() => _isSignUp = !_isSignUp),
                  child: Text(
                    _isSignUp
                        ? 'Já tem conta? Entrar'
                        : 'Não tem conta? Criar agora',
                    style: TextStyle(color: tokens.accentText),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
