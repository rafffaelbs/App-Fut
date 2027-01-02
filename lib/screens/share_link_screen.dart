import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_services.dart';
import '../constants/web_site_config.dart';
import '../domain/repositories/share_link_repository.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';

enum _ShareLinkViewState { loading, loaded, error, accessDenied }

/// Tela de administração do link público somente leitura do site do grupo.
///
/// Permite consultar, gerar, copiar, girar e desativar o token via
/// [ShareLinkRepository]. Nunca registra o token em logs.
class ShareLinkScreen extends StatefulWidget {
  const ShareLinkScreen({super.key, required this.groupId});

  final String groupId;

  @override
  State<ShareLinkScreen> createState() => _ShareLinkScreenState();
}

class _ShareLinkScreenState extends State<ShareLinkScreen> {
  _ShareLinkViewState _viewState = _ShareLinkViewState.loading;
  String? _token;
  String? _errorMessage;
  bool _isBusy = false;
  bool _showRotatedNotice = false;

  ShareLinkRepository? get _repository => AppServices.instance.shareLinks;

  @override
  void initState() {
    super.initState();
    _loadToken();
  }

  Future<void> _loadToken() async {
    final repo = _repository;
    if (repo == null) {
      setState(() {
        _viewState = _ShareLinkViewState.accessDenied;
        _errorMessage =
            'Gerenciamento de link do site indisponível neste aplicativo.';
      });
      return;
    }

    setState(() {
      _viewState = _ShareLinkViewState.loading;
      _errorMessage = null;
    });

    try {
      final token = await repo.getToken(widget.groupId);
      if (!mounted) return;
      setState(() {
        _token = (token != null && token.trim().isNotEmpty)
            ? token.trim()
            : null;
        _viewState = _ShareLinkViewState.loaded;
      });
    } on ShareLinkAccessDenied catch (e) {
      if (!mounted) return;
      setState(() {
        _token = null;
        _viewState = _ShareLinkViewState.accessDenied;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _viewState = _ShareLinkViewState.error;
        _errorMessage =
            'Não foi possível carregar o link do site. Verifique sua conexão e tente novamente.';
      });
    }
  }

