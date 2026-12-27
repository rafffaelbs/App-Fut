import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/app_services.dart';
import '../constants/app_colors.dart';
import '../constants/web_site_config.dart';
import '../domain/repositories/share_link_repository.dart';

enum _ShareLinkViewState {
  loading,
  loaded,
  error,
  accessDenied,
}

/// Tela de administração do link público somente leitura do site do grupo.
///
/// Permite consultar, gerar, copiar, girar e desativar o token via
/// [ShareLinkRepository]. Nunca registra o token em logs.
class ShareLinkScreen extends StatefulWidget {
  const ShareLinkScreen({
    super.key,
    required this.groupId,
  });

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
        _token = (token != null && token.trim().isNotEmpty) ? token.trim() : null;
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
        return AlertDialog(
          backgroundColor: AppColors.headerBlue,
          title: Text(
            title,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'O link atual deixará de funcionar para todos.',
            style: TextStyle(color: AppColors.textDim, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              style: isDestructive
                  ? FilledButton.styleFrom(backgroundColor: AppColors.danger)
                  : null,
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
        title: 'Girar link do site?',
        confirmLabel: 'Girar link',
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
        _showRotatedNotice = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Link do site desativado com sucesso.'),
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
      const SnackBar(content: Text('Link copiado para a área de transferência.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      appBar: AppBar(
        backgroundColor: AppColors.headerBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Link do site',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    switch (_viewState) {
      case _ShareLinkViewState.loading:
        return const Center(child: CircularProgressIndicator());
      case _ShareLinkViewState.accessDenied:
        return _buildStatusCard(
          icon: Icons.lock_outline,
          iconColor: AppColors.danger,
          title: 'Acesso negado',
          message: _errorMessage ??
              'Apenas administradores podem gerenciar o link do site.',
        );
      case _ShareLinkViewState.error:
        return _buildStatusCard(
          icon: Icons.wifi_off_outlined,
          iconColor: AppColors.warning,
          title: 'Erro ao carregar',
          message: _errorMessage ??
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
          return _buildDisabledState();
        }
        return _buildActiveState(buildGroupShareUrl(token));
    }
  }

  Widget _buildStatusCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String message,
    Widget? action,
  }) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSubtle),
          ),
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
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                message,
                style: const TextStyle(
                  color: AppColors.textDim,
                  fontSize: 14,
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                const SizedBox(height: 20),
                action,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDisabledState() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accentBlue.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.link_off,
                      color: AppColors.accentBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Link do site desativado',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Quando ativado, qualquer pessoa com o link poderá visualizar '
                'o grupo em modo somente leitura, sem precisar de login.',
                style: TextStyle(
                  color: AppColors.textDim,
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

  Widget _buildActiveState(String shareUrl) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_showRotatedNotice) ...[
          Container(
            key: const Key('share_link_rotated_notice'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.warning.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.5),
              ),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                  size: 22,
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Atenção: o link curto /fut só muda após atualizar o '
                    'secret FUT_TOKEN e rodar o deploy.',
                    style: TextStyle(
                      color: AppColors.textWhite,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.highlightGreen.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.public,
                      color: AppColors.highlightGreen,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Link somente leitura ativo',
                      style: TextStyle(
                        color: AppColors.textWhite,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Text(
                'Quem tiver este link pode acompanhar ranking, peladas e '
                'estatísticas do grupo sem fazer login.',
                style: TextStyle(
                  color: AppColors.textDim,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.deepBlue,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: SelectableText(
                  shareUrl,
                  key: const Key('share_link_url_text'),
                  style: const TextStyle(
                    color: AppColors.textWhite,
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
                  foregroundColor: AppColors.accentBlue,
                  side: const BorderSide(color: AppColors.accentBlue),
                ),
                onPressed: _isBusy
                    ? null
                    : () => _handleGenerateOrRotate(isRotate: true),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Girar link'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: const Key('share_link_revoke_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                ),
                onPressed: _isBusy ? null : _handleRevoke,
                icon: const Icon(Icons.link_off, size: 18),
                label: const Text('Desativar link'),
              ),
              if (_isBusy) ...[
                const SizedBox(height: 14),
                const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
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
