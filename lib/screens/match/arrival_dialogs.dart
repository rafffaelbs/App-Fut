import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../models/team_style.dart';
import '../../services/group_bootstrap.dart';
import '../../services/whatsapp_alias_store.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/rating_calculator.dart';
import '../../widgets/shared/app_confirm_dialog.dart';
import '../../widgets/shared/app_sheet_drag_handle.dart';
import 'create_player_quick_dialog.dart';
import 'whatsapp_list_paste_widget.dart';

void showChegadaOptionsSheet({
  required BuildContext context,
  required Map<String, dynamic> player,
  required TeamStyle leftStyle,
  required TeamStyle rightStyle,
  required VoidCallback onReactivate,
  required VoidCallback onAddLeft,
  required VoidCallback onAddRight,
  required VoidCallback onGiveUp,
  bool coringaEnabled = false,
  bool isCoringa = false,
  bool isCoringaResting = false,
  VoidCallback? onToggleCoringa,
  VoidCallback? onToggleCoringaResting,
}) {
  final bool desistiu = player['desistiu'] == true;
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    backgroundColor: parentTokens.surface,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return Wrap(
        children: [
          const AppSheetDragHandle(),
          ...(desistiu
              ? [
                  ListTile(
                    leading: Icon(Icons.undo, color: tokens.success),
                    title: Text(
                      "Reativar (voltou a jogar)",
                      style: TextStyle(color: tokens.success),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onReactivate();
                    },
                  ),
                ]
              : [
                  ListTile(
                    leading: Icon(Icons.shield, color: leftStyle.accent),
                    title: Text(
                      "Add ${leftStyle.shortLabel}",
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onAddLeft();
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.shield, color: rightStyle.accent),
                    title: Text(
                      "Add ${rightStyle.shortLabel}",
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onAddRight();
                    },
                  ),
                  if (coringaEnabled && onToggleCoringa != null) ...[
                    Divider(color: tokens.border),
                    ListTile(
                      leading: Icon(
                        Icons.auto_awesome,
                        color: isCoringa
                            ? tokens.textMuted
                            : const Color(0xFFD97706),
                      ),
                      title: Text(
                        isCoringa ? "Desativar coringa" : "Ativar coringa",
                        style: TextStyle(color: tokens.textPrimary),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        onToggleCoringa();
                      },
                    ),
                    if (isCoringa && onToggleCoringaResting != null)
                      ListTile(
                        leading: Icon(
                          isCoringaResting ? Icons.play_arrow : Icons.hotel,
                          color: const Color(0xFFEA580C),
                        ),
                        title: Text(
                          isCoringaResting
                              ? "Voltar do descanso"
                              : "Descansar na próxima",
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          onToggleCoringaResting();
                        },
                      ),
                  ],
                  Divider(color: tokens.border),
                  ListTile(
                    leading: Icon(Icons.exit_to_app, color: tokens.error),
                    title: Text(
                      "Desistiu (Remover)",
                      style: TextStyle(color: tokens.error),
                    ),
                    onTap: onGiveUp,
                  ),
                ]),
        ],
      );
    },
  );
}

void showRemovePlayerDialog({
  required BuildContext context,
  required Map<String, dynamic> player,
  required VoidCallback onConfirmRemove,
}) {
  showAppConfirmDialog(
    context,
    title: "Remover?",
    message: "Tirar ${player['name']} do time?",
    confirmLabel: "Remover",
    cancelLabel: "Cancelar",
    destructive: true,
  ).then((confirmed) {
    if (confirmed) onConfirmRemove();
  });
}

