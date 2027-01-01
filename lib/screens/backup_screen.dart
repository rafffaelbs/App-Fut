import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_services.dart';
import '../domain/services/backup_service.dart';
import '../services/backup_reminder_service.dart';
import '../services/dashboard_store.dart';
import '../services/group_bootstrap.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_confirm_dialog.dart';

/// Tela de exportação e importação do banco SQLite local (`.db`) do app público.
///
/// Mantém isolamento total da camada SQLite nativa e `dart:io` para preservar
/// a compatibilidade do build web (`main_web.dart`).
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    this.groupId,
    this.pickBackupFilePath,
    this.shareBackupFile,
    this.shareBackupWithText,
    this.onImportCompleted,
    this.nowProvider,
  });

  /// Grupo opcional para checar se há partida nova há >= 14 dias sem backup.
  final String? groupId;

  /// Seletor opcional de arquivo para testes.
  final Future<String?> Function()? pickBackupFilePath;

  /// Compartilhamento opcional de arquivo para testes.
  final Future<void> Function(String path)? shareBackupFile;

  /// Compartilhamento opcional com texto para testes (valida orientação do Drive).
  final Future<void> Function(String path, String text)? shareBackupWithText;

  /// Ação opcional após importação bem-sucedida (por padrão recarrega a rota `/`).
  final VoidCallback? onImportCompleted;

  /// Relógio opcional para testes.
  final DateTime Function()? nowProvider;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isBusy = false;
  String? _busyMessage;
  DateTime? _lastBackupAt;
  bool _showOverdueWarning = false;

  @override
  void initState() {
    super.initState();
    _loadBackupStatus();
  }

  Future<void> _loadBackupStatus() async {
    final lastBackup = await BackupReminderService.getLastBackupExportedAt();
    bool showWarning = false;

    final groupId = widget.groupId;
    if (groupId != null && groupId.trim().isNotEmpty) {
      try {
        final matches =
            await AppServices.instance.matches.getMatchesByGroup(groupId);
        showWarning = BackupReminderService.shouldShowReminder(
          lastBackupAt: lastBackup,
          matches: matches,
          now: widget.nowProvider?.call(),
        );
      } catch (_) {
        showWarning = false;
      }
    }

    if (!mounted) return;
    setState(() {
      _lastBackupAt = lastBackup;
      _showOverdueWarning = showWarning;
    });
  }

  Future<String?> _pickFile() async {
    if (widget.pickBackupFilePath != null) {
      return widget.pickBackupFilePath!();
    }
    final result = await FilePicker.pickFiles(
      type: FileType.any,
      allowMultiple: false,
    );
    if (result == null || result.files.isEmpty) return null;
    return result.files.single.path;
  }

  Future<void> _shareFile(String path) async {
    const shareText =
        'Backup do banco de dados (.db)\n$kBackupGoogleDriveHint';
    if (widget.shareBackupWithText != null) {
      await widget.shareBackupWithText!(path, shareText);
      return;
    }
    if (widget.shareBackupFile != null) {
      await widget.shareBackupFile!(path);
      return;
    }
    await Share.shareXFiles(
      <XFile>[XFile(path)],
      text: shareText,
    );
  }

  Future<void> _handleExport() async {
    final backupService = AppServices.instance.backup;
    if (backupService == null || _isBusy) return;

    setState(() {
      _isBusy = true;
      _busyMessage = 'Gerando backup do banco (.db)...';
    });

    try {
      final exportedPath = await backupService.exportBackup();
      final exportedAt = await BackupReminderService.recordBackupExported(
        widget.nowProvider?.call(),
      );
      if (mounted) {
        setState(() {
          _lastBackupAt = exportedAt;
          _showOverdueWarning = false;
        });
      }
      if (!mounted) return;
      await _shareFile(exportedPath);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Backup (.db) gerado com sucesso! $kBackupGoogleDriveHint',
          ),
        ),
      );
    } on BackupException catch (e) {
      if (!mounted) return;
      await _showErrorDialog('Erro ao exportar backup', e.message);
    } catch (e) {
      if (!mounted) return;
      await _showErrorDialog(
        'Erro ao exportar backup',
        'Não foi possível exportar o banco de dados: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<void> _handleImport() async {
    final backupService = AppServices.instance.backup;
    if (backupService == null || _isBusy) return;

    String? selectedPath;
    try {
      selectedPath = await _pickFile();
    } catch (e) {
      if (!mounted) return;
      await _showErrorDialog(
        'Erro ao selecionar arquivo',
        'Não foi possível abrir o seletor de arquivos: $e',
      );
      return;
    }

    if (selectedPath == null || selectedPath.trim().isEmpty || !mounted) {
      return;
    }

    final confirmed = await _confirmImportDialog();
    if (!confirmed || !mounted) return;

    setState(() {
      _isBusy = true;
      _busyMessage = 'Validando e importando backup (.db)...';
    });

    try {
      await backupService.importBackup(selectedPath);
      DashboardStore.instance.invalidate();
      GroupBootstrap.instance.invalidateAll();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Backup importado com sucesso! Recarregando os dados do grupo...',
          ),
        ),
      );

      if (widget.onImportCompleted != null) {
        widget.onImportCompleted!();
      } else {
        Navigator.of(context, rootNavigator: true).pushNamedAndRemoveUntil(
          '/',
          (route) => false,
        );
      }
    } on BackupException catch (e) {
      if (!mounted) return;
      await _showErrorDialog('Não foi possível importar', e.message);
    } catch (e) {
      if (!mounted) return;
      await _showErrorDialog(
        'Não foi possível importar',
        'Ocorreu um erro ao importar o backup: $e',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isBusy = false;
          _busyMessage = null;
        });
      }
    }
  }

  Future<bool> _confirmImportDialog() {
    return showAppConfirmDialog(
      context,
      title: 'Substituir dados atuais?',
      message: 'Os dados atuais deste aparelho serão substituídos pelo arquivo '
          'selecionado.\n\n'
          'Antes da troca, um backup automático de segurança do banco atual '
          'será guardado no aparelho.\n\n'
          'Faça exportar/importar apenas entre partidas (o estado da partida '
          'em andamento não entra no backup).',
      confirmLabel: 'Importar e substituir',
      cancelLabel: 'Cancelar',
    );
  }

  Future<void> _showErrorDialog(String title, String message) async {
    await showDialog<void>(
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
            message,
            style: TextStyle(color: tokens.textMuted, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text('OK', style: TextStyle(color: tokens.accentText)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final hasBackupService =
        AppServices.instance.features.hasDbExportImport &&
        AppServices.instance.backup != null;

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
          tokens.formatTitle('Backup do Banco (.db)'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            padding: const EdgeInsets.all(14),
            color: tokens.warning.withValues(alpha: 0.12),
            borderColor: tokens.warning.withValues(alpha: 0.5),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.warning_amber_rounded,
                  color: tokens.warning,
                  size: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Faça exportar/importar apenas entre partidas '
                    '(o estado da partida em andamento não entra no backup).',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _buildLastBackupCard(tokens),
          if (_showOverdueWarning) ...[
            const SizedBox(height: 12),
            AppCard(
              key: const Key('backup_overdue_warning'),
              padding: const EdgeInsets.all(14),
              color: tokens.warning.withValues(alpha: 0.12),
              borderColor: tokens.warning.withValues(alpha: 0.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.schedule,
                    color: tokens.warning,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _lastBackupAt == null
                          ? 'Você já tem partidas registradas e ainda não gerou um backup. Gere um para não perder seus dados.'
                          : 'Faz 14 dias ou mais desde o último backup gerado e há partida nova. Vale gerar uma nova cópia.',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 13,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (_isBusy && _busyMessage != null) ...[
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.accent,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _busyMessage!,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          _buildActionCard(
            tokens: tokens,
            icon: Icons.upload_file_outlined,
            iconColor: tokens.accent,
            title: 'Exportar banco (.db)',
            description:
                'Gera uma cópia completa e segura dos dados locais (grupo, '
                'jogadores, temporadas, peladas, partidas e insígnias). '
                '$kBackupGoogleDriveHint',
            buttonKey: const Key('backup_export_button'),
            buttonLabel: 'Exportar banco (.db)',
            onPressed: (!hasBackupService || _isBusy) ? null : _handleExport,
          ),
          const SizedBox(height: 16),
          _buildActionCard(
            tokens: tokens,
            icon: Icons.download_for_offline_outlined,
            iconColor: tokens.warning,
            title: 'Importar banco (.db)',
            description:
                'Valida o arquivo escolhido e substitui os dados atuais deste '
                'aparelho. Um backup automático de segurança fica guardado '
                'antes da troca.',
            buttonKey: const Key('backup_import_button'),
            buttonLabel: 'Importar banco (.db)',
            isCaution: true,
            onPressed: (!hasBackupService || _isBusy) ? null : _handleImport,
          ),
        ],
      ),
    );
  }

  Widget _buildLastBackupCard(AppThemeTokens tokens) {
    final lastBackup = _lastBackupAt;
    final label = lastBackup == null
        ? 'Nenhum backup gerado ainda.'
        : 'Último backup gerado: ${BackupReminderService.formatDateTime(lastBackup)}';

    return AppCard(
      key: const Key('backup_last_exported_card'),
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.history, color: tokens.accentText, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kBackupUnverifiedNote,
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required AppThemeTokens tokens,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required Key buttonKey,
    required String buttonLabel,
    required VoidCallback? onPressed,
    bool isCaution = false,
  }) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            description,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          if (isCaution)
            OutlinedButton.icon(
              key: buttonKey,
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.warning,
                side: BorderSide(color: tokens.warning, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              icon: Icon(icon, size: 18),
              label: Text(buttonLabel),
            )
          else
            FilledButton.icon(
              key: buttonKey,
              onPressed: onPressed,
              icon: Icon(icon, size: 18),
              label: Text(buttonLabel),
            ),
        ],
      ),
    );
  }
}