  Future<bool> _confirmInvalidationDialog({
    required String title,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        final tokens = dialogContext.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'O link atual deixará de funcionar para todos.',
            style: TextStyle(color: tokens.textMuted, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text('Cancelar', style: TextStyle(color: tokens.textMuted)),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: isDestructive ? tokens.error : tokens.accent,
                foregroundColor: isDestructive ? Colors.white : tokens.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(confirmLabel),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  Future<void> _handleGenerateOrRotate({required bool isRotate}) async {
    final repo = _repository;
    if (repo == null || _isBusy) return;

    if (isRotate) {
      final confirmed = await _confirmInvalidationDialog(
        title: 'Gerar novo link do site?',
        confirmLabel: 'Gerar novo link',
      );
      if (!confirmed || !mounted) return;
    }

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      final newToken = await repo.rotate(widget.groupId);
      if (!mounted) return;
      setState(() {
        _token = newToken;
        _viewState = _ShareLinkViewState.loaded;
        _showRotatedNotice = isRotate;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isRotate
                ? 'Novo link gerado com sucesso.'
                : 'Link do site gerado com sucesso.',
          ),
        ),
      );
    } on ShareLinkAccessDenied catch (e) {
      if (!mounted) return;
      setState(() {
        _token = null;
        _viewState = _ShareLinkViewState.accessDenied;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível atualizar o link. Verifique sua conexão e tente novamente.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleRevoke() async {
    final repo = _repository;
    if (repo == null || _isBusy) return;

    final confirmed = await _confirmInvalidationDialog(
      title: 'Desativar link do site?',
      confirmLabel: 'Desativar link',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() {
      _isBusy = true;
      _errorMessage = null;
    });

    try {
      await repo.revoke(widget.groupId);
      if (!mounted) return;
      setState(() {
        _token = null;
        _viewState = _ShareLinkViewState.loaded;
        _showRotatedNotice = true;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link do site desativado com sucesso.')),
      );
    } on ShareLinkAccessDenied catch (e) {
      if (!mounted) return;
      setState(() {
        _token = null;
        _viewState = _ShareLinkViewState.accessDenied;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Não foi possível desativar o link. Verifique sua conexão e tente novamente.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBusy = false);
      }
    }
  }

  Future<void> _handleCopy(String url) async {
    await Clipboard.setData(ClipboardData(text: url));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Link copiado para a área de transferência.'),
      ),
    );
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
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          tokens.formatTitle('Link do site'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(tokens),
    );
  }

  Widget _buildBody(AppThemeTokens tokens) {
    switch (_viewState) {
      case _ShareLinkViewState.loading:
        return const AppLoadingState();
      case _ShareLinkViewState.accessDenied:
        return _buildStatusCard(
          tokens: tokens,
          icon: Icons.lock_outline,
          iconColor: tokens.error,
          title: 'Acesso negado',
          message:
              _errorMessage ??
              'Apenas administradores podem gerenciar o link do site.',
        );
      case _ShareLinkViewState.error:
        return _buildStatusCard(
          tokens: tokens,
          icon: Icons.wifi_off_outlined,
          iconColor: tokens.warning,
          title: 'Erro ao carregar',
          message:
              _errorMessage ??
              'Não foi possível carregar o link do site. Verifique sua conexão.',
          action: FilledButton.icon(
            key: const Key('share_link_retry_button'),
            onPressed: _loadToken,
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Tentar de novo'),
          ),
        );
      case _ShareLinkViewState.loaded:
        final token = _token;
        if (token == null) {
          return _buildDisabledState(tokens);
        }
        return _buildActiveState(tokens, buildGroupShareUrl(token));
    }
  }

  Widget _buildStatusCard({
    required AppThemeTokens tokens,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: AppCard(
          padding: const EdgeInsets.all(20),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 28),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  message,
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 14,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (action != null) ...[const SizedBox(height: 20), action],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFutNotice(AppThemeTokens tokens) {
    return AppCard(
      key: const Key('share_link_rotated_notice'),
      padding: const EdgeInsets.all(14),
      color: tokens.warning.withValues(alpha: 0.12),
      borderColor: tokens.warning.withValues(alpha: 0.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.warning_amber_rounded, color: tokens.warning, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Atenção: o link curto /fut só muda após atualizar o '
              'secret FUT_TOKEN e rodar o deploy.',
              style: TextStyle(
                color: tokens.textPrimary,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisabledState(AppThemeTokens tokens) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_showRotatedNotice) ...[
          _buildFutNotice(tokens),
          const SizedBox(height: 16),
        ],
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                    child: Icon(
                      Icons.link_off,
                      color: tokens.accentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Link do site desativado',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Quando ativado, qualquer pessoa com o link poderá visualizar '
                'o grupo em modo somente leitura, sem precisar de login.',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                key: const Key('share_link_generate_button'),
                onPressed: _isBusy
                    ? null
                    : () => _handleGenerateOrRotate(isRotate: false),
                icon: _isBusy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.link, size: 18),
                label: const Text('Gerar link'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActiveState(AppThemeTokens tokens, String shareUrl) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_showRotatedNotice) ...[
          _buildFutNotice(tokens),
          const SizedBox(height: 16),
        ],
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: tokens.success.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                    child: Icon(
                      Icons.public,
                      color: tokens.success,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Link somente leitura ativo',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Quem tiver este link pode acompanhar ranking, peladas e '
                'estatísticas do grupo sem fazer login.',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  border: Border.all(color: tokens.border),
                ),
                child: SelectableText(
                  shareUrl,
                  key: const Key('share_link_url_text'),
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('share_link_copy_button'),
                onPressed: _isBusy ? null : () => _handleCopy(shareUrl),
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Copiar'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('share_link_rotate_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.accentText,
                  side: BorderSide(color: tokens.accent),
                ),
                onPressed: _isBusy
                    ? null
                    : () => _handleGenerateOrRotate(isRotate: true),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Gerar novo link'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('share_link_revoke_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.error,
                  side: BorderSide(color: tokens.error),
                ),
                onPressed: _isBusy ? null : _handleRevoke,
                icon: const Icon(Icons.link_off, size: 18),
                label: const Text('Desativar link'),
              ),
              if (_isBusy) ...[
                const SizedBox(height: 14),
                Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.accent,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
