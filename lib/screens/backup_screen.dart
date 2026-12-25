import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../app/app_services.dart';
import '../constants/app_colors.dart';
import '../domain/services/backup_service.dart';
import '../services/dashboard_store.dart';
import '../services/group_bootstrap.dart';

/// Tela de exportação e importação do banco SQLite local (`.db`) do app público.
///
/// Mantém isolamento total da camada SQLite nativa e `dart:io` para preservar
/// a compatibilidade do build web (`main_web.dart`).
class BackupScreen extends StatefulWidget {
  const BackupScreen({
    super.key,
    this.pickBackupFilePath,
    this.shareBackupFile,
    this.onImportCompleted,
  });

  /// Seletor opcional de arquivo para testes.
  final Future<String?> Function()? pickBackupFilePath;

  /// Compartilhamento opcional de arquivo para testes.
  final Future<void> Function(String path)? shareBackupFile;

  /// Ação opcional após importação bem-sucedida (por padrão recarrega a rota `/`).
  final VoidCallback? onImportCompleted;

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isBusy = false;
  String? _busyMessage;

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
    if (widget.shareBackupFile != null) {
      await widget.shareBackupFile!(path);
      return;
    }
    await Share.shareXFiles(
      <XFile>[XFile(path)],
      text: 'Backup do banco de dados (.db)',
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
      if (!mounted) return;
      await _shareFile(exportedPath);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Backup (.db) gerado com sucesso!'),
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

  Future<bool> _confirmImportDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.headerBlue,
          title: const Text(
            'Substituir dados atuais?',
            style: TextStyle(
              color: AppColors.textWhite,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Os dados atuais deste aparelho serão substituídos pelo arquivo '
            'selecionado.\n\n'
            'Antes da troca, um backup automático de segurança do banco atual '
            'será guardado no aparelho.\n\n'
            'Faça exportar/importar apenas entre partidas (o estado da partida '
            'em andamento não entra no backup).',
            style: TextStyle(color: AppColors.textDim, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Importar e substituir'),
            ),
          ],
        );
      },
    );
    return result == true;
  }

  Future<void> _showErrorDialog(String title, String message) async {
    await showDialog<void>(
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
          content: Text(
            message,
            style: const TextStyle(color: AppColors.textDim, fontSize: 14),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('OK'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBackupService =
        AppServices.instance.features.hasDbExportImport &&
        AppServices.instance.backup != null;

    return Scaffold(
      backgroundColor: AppColors.deepBlue,
      appBar: AppBar(
        backgroundColor: AppColors.headerBlue,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'Backup do Banco (.db)',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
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
                    'Faça exportar/importar apenas entre partidas '
                    '(o estado da partida em andamento não entra no backup).',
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
          const SizedBox(height: 20),
          if (_isBusy && _busyMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.headerBlue,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      _busyMessage!,
                      style: const TextStyle(
                        color: AppColors.textWhite,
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
            icon: Icons.upload_file_outlined,
            iconColor: AppColors.accentBlue,
            title: 'Exportar banco (.db)',
            description:
                'Gera uma cópia completa e segura dos dados locais (grupo, '
                'jogadores, temporadas, peladas, partidas e insígnias) para '
                'guardar ou enviar para outro aparelho.',
            buttonKey: const Key('backup_export_button'),
            buttonLabel: 'Exportar banco (.db)',
            onPressed: (!hasBackupService || _isBusy) ? null : _handleExport,
          ),
          const SizedBox(height: 16),
          _buildActionCard(
            icon: Icons.download_for_offline_outlined,
            iconColor: AppColors.highlightGreen,
            title: 'Importar banco (.db)',
            description:
                'Valida o arquivo escolhido e substitui os dados atuais deste '
                'aparelho. Um backup automático de segurança fica guardado '
                'antes da troca.',
            buttonKey: const Key('backup_import_button'),
            buttonLabel: 'Importar banco (.db)',
            onPressed: (!hasBackupService || _isBusy) ? null : _handleImport,
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
    required Key buttonKey,
    required String buttonLabel,
    required VoidCallback? onPressed,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textWhite,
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
            style: const TextStyle(
              color: AppColors.textDim,
              fontSize: 13,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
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
