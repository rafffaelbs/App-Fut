import 'package:flutter/material.dart';
import '../utils/friendly_error.dart';
import 'package:app_do_fut/app/app_services.dart';
import '../utils/rating_calculator.dart';
import '../utils/stats_calculator.dart';
import '../utils/group_history_mapper.dart';
import '../models/player_model.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_confirm_dialog.dart';
import '../widgets/shared/app_scroll_edge_fade.dart';
import '../widgets/shared/app_segmented_tabs.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/icon_picker_modal.dart';
import '../widgets/shared/player_image.dart';
import '../utils/duplicate_detector.dart';
import '../utils/overall_calculator.dart';
import '../widgets/player/fifa_card.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/player_avatar_frame.dart';
import '../widgets/shared/ranking_player_bits.dart';
import '../services/group_bootstrap.dart';
import '../services/whatsapp_alias_store.dart';
import 'import_ratings_csv_screen.dart';
import 'match/whatsapp_list_paste_widget.dart';
import 'player_detail.dart';

enum _RosterFilter { all, legendary, platinum, gold, effects }

enum _RosterSort { ovr, name, rating, games }

const _filterLabels = {
  _RosterFilter.all: 'Todos',
  _RosterFilter.legendary: 'Lendária',
  _RosterFilter.platinum: 'Platina',
  _RosterFilter.gold: 'Ouro',
  _RosterFilter.effects: 'Com efeitos',
};

const _sortLabels = {
  _RosterSort.ovr: 'OVR',
  _RosterSort.name: 'Nome',
  _RosterSort.rating: 'Nota média',
  _RosterSort.games: 'Jogos',
};

class PlayersScreen extends StatefulWidget {
  final String groupId;
  final CsvFilesPicker? pickCsvFilesForImport;
  final CsvTemplateSharer? shareTemplateCsvForImport;

  const PlayersScreen({
    super.key,
    required this.groupId,
    this.pickCsvFilesForImport,
    this.shareTemplateCsvForImport,
  });

  @override
  State<PlayersScreen> createState() => _PlayersScreenState();
}

class _PlayersScreenState extends State<PlayersScreen> {

  List<Map<String, dynamic>> players = [];
  bool isLoading = true;
  String _groupBy = 'A-Z';
  bool _isAdmin = false;
  int _loadGeneration = 0;
  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(_isAdmin);
  String _query = '';
  _RosterFilter _filter = _RosterFilter.all;
  _RosterSort _sort = _RosterSort.ovr;
  bool _grid = true;

  @override
  void initState() {
    super.initState();
    _loadPlayers();
    _checkAdmin();
  }

  Future<void> _checkAdmin() async {
    bool isAdmin = false;
    try {
      isAdmin = await AppServices.instance.permissions.isAdmin(widget.groupId);
    } catch (_) {
      isAdmin = false; // fail-safe: sem internet e sem valor guardado
    }
    if (mounted) setState(() => _isAdmin = isAdmin);
  }

