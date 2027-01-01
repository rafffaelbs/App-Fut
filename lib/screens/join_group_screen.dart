import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../services/pending_join_store.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_page_header.dart';

class JoinGroupScreen extends StatefulWidget {
  final String defaultName;
  final bool allowWhenReadOnly;

  const JoinGroupScreen({
    super.key,
    required this.defaultName,
    this.allowWhenReadOnly = false,
  });

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final TextEditingController _codeController = TextEditingController();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.defaultName);
  bool _isLoading = false;

  bool get _isBlocked =>
      !widget.allowWhenReadOnly && AppServices.instance.features.isReadOnly;

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty || !mounted) return;
    _codeController.text = text.toUpperCase();
    _codeController.selection = TextSelection.collapsed(
      offset: _codeController.text.length,
    );
  }

  Future<void> _submit() async {
    if (_isBlocked) return;
    final code = _codeController.text.trim();
    final name = _nameController.text.trim();
    if (code.isEmpty || name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Preencha o código e seu nome.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final group = await AppServices.instance.members.findGroupByCode(code);
      if (group == null) {
        throw Exception('Código de convite inválido.');
      }
      await AppServices.instance.members.requestToJoin(
        inviteCode: code,
        desiredName: name,
      );
      await PendingJoinStore.save(
        AppServices.instance.auth.currentUserId,
        group.name,
      );
      if (mounted) {
        Navigator.pop(context, group.name);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Solicitação enviada para "${group.name}". Aguarde a aprovação de um admin.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        final tokens = context.appTokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro: ${e.toString()}'),
            backgroundColor: tokens.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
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
    return Scaffold(
      backgroundColor: tokens.bg,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: Column(
            children: [
              AppPageHeader(
                title: 'Entrar em um grupo',
                leading: IconButton(
                  icon: Icon(Icons.arrow_back, color: tokens.headerText),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Digite o código de convite',
                              style: TextStyle(
                                fontFamily: tokens.bodyFontFamily,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Peça o código ao organizador da pelada. Depois do pedido, ele aprova sua entrada.',
                              style: TextStyle(
                                fontFamily: tokens.bodyFontFamily,
                                fontSize: 13,
                                height: 1.4,
                                color: tokens.textMuted,
                              ),
                            ),
                            const SizedBox(height: 18),
                            TextField(
                              controller: _codeController,
                              textCapitalization: TextCapitalization.characters,
                              style: tokens
                                  .numberStyle(
                                    fontSize: 18,
                                    color: tokens.textPrimary,
                                  )
                                  .copyWith(letterSpacing: 2.0),
                              decoration: _inputDecoration(
                                tokens,
                                label: 'Código de convite',
                                hint: 'Ex.: FUT2026',
                                prefixIcon: Icons.vpn_key_outlined,
                                suffixIcon: Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: TextButton.icon(
                                    key: const Key('join_group_paste_button'),
                                    onPressed: _isLoading ? null : _pasteCode,
                                    icon: Icon(
                                      Icons.content_paste_rounded,
                                      size: 16,
                                      color: tokens.accentText,
                                    ),
                                    label: Text(
                                      'Colar',
                                      style: TextStyle(
                                        color: tokens.accentText,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),
                            TextField(
                              controller: _nameController,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 14,
                              ),
                              decoration: _inputDecoration(
                                tokens,
                                label: 'Seu nome no grupo',
                                hint: 'Como o pessoal te conhece',
                                prefixIcon: Icons.person_outline_rounded,
                              ),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: double.infinity,
                              height: 48,
                              child: FilledButton(
                                onPressed:
                                    (_isLoading || _isBlocked) ? null : _submit,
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
                                    : const Text(
                                        'Solicitar entrada',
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
                    ),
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
