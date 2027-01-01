import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';
import '../shared/app_card.dart';
import '../shared/app_state_views.dart';
import '../shared/player_avatar_frame.dart';
import '../shared/player_name_text.dart';
import 'arrival_swipe.dart';
import 'overall_badge.dart';

class OrderArrivalTab extends StatefulWidget {
  final List<Map<String, dynamic>> presentPlayers;
  final List<Map<String, dynamic>> confirmedPlayers;
  final int totalPlayersPerTeam;
  final String Function(Map<String, dynamic>) pidOf;
  final void Function(List<Map<String, dynamic>> reordered) onReorder;
  final void Function(Map<String, dynamic> player) onSwipeAbsent;
  final void Function(Map<String, dynamic> player) onSwipeArrived;
  final void Function(Map<String, dynamic> player) onTapPlayer;
  final void Function(Map<String, dynamic> player)? onMarkConfirmedArrived;
  final void Function(List<Map<String, dynamic>> players)?
      onMarkMultipleConfirmedArrived;
  final void Function(Map<String, dynamic> player)? onRemoveConfirmed;

  const OrderArrivalTab({
    super.key,
    required this.presentPlayers,
    this.confirmedPlayers = const [],
    required this.totalPlayersPerTeam,
    required this.pidOf,
    required this.onReorder,
    required this.onSwipeAbsent,
    required this.onSwipeArrived,
    required this.onTapPlayer,
    this.onMarkConfirmedArrived,
    this.onMarkMultipleConfirmedArrived,
    this.onRemoveConfirmed,
  });

  @override
  State<OrderArrivalTab> createState() => _OrderArrivalTabState();
}

class _OrderArrivalTabState extends State<OrderArrivalTab> {
  bool _multiSelectMode = false;
  final Set<String> _selectedConfirmedIds = {};

  List<Map<String, dynamic>> get _pendingConfirmed {
    final presentIds = widget.presentPlayers.map(widget.pidOf).toSet();
    return widget.confirmedPlayers
        .where((p) => !presentIds.contains(widget.pidOf(p)))
        .toList();
  }

  void _confirmBatchArrival(List<Map<String, dynamic>> pending) {
    final selected = pending
        .where((p) => _selectedConfirmedIds.contains(widget.pidOf(p)))
        .toList();
    if (selected.isEmpty) {
      setState(() {
        _multiSelectMode = false;
        _selectedConfirmedIds.clear();
      });
      return;
    }
    if (widget.onMarkMultipleConfirmedArrived != null) {
      widget.onMarkMultipleConfirmedArrived!(selected);
    } else if (widget.onMarkConfirmedArrived != null) {
      for (final p in selected) {
        widget.onMarkConfirmedArrived!(p);
      }
    }
    setState(() {
      _multiSelectMode = false;
      _selectedConfirmedIds.clear();
    });
  }

