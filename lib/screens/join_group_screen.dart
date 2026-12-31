import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme_tokens.dart';
import 'package:app_do_fut/app/app_services.dart';

class JoinGroupScreen extends StatefulWidget {
  final String defaultName;

  const JoinGroupScreen({super.key, required this.defaultName});

  @override
  State<JoinGroupScreen> createState() => _JoinGroupScreenState();
}

class _JoinGroupScreenState extends State<JoinGroupScreen> {
  final TextEditingController _codeController = TextEditingController();
  late final TextEditingController _nameController =
      TextEditingController(text: widget.defaultName);
  bool _isLoading = false;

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
    if (AppServices.instance.features.isReadOnly) return;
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
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Solicitação enviada para "${group.name}". Aguarde a aprovação de um admin.')),
        );
      }
    } catch (e) {
      if (mounted) {
        final tokens = context.appTokens;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}'), backgroundColor: tokens.error),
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
        backgroundColor:
            tokens.headerGradient == null ? tokens.headerBg : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(decoration: BoxDecoration(gradient: tokens.headerGradient))
            : null,
        title: Text(
          tokens.formatTitle('Entrar em um grupo'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        iconTheme: IconThemeData(color: tokens.headerText),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Peça o código de convite para o administrador do grupo.',
              style: TextStyle(color: tokens.textMuted),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _codeController,
              textCapitalization: TextCapitalization.characters,
              style: TextStyle(color: tokens.textPrimary, letterSpacing: 2),
              decoration: InputDecoration(
                labelText: 'Código de convite',
                labelStyle: TextStyle(color: tokens.textMuted),
                hintText: 'Ex.: FUT2026',
                hintStyle: TextStyle(
                  color: tokens.textMuted.withValues(alpha: 0.7),
                  letterSpacing: 1,
                ),
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: TextButton.icon(
                    key: const Key('join_group_paste_button'),
                    onPressed: _isLoading ? null : _pasteCode,
                    icon: Icon(
                      Icons.content_paste,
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
            const SizedBox(height: 16),
            TextField(
              controller: _nameController,
              style: TextStyle(color: tokens.textPrimary),
              decoration: InputDecoration(
                labelText: 'Seu nome no grupo',
                labelStyle: TextStyle(color: tokens.textMuted),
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
                onPressed: (_isLoading || AppServices.instance.features.isReadOnly)
                    ? null
                    : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
                child: _isLoading
                    ? CircularProgressIndicator(color: tokens.onAccent)
                    : Text(
                        'SOLICITAR ENTRADA',
                        style: TextStyle(
                          color: tokens.onAccent,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
