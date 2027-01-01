import 'package:flutter/material.dart';
import '../models/season_model.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/concurrent_edit_guard.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_confirm_dialog.dart';
import '../widgets/shared/app_state_views.dart';
import 'package:app_do_fut/app/app_services.dart';

class ManageSeasonsScreen extends StatefulWidget {
  final String groupId;

  const ManageSeasonsScreen({super.key, required this.groupId});

  @override
  State<ManageSeasonsScreen> createState() => _ManageSeasonsScreenState();
}

class _ManageSeasonsScreenState extends State<ManageSeasonsScreen> {
  List<SeasonModel> _seasons = [];
  bool _isLoading = true;
  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(true);

  @override
  void initState() {
    super.initState();
    _loadSeasons();
  }

  Future<void> _loadSeasons() async {
    setState(() => _isLoading = true);
    try {
      final fetched = await AppServices.instance.seasons.getSeasons(widget.groupId);
      setState(() => _seasons = fetched);
    } catch (e) {
      debugPrint('Error loading seasons: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showSeasonDialog({SeasonModel? season}) {
    if (!_canAdminister) return;
    final TextEditingController nameCtrl = TextEditingController(text: season?.name);
    DateTime? startDate = season?.startDate;
    DateTime? endDate = season?.endDate;
    bool isActiveFlag = season?.isActive ?? false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final tokens = context.appTokens;
            return AlertDialog(
              backgroundColor: tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                side: BorderSide(color: tokens.border, width: tokens.borderWidth),
              ),
              title: Text(
                season == null ? 'Nova Temporada' : 'Editar Temporada',
                style: TextStyle(color: tokens.textPrimary),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: nameCtrl,
                      style: TextStyle(color: tokens.textPrimary),
                      decoration: InputDecoration(
                        labelText: 'Nome (ex: 2026.1)',
                        labelStyle: TextStyle(color: tokens.textMuted),
                        enabledBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: tokens.border)),
                        focusedBorder: UnderlineInputBorder(
                            borderSide: BorderSide(color: tokens.accent)),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tokens.surfaceAlt,
                              foregroundColor: tokens.textPrimary,
                            ),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: startDate ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) setStateDialog(() => startDate = date);
                            },
                            child: Text(
                              startDate == null
                                  ? 'Início'
                                  : '${startDate!.day}/${startDate!.month}/${startDate!.year}',
                              style: TextStyle(color: tokens.textPrimary),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tokens.surfaceAlt,
                              foregroundColor: tokens.textPrimary,
                            ),
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: endDate ?? DateTime.now(),
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                              );
                              if (date != null) setStateDialog(() => endDate = date);
                            },
                            child: Text(
                              endDate == null
                                  ? 'Fim'
                                  : '${endDate!.day}/${endDate!.month}/${endDate!.year}',
                              style: TextStyle(color: tokens.textPrimary),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    CheckboxListTile(
                      title: Text('Temporada atual?',
                          style: TextStyle(color: tokens.textPrimary)),
                      value: isActiveFlag,
                      activeColor: tokens.accent,
                      checkColor: tokens.onAccent,
                      onChanged: (val) {
                        setStateDialog(() => isActiveFlag = val ?? false);
                      },
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text('Cancelar',
                      style: TextStyle(color: tokens.textMuted)),
                ),
                TextButton(
                  onPressed: () async {
                    if (nameCtrl.text.trim().isEmpty) return;
                    if (startDate != null &&
                        endDate != null &&
                        startDate!.isAfter(endDate!)) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text(
                                'A data de início deve ser menor ou igual à data de fim.')),
                      );
                      return;
                    }

                    Navigator.pop(ctx);
                    setState(() => _isLoading = true);

                    try {
                      if (season == null) {
                        await AppServices.instance.seasons.createSeason(
                          groupId: widget.groupId,
                          name: nameCtrl.text.trim(),
                          startDate: startDate,
                          endDate: endDate,
                          isActive: isActiveFlag,
                        );
                      } else {
                        if (AppServices.instance.features.hasCloudDraftSync) {
                          final remoteList = await AppServices.instance.seasons
                              .getSeasons(widget.groupId);
                          final remote = remoteList
                              .where((s) => s.id == season.id)
                              .firstOrNull;
                          if (remote == null) {
                            if (mounted) {
                              await showItemDeletedWhileEditingDialog(
                                context,
                                itemLabel: 'Esta temporada',
                              );
                              await _loadSeasons();
                            }
                            return;
                          }
                          final changed = remote.name != season.name ||
                              remote.isActive != season.isActive;
                          if (changed && mounted) {
                            final choice = await showConcurrentEditDialog(
                              context,
                              itemLabel: 'esta temporada',
                            );
                            if (choice != ConcurrentEditChoice.overwrite) {
                              if (choice ==
                                  ConcurrentEditChoice.reloadNewVersion) {
                                await _loadSeasons();
                              }
                              return;
                            }
                          }
                        }
                        final updated = season.copyWith(
                          name: nameCtrl.text.trim(),
                          startDate: startDate,
                          endDate: endDate,
                          isActive: isActiveFlag,
                        );
                        await AppServices.instance.seasons.updateSeason(updated);
                      }
                      await _loadSeasons();
                    } catch (e) {
                      debugPrint('Error saving season: $e');
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Erro: ${e.toString()}')),
                        );
                      }
                    } finally {
                      if (mounted) setState(() => _isLoading = false);
                    }
                  },
                  child: Text('Salvar',
                      style: TextStyle(
                        color: tokens.success,
                        fontWeight: FontWeight.bold,
                      )),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteSeason(SeasonModel season) async {
    if (!_canAdminister) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Excluir temporada?',
      message:
          'Deseja excluir "${season.name}"? Isso removerá as sessões e partidas vinculadas.',
      confirmLabel: 'Excluir',
      cancelLabel: 'Cancelar',
      destructive: true,
    );

    if (!confirmed) return;

    setState(() => _isLoading = true);
    try {
      await AppServices.instance.seasons.deleteSeason(
        groupId: widget.groupId,
        seasonId: season.id,
      );
      await _loadSeasons();
    } catch (e) {
      debugPrint('Error deleting season: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: ${e.toString()}')),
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
        title: Text(
          'Gerenciar Temporadas',
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        backgroundColor:
            tokens.headerGradient == null ? tokens.headerBg : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(decoration: BoxDecoration(gradient: tokens.headerGradient))
            : null,
        iconTheme: IconThemeData(color: tokens.headerText),
      ),
      body: _isLoading
          ? const AppLoadingState()
          : _seasons.isEmpty
              ? const AppEmptyState(
                  icon: Icons.calendar_today_outlined,
                  title: 'Nenhuma temporada cadastrada.\nClique no + para criar.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _seasons.length,
                  itemBuilder: (context, index) {
                    final s = _seasons[index];
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        title: Row(
                          children: [
                            Text(
                              s.name,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (s.isActive) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: tokens.success,
                                  borderRadius: BorderRadius.circular(tokens.chipRadius),
                                ),
                                child: const Text(
                                  'Atual',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                            ]
                          ],
                        ),
                        subtitle: s.startDate != null && s.endDate != null
                            ? Text(
                                '${s.startDate!.day.toString().padLeft(2, '0')}/${s.startDate!.month.toString().padLeft(2, '0')}/${s.startDate!.year}'
                                ' - '
                                '${s.endDate!.day.toString().padLeft(2, '0')}/${s.endDate!.month.toString().padLeft(2, '0')}/${s.endDate!.year}',
                                style: TextStyle(color: tokens.textMuted),
                              )
                            : Text('Sem datas definidas',
                                style: TextStyle(color: tokens.textMuted)),
                        trailing: _canAdminister
                            ? Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon: Icon(Icons.edit,
                                        color: tokens.accentText),
                                    onPressed: () => _showSeasonDialog(season: s),
                                  ),
                                  IconButton(
                                    icon: Icon(Icons.delete,
                                        color: tokens.error),
                                    onPressed: () => _deleteSeason(s),
                                  ),
                                ],
                              )
                            : null,
                      ),
                    );
                  },
                ),
      floatingActionButton: _canAdminister
          ? FloatingActionButton(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              onPressed: () => _showSeasonDialog(),
              child: Icon(Icons.add, color: tokens.onAccent),
            )
          : null,
    );
  }
}
