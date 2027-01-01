import 'package:flutter/material.dart';

import '../../services/whatsapp_alias_store.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/whatsapp_list_parser.dart';
import 'create_player_quick_dialog.dart';

enum WhatsappItemAction {
  useExisting,
  createNew,
  ignore,
}

class WhatsappReviewItem {
  final WhatsappMatchResult result;
  WhatsappItemAction action;
  Map<String, dynamic>? chosenPlayer;
  bool selected;

  WhatsappReviewItem({
    required this.result,
    required this.action,
    this.chosenPlayer,
    required this.selected,
  });

  bool get isSubstitute => result.entry.isSubstitute;
  String get rawName => result.entry.name;
}

class WhatsappReviewOutcome {
  final List<Map<String, dynamic>> selectedExistingPlayers;
  final List<String> namesToCreate;
  final Map<String, String> newAliases;

  const WhatsappReviewOutcome({
    required this.selectedExistingPlayers,
    required this.namesToCreate,
    required this.newAliases,
  });

  bool get isEmpty => selectedExistingPlayers.isEmpty && namesToCreate.isEmpty;
}

/// Controlador de estado da conferência da lista colada do WhatsApp.
/// Permite ler o texto, revisar reconhecidos/parecidos/não encontrados e
/// coletar apenas o que o usuário confirmou.
class WhatsappPasteController extends ChangeNotifier {
  final String groupId;
  final List<Map<String, dynamic>> existingPlayers;
  final String Function(Map<String, dynamic>) pidOf;
  final bool rosterMode;
  final Map<String, String> initialAliases;

  List<WhatsappReviewItem> items = [];
  bool hasParsed = false;
  String lastRawText = '';

  WhatsappPasteController({
    required this.groupId,
    required this.existingPlayers,
    required this.pidOf,
    this.rosterMode = false,
    this.initialAliases = const {},
  });

  int get matchedCount =>
      items.where((i) => i.result.status == WhatsappMatchStatus.matched).length;
  int get similarCount =>
      items.where((i) => i.result.status == WhatsappMatchStatus.similar).length;
  int get notFoundCount =>
      items.where((i) => i.result.status == WhatsappMatchStatus.notFound).length;

  void parseText(String text, {Map<String, String>? aliases}) {
    lastRawText = text;
    final entries = WhatsappListParser.parse(text);
    final results = WhatsappListMatcher.classify(
      entries: entries,
      existingPlayers: existingPlayers,
      pidOf: pidOf,
      savedAliases: aliases ?? initialAliases,
    );

    items = results.map((r) {
      final isSub = r.entry.isSubstitute;
      switch (r.status) {
        case WhatsappMatchStatus.matched:
          return WhatsappReviewItem(
            result: r,
            action: rosterMode
                ? WhatsappItemAction.ignore
                : WhatsappItemAction.useExisting,
            chosenPlayer: r.matchedPlayer,
            selected: rosterMode ? false : !isSub,
          );
        case WhatsappMatchStatus.similar:
          return WhatsappReviewItem(
            result: r,
            action: WhatsappItemAction.useExisting,
            chosenPlayer:
                r.candidates.isNotEmpty ? r.candidates.first.player : null,
            selected: false,
          );
        case WhatsappMatchStatus.notFound:
          return WhatsappReviewItem(
            result: r,
            action: rosterMode
                ? WhatsappItemAction.createNew
                : WhatsappItemAction.ignore,
            selected: rosterMode ? !isSub : false,
          );
      }
    }).toList();

    hasParsed = true;
    notifyListeners();
  }

  void backToInput() {
    hasParsed = false;
    notifyListeners();
  }

  void toggleSelected(WhatsappReviewItem item, bool value) {
    item.selected = value;
    if (value && item.action == WhatsappItemAction.ignore) {
      if (item.chosenPlayer != null) {
        item.action = WhatsappItemAction.useExisting;
      } else {
        item.action = WhatsappItemAction.createNew;
      }
    }
    notifyListeners();
  }

  void chooseExisting(WhatsappReviewItem item, Map<String, dynamic> player) {
    item.chosenPlayer = player;
    item.action = WhatsappItemAction.useExisting;
    item.selected = !rosterMode;
    notifyListeners();
  }

