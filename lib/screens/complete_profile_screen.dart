import 'package:flutter/material.dart';
import '../theme/app_theme_tokens.dart';
import 'package:app_do_fut/app/app_services.dart';

/// Shown right after login/signup when the authenticated user has no
/// player profile yet (i.e. wasn't auto-linked to an existing "ghost"
/// player by e-mail). Just collects a display name; the player row
/// itself gets created when they create or join a group.
class CompleteProfileScreen extends StatefulWidget {
  final String initialEmail;
  final void Function(String name) onDone;

  const CompleteProfileScreen({
    super.key,
    required this.initialEmail,
    required this.onDone,
  });

  @override
  State<CompleteProfileScreen> createState() => _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends State<CompleteProfileScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _isSaving = false;

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite seu nome.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    widget.onDone(name);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.person_add_alt_1_rounded, color: tokens.accent, size: 56),
              const SizedBox(height: 24),
              Text(
                'Como podemos te chamar?',
                style: tokens.displayStyle(fontSize: 24, color: tokens.textPrimary),
              ),
              const SizedBox(height: 8),
              Text(
                widget.initialEmail,
                style: TextStyle(color: tokens.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 32),
              TextField(
                controller: _nameController,
                autofocus: true,
                style: TextStyle(color: tokens.textPrimary),
                decoration: InputDecoration(
                  hintText: 'Seu nome',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  filled: true,
                  fillColor: tokens.surface,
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
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSaving ? null : _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                  child: _isSaving
                      ? CircularProgressIndicator(color: tokens.onAccent)
                      : Text(
                          'CONTINUAR',
                          style: TextStyle(
                            color: tokens.onAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => AppServices.instance.auth.signOut(),
                child: Text('Sair', style: TextStyle(color: tokens.textMuted)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
