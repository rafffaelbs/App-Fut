import 'package:flutter/material.dart';

import 'package:app_do_fut/app/app_services.dart';
import '../services/team_style_manager.dart';
import '../constants/app_colors.dart';
import '../models/player_model.dart';
import '../services/avatar_style_manager.dart';
import '../utils/history_match_view.dart';
import '../utils/match_edit_state.dart';
import '../widgets/shared/ranking_player_bits.dart';

/// Edição de uma partida do histórico (só admin; a confirmação do admin é
/// feita antes de abrir esta tela). Três coisas, bem separadas:
///   * placar (calculado pelos lances, com ajuste manual opcional);
///   * escalações (trocar jogador, goleiro, mudar de time, adicionar/remover);
///   * lances (gols, assistências, cartões).
class EditMatchScreen extends StatefulWidget {
  final String tournamentId;
  final String groupId;
  final HistoryMatch match;

  const EditMatchScreen({
    super.key,
    required this.tournamentId,
    required this.groupId,
    required this.match,
  });

  @override
  State<EditMatchScreen> createState() => _EditMatchScreenState();
}

enum _ReplaceChoice { all, lineupOnly }

class _EditMatchScreenState extends State<EditMatchScreen> {
  late final MatchEditState _s;
  List<PlayerModel> _roster = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _s = MatchEditState.fromHistory(widget.match);
    _loadRoster();
  }

  Future<void> _loadRoster() async {
    try {
      final list = await AppServices.instance.players.getPlayersByGroup(
        widget.groupId,
      );
      if (mounted) setState(() => _roster = list);
    } catch (_) {
      // sem elenco: só dá para editar com quem já está na partida
    }
  }

  Color _teamColor(String t) => TeamStyleManager.instance.styleOf(t).accent;
  String _teamName(String t) => TeamStyleManager.instance.styleOf(t).shortLabel;

  String _nameOf(String id) =>
      _s.byId(id)?.name ??
      _roster.where((p) => p.id == id).map((p) => p.displayName).firstOrNull ??
      'Jogador fora da escalação';

  // ───────────── salvar ─────────────

  Future<void> _save() async {
    if (AppServices.instance.features.isReadOnly || _saving) return;
    setState(() => _saving = true);
    final id = widget.match.id;
    try {
      await AppServices.instance.matches.updatePartialMatch(
        matchId: id,
        teamAScore: _s.scoreRed,
        teamBScore: _s.scoreWhite,
        events: _s.eventModels(id),
        lineups: _s.lineupChanged ? _s.lineupModels(id) : null,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Partida atualizada!'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Erro ao salvar partida: $e');
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Não foi possível salvar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<bool> _confirmDiscard() async {
    final r = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.headerBlue,
        title: const Text(
          'Sair sem salvar?',
          style: TextStyle(color: Colors.white),
        ),
        content: const Text(
          'As alterações feitas nesta tela serão perdidas.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Continuar editando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Descartar',
              style: TextStyle(color: AppColors.redTeam),
            ),
          ),
        ],
      ),
    );
    return r == true;
  }

  // ───────────── build ─────────────

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_s.hasChanges || _saving,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmDiscard() && context.mounted) {
          Navigator.pop(context);
        }
      },
      child: DefaultTabController(
        length: 2,
        child: Scaffold(
          backgroundColor: AppColors.deepBlue,
          appBar: AppBar(
            backgroundColor: AppColors.headerBlue,
            iconTheme: const IconThemeData(color: Colors.white),
            title: Text(
              'Editar Jogo ${widget.match.number}',
              style: const TextStyle(color: AppColors.textWhite),
            ),
            actions: [
              if (_saving)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                )
              else
                TextButton(
                  onPressed: _s.hasChanges ? _save : null,
                  child: Text(
                    'SALVAR',
                    style: TextStyle(
                      color: _s.hasChanges
                          ? AppColors.accentBlueLight
                          : AppColors.textDim,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
            bottom: TabBar(
              indicatorColor: AppColors.accentBlue,
              labelColor: AppColors.textWhite,
              unselectedLabelColor: AppColors.textMuted,
              tabs: [
                const Tab(text: 'Escalações'),
                Tab(text: 'Lances (${_s.events.length})'),
              ],
            ),
          ),
          body: Column(
            children: [
              _scoreHeader(),
              Expanded(
                child: TabBarView(children: [_lineupTab(), _eventsTab()]),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ───────────── placar ─────────────

  Widget _scoreHeader() {
    final d = _s.derivedScore;
    Widget side(String team, int score, void Function(int) onChange) {
      return Expanded(
        child: Column(
          children: [
            Text(
              _teamName(team),
              style: TextStyle(
                color: _teamColor(team),
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_s.manualScore)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: Colors.white70,
                    ),
                    onPressed: score > 0
                        ? () => setState(() => onChange(score - 1))
                        : null,
                  ),
                Text(
                  '$score',
                  style: const TextStyle(
                    color: AppColors.textWhite,
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (_s.manualScore)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.white70,
                    ),
                    onPressed: () => setState(() => onChange(score + 1)),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    return Container(
      color: AppColors.headerBlue,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        children: [
          Row(
            children: [
              side('red', _s.scoreRed, (v) => _s.manualRed = v),
              const Text(
                'x',
                style: TextStyle(color: AppColors.textDim, fontSize: 20),
              ),
              side('white', _s.scoreWhite, (v) => _s.manualWhite = v),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: Text(
                  _s.manualScore
                      ? 'Placar manual · os lances somam ${d.red} x ${d.white}'
                      : 'Placar calculado pelos lances',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
              ),
              const Text(
                'Ajustar à mão',
                style: TextStyle(color: AppColors.textMuted, fontSize: 11),
              ),
              Switch(
                value: _s.manualScore,
                onChanged: (v) => setState(() {
                  _s.manualScore = v;
                  if (v) {
                    _s.manualRed = d.red;
                    _s.manualWhite = d.white;
                  }
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ───────────── escalações ─────────────

  Widget _lineupTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        for (final team in const ['red', 'white']) ...[
          _teamHeader(team),
          for (final p in _s.team(team)) _playerTile(p),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => _addPlayer(team),
              icon: const Icon(Icons.person_add_alt_1, size: 18),
              label: const Text('Adicionar jogador'),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _teamHeader(String team) => Padding(
    padding: const EdgeInsets.only(bottom: 6, top: 4),
    child: Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: _teamColor(team),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Text(
          '${_teamName(team)} (${_s.team(team).length})',
          style: TextStyle(
            color: _teamColor(team),
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
      ],
    ),
  );

  Widget _playerTile(EditablePlayer p) {
    final events = _s.eventCountOf(p.id);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.headerBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          leading: RankAvatar(
            player: {'name': p.name, 'icon': p.icon},
            size: 34,
            ratingStyle: AvatarRatingStyle.off,
          ),
          title: Text(
            p.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: AppColors.textWhite),
          ),
          subtitle: events == 0
              ? null
              : Text(
                  '$events ${events == 1 ? 'lance' : 'lances'}',
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 11,
                  ),
                ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Tooltip(
                message: p.isGoalkeeper ? 'É o goleiro' : 'Marcar como goleiro',
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () =>
                      setState(() => _s.setGoalkeeper(p.id, !p.isGoalkeeper)),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.isGoalkeeper
                          ? AppColors.goldAccent.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: p.isGoalkeeper
                            ? AppColors.goldAccent
                            : AppColors.borderSubtle,
                      ),
                    ),
                    child: Opacity(
                      opacity: p.isGoalkeeper ? 1 : 0.4,
                      child: const Text('🧤', style: TextStyle(fontSize: 16)),
                    ),
                  ),
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppColors.textMuted),
                color: AppColors.surfaceElevated,
                onSelected: (v) {
                  switch (v) {
                    case 'replace':
                      _replacePlayer(p);
                    case 'move':
                      setState(() => _s.movePlayer(p.id));
                    case 'remove':
                      _removePlayer(p);
                  }
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'replace',
                    child: Text('Trocar por outro jogador'),
                  ),
                  PopupMenuItem(
                    value: 'move',
                    child: Text(
                      'Mover para o time ${_teamName(p.team == 'red' ? 'white' : 'red')}',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remover da partida'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  EditablePlayer _toEditable(PlayerModel p, String team) =>
      EditablePlayer(id: p.id, name: p.displayName, icon: p.icon, team: team);

  Future<PlayerModel?> _pickPlayer(
    String title, {
    Set<String> exclude = const {},
  }) {
    final candidates = _roster.where((p) => !exclude.contains(p.id)).toList()
      ..sort(
        (a, b) =>
            a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase()),
      );
    return showModalBottomSheet<PlayerModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final filtered = candidates
                .where(
                  (p) =>
                      p.displayName.toLowerCase().contains(query.toLowerCase()),
                )
                .toList();
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.of(ctx).viewInsets.bottom,
                ),
                child: SizedBox(
                  height: MediaQuery.of(ctx).size.height * 0.7,
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                          autofocus: false,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            hintText: 'Buscar jogador',
                            hintStyle: TextStyle(color: Colors.white38),
                            prefixIcon: Icon(
                              Icons.search,
                              color: Colors.white38,
                            ),
                          ),
                          onChanged: (v) => setSheet(() => query = v),
                        ),
                      ),
                      Expanded(
                        child: filtered.isEmpty
                            ? const Center(
                                child: Text(
                                  'Nenhum jogador encontrado',
                                  style: TextStyle(color: Colors.white38),
                                ),
                              )
                            : ListView.builder(
                                itemCount: filtered.length,
                                itemBuilder: (_, i) {
                                  final p = filtered[i];
                                  return ListTile(
                                    leading: RankAvatar(
                                      player: {
                                        'name': p.displayName,
                                        'icon': p.icon,
                                      },
                                      size: 32,
                                      ratingStyle: AvatarRatingStyle.off,
                                    ),
                                    title: Text(
                                      p.displayName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                                    onTap: () => Navigator.pop(ctx, p),
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _addPlayer(String team) async {
    final picked = await _pickPlayer(
      'Adicionar ao time ${_teamName(team)}',
      exclude: {for (final p in _s.players) p.id},
    );
    if (picked == null || !mounted) return;
    setState(() => _s.addPlayer(_toEditable(picked, team)));
  }

  Future<void> _replacePlayer(EditablePlayer old) async {
    final picked = await _pickPlayer(
      'Quem jogou no lugar de ${old.name}?',
      exclude: {for (final p in _s.players) p.id},
    );
    if (picked == null || !mounted) return;
    var migrate = true;
    final count = _s.eventCountOf(old.id);
    if (count > 0) {
      final choice = await showDialog<_ReplaceChoice>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.headerBlue,
          title: const Text(
            'Trocar jogador',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            '${old.name} tem $count ${count == 1 ? 'lance' : 'lances'} nesta partida '
            '(gols, assistências ou cartões). Passar para ${picked.displayName}?',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, _ReplaceChoice.lineupOnly),
              child: const Text('Só a escalação'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, _ReplaceChoice.all),
              child: const Text(
                'Trocar tudo',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      );
      if (choice == null || !mounted) return;
      migrate = choice == _ReplaceChoice.all;
    }
    setState(
      () => _s.replacePlayer(
        old.id,
        _toEditable(picked, old.team),
        migrateEvents: migrate,
      ),
    );
  }

  Future<void> _removePlayer(EditablePlayer p) async {
    final count = _s.eventCountOf(p.id);
    var removeEvents = false;
    if (count > 0) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.headerBlue,
          title: const Text(
            'Remover jogador',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            '${p.name} tem $count ${count == 1 ? 'lance' : 'lances'} nesta partida. '
            'Eles também serão removidos (e o placar calculado muda).',
            style: const TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text(
                'Remover',
                style: TextStyle(color: AppColors.redTeam),
              ),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      removeEvents = true;
    }
    setState(() => _s.removePlayer(p.id, removeEvents: removeEvents));
  }

  // ───────────── lances ─────────────

  Widget _eventsTab() {
    final items = _s.eventsByTime;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.accentBlue,
              foregroundColor: Colors.white,
            ),
            onPressed: () => _editEvent(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Adicionar lance'),
          ),
        ),
        const SizedBox(height: 12),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Nenhum lance registrado.',
                style: TextStyle(color: AppColors.textDim),
              ),
            ),
          ),
        for (final item in items) _eventTile(item.$1, item.$2),
      ],
    );
  }

  Widget _eventTile(int index, EditableEvent e) {
    final team = _s.teamOfEvent(e);
    final inLineup = _s.byId(e.playerId) != null;
    final IconData icon;
    Color color;
    String subtitle;
    switch (e.type) {
      case 'goal':
        icon = Icons.sports_soccer;
        color = AppColors.highlightGreen;
        subtitle = e.assistId != null
            ? 'Assistência: ${_nameOf(e.assistId!)}'
            : 'Jogada individual';
      case 'own_goal':
        icon = Icons.error_outline;
        color = AppColors.redTeam;
        subtitle = 'Gol contra';
      case 'yellow_card':
        icon = Icons.style;
        color = AppColors.yellowWarning;
        subtitle = 'Cartão amarelo';
      default:
        icon = Icons.style;
        color = AppColors.redTeam;
        subtitle = 'Cartão vermelho';
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.headerBlue,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AppColors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          dense: true,
          onTap: () => _editEvent(index: index),
          leading: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 3,
                height: 32,
                decoration: BoxDecoration(
                  color: _teamColor(team),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Icon(icon, color: color),
            ],
          ),
          title: Row(
            children: [
              Flexible(
                child: Text(
                  _nameOf(e.playerId),
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.textWhite),
                ),
              ),
              if (!inLineup)
                const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Tooltip(
                    message: 'Jogador fora da escalação desta partida',
                    child: Icon(
                      Icons.warning_amber_rounded,
                      size: 16,
                      color: AppColors.goldAccent,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Text(
            "$subtitle · ${e.minute}'",
            style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
          ),
          trailing: IconButton(
            tooltip: 'Apagar lance',
            icon: const Icon(Icons.delete_outline, color: AppColors.redTeam),
            onPressed: () => setState(() => _s.removeEventAt(index)),
          ),
        ),
      ),
    );
  }

  Future<void> _editEvent({int? index}) async {
    if (_s.players.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Adicione jogadores na escalação antes de criar lances.',
          ),
        ),
      );
      return;
    }
    final result = await showModalBottomSheet<EditableEvent>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceElevated,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => _EventSheet(
        state: _s,
        initial: index == null ? null : _s.events[index],
      ),
    );
    if (result == null || !mounted) return;
    setState(() => _s.upsertEvent(result, index: index));
  }
}

/// Folha para criar/editar um lance: tipo, jogador, assistência e minuto.
class _EventSheet extends StatefulWidget {
  final MatchEditState state;
  final EditableEvent? initial;
  const _EventSheet({required this.state, this.initial});

  @override
  State<_EventSheet> createState() => _EventSheetState();
}

class _EventSheetState extends State<_EventSheet> {
  late String _type;
  String? _playerId;
  String? _assistId;
  late final TextEditingController _minute;
  String? _error;

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _type = i?.type ?? 'goal';
    _playerId = i?.playerId;
    _assistId = i?.assistId;
    _minute = TextEditingController(text: i?.minute ?? '00:00');
  }

  @override
  void dispose() {
    _minute.dispose();
    super.dispose();
  }

  Color _c(String t) => TeamStyleManager.instance.styleOf(t).accent;

  Widget _playerChips({
    required String? selected,
    required void Function(String?) onSelect,
    required Iterable<EditablePlayer> players,
  }) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final p in players)
          ChoiceChip(
            avatar: CircleAvatar(radius: 5, backgroundColor: _c(p.team)),
            label: Text(p.name),
            selected: selected == p.id,
            onSelected: (_) => onSelect(p.id),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final player = _playerId == null ? null : s.byId(_playerId!);
    final mates = player == null
        ? <EditablePlayer>[]
        : s.team(player.team).where((p) => p.id != player.id).toList();
    const types = [
      ('goal', 'Gol'),
      ('own_goal', 'Gol contra'),
      ('yellow_card', 'Amarelo'),
      ('red_card', 'Vermelho'),
    ];
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.initial == null ? 'Novo lance' : 'Editar lance',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                children: [
                  for (final t in types)
                    ChoiceChip(
                      label: Text(t.$2),
                      selected: _type == t.$1,
                      onSelected: (_) => setState(() => _type = t.$1),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Quem',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
              const SizedBox(height: 6),
              _playerChips(
                selected: _playerId,
                players: s.players,
                onSelect: (id) => setState(() {
                  _playerId = id;
                  if (_assistId == id) _assistId = null;
                  // assistência só vale para colega de time
                  final p = id == null ? null : s.byId(id);
                  final a = _assistId == null ? null : s.byId(_assistId!);
                  if (p != null && a != null && a.team != p.team) {
                    _assistId = null;
                  }
                }),
              ),
              if (_type == 'goal' && player != null) ...[
                const SizedBox(height: 14),
                const Text(
                  'Assistência',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: const Text('Sem assistência'),
                      selected: _assistId == null,
                      onSelected: (_) => setState(() => _assistId = null),
                    ),
                    for (final p in mates)
                      ChoiceChip(
                        avatar: CircleAvatar(
                          radius: 5,
                          backgroundColor: _c(p.team),
                        ),
                        label: Text(p.name),
                        selected: _assistId == p.id,
                        onSelected: (_) => setState(() => _assistId = p.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              SizedBox(
                width: 140,
                child: TextField(
                  controller: _minute,
                  keyboardType: TextInputType.datetime,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    labelText: 'Tempo (MM:SS)',
                    labelStyle: const TextStyle(color: Colors.white54),
                    errorText: _error,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.accentBlue,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _playerId == null
                        ? null
                        : () {
                            final text = _minute.text.trim();
                            if (!RegExp(r'^\d{1,3}:[0-5]\d$').hasMatch(text)) {
                              setState(() => _error = 'Use o formato 03:25');
                              return;
                            }
                            Navigator.pop(
                              context,
                              EditableEvent(
                                type: _type,
                                playerId: _playerId!,
                                assistId: _type == 'goal' ? _assistId : null,
                                minute: text.length == 4 ? '0$text' : text,
                              ),
                            );
                          },
                    child: const Text('Salvar lance'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