/// Bottom sheet de substituição em 1 passo (estilo Sofascore — SH8).
/// Tocar em um nome da fila troca imediatamente; também mantém a opção de
/// apenas tirar o jogador sem ninguém entrar.
void showSubstitutePlayerSheet({
  required BuildContext context,
  required Map<String, dynamic> outgoing,
  required List<Map<String, dynamic>> candidates,
  required void Function(Map<String, dynamic> incoming) onSelectIncoming,
  required VoidCallback onRemoveOnly,
  VoidCallback? onSwapWithOtherTeam,
  bool isCoringa = false,
}) {
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: parentTokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(parentTokens.cardRadius > 0 ? 16 : 0),
      ),
    ),
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSheetDragHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.arrow_downward,
                      color: tokens.error,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Substituir ${outgoing['name']}",
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: tokens.border, height: 1),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    isCoringa
                        ? "Nenhum outro coringa disponível na fila."
                        : "Nenhum jogador disponível na fila.",
                    style: TextStyle(color: tokens.textMuted, fontSize: 13),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: tokens.border, height: 1),
                    itemBuilder: (_, index) {
                      final candidate = candidates[index];
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: tokens.success.withValues(alpha: 0.18),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: tokens.success,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          candidate['name']?.toString() ?? '',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Icon(
                          Icons.arrow_upward,
                          color: tokens.success,
                          size: 18,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          onSelectIncoming(candidate);
                        },
                      );
                    },
                  ),
                ),
              Divider(color: tokens.border, height: 1),
              if (onSwapWithOtherTeam != null) ...[
                ListTile(
                  leading: Icon(Icons.swap_horiz, color: tokens.accentText),
                  title: Text(
                    "Trocar com o outro time",
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onSwapWithOtherTeam();
                  },
                ),
                Divider(color: tokens.border, height: 1),
              ],
              ListTile(
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: tokens.error,
                ),
                title: Text(
                  "Apenas tirar de campo",
                  style: TextStyle(
                    color: tokens.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onRemoveOnly();
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

void showConfirmGiveUpDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  showDialog(
    context: context,
    builder: (c) {
      final tokens = c.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Desistência",
          style: TextStyle(color: tokens.textPrimary),
        ),
        content: Text(
          "Ele sai dos times/fila, mas continua na lista (marcado como inativo). Confirmar?",
          style: TextStyle(color: tokens.textMuted),
        ),
        actions: [
          TextButton(
            child: Text(
              "Cancelar",
              style: TextStyle(color: tokens.textMuted),
            ),
            onPressed: () => Navigator.pop(c),
          ),
          TextButton(
            child: Text(
              "Confirmar",
              style: TextStyle(color: tokens.error),
            ),
            onPressed: () {
              onConfirm();
              Navigator.pop(c);
              Navigator.pop(context);
            },
          ),
        ],
      );
    },
  );
}

void showNoRegisteredPlayersDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (c) {
      final tokens = c.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Nenhum Jogador Cadastrado",
          style: TextStyle(color: tokens.error),
        ),
        content: Text(
          "Você precisa cadastrar jogadores na tela 'Jogadores'.",
          style: TextStyle(color: tokens.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text("OK", style: TextStyle(color: tokens.accentText)),
          ),
        ],
      );
    },
  );
}

void showMultiSelectPlayersDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> allSavedPlayers,
  required List<Map<String, dynamic>> presentPlayers,
  required String Function(Map<String, dynamic>) pidOf,
  required void Function(List<Map<String, dynamic>> selected) onConfirm,
  String groupId = '',
  List<Map<String, dynamic>> confirmedPlayers = const [],
  void Function(List<Map<String, dynamic>> selected)? onConfirmAsConfirmed,
  void Function(Map<String, dynamic> createdPlayer)? onPlayerCreated,
  bool isAdmin = false,
  int initialTabIndex = 0,
}) {
  showDialog(
    context: context,
    builder: (_) => _AddPlayersTabbedDialog(
      allSavedPlayers: [...allSavedPlayers],
      presentPlayers: presentPlayers,
      confirmedPlayers: confirmedPlayers,
      pidOf: pidOf,
      onConfirm: onConfirm,
      onConfirmAsConfirmed: onConfirmAsConfirmed,
      onPlayerCreated: onPlayerCreated,
      groupId: groupId,
      isAdmin: isAdmin,
      initialTabIndex: initialTabIndex,
    ),
  );
}

class _AddPlayersTabbedDialog extends StatefulWidget {
  final List<Map<String, dynamic>> allSavedPlayers;
  final List<Map<String, dynamic>> presentPlayers;
  final List<Map<String, dynamic>> confirmedPlayers;
  final String Function(Map<String, dynamic>) pidOf;
  final void Function(List<Map<String, dynamic>> selected) onConfirm;
  final void Function(List<Map<String, dynamic>> selected)?
      onConfirmAsConfirmed;
  final void Function(Map<String, dynamic> createdPlayer)? onPlayerCreated;
  final String groupId;
  final bool isAdmin;
  final int initialTabIndex;