  void markToCreateNew(WhatsappReviewItem item) {
    item.chosenPlayer = null;
    item.action = WhatsappItemAction.createNew;
    item.selected = true;
    notifyListeners();
  }

  void markIgnored(WhatsappReviewItem item) {
    item.action = WhatsappItemAction.ignore;
    item.selected = false;
    notifyListeners();
  }

  void registerCreatedPlayer(
    WhatsappReviewItem item,
    Map<String, dynamic> createdPlayer,
  ) {
    if (!existingPlayers.any((p) => pidOf(p) == pidOf(createdPlayer))) {
      existingPlayers.add(createdPlayer);
    }
    item.chosenPlayer = createdPlayer;
    item.action = WhatsappItemAction.useExisting;
    item.selected = true;
    notifyListeners();
  }

  WhatsappReviewOutcome buildOutcome() {
    final selectedPlayers = <Map<String, dynamic>>[];
    final seenPlayerIds = <String>{};
    final namesToCreate = <String>[];
    final seenCreateNorms = <String>{};
    final newAliases = <String, String>{};

    for (final item in items) {
      if (!item.selected) continue;
      if (item.action == WhatsappItemAction.useExisting &&
          item.chosenPlayer != null) {
        final player = item.chosenPlayer!;
        final id = pidOf(player);
        if (id.isNotEmpty && seenPlayerIds.add(id)) {
          selectedPlayers.add(player);
        }
        final entryNorm = normalizeWhatsappName(item.rawName);
        final playerNorm =
            normalizeWhatsappName((player['name'] ?? '').toString());
        if (entryNorm.isNotEmpty && entryNorm != playerNorm && id.isNotEmpty) {
          newAliases[entryNorm] = id;
        }
      } else if (item.action == WhatsappItemAction.createNew) {
        final norm = normalizeWhatsappName(item.rawName);
        if (norm.isNotEmpty && seenCreateNorms.add(norm)) {
          namesToCreate.add(cleanWhatsappDisplayName(item.rawName));
        }
      }
    }

    return WhatsappReviewOutcome(
      selectedExistingPlayers: selectedPlayers,
      namesToCreate: namesToCreate,
      newAliases: newAliases,
    );
  }
}

/// Widget reutilizável para colar lista do WhatsApp e conferir os nomes.
class WhatsappListPasteWidget extends StatefulWidget {
  final WhatsappPasteController controller;
  final String groupId;
  final bool isAdmin;
  final bool allowInstantCreate;
  final void Function(Map<String, dynamic> createdPlayer)? onPlayerCreated;

  const WhatsappListPasteWidget({
    super.key,
    required this.controller,
    required this.groupId,
    this.isAdmin = false,
    this.allowInstantCreate = true,
    this.onPlayerCreated,
  });

  @override
  State<WhatsappListPasteWidget> createState() =>
      _WhatsappListPasteWidgetState();
}

class _WhatsappListPasteWidgetState extends State<WhatsappListPasteWidget> {
  final TextEditingController _textController = TextEditingController();
  bool _loadingAliases = false;

  @override
  void initState() {
    super.initState();
    if (widget.controller.lastRawText.isNotEmpty) {
      _textController.text = widget.controller.lastRawText;
    }
    widget.controller.addListener(_onChanged);
  }

