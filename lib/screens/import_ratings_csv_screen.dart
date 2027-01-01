import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../app/app_services.dart';
import '../models/player_model.dart';
import '../services/group_bootstrap.dart';
import '../services/ratings_backup_store.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/community_ratings_csv.dart';
import '../utils/friendly_error.dart';
import '../utils/share_helper.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';

/// Assinatura do seletor de arquivos CSV (permite injeção em testes).
typedef CsvFilesPicker = Future<List<NamedCsvFile>?> Function({
  required bool allowMultiple,
});

/// Assinatura do compartilhador da planilha modelo CSV (permite injeção em testes).
typedef CsvTemplateSharer = Future<void> Function(
  String csvContent,
  String fileName,
);

/// Tela de importação de notas da comunidade via `.csv` (item 18).
///
/// Aceita tanto o formato consolidado (`medias.csv`: `player_id,jogador,avg_*`)
/// quanto múltiplos arquivos de votos individuais no formato Peladex
/// (`jogador,pac,sho,pas,dri,def,phy[,votante]`).
class ImportRatingsCsvScreen extends StatefulWidget {
  final String groupId;
  final CsvFilesPicker? pickCsvFiles;
  final CsvTemplateSharer? shareTemplateCsv;

  const ImportRatingsCsvScreen({
    super.key,
    required this.groupId,
    this.pickCsvFiles,
    this.shareTemplateCsv,
  });

  @override
  State<ImportRatingsCsvScreen> createState() => _ImportRatingsCsvScreenState();
}

class _ImportRatingsCsvScreenState extends State<ImportRatingsCsvScreen> {
  List<PlayerModel> _roster = const [];
  bool _isLoadingRoster = true;
  bool _isApplying = false;
  bool _backupSavedNotice = false;
  String? _loadError;
  String? _parseError;
  CsvImportResult? _result;

  /// Mapeamento `entry.key -> playerId` escolhido pelo admin na conferência.
  /// Valor `null` significa ignorar aquela entrada.
  final Map<String, String?> _selectedPlayerByEntryKey = {};

  bool get _isPeladex => !AppServices.instance.features.hasAuth;

  @override
  void initState() {
    super.initState();
    _loadRoster();
  }

  Future<void> _loadRoster() async {
    setState(() {
      _isLoadingRoster = true;
      _loadError = null;
    });
    try {
      final fetched =
          await AppServices.instance.players.getPlayersByGroup(widget.groupId);
      if (!mounted) return;
      setState(() {
        _roster = [...fetched]
          ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
        _isLoadingRoster = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = friendlyError(e, acao: 'carregar o elenco');
        _isLoadingRoster = false;
      });
    }
  }

  Future<List<NamedCsvFile>?> _defaultPickCsvFiles({
    required bool allowMultiple,
  }) async {
    final picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['csv'],
      allowMultiple: allowMultiple,
      withData: true,
    );
    if (picked == null || picked.files.isEmpty) return null;