  const _AddPlayersTabbedDialog({
    required this.allSavedPlayers,
    required this.presentPlayers,
    required this.confirmedPlayers,
    required this.pidOf,
    required this.onConfirm,
    this.onConfirmAsConfirmed,
    this.onPlayerCreated,
    required this.groupId,
    required this.isAdmin,
    this.initialTabIndex = 0,
  });

  @override
  State<_AddPlayersTabbedDialog> createState() =>
      _AddPlayersTabbedDialogState();
}

class _AddPlayersTabbedDialogState extends State<_AddPlayersTabbedDialog>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  late final WhatsappPasteController _pasteController;
  late final List<Map<String, dynamic>> _allPlayers;
  final List<Map<String, dynamic>> _tempSelected = [];
  String _searchQuery = '';
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _allPlayers = [...widget.allSavedPlayers];
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _pasteController = WhatsappPasteController(
      groupId: widget.groupId,
      existingPlayers: _allPlayers,
      pidOf: widget.pidOf,
      rosterMode: false,
    );
    _pasteController.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _pasteController.dispose();
    super.dispose();
  }

  void _handlePlayerCreated(Map<String, dynamic> created) {
    final id = widget.pidOf(created);
    if (!_allPlayers.any((p) => widget.pidOf(p) == id)) {
      setState(() {
        _allPlayers.add(created);
      });
    }
    widget.onPlayerCreated?.call(created);
  }

  Future<void> _openQuickCreateAndAdd() async {
    final created = await showCreatePlayerQuickDialog(
      context: context,
      groupId: widget.groupId,
      existingPlayers: _allPlayers,
      isAdmin: widget.isAdmin,
    );
    if (created == null || !mounted) return;
    _handlePlayerCreated(created);
    // Ao criar na hora, o jogador já entra na pelada imediatamente.
    widget.onConfirm([created]);
    Navigator.of(context).pop();
  }

  Future<List<Map<String, dynamic>>> _collectSelection() async {
    if (_tabController.index == 1) {
      return [..._tempSelected];
    }

    final outcome = _pasteController.buildOutcome();
    final result = <Map<String, dynamic>>[...outcome.selectedExistingPlayers];
    final seenIds = result.map(widget.pidOf).toSet();

    // Se algum item ficou marcado como "Criar novo", cria somente agora após confirmar.
    for (final name in outcome.namesToCreate) {
      final created = await AppServices.instance.players.createGhostPlayer(
        groupId: widget.groupId,
        name: name,
      );
      final map = <String, dynamic>{
        'id': created.id,
        'player_id': created.id,
        'name': created.name,
        'icon': created.avatarUrl,
        'avatar_url': created.avatarUrl,
        'rating': kRatingBase,
        'overall': 50,
        'totalGames': 0,
      };
      _handlePlayerCreated(map);
      if (seenIds.add(created.id)) {
        result.add(map);
      }
    }

    if (outcome.namesToCreate.isNotEmpty && widget.groupId.isNotEmpty) {
      unawaited(
        GroupBootstrap.refreshLocalSnapshot(widget.groupId)
            .catchError((_) => false),
      );
    }

    if (outcome.newAliases.isNotEmpty && widget.groupId.isNotEmpty) {
      await WhatsappAliasStore.saveAliases(
        widget.groupId,
        outcome.newAliases,
      );
    }

    return result;
  }

  Future<void> _submit({required bool asConfirmed}) async {
    if (_submitting) return;
    setState(() => _submitting = true);
    try {
      final selected = await _collectSelection();
      if (!mounted) return;
      if (asConfirmed && widget.onConfirmAsConfirmed != null) {
        widget.onConfirmAsConfirmed!(selected);
      } else {
        widget.onConfirm(selected);
      }
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  bool get _canSubmit {
    if (_submitting) return false;
    if (_tabController.index == 0) {
      return _pasteController.hasParsed;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final available = _allPlayers
        .where(
          (p) => !widget.presentPlayers
              .any((present) => widget.pidOf(present) == widget.pidOf(p)),
        )
        .where(
          (p) => p['name'].toString().toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ),
        )
        .toList();
    available.sort(
      (a, b) => (a['name'] as String).toLowerCase().compareTo(
            (b['name'] as String).toLowerCase(),
          ),
    );

    final confirmedIds = widget.confirmedPlayers.map(widget.pidOf).toSet();

    return AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  "Adicionar Jogadores",
                  style: TextStyle(color: tokens.textPrimary),
                ),
              ),
              if (widget.groupId.isNotEmpty)
                TextButton.icon(
                  key: const Key('add_players_quick_create_button'),
                  onPressed: _submitting ? null : _openQuickCreateAndAdd,
                  icon: Icon(Icons.person_add_alt_1,
                      size: 16, color: tokens.accentText),
                  label: Text(
                    'Criar jogador',
                    style: TextStyle(
                      color: tokens.accentText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TabBar(
            controller: _tabController,
            labelColor: tokens.accentText,
            unselectedLabelColor: tokens.textMuted,
            indicatorColor: tokens.accent,
            labelStyle: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
            tabs: const [
              Tab(
                key: Key('add_players_tab_paste'),
                text: 'Colar lista',
              ),
              Tab(
                key: Key('add_players_tab_pick'),
                text: 'Escolher do app',
              ),
            ],
          ),
        ],
      ),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.62,
        child: TabBarView(
          controller: _tabController,
          children: [
            WhatsappListPasteWidget(
              controller: _pasteController,
              groupId: widget.groupId,
              isAdmin: widget.isAdmin,
              allowInstantCreate: widget.groupId.isNotEmpty,
              onPlayerCreated: (created) {
                _handlePlayerCreated(created);
                // Ao criar na hora dentro da aba Colar lista, já adiciona na pelada.
                widget.onConfirm([created]);
              },
            ),
            Column(
              children: [
                TextField(
                  style: TextStyle(color: tokens.textPrimary),
                  decoration: InputDecoration(
                    hintText: "Buscar nome...",
                    hintStyle: TextStyle(color: tokens.textMuted),
                    prefixIcon: Icon(
                      Icons.search,
                      color: tokens.textMuted,
                    ),
                    filled: true,
                    fillColor: tokens.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) {
                    setState(() => _searchQuery = val);
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: available.isEmpty
                      ? Center(
                          child: Text(
                            "Nenhum jogador encontrado.",
                            style: TextStyle(color: tokens.textMuted),
                          ),
                        )
                      : ListView.builder(
                          itemCount: available.length,
                          itemBuilder: (c, i) {
                            final p = available[i];
                            final isConfirmed =
                                confirmedIds.contains(widget.pidOf(p));
                            return CheckboxListTile(
                              activeColor: tokens.accent,
                              checkColor: tokens.onAccent,
                              contentPadding: EdgeInsets.zero,
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      p['name'],
                                      style: TextStyle(
                                        color: tokens.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isConfirmed)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: tokens.accent
                                            .withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        'Confirmado',
                                        style: TextStyle(
                                          color: tokens.accentText,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              value: _tempSelected.any(
                                (s) => widget.pidOf(s) == widget.pidOf(p),
                              ),
                              onChanged: (v) => setState(() {
                                if (v == true) {
                                  if (!_tempSelected.any(
                                    (s) => widget.pidOf(s) == widget.pidOf(p),
                                  )) {
                                    _tempSelected.add(p);
                                  }
                                } else {
                                  _tempSelected.removeWhere(
                                    (s) => widget.pidOf(s) == widget.pidOf(p),
                                  );
                                }
                              }),
                            );
                          },
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: Text(
            "Cancelar",
            style: TextStyle(color: tokens.error),
          ),
        ),
        if (widget.onConfirmAsConfirmed != null && _canSubmit)
          TextButton(
            key: const Key('add_players_save_confirmed_button'),
            onPressed: () => _submit(asConfirmed: true),
            child: Text(
              "Confirmar",
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        if (_canSubmit)
          TextButton(
            key: const Key('add_players_enter_queue_button'),
            onPressed: () => _submit(asConfirmed: false),
            child: Text(
              widget.onConfirmAsConfirmed != null ? "Entrar na fila" : "OK",
              style: TextStyle(
                color: tokens.accentText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
      ],
    );
  }
}
