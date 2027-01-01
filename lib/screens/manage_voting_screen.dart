import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../models/season_model.dart';
import '../models/voting_models.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/votes_csv_exporter.dart';
import '../utils/votes_file_sharer.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_confirm_dialog.dart';
import '../widgets/shared/app_page_header.dart';
import '../widgets/shared/app_state_views.dart';

/// Tela "Gerenciar votação" (em Configurações, só para quem tem `is_manager`).
class ManageVotingScreen extends StatefulWidget {
  final String groupId;
  final Future<void> Function(Map<String, String> files, {String? subject})?
      onShareFiles;

  const ManageVotingScreen({
    super.key,
    required this.groupId,
    this.onShareFiles,
  });

  @override
  State<ManageVotingScreen> createState() => _ManageVotingScreenState();
}

class _ManageVotingScreenState extends State<ManageVotingScreen> {
  bool _loading = true;
  bool _busy = false;
  String? _error;
  VoteState? _state;
  List<SeasonModel> _seasons = const [];

  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _minGamesController =
      TextEditingController(text: '20');
  final TextEditingController _daysController =
      TextEditingController(text: '7');
  final Set<String> _selectedSeasonIds = {};
  String? _baseSeasonId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _minGamesController.dispose();
    _daysController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final repo = AppServices.instance.voting;
    if (repo == null) {
      setState(() {
        _loading = false;
        _error = 'Votação indisponível.';
      });
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        repo.getVoteState(widget.groupId),
        AppServices.instance.seasons.getSeasons(widget.groupId),
      ]);
      if (!mounted) return;
      setState(() {
        _state = results[0] as VoteState;
        _seasons = results[1] as List<SeasonModel>;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Não foi possível carregar os dados da votação.';
      });
    }
  }

  Future<void> _openPeriod() async {
    final repo = AppServices.instance.voting;
    if (repo == null || _busy) return;
    final title = _titleController.text.trim();
    final minGames = int.tryParse(_minGamesController.text.trim()) ?? 20;
    final days = int.tryParse(_daysController.text.trim()) ?? 7;

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Digite um título para a votação.')),
      );
      return;
    }
    if (_selectedSeasonIds.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Escolha pelo menos uma temporada nova.'),
        ),
      );
      return;
    }
    if (days < 1 || days > 60) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('A duração deve ser entre 1 e 60 dias.')),
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await repo.createVotePeriod(
        groupId: widget.groupId,
        title: title,
        seasonIds: _selectedSeasonIds.toList(),
        baseSeasonId: _baseSeasonId,
        minGames: minGames,
        days: days,
      );
      if (!mounted) return;
      _titleController.clear();
      _selectedSeasonIds.clear();
      _baseSeasonId = null;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votação aberta!')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      final tokens = context.appTokens;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao abrir votação: $e'),
          backgroundColor: tokens.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _closePeriod(VotePeriod period) async {
    final repo = AppServices.instance.voting;
    if (repo == null || _busy) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Fechar votação?',
      message:
          'Depois de fechar, ninguém poderá enviar ou alterar votos em "${period.title}". Você poderá baixar os arquivos CSV.',
      confirmLabel: 'Fechar votação',
      destructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await repo.closeVotePeriod(period.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Votação fechada.')),
      );
      await _load();
    } catch (e) {
      if (!mounted) return;
      final tokens = context.appTokens;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao fechar votação: $e'),
          backgroundColor: tokens.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportVotes(VotePeriod period) async {
    final repo = AppServices.instance.voting;
    if (repo == null || _busy) return;
    setState(() => _busy = true);
    try {
      final rows = await repo.exportVotes(period.id);
      if (!mounted) return;
      if (rows.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Nenhum voto registrado neste período.')),
        );
        return;
      }
      final files = VotesCsvExporter.buildFilesByVoter(rows);
      final sharer = widget.onShareFiles ?? shareVotesCsvFiles;
      await sharer(files, subject: 'Votos — ${period.title}');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${files.length} arquivo(s) de votos prontos.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      final tokens = context.appTokens;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erro ao baixar votos: $e'),
          backgroundColor: tokens.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final state = _state;
    final period = state?.period;

    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: 'Gerenciar votação',
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: tokens.headerText),
                onPressed: () => Navigator.of(context).pop(),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.refresh_rounded, color: tokens.headerText),
                  tooltip: 'Atualizar',
                  onPressed: _loading || _busy ? null : _load,
                ),
              ],
            ),
            Expanded(
              child: _loading
                  ? const AppLoadingState()
                  : _error != null
                      ? AppErrorState(message: _error!, onRetry: _load)
                      : state == null || !state.isManager
                          ? const AppEmptyState(
                              icon: Icons.lock_outline_rounded,
                              title: 'Acesso restrito',
                              subtitle:
                                  'Apenas o responsável pela votação pode gerenciar períodos.',
                            )
                          : ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (period != null) ...[
                                  _buildCurrentPeriodCard(tokens, period, state),
                                  const SizedBox(height: 16),
                                ],
                                if (period == null || !period.open)
                                  _buildCreatePeriodCard(tokens),
                              ],
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCurrentPeriodCard(
    AppThemeTokens tokens,
    VotePeriod period,
    VoteState state,
  ) {
    final progress = state.progress ?? const [];
    final votedCount = progress.where((p) => p.count > 0).length;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  period.title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: (period.open ? tokens.success : tokens.textMuted)
                      .withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                ),
                child: Text(
                  period.open ? 'Aberta' : 'Fechada',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: period.open ? tokens.success : tokens.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Participação: $votedCount de ${progress.length} votantes já enviaram votos',
            style: TextStyle(fontSize: 13, color: tokens.textMuted),
          ),
          const SizedBox(height: 14),

          if (period.open)
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                key: const Key('manage_voting_close_button'),
                onPressed: _busy ? null : () => _closePeriod(period),
                icon: const Icon(Icons.lock_rounded, size: 18),
                label: const Text('Fechar votação'),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.error,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 46,
              child: FilledButton.icon(
                key: const Key('manage_voting_export_button'),
                onPressed: _busy ? null : () => _exportVotes(period),
                icon: const Icon(Icons.download_rounded, size: 18),
                label: const Text('Baixar votos (.csv)'),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
              ),
            ),

          if (progress.isNotEmpty) ...[
            const SizedBox(height: 16),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: 12),
            Text(
              'Andamento (sem notas)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            for (final item in progress)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Icon(
                      item.count > 0
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      size: 16,
                      color: item.count > 0 ? tokens.success : tokens.textMuted,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.name,
                        style: TextStyle(
                          fontSize: 13,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      '${item.count} ${item.count == 1 ? 'voto' : 'votos'}',
                      style: tokens.numberStyle(
                        fontSize: 13,
                        color: item.count > 0
                            ? tokens.accentText
                            : tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildCreatePeriodCard(AppThemeTokens tokens) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Abrir nova votação',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('manage_voting_title_field'),
            controller: _titleController,
            decoration: InputDecoration(
              labelText: 'Título',
              hintText: 'Ex.: Votação 2027.1',
              filled: true,
              fillColor: tokens.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Temporadas novas (quem jogou pode votar)',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          if (_seasons.isEmpty)
            Text(
              'Nenhuma temporada cadastrada no grupo.',
              style: TextStyle(fontSize: 12, color: tokens.textMuted),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final s in _seasons)
                  FilterChip(
                    label: Text(s.name),
                    selected: _selectedSeasonIds.contains(s.id),
                    onSelected: (selected) {
                      setState(() {
                        if (selected) {
                          _selectedSeasonIds.add(s.id);
                        } else {
                          _selectedSeasonIds.remove(s.id);
                        }
                      });
                    },
                  ),
              ],
            ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String?>(
            key: ValueKey(_baseSeasonId),
            initialValue: _baseSeasonId,
            decoration: InputDecoration(
              labelText: 'Temporada base (opcional)',
              filled: true,
              fillColor: tokens.surfaceAlt,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Nenhuma'),
              ),
              for (final s in _seasons)
                DropdownMenuItem<String?>(
                  value: s.id,
                  child: Text(s.name),
                ),
            ],
            onChanged: (val) => setState(() => _baseSeasonId = val),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _minGamesController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Mín. jogos na base',
                    filled: true,
                    fillColor: tokens.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _daysController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Duração (dias)',
                    filled: true,
                    fillColor: tokens.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 48,
            child: FilledButton(
              key: const Key('manage_voting_open_button'),
              onPressed: _busy ? null : _openPeriod,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.accent,
                foregroundColor: tokens.onAccent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              child: const Text(
                'Abrir votação',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