  Widget _buildConfirmedSection(
    AppThemeTokens tokens,
    List<Map<String, dynamic>> pending,
  ) {
    if (pending.isEmpty) return const SizedBox.shrink();

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      color: tokens.surface,
      boxShadow: const [],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.how_to_reg_rounded,
                  size: 18, color: tokens.accentText),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Confirmados (${pending.length})',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
              if (widget.onMarkMultipleConfirmedArrived != null ||
                  widget.onMarkConfirmedArrived != null)
                TextButton(
                  key: const Key('confirmed_multi_select_button'),
                  onPressed: () {
                    setState(() {
                      if (_multiSelectMode) {
                        _multiSelectMode = false;
                        _selectedConfirmedIds.clear();
                      } else {
                        _multiSelectMode = true;
                        _selectedConfirmedIds.clear();
                      }
                    });
                  },
                  child: Text(
                    _multiSelectMode ? 'Cancelar' : 'Chegaram juntos',
                    style: TextStyle(
                      color: tokens.accentText,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            _multiSelectMode
                ? 'Marque quem chegou junto e toque em Confirmar chegada.'
                : 'Toque no nome quando a pessoa chegar na quadra.',
            style: TextStyle(color: tokens.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final player in pending)
                Builder(
                  builder: (_) {
                    final id = widget.pidOf(player);
                    final isSelected = _selectedConfirmedIds.contains(id);
                    if (_multiSelectMode) {
                      return FilterChip(
                        key: Key('confirmed_player_chip_$id'),
                        label: Text(player['name'].toString()),
                        selected: isSelected,
                        selectedColor: tokens.accent.withValues(alpha: 0.2),
                        checkmarkColor: tokens.accentText,
                        onSelected: (v) {
                          setState(() {
                            if (v) {
                              _selectedConfirmedIds.add(id);
                            } else {
                              _selectedConfirmedIds.remove(id);
                            }
                          });
                        },
                      );
                    }
                    return InputChip(
                      key: Key('confirmed_player_chip_$id'),
                      avatar: Icon(
                        Icons.login_rounded,
                        size: 16,
                        color: tokens.accentText,
                      ),
                      label: Text(
                        player['name'].toString(),
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: widget.onMarkConfirmedArrived == null
                          ? null
                          : () => widget.onMarkConfirmedArrived!(player),
                      onDeleted: widget.onRemoveConfirmed == null
                          ? null
                          : () => widget.onRemoveConfirmed!(player),
                    );
                  },
                ),
            ],
          ),
          if (_multiSelectMode) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                key: const Key('confirmed_batch_arrive_button'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.accent,
                  foregroundColor: tokens.onAccent,
                ),
                onPressed: _selectedConfirmedIds.isEmpty
                    ? null
                    : () => _confirmBatchArrival(pending),
                icon: const Icon(Icons.check_rounded, size: 18),
                label: Text(
                  'Confirmar chegada (${_selectedConfirmedIds.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final pendingConfirmed = _pendingConfirmed;
    final presentPlayers = widget.presentPlayers;

    if (presentPlayers.isEmpty && pendingConfirmed.isEmpty) {
      return const AppEmptyState(
        icon: Icons.people_outline,
        title: "Lista vazia.",
      );
    }

    if (presentPlayers.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
        children: [
          _buildConfirmedSection(tokens, pendingConfirmed),
          const Padding(
            padding: EdgeInsets.only(top: 12),
            child: AppEmptyState(
              icon: Icons.people_outline,
              title: "Ninguém chegou ainda.",
            ),
          ),
        ],
      );
    }

    final activePlayers =
        presentPlayers.where((p) => p['desistiu'] != true).toList();
    final desistPlayers =
        presentPlayers.where((p) => p['desistiu'] == true).toList();
    final displayList = [...activePlayers, ...desistPlayers];
    int total = activePlayers.length;
    int times = total ~/ widget.totalPlayersPerTeam;
    int sobram = total % widget.totalPlayersPerTeam;
    // "8/12 chegaram": meta = próximo múltiplo do tamanho do time (mín. 2 times).
    final int meta = max(
      widget.totalPlayersPerTeam * 2,
      ((total + widget.totalPlayersPerTeam - 1) ~/ widget.totalPlayersPerTeam) *
          widget.totalPlayersPerTeam,
    );
    String resumoText = "$total/$meta chegaram | $times Times";
    if (sobram > 0) resumoText += " | Restam $sobram";

    return ReorderableListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildConfirmedSection(tokens, pendingConfirmed),
          AppCard(
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            color: tokens.surfaceAlt,
            boxShadow: const [],
            child: Center(
              child: Text(
                resumoText,
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ),
          ),
        ],
      ),
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex -= 1;
        // Jogadores que desistiram ficam fixos na seção final;
        // arrastar não se aplica a eles.
        if (oldIndex >= activePlayers.length) return;
        if (newIndex >= activePlayers.length) {
          newIndex = activePlayers.length - 1;
        }
        final updatedActive = [...activePlayers];
        final item = updatedActive.removeAt(oldIndex);
        updatedActive.insert(newIndex, item);
        widget.onReorder([...updatedActive, ...desistPlayers]);
      },
      children: [
        for (int i = 0, activeCount = 0; i < displayList.length; i++)
          Builder(
            key: ValueKey(widget.pidOf(displayList[i])),
            builder: (context) {
              final bool desistiu = displayList[i]['desistiu'] == true;
              final bool isFirstDesistente =
                  desistiu && i == activePlayers.length;
              if (!desistiu) activeCount++;
              final int displayOrder = activeCount;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isFirstDesistente)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 4),
                      child: Row(
                        children: [
                          Expanded(child: Divider(color: tokens.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              "DESISTIRAM (${desistPlayers.length})",
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: tokens.border)),
                        ],
                      ),
                    ),
                  ArrivalSwipe(
                    playerId: widget.pidOf(displayList[i]),
                    absent: desistiu,
                    onAbsent: () => widget.onSwipeAbsent(displayList[i]),
                    onArrived: () => widget.onSwipeArrived(displayList[i]),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: EdgeInsets.zero,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          leading: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomRight,
                            children: [
                              PlayerAvatarFrame(
                                frame: resolvePlayerFrame(displayList[i]),
                                compact: true,
                                isCircular: true,
                                child: CircleAvatar(
                                  backgroundColor: tokens.surfaceAlt,
                                  child: displayList[i]['icon'] != null &&
                                          displayList[i]['icon']
                                              .toString()
                                              .isNotEmpty
                                      ? ClipOval(
                                          child: PlayerImage(
                                            icon: displayList[i]['icon']
                                                .toString(),
                                            width: 40,
                                            height: 40,
                                            fit: BoxFit.cover,
                                            fallback: Text(
                                              displayList[i]['name'][0]
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                color: tokens.textPrimary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Text(
                                          displayList[i]['name'][0]
                                              .toUpperCase(),
                                          style: TextStyle(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),
                              if (!desistiu)
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: tokens.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      "$displayOrder",
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: tokens.onAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: PlayerNameText(
                                  name: displayList[i]['name'].toString(),
                                  nameEffect:
                                      displayList[i]['name_effect']?.toString(),
                                  style: TextStyle(
                                    color: desistiu
                                        ? tokens.textMuted
                                        : tokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    decoration: desistiu
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (desistiu)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceAlt,
                                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                                  ),
                                  child: Text(
                                    "Desistiu",
                                    style: TextStyle(
                                      color: tokens.textMuted,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                )
                              else
                                OverallBadge(player: displayList[i]),
                            ],
                          ),
                          trailing: Icon(
                            desistiu ? Icons.undo : Icons.more_vert,
                            color: tokens.textMuted,
                          ),
                          onTap: () => widget.onTapPlayer(displayList[i]),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
