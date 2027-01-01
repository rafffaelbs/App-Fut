import 'package:flutter/material.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';

/// Shown right after login/signup when the authenticated user has no
/// player profile yet (i.e. wasn't auto-linked to an existing "ghost"
/// player by e-mail). Just collects a display name; the player row
/// itself gets created when they join a group.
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

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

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
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                            border: Border.all(
                              color: tokens.border,
                              width: tokens.borderWidth,
                            ),
                          ),
                          child: Icon(
                            Icons.badge_outlined,
                            color: tokens.accentText,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tokens.formatTitle('Como podemos te chamar?'),
                                style: tokens.displayStyle(
                                  fontSize: 22,
                                  color: tokens.textPrimary,
                                ),
                              ),
                              if (widget.initialEmail.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  widget.initialEmail,
                                  style: TextStyle(
                                    fontFamily: tokens.bodyFontFamily,
                                    color: tokens.textMuted,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Esse nome vai aparecer nas peladas, no ranking e na sua carta.',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              height: 1.4,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nameController,
                            autofocus: true,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _save(),
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 15,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Seu nome ou apelido',
                              hintText: 'Ex.: Lucas',
                              labelStyle: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 13,
                              ),
                              hintStyle: TextStyle(
                                color: tokens.textMuted.withValues(alpha: 0.7),
                              ),
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: tokens.textMuted,
                                size: 20,
                              ),
                              filled: true,
                              fillColor: tokens.surfaceAlt,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.controlRadius,
                                ),
                                borderSide: BorderSide(
                                  color: tokens.border,
                                  width: tokens.borderWidth,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.controlRadius,
                                ),
                                borderSide: BorderSide(
                                  color: tokens.border,
                                  width: tokens.borderWidth,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(
                                  tokens.controlRadius,
                                ),
                                borderSide: BorderSide(
                                  color: tokens.accent,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: _isSaving ? null : _save,
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.accent,
                                foregroundColor: tokens.onAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                    tokens.controlRadius,
                                  ),
                                ),
                              ),
                              child: _isSaving
                                  ? SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: tokens.onAccent,
                                      ),
                                    )
                                  : const Text(
                                      'Continuar',
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.info.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(tokens.cardRadius),
                        border: Border.all(
                          color: tokens.info.withValues(alpha: 0.35),
                          width: tokens.borderWidth,
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            color: tokens.info,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Já tinha conta? Saia, entre com email e conecte o Google.',
                              style: TextStyle(
                                fontFamily: tokens.bodyFontFamily,
                                fontSize: 13,
                                height: 1.4,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    Center(
                      child: TextButton.icon(
                        onPressed: () => AppServices.instance.auth.signOut(),
                        icon: Icon(
                          Icons.logout_rounded,
                          size: 18,
                          color: tokens.textMuted,
                        ),
                        label: Text(
                          'Sair desta conta',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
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