    final files = <NamedCsvFile>[];
    for (final f in picked.files) {
      final bytes = f.bytes;
      if (bytes == null) {
        throw FormatException(
          'Não foi possível ler o conteúdo de "${f.name}".',
        );
      }
      final content = utf8.decode(bytes);
      files.add(NamedCsvFile(name: f.name, content: content));
    }
    return files;
  }

  Future<void> _pickAndParse({required bool allowMultiple}) async {
    setState(() {
      _parseError = null;
      _backupSavedNotice = false;
    });
    try {
      final picker = widget.pickCsvFiles ?? _defaultPickCsvFiles;
      final files = await picker(allowMultiple: allowMultiple);
      if (files == null || files.isEmpty || !mounted) return;

      final parsed = parseRatingsCsvFiles(files, _roster);
      _selectedPlayerByEntryKey.clear();
      for (final entry in parsed.entries) {
        _selectedPlayerByEntryKey[entry.key] = entry.matchedPlayer?.id;
      }

      setState(() {
        _result = parsed;
      });
    } on FormatException catch (e) {
      if (!mounted) return;
      setState(() {
        _parseError = e.message;
        _result = null;
        _selectedPlayerByEntryKey.clear();
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _parseError = friendlyError(e, acao: 'ler o arquivo CSV');
        _result = null;
        _selectedPlayerByEntryKey.clear();
      });
    }
  }

  Future<void> _shareTemplate() async {
    try {
      final csv = generatePeladexTemplateCsv(_roster);
      const fileName = 'modelo_notas_peladex.csv';
      if (widget.shareTemplateCsv != null) {
        await widget.shareTemplateCsv!(csv, fileName);
      } else {
        await shareCsvFile(
          csv,
          fileName: fileName,
          text: 'Planilha modelo de notas da comunidade (.csv)',
        );
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Planilha modelo pronta para envio.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, acao: 'compartilhar a planilha')),
        ),
      );
    }
  }

  int get _confirmedCount {
    final res = _result;
    if (res == null) return 0;
    return res.entries
        .where((e) => _selectedPlayerByEntryKey[e.key] != null)
        .length;
  }

  Future<void> _applyImport() async {
    final res = _result;
    if (res == null || _isApplying) return;

    final toApply = <({CsvParsedEntry entry, String playerId})>[];
    final seenPlayerIds = <String>{};
    for (final entry in res.entries) {
      final pid = _selectedPlayerByEntryKey[entry.key];
      if (pid == null) continue;
      if (seenPlayerIds.contains(pid)) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'O mesmo jogador foi escolhido mais de uma vez. Ajuste na conferência.',
            ),
          ),
        );
        return;
      }
      seenPlayerIds.add(pid);
      toApply.add((entry: entry, playerId: pid));
    }

    if (toApply.isEmpty) return;

    setState(() => _isApplying = true);
    try {
      await RatingsBackupStore.saveBackup(widget.groupId, _roster);
      if (mounted) setState(() => _backupSavedNotice = true);

      for (final item in toApply) {
        await AppServices.instance.players.setCommunityAttributes(
          groupId: widget.groupId,
          playerId: item.playerId,
          attributes: item.entry.attributes,
        );
      }

      await GroupBootstrap.refreshLocalSnapshot(widget.groupId);
      if (!mounted) return;

      final count = toApply.length;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            count == 1
                ? 'Notas de 1 jogador importadas. Backup local salvo.'
                : 'Notas de $count jogadores importadas. Backup local salvo.',
          ),
        ),
      );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(friendlyError(e, acao: 'aplicar as notas')),
          duration: const Duration(seconds: 6),
        ),
      );
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  String _formatAttrs(CsvParsedEntry entry) {
    final a = entry.attributes;
    return 'RIT ${a.pac} · FIN ${a.sho} · PAS ${a.pas} · '
        'DRI ${a.dri} · DEF ${a.def} · FIS ${a.phy}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final res = _result;
    final confirmedCount = _confirmedCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Importar notas (.csv)'),
      ),
      body: _isLoadingRoster
          ? const AppLoadingState()
          : _loadError != null
              ? AppErrorState(
                  message: _loadError!,
                  onRetry: _loadRoster,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  children: [
                    _buildInstructionsCard(tokens),
                    const SizedBox(height: 12),
                    _buildActionsCard(tokens),
                    if (_parseError != null) ...[
                      const SizedBox(height: 12),
                      _buildErrorCard(tokens, _parseError!),
                    ],
                    if (_backupSavedNotice) ...[
                      const SizedBox(height: 12),
                      _buildInfoBanner(
                        tokens,
                        Icons.backup_rounded,
                        'Backup local das notas atuais salvo neste aparelho.',
                      ),
                    ],
                    if (res != null) ...[
                      const SizedBox(height: 16),
                      _buildSummaryCard(tokens, res),
                      if (res.needsReview.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSectionTitle(
                          tokens,
                          'Para conferir (${res.needsReview.length})',
                        ),
                        const SizedBox(height: 8),
                        for (final entry in res.needsReview)
                          _buildReviewEntryCard(tokens, entry),
                      ],
                      if (res.recognized.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSectionTitle(
                          tokens,
                          'Reconhecidos (${res.recognized.length})',
                        ),
                        const SizedBox(height: 8),
                        for (final entry in res.recognized)
                          _buildRecognizedEntryCard(tokens, entry),
                      ],
                      if (res.rejected.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _buildSectionTitle(
                          tokens,
                          'Linhas recusadas (${res.rejected.length})',
                        ),
                        const SizedBox(height: 8),
                        for (final row in res.rejected)
                          _buildRejectedRowCard(tokens, row),
                      ],
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          key: const Key('import_csv_apply_button'),
                          onPressed: (confirmedCount > 0 && !_isApplying)
                              ? _applyImport
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.accent,
                            foregroundColor: tokens.onAccent,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: _isApplying
                              ? SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: tokens.onAccent,
                                  ),
                                )
                              : const Icon(Icons.check_rounded),
                          label: Text(
                            _isApplying
                                ? 'Aplicando notas...'
                                : 'Aplicar notas ($confirmedCount)',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
    );
  }

  Widget _buildInstructionsCard(AppThemeTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Como funciona',
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Escolha um arquivo consolidado (player_id, jogador, avg_pac, '
            'avg_sho, avg_pas, avg_dri, avg_def, avg_phy) em UTF-8, separado '
            'por vírgula, com notas de 0 a 100.',
            style: TextStyle(color: tokens.textMuted, fontSize: 13),
          ),
          if (_isPeladex) ...[
            const SizedBox(height: 6),
            Text(
              'No Peladex você também pode compartilhar a planilha modelo '
              '(jogador, pac, sho, pas, dri, def, phy) e importar vários '
              'arquivos de votos de uma vez. Se houver coluna "votante", o '
              'voto da pessoa nela mesma é ignorado.',
              style: TextStyle(color: tokens.textMuted, fontSize: 13),
            ),
          ],
          const SizedBox(height: 6),
          Text(
            'Antes de aplicar, o app salva um backup local das notas atuais. '
            'Quem for importado perde a nota geral digitada à mão para os 6 '
            'atributos valerem. Quem não está no arquivo não muda.',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildActionsCard(AppThemeTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ElevatedButton.icon(
            key: const Key('import_csv_pick_button'),
            onPressed: _isApplying
                ? null
                : () => _pickAndParse(allowMultiple: _isPeladex),
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: const Icon(Icons.upload_file_rounded),
            label: Text(
              _isPeladex
                  ? 'Escolher arquivo(s) .csv'
                  : 'Escolher arquivo .csv',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          if (_isPeladex) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              key: const Key('import_csv_template_button'),
              onPressed: (_isApplying || _roster.isEmpty)
                  ? null
                  : _shareTemplate,
              icon: const Icon(Icons.share_rounded),
              label: const Text('Baixar/Compartilhar planilha modelo'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildErrorCard(AppThemeTokens tokens, String message) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline_rounded, color: tokens.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: tokens.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBanner(
    AppThemeTokens tokens,
    IconData icon,
    String text,
  ) {
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(icon, color: tokens.accentText, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: tokens.textPrimary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(AppThemeTokens tokens, CsvImportResult res) {
    final formatLabel = res.format == CsvImportFormat.consolidated
        ? 'Formato consolidado (medias.csv)'
        : 'Votos individuais (Peladex · ${res.filesProcessed} '
            '${res.filesProcessed == 1 ? 'arquivo' : 'arquivos'})';
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatLabel,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Reconhecidos: ${res.recognized.length} · '
            'Para conferir: ${res.needsReview.length} · '
            'Recusados: ${res.rejected.length}'
            '${res.selfVotesIgnoredTotal > 0 ? ' · Auto-votos ignorados: ${res.selfVotesIgnoredTotal}' : ''}',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(AppThemeTokens tokens, String title) {
    return Text(
      title,
      style: TextStyle(
        color: tokens.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.w700,
      ),
    );
  }

  Widget _buildRecognizedEntryCard(
    AppThemeTokens tokens,
    CsvParsedEntry entry,
  ) {
    final player = entry.matchedPlayer!;
    final willClearOverride = player.communityRatingOverride != null;
    final subtitle = _formatAttrs(entry);
    final matchDetail = entry.matchedById
        ? 'Encontrado por player_id'
        : 'Encontrado por nome';
    final votesDetail = entry.voteCount > 1 ? ' · ${entry.voteCount} votos' : '';

    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_outline_rounded,
                color: tokens.accentText,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  player.name,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton(
                onPressed: _isApplying
                    ? null
                    : () => setState(() {
                          final current = _selectedPlayerByEntryKey[entry.key];
                          _selectedPlayerByEntryKey[entry.key] =
                              current == null ? player.id : null;
                        }),
                child: Text(
                  _selectedPlayerByEntryKey[entry.key] == null
                      ? 'Incluir'
                      : 'Ignorar',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
          Text(
            subtitle,
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            '$matchDetail$votesDetail'
            '${willClearOverride ? ' · Nota manual (${player.communityRatingOverride!.toStringAsFixed(0)}) será substituída' : ''}',
            style: TextStyle(color: tokens.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildReviewEntryCard(AppThemeTokens tokens, CsvParsedEntry entry) {
    final isAmbiguous = entry.status == CsvMatchStatus.ambiguous;
    final statusText = isAmbiguous
        ? 'Nome repetido no elenco (${entry.candidates.length} candidatos)'
        : 'Não encontrado no elenco';
    final selectedId = _selectedPlayerByEntryKey[entry.key];
    final orderedOptions = <PlayerModel>[
      ...entry.candidates,
      for (final p in _roster)
        if (!entry.candidates.any((c) => c.id == p.id)) p,
    ];

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: tokens.warning,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  entry.rawName,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            statusText,
            style: TextStyle(color: tokens.warning, fontSize: 12),
          ),
          const SizedBox(height: 2),
          Text(
            _formatAttrs(entry),
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String?>(
            key: Key('import_csv_dropdown_${entry.key}'),
            initialValue: selectedId,
            isExpanded: true,
            decoration: const InputDecoration(
              labelText: 'Associar jogador',
              isDense: true,
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Ignorar'),
              ),
              for (final p in orderedOptions)
                DropdownMenuItem<String?>(
                  value: p.id,
                  child: Text(p.name, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: _isApplying
                ? null
                : (value) => setState(() {
                      _selectedPlayerByEntryKey[entry.key] = value;
                    }),
          ),
        ],
      ),
    );
  }

  Widget _buildRejectedRowCard(AppThemeTokens tokens, CsvRejectedRow row) {
    final prefix = row.fileName != null
        ? '${row.fileName} · Linha ${row.lineNumber}'
        : 'Linha ${row.lineNumber}';
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.cancel_outlined, color: tokens.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$prefix — ${row.rawName}',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  row.reason,
                  style: TextStyle(color: tokens.error, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