  @override
  void didUpdateWidget(covariant WhatsappListPasteWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onChanged);
      widget.controller.addListener(_onChanged);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onChanged);
    _textController.dispose();
    super.dispose();
  }

  void _onChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _handleParse() async {
    final text = _textController.text;
    setState(() => _loadingAliases = true);
    Map<String, String> aliases = widget.controller.initialAliases;
    try {
      aliases = await WhatsappAliasStore.read(widget.groupId);
    } catch (_) {}
    if (!mounted) return;
    setState(() => _loadingAliases = false);
    widget.controller.parseText(text, aliases: aliases);
  }

  Future<void> _pickExistingPlayer(WhatsappReviewItem item) async {
    final tokens = context.appTokens;
    String query = '';
    final sorted = [...widget.controller.existingPlayers]..sort(
        (a, b) => (a['name'] ?? '')
            .toString()
            .toLowerCase()
            .compareTo((b['name'] ?? '').toString().toLowerCase()),
      );

    final picked = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setStateDialog) {
          final filtered = sorted
              .where(
                (p) => normalizeWhatsappName((p['name'] ?? '').toString())
                    .contains(normalizeWhatsappName(query)),
              )
              .toList();
          return AlertDialog(
            backgroundColor: tokens.surface,
            title: Text(
              'Escolher jogador para "${item.rawName}"',
              style: TextStyle(color: tokens.textPrimary, fontSize: 16),
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 320,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Buscar jogador...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: tokens.surfaceAlt,
                    ),
                    onChanged: (v) => setStateDialog(() => query = v),
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              'Nenhum jogador encontrado.',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final p = filtered[i];
                              return ListTile(
                                title: Text(
                                  (p['name'] ?? '').toString(),
                                  style: TextStyle(color: tokens.textPrimary),
                                ),
                                onTap: () => Navigator.of(ctx).pop(p),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text('Cancelar', style: TextStyle(color: tokens.textMuted)),
              ),
            ],
          );
        },
      ),
    );

    if (picked != null && mounted) {
      widget.controller.chooseExisting(item, picked);
    }
  }

  Future<void> _createPlayerNow(WhatsappReviewItem item) async {
    final created = await showCreatePlayerQuickDialog(
      context: context,
      groupId: widget.groupId,
      existingPlayers: widget.controller.existingPlayers,
      initialName: item.rawName,
      isAdmin: widget.isAdmin,
    );
    if (created != null && mounted) {
      widget.controller.registerCreatedPlayer(item, created);
      widget.onPlayerCreated?.call(created);
    }
  }

  Widget _buildStatusBadge(AppThemeTokens tokens, WhatsappMatchStatus status) {
    final Color color;
    final String label;
    switch (status) {
      case WhatsappMatchStatus.matched:
        color = tokens.success;
        label = 'Reconhecido';
        break;
      case WhatsappMatchStatus.similar:
        color = tokens.warning;
        label = 'Parecido';
        break;
      case WhatsappMatchStatus.notFound:
        color = tokens.error;
        label = 'Não encontrado';
        break;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tokens.chipRadius),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildReviewTile(AppThemeTokens tokens, WhatsappReviewItem item) {
    final status = item.result.status;
    final isMatched = status == WhatsappMatchStatus.matched;
    final subtitleText = switch (item.action) {
      WhatsappItemAction.useExisting when item.chosenPlayer != null =>
        '→ ${item.chosenPlayer!['name']}'
            '${item.result.matchedByAlias ? ' (apelido lembrado)' : ''}',
      WhatsappItemAction.createNew => '→ Criar novo jogador',
      _ => '→ Ignorado',
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.controlRadius),
        border: Border.all(
          color: item.selected ? tokens.accent.withValues(alpha: 0.5) : tokens.border,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CheckboxListTile(
            dense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 8),
            activeColor: tokens.accent,
            checkColor: tokens.onAccent,
            value: item.selected,
            onChanged: (v) {
              if (v == null) return;
              if (v &&
                  status != WhatsappMatchStatus.matched &&
                  item.action == WhatsappItemAction.ignore &&
                  item.chosenPlayer == null &&
                  !widget.controller.rosterMode) {
                widget.controller.markToCreateNew(item);
                return;
              }
              widget.controller.toggleSelected(item, v);
            },
            title: Row(
              children: [
                Expanded(
                  child: Text(
                    '${item.result.entry.number}. ${item.rawName}'
                    '${item.result.entry.hasCheckmark ? ' ✅' : ''}',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                _buildStatusBadge(tokens, status),
              ],
            ),
            subtitle: Text(
              subtitleText,
              style: TextStyle(color: tokens.textMuted, fontSize: 11),
            ),
          ),
          if (!isMatched || widget.controller.rosterMode)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Escolher jogador',
                        style: TextStyle(fontSize: 11)),
                    onPressed: () => _pickExistingPlayer(item),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: Text(
                      widget.allowInstantCreate ? 'Criar novo' : 'Marcar p/ criar',
                      style: const TextStyle(fontSize: 11),
                    ),
                    onPressed: widget.allowInstantCreate
                        ? () => _createPlayerNow(item)
                        : () => widget.controller.markToCreateNew(item),
                  ),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    label: const Text('Ignorar', style: TextStyle(fontSize: 11)),
                    onPressed: () => widget.controller.markIgnored(item),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final ctrl = widget.controller;

    if (!ctrl.hasParsed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cole a lista do WhatsApp. Título, horário, regras (>) e números vazios são ignorados.',
            style: TextStyle(color: tokens.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: TextField(
              key: const Key('whatsapp_list_input_field'),
              controller: _textController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: TextStyle(color: tokens.textPrimary, fontSize: 13),
              decoration: InputDecoration(
                hintText: '1. Ana\n2.\n3. Beto✅\n\nSuplentes\n1. Caio',
                hintStyle: TextStyle(color: tokens.textMuted),
                filled: true,
                fillColor: tokens.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(color: tokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(color: tokens.accent, width: 1.5),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          ElevatedButton.icon(
            key: const Key('whatsapp_parse_list_button'),
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
            ),
            onPressed: _loadingAliases ? null : _handleParse,
            icon: _loadingAliases
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.onAccent,
                    ),
                  )
                : const Icon(Icons.playlist_add_check_rounded),
            label: const Text(
              'Ler lista',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      );
    }

    final mainItems = ctrl.items.where((i) => !i.isSubstitute).toList();
    final subItems = ctrl.items.where((i) => i.isSubstitute).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  _SummaryChip(
                    label: '${ctrl.matchedCount} reconhecidos',
                    color: tokens.success,
                  ),
                  _SummaryChip(
                    label: '${ctrl.similarCount} parecidos',
                    color: tokens.warning,
                  ),
                  _SummaryChip(
                    label: '${ctrl.notFoundCount} não encontrados',
                    color: tokens.error,
                  ),
                ],
              ),
            ),
            TextButton.icon(
              onPressed: ctrl.backToInput,
              icon: const Icon(Icons.edit, size: 16),
              label: const Text('Editar'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ctrl.items.isEmpty
              ? Center(
                  child: Text(
                    'Nenhum nome encontrado em linhas numeradas.',
                    style: TextStyle(color: tokens.textMuted),
                  ),
                )
              : ListView(
                  children: [
                    if (mainItems.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Lista principal (${mainItems.length})',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      for (final item in mainItems)
                        _buildReviewTile(tokens, item),
                    ],
                    if (subItems.isNotEmpty) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: Text(
                          'Suplentes (${subItems.length})',
                          style: TextStyle(
                            color: tokens.warning,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      for (final item in subItems)
                        _buildReviewTile(tokens, item),
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final Color color;

  const _SummaryChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// Diálogo standalone para o Elenco (`PlayersScreen`) colar uma lista e
/// cadastrar vários jogadores de uma vez após conferência.
Future<WhatsappReviewOutcome?> showWhatsappListRosterDialog({
  required BuildContext context,
  required String groupId,
  required List<Map<String, dynamic>> existingPlayers,
  required String Function(Map<String, dynamic>) pidOf,
  bool isAdmin = false,
}) {
  final controller = WhatsappPasteController(
    groupId: groupId,
    existingPlayers: [...existingPlayers],
    pidOf: pidOf,
    rosterMode: true,
  );

  return showDialog<WhatsappReviewOutcome>(
    context: context,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AnimatedBuilder(
        animation: controller,
        builder: (ctx, _) => AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            'Colar lista no elenco',
            style: TextStyle(color: tokens.textPrimary),
          ),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(ctx).size.height * 0.62,
            child: WhatsappListPasteWidget(
              controller: controller,
              groupId: groupId,
              isAdmin: isAdmin,
              allowInstantCreate: false,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: Text('Cancelar', style: TextStyle(color: tokens.textMuted)),
            ),
            if (controller.hasParsed)
              ElevatedButton(
                key: const Key('whatsapp_roster_confirm_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                ),
                onPressed: () {
                  final outcome = controller.buildOutcome();
                  Navigator.of(ctx).pop(outcome);
                },
                child: const Text(
                  'Confirmar cadastro',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
      );
    },
  );
}