  // ─────────────────────────────────────────────────────────────
  // LÓGICA DE NEGÓCIO
  // ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> _mapPlayers(List<PlayerModel> fetchedJogadores) {
    return fetchedJogadores
        .map((j) => {
              'id': j.id,
              'name': j.name,
              'icon': j.avatarUrl,
              'rating': kRatingBase,
              'totalGames': 0,
              'community': j.community,
              'name_effect': j.nameEffectFull ?? j.nameEffect,
              'monthly_highlight': j.monthlyHighlight,
              'manual_badges': j.manualBadges.map((b) => b.toMap()).toList(),
              'advanced_stats': j.advancedStats,
              'craque_mes_count': j.craqueDoMesCount,
            })
        .toList();
  }

  void _applyGlobalStats(List<dynamic> allHistory) {
    if (allHistory.isEmpty) {
      for (final p in players) {
        p['rating'] = kRatingBase;
        p['totalGames'] = 0;
      }
      return;
    }

    final Map<String, Map<String, dynamic>> globalStats =
        calculateGlobalStats(allHistory);

    for (int i = 0; i < players.length; i++) {
      final String pId = (players[i]['id'] ?? '').toString();
      if (globalStats.containsKey(pId)) {
        final data = globalStats[pId]!;
        players[i]['rating'] = data['nota'];
        players[i]['totalGames'] = data['games'];
        players[i]['gkGames'] = data['gk_games'] ?? 0;
      } else {
        players[i]['rating'] = kRatingBase;
        players[i]['totalGames'] = 0;
      }
    }
  }

  Future<void> _loadPlayers() async {
    final generation = ++_loadGeneration;
    final hadExistingData = players.isNotEmpty;
    if (!hadExistingData) {
      setState(() => isLoading = true);
    }

    // 1. Mostra o cache local na hora (sem esperar a rede).
    if (!hadExistingData) {
      try {
        final cachedPlayers = await AppServices.instance.players
            .getCachedPlayersByGroup(widget.groupId);
        if (!mounted || generation != _loadGeneration) return;
        if (cachedPlayers != null) {
          players = _mapPlayers(cachedPlayers);
          final cachedMatches = await AppServices.instance.matches
              .getCachedMatchesByGroup(widget.groupId);
          if (!mounted || generation != _loadGeneration) return;
          if (cachedMatches != null && cachedMatches.isNotEmpty) {
            _applyGlobalStats(
                mapMatchesToLegacyHistory(cachedMatches, cachedPlayers));
          }
          setState(() => isLoading = false);
        }
      } catch (e) {
        debugPrint('Error reading cached players: $e');
      }
    }

    // 2. Atualiza em segundo plano pela rede; falha não apaga a lista.
    try {
      final fetchedJogadores = await AppServices.instance.players
          .getPlayersByGroup(widget.groupId);
      if (!mounted || generation != _loadGeneration) return;

      final mappedPlayers = _mapPlayers(fetchedJogadores);
      setState(() {
        players = mappedPlayers;
        isLoading = false;
      });

      await _calculateDynamicRatings(generation: generation);
    } catch (e) {
      debugPrint("Error loading players: $e");
    } finally {
      if (mounted && generation == _loadGeneration && isLoading) {
        setState(() => isLoading = false);
      }
    }
  }

  Future<void> _calculateDynamicRatings({int? generation}) async {
    final List<dynamic> allHistory = await getAllGroupMatches(widget.groupId);
    if (!mounted ||
        (generation != null && generation != _loadGeneration)) {
      return;
    }

    setState(() {
      _applyGlobalStats(allHistory);
    });
  }

  Future<void> _addNewPlayer(String name, double rating, String? iconPath) async {
    final existingModels = <PlayerModel>[
      for (final p in players)
        PlayerModel(
          id: (p['id'] ?? '').toString(),
          name: (p['name'] ?? '').toString(),
        ),
    ];
    try {
      final cached =
          await AppServices.instance.players.getCachedPlayersByGroup(widget.groupId);
      if (cached != null) existingModels.addAll(cached);
    } catch (_) {}

    final dup = DuplicateDetector.findDuplicatePlayerName(name, existingModels);
    if (dup != null && mounted) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Jogador parecido'),
          content: Text('Já existe um ${dup.name}. Criar mesmo assim?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Criar mesmo assim'),
            ),
          ],
        ),
      );
      if (proceed != true || !mounted) return;
    }

    setState(() => isLoading = true);
    try {
      await AppServices.instance.players.createGhostPlayer(
        groupId: widget.groupId,
        name: name,
        avatarUrl: iconPath,
      );
      await GroupBootstrap.refreshLocalSnapshot(widget.groupId);
      await _loadPlayers();
    } catch(e) {
      debugPrint("Error adding player: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e, acao: 'adicionar o jogador')),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _confirmRemove(Map<String, dynamic> player) async {
    final ok = await showAppConfirmDialog(
      context,
      title: 'Remover jogador?',
      message: '${player['name']} sai do elenco do grupo.',
      confirmLabel: 'Remover',
      cancelLabel: 'Cancelar',
      destructive: true,
    );
    if (ok) await _removePlayer(player);
  }

  Future<void> _removePlayer(Map<String, dynamic> player) async {
    setState(() => isLoading = true);
    try {
      await AppServices.instance.players.removePlayerFromGroup(
        groupId: widget.groupId,
        playerId: player['id'].toString(),
      );
      await GroupBootstrap.refreshLocalSnapshot(widget.groupId, allowEmpty: true);
      await _loadPlayers();
    } catch(e) {
      debugPrint("Error removing player: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao remover: ${e.toString()}')),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ─────────────────────────────────────────────────────────────
  // WIDGETS
  // ─────────────────────────────────────────────────────────────

  Future<void> _showPasteListDialog() async {
    final existingPlayers = [
      for (final p in players) Map<String, dynamic>.from(p),
    ];
    final outcome = await showWhatsappListRosterDialog(
      context: context,
      groupId: widget.groupId,
      existingPlayers: existingPlayers,
      pidOf: (p) => (p['id'] ?? '').toString(),
      isAdmin: _isAdmin,
    );
    if (outcome == null || !mounted) return;

    if (outcome.newAliases.isNotEmpty) {
      await WhatsappAliasStore.saveAliases(widget.groupId, outcome.newAliases);
    }

    if (outcome.namesToCreate.isEmpty) {
      if (outcome.newAliases.isNotEmpty && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Apelidos salvos para a próxima lista.')),
        );
      }
      return;
    }

    setState(() => isLoading = true);
    int createdCount = 0;
    try {
      for (final name in outcome.namesToCreate) {
        await AppServices.instance.players.createGhostPlayer(
          groupId: widget.groupId,
          name: name,
        );
        createdCount++;
      }
      await GroupBootstrap.refreshLocalSnapshot(widget.groupId);
      await _loadPlayers();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              createdCount == 1
                  ? '1 jogador adicionado ao elenco.'
                  : '$createdCount jogadores adicionados ao elenco.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(friendlyError(e, acao: 'adicionar os jogadores')),
            duration: const Duration(seconds: 6),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  Future<void> _openImportCsvScreen() async {
    final imported = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ImportRatingsCsvScreen(
          groupId: widget.groupId,
          pickCsvFiles: widget.pickCsvFilesForImport,
          shareTemplateCsv: widget.shareTemplateCsvForImport,
        ),
      ),
    );
    if (imported == true && mounted) {
      await _loadPlayers();
    }
  }

  Widget _buildGroupingToggle() {
    return AppSegmentedTabs<String>(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      selected: _groupBy,
      items: const [
        AppTabItem(value: 'A-Z', label: 'Alfabética (A–Z)'),
        AppTabItem(value: 'Nível', label: 'Por Nível'),
      ],
      onChanged: (value) => setState(() => _groupBy = value),
    );
  }

  Widget _buildSearchBar(AppThemeTokens tokens) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: TextField(
        onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
        style: TextStyle(color: tokens.textPrimary, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Buscar jogador',
          hintStyle: TextStyle(color: tokens.textMuted),
          prefixIcon: Icon(Icons.search, color: tokens.textMuted),
          filled: true,
          fillColor: tokens.surface,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
    );
  }

  Widget _buildFilterChips(AppThemeTokens tokens) {
    return SizedBox(
      height: 36,
      child: AppScrollEdgeFade(
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            for (final f in _RosterFilter.values)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_filterLabels[f]!),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                  showCheckmark: false,
                  backgroundColor: tokens.surface,
                  selectedColor: tokens.accent,
                  side: BorderSide(
                    color: _filter == f ? tokens.accent : tokens.border,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                  ),
                  labelStyle: TextStyle(
                    color: _filter == f ? tokens.onAccent : tokens.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSortBar(AppThemeTokens tokens, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 0),
      child: Row(
        children: [
          Text('$count jogadores',
              style: TextStyle(color: tokens.textMuted, fontSize: 12)),
          const Spacer(),
          if (_canAdminister)
            TextButton.icon(
              key: const Key('players_paste_list_button'),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: _showPasteListDialog,
              icon: Icon(
                Icons.content_paste_rounded,
                size: 16,
                color: tokens.accentText,
              ),
              label: Text(
                'Colar lista',
                style: TextStyle(
                  color: tokens.accentText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          PopupMenuButton<_RosterSort>(
            tooltip: 'Ordenar por',
            color: tokens.surface,
            onSelected: (v) => setState(() => _sort = v),
            itemBuilder: (_) => [
              for (final o in _RosterSort.values)
                PopupMenuItem(
                  value: o,
                  child: Text(_sortLabels[o]!,
                      style: TextStyle(color: tokens.textPrimary)),
                ),
            ],
            child: Row(
              children: [
                Icon(Icons.sort_rounded, size: 18, color: tokens.textMuted),
                const SizedBox(width: 4),
                Text(_sortLabels[_sort]!,
                    style: TextStyle(color: tokens.textMuted, fontSize: 12)),
                const SizedBox(width: 8),
              ],
            ),
          ),
          IconButton(
            tooltip: _grid ? 'Ver em lista' : 'Ver em grade',
            icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded,
                color: tokens.textMuted),
            onPressed: () => setState(() => _grid = !_grid),
          ),
          if (_canAdminister)
            PopupMenuButton<String>(
              key: const Key('players_more_actions_button'),
              tooltip: 'Mais ações do elenco',
              color: tokens.surface,
              icon: Icon(Icons.more_vert_rounded, color: tokens.textMuted),
              onSelected: (value) {
                if (value == 'import_csv') {
                  _openImportCsvScreen();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  key: const Key('players_import_csv_menu_item'),
                  value: 'import_csv',
                  child: Row(
                    children: [
                      Icon(
                        Icons.upload_file_rounded,
                        size: 18,
                        color: tokens.textPrimary,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Importar notas (.csv)',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  int _overallOf(Map<String, dynamic> player) {
    final double rating = ((player['rating'] ?? kRatingBase) as num).toDouble();
    return calculateOverall(
      appRating10: rating,
      community: player['community'] as CommunityAttributes?,
    );
  }

  bool _matches(Map<String, dynamic> p) {
    if (_query.isNotEmpty &&
        !(p['name'] as String).toLowerCase().contains(_query)) {
      return false;
    }
    switch (_filter) {
      case _RosterFilter.all:
        return true;
      case _RosterFilter.legendary:
        return tierForOverall(_overallOf(p)) == CardTier.legendary;
      case _RosterFilter.platinum:
        return tierForOverall(_overallOf(p)) == CardTier.platinum;
      case _RosterFilter.gold:
        return tierForOverall(_overallOf(p)) == CardTier.gold;
      case _RosterFilter.effects:
        return cosmeticOfMap(p).frame != null;
    }
  }

  int _compare(Map<String, dynamic> a, Map<String, dynamic> b) {
    switch (_sort) {
      case _RosterSort.ovr:
        return _overallOf(b).compareTo(_overallOf(a));
      case _RosterSort.name:
        return (a['name'] as String).toLowerCase().compareTo((b['name'] as String).toLowerCase());
      case _RosterSort.rating:
        return ((b['rating'] ?? 0) as num).compareTo((a['rating'] ?? 0) as num);
      case _RosterSort.games:
        return ((b['totalGames'] ?? 0) as num).compareTo((a['totalGames'] ?? 0) as num);
    }
  }

  void _openPlayer(Map<String, dynamic> player) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PlayerDetailScreen(
          groupId: widget.groupId,
          playerId: (player['id'] ?? '').toString(),
          initialPlayerName: player['name'] ?? '',
          playerIcon: player['icon'],
        ),
      ),
    ).then((_) {
      // Admin pode ter editado os atributos no perfil: recarrega o elenco.
      if (mounted) _loadPlayers();
    });
  }

  /// Menu ⋮ (só admin): remover exige confirmação.
  Widget _removeMenu(
    AppThemeTokens tokens,
    Map<String, dynamic> player, {
    Color? iconColor,
  }) {
    return PopupMenuButton<String>(
      tooltip: 'Mais ações',
      padding: EdgeInsets.zero,
      color: tokens.surface,
      icon: Icon(Icons.more_vert, size: 18, color: iconColor ?? tokens.textMuted),
      onSelected: (_) => _confirmRemove(player),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: 'remove',
          child: Text('Remover do elenco', style: TextStyle(color: tokens.error)),
        ),
      ],
    );
  }

  Widget _buildPlayerCard(AppThemeTokens tokens, Map<String, dynamic> player) {
    final overall = _overallOf(player);
    final cardIconColor = cardPaletteFor(tierForOverall(overall)).text;
    final card = FifaCard(
      name: player['name'] ?? '',
      iconPath: player['icon'],
      overall: overall,
      attributes: player['community'] as CommunityAttributes?,
      frame: resolvePlayerFrame(player),
      onTap: () => _openPlayer(player),
    );
    if (!_canAdminister) return card;
    return GestureDetector(
      onLongPress: () => _confirmRemove(player),
      child: Stack(
        children: [
          Positioned.fill(child: card),
          Positioned(
            top: 0,
            right: 0,
            width: 36,
            height: 36,
            child: _removeMenu(tokens, player, iconColor: cardIconColor),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerRow(AppThemeTokens tokens, Map<String, dynamic> player) {
    final overall = _overallOf(player);
    final games = (player['totalGames'] ?? 0) as int;
    final gkGames = (player['gkGames'] ?? 0) as int;
    final rating = ((player['rating'] ?? kRatingBase) as num).toDouble();
    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      onTap: () => _openPlayer(player),
      child: GestureDetector(
        onLongPress: _canAdminister ? () => _confirmRemove(player) : null,
        behavior: HitTestBehavior.translucent,
        child: Row(
          children: [
            RankAvatar(player: player, size: 40),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RankName(player: player),
                  const SizedBox(height: 2),
                  Text(
                    '$games ${games == 1 ? 'jogo' : 'jogos'}${gkGames > 0 ? ' + $gkGames no gol' : ''} · nota ${rating.toStringAsFixed(1)}',
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            Text(
              '$overall',
              style: tokens.numberStyle(
                fontSize: 22,
                color: overallColor(overall),
              ),
            ),
            if (_canAdminister) _removeMenu(tokens, player),
          ],
        ),
      ),
    );
  }

  /// Cabeçalho fixo (letra ou nível) seguido do conteúdo do grupo.
  /// Header sem `pinned`: header fixo gera SliverGeometry inválida (layoutExtent >
  /// paintExtent) no Flutter 3.44 e derruba a semântica, sumindo com as cartas.
  List<Widget> _buildGroupSlivers(
    AppThemeTokens tokens,
    String title,
    List<Map<String, dynamic>> group,
  ) {
    return [
        SliverPersistentHeader(
          pinned: false,
          delegate: _SectionHeaderDelegate(title),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: _grid
              ? SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: FifaCard.designWidth / FifaCard.designHeight,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _buildPlayerCard(tokens, group[i]),
                    childCount: group.length,
                  ),
                )
              : SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (_, i) => _buildPlayerRow(tokens, group[i]),
                    childCount: group.length,
                  ),
                ),
        ),
    ];
  }

  /// Filtra, ordena e agrupa sem mexer na lista original.
  List<MapEntry<String, List<Map<String, dynamic>>>> _groups() {
    final list = players.where(_matches).toList()..sort(_compare);
    final groups = <String, List<Map<String, dynamic>>>{};
    if (_groupBy == 'A-Z') {
      for (final p in list) {
        final name = p['name'] as String;
        final letter = name.isEmpty ? '#' : name[0].toUpperCase();
        groups.putIfAbsent(letter, () => []).add(p);
      }
      return groups.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    }
    for (final p in list) {
      final tier = tierForOverall(_overallOf(p));
      groups.putIfAbsent(cardTierLabel(tier), () => []).add(p);
    }
    const order = ['Lendária', 'Platina', 'Ouro', 'Prata', 'Bronze'];
    return groups.entries.toList()
      ..sort((a, b) => order.indexOf(a.key).compareTo(order.indexOf(b.key)));
  }

  void _showAddPlayerDialog() {
    final TextEditingController controller = TextEditingController();
    String? selectedIcon;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final tokens = context.appTokens;
            return Dialog(
              backgroundColor: tokens.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                side: BorderSide(color: tokens.border, width: tokens.borderWidth),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Novo Jogador',
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Icon selector
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          final List<String> takenIcons = players
                              .map((p) => p['icon'] as String?)
                              .where((icon) => icon != null && icon != selectedIcon)
                              .cast<String>()
                              .toList();

                          showIconPickerModal(
                            context: context,
                            takenIcons: takenIcons,
                            currentIcon: selectedIcon,
                            groupId: widget.groupId,
                            isAdmin: _isAdmin,
                            onSelected: (path) {
                              setStateDialog(() => selectedIcon = path);
                            },
                          );
                        },
                        child: Stack(
                          alignment: Alignment.bottomRight,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.surfaceAlt,
                                border: Border.all(
                                  color: tokens.border,
                                  width: 1.5,
                                ),
                              ),
                              child: selectedIcon != null
                                  ? ClipOval(
                                      child: Padding(
                                        padding: const EdgeInsets.all(8),
                                        child: PlayerImage(
                                          icon: selectedIcon,
                                          fit: BoxFit.contain,
                                          fallback: Icon(
                                            Icons.person_outline,
                                            color: tokens.textMuted,
                                            size: 32,
                                          ),
                                        ),
                                      ),
                                    )
                                  : Icon(
                                      Icons.person_outline,
                                      color: tokens.textMuted,
                                      size: 32,
                                    ),
                            ),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: tokens.accent,
                              ),
                              child: Icon(
                                Icons.add,
                                size: 14,
                                color: tokens.onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        "Toque para escolher ícone",
                        style: TextStyle(color: tokens.textMuted, fontSize: 11),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Name field
                    TextField(
                      controller: controller,
                      style: TextStyle(color: tokens.textPrimary, fontSize: 15),
                      decoration: InputDecoration(
                        hintText: "Nome do jogador",
                        hintStyle: TextStyle(color: tokens.textMuted),
                        filled: true,
                        fillColor: tokens.surfaceAlt,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(tokens.controlRadius),
                          borderSide: BorderSide(color: tokens.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(tokens.controlRadius),
                          borderSide: BorderSide(
                            color: tokens.accent,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Buttons
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(tokens.controlRadius),
                              ),
                            ),
                            child: Text(
                              'Cancelar',
                              style: TextStyle(color: tokens.textMuted),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              if (controller.text.trim().isNotEmpty) {
                                _addNewPlayer(
                                  controller.text.trim(),
                                  kRatingBase,
                                  selectedIcon,
                                );
                                Navigator.pop(context);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: tokens.accent,
                              foregroundColor: tokens.onAccent,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(tokens.controlRadius),
                              ),
                            ),
                            child: const Text(
                              'Salvar',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  

// ─────────────────────────────────────────────────────────────
  // BUILD
  // ─────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final groups = (!isLoading && players.isNotEmpty)
        ? _groups()
        : <MapEntry<String, List<Map<String, dynamic>>>>[];
    final total = groups.fold<int>(0, (n, g) => n + g.value.length);
    final flatAlphaGridPlayers = (_grid && _groupBy == 'A-Z')
        ? [for (final g in groups) ...g.value]
        : const <Map<String, dynamic>>[];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: isLoading
          ? const AppLoadingState()
          : players.isEmpty
              ? AppEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'Nenhum jogador no elenco.',
                  action: _canAdminister
                      ? ElevatedButton.icon(
                          key: const Key('players_empty_paste_list_button'),
                          onPressed: _showPasteListDialog,
                          icon: const Icon(Icons.content_paste_rounded),
                          label: const Text('Colar lista'),
                        )
                      : null,
                )
              : Column(
                  children: [
                    _buildGroupingToggle(),
                    _buildSearchBar(tokens),
                    _buildFilterChips(tokens),
                    _buildSortBar(tokens, total),
                    Expanded(
                      child: total == 0
                          ? const AppEmptyState(
                              icon: Icons.search_off,
                              title: 'Nenhum jogador encontrado.',
                            )
                          : CustomScrollView(
                              slivers: [
                                if (_grid && _groupBy == 'A-Z')
                                  SliverPadding(
                                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                                    sliver: SliverGrid(
                                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 14,
                                        childAspectRatio:
                                            FifaCard.designWidth / FifaCard.designHeight,
                                      ),
                                      delegate: SliverChildBuilderDelegate(
                                        (_, i) => _buildPlayerCard(
                                          tokens,
                                          flatAlphaGridPlayers[i],
                                        ),
                                        childCount: flatAlphaGridPlayers.length,
                                      ),
                                    ),
                                  )
                                else
                                  for (final g in groups)
                                    ..._buildGroupSlivers(tokens, g.key, g.value),
                                // Margem para o botão flutuante não cobrir as cartas.
                                const SliverToBoxAdapter(child: SizedBox(height: 100)),
                              ],
                            ),
                    ),
                  ],
                ),
      floatingActionButton: _canAdminister
          ? FloatingActionButton(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
              onPressed: _showAddPlayerDialog,
              child: Icon(Icons.person_add_rounded, color: tokens.onAccent),
            )
          : null,
    );
  }
}

class _SectionHeaderDelegate extends SliverPersistentHeaderDelegate {
  final String title;
  _SectionHeaderDelegate(this.title);

  @override
  double get minExtent => 40;
  @override
  double get maxExtent => 40;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final tokens = context.appTokens;
    return Container(
      color: tokens.bg,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: tokens.border, thickness: 1)),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(_SectionHeaderDelegate old) => old.title != title;
}
