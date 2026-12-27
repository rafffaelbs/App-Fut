import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../models/team_style.dart';
import 'match_events_panel.dart';
import 'match_player_tile.dart';
import 'tactical_pitch.dart';

class GoalScorersBar extends StatelessWidget {
  final List<Map<String, dynamic>> matchEvents;
  final TeamStyle leftStyle;
  final TeamStyle rightStyle;

  const GoalScorersBar({
    super.key,
    required this.matchEvents,
    required this.leftStyle,
    required this.rightStyle,
  });

  @override
  Widget build(BuildContext context) {
    List<Widget> redScorers = [];
    List<Widget> whiteScorers = [];
    for (var ev in matchEvents) {
      if (ev['type'] == 'goal') {
        if (ev['team'] == 'Vermelho') {
          redScorers.add(
            Text(
              "⚽ ${ev['player']} (${ev['time']})",
              style: TextStyle(
                color: leftStyle.accent,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        } else {
          whiteScorers.add(
            Text(
              "⚽ ${ev['player']} (${ev['time']})",
              style: TextStyle(
                color: rightStyle.accent,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          );
        }
      } else if (ev['type'] == 'own_goal') {
        if (ev['team'] == 'Vermelho') {
          whiteScorers.add(
            Text(
              "⚽ ${ev['player']} (GC) (${ev['time']})",
              style: TextStyle(
                color: rightStyle.accent,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
        } else {
          redScorers.add(
            Text(
              "⚽ ${ev['player']} (GC) (${ev['time']})",
              style: TextStyle(
                color: leftStyle.accent,
                fontSize: 13,
                fontStyle: FontStyle.italic,
              ),
            ),
          );
        }
      }
    }
    if (redScorers.isEmpty && whiteScorers.isEmpty) {
      return const SizedBox.shrink();
    }
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.headerBlue,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: redScorers,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: whiteScorers,
            ),
          ),
        ],
      ),
    );
  }
}

class MatchTab extends StatelessWidget {
  final int totalPlayersPerTeam;
  final List<Map<String, dynamic>> teamRed;
  final List<Map<String, dynamic>> teamWhite;
  final Map<String, dynamic>? activeGkRed;
  final Map<String, dynamic>? activeGkWhite;
  final int redWinStreak;
  final int whiteWinStreak;
  final int winLimit;
  final bool showTacticalPitch;
  final bool pitchUseChips;
  final bool pitchHorizontal;
  final List<Map<String, dynamic>> matchEvents;
  final ValueNotifier<String?> highlightedPlayerId;
  final TeamStyle leftStyle;
  final TeamStyle rightStyle;
  final String Function(Map<String, dynamic>) pidOf;
  final Map<String, dynamic> Function(Map<String, dynamic> player, bool isRed)
      getPlayerMatchStats;
  final List<Widget> Function(Map<String, dynamic> stats) buildEventIconsList;
  final ValueChanged<bool> onSetShowTacticalPitch;
  final void Function(Map<String, dynamic> player, bool isRed) onPlayerTap;
  final void Function(bool isRed) onGkTap;
  final void Function(Map<String, dynamic> event) onEventTap;

  const MatchTab({
    super.key,
    required this.totalPlayersPerTeam,
    required this.teamRed,
    required this.teamWhite,
    required this.activeGkRed,
    required this.activeGkWhite,
    required this.redWinStreak,
    required this.whiteWinStreak,
    required this.winLimit,
    required this.showTacticalPitch,
    required this.pitchUseChips,
    required this.pitchHorizontal,
    required this.matchEvents,
    required this.highlightedPlayerId,
    required this.leftStyle,
    required this.rightStyle,
    required this.pidOf,
    required this.getPlayerMatchStats,
    required this.buildEventIconsList,
    required this.onSetShowTacticalPitch,
    required this.onPlayerTap,
    required this.onGkTap,
    required this.onEventTap,
  });

  @override
  Widget build(BuildContext context) {
    Map<String, Map<String, dynamic>> allStats = {};
    String? motmPlayerId;
    double highestNota = -1;
    int highestGa = -1;
    void checkMotm(Map<String, dynamic> player, Map<String, dynamic> stats) {
      double n = stats['nota'];
      int ga = stats['ga'];
      if (n > highestNota) {
        highestNota = n;
        highestGa = ga;
        motmPlayerId = pidOf(player);
      } else if (n == highestNota && n > 7.0) {
        if (ga > highestGa) {
          highestGa = ga;
          motmPlayerId = pidOf(player);
        }
      }
    }

    for (var p in teamRed) {
      var s = getPlayerMatchStats(p, true);
      allStats[pidOf(p)] = s;
      checkMotm(p, s);
    }
    for (var p in teamWhite) {
      var s = getPlayerMatchStats(p, false);
      allStats[pidOf(p)] = s;
      checkMotm(p, s);
    }
    if (activeGkRed != null) {
      var s = getPlayerMatchStats(activeGkRed!, true);
      allStats[pidOf(activeGkRed!)] = s;
      checkMotm(activeGkRed!, s);
    }
    if (activeGkWhite != null) {
      var s = getPlayerMatchStats(activeGkWhite!, false);
      allStats[pidOf(activeGkWhite!)] = s;
      checkMotm(activeGkWhite!, s);
    }

    return LayoutBuilder(
      builder: (context, box) => Stack(
        children: [
          Positioned.fill(
            child: SingleChildScrollView(
              padding:
                  const EdgeInsets.only(bottom: MatchEventsPanel.peekHeight),
              child: Column(
                children: [
                  _buildPitchListToggle(),
                  if (redWinStreak > 0 || whiteWinStreak > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          Text(
                            redWinStreak > 0
                                ? "🔥 Sequência: $redWinStreak${winLimit > 0 ? '/$winLimit' : ''}"
                                : "",
                            style: const TextStyle(
                              color: Colors.redAccent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            whiteWinStreak > 0
                                ? "🔥 Sequência: $whiteWinStreak${winLimit > 0 ? '/$winLimit' : ''}"
                                : "",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (showTacticalPitch)
                    TacticalPitch(
                      teamSize: totalPlayersPerTeam,
                      teamRed: teamRed,
                      teamWhite: teamWhite,
                      gkRed: activeGkRed,
                      gkWhite: activeGkWhite,
                      allStats: allStats,
                      motmPlayerId: motmPlayerId,
                      onPlayerTap: onPlayerTap,
                      onGkRedTap: () => onGkTap(true),
                      onGkWhiteTap: () => onGkTap(false),
                      eventIconsOf: buildEventIconsList,
                      highlightedPlayerId: highlightedPlayerId,
                      availableHeight:
                          box.maxHeight - MatchEventsPanel.peekHeight - 90,
                      useChips: pitchUseChips,
                      isHorizontal: pitchHorizontal,
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Container(
                            decoration: const BoxDecoration(
                              border: Border(
                                right:
                                    BorderSide(color: Colors.white10, width: 1),
                              ),
                            ),
                            child: Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(
                                      top: 12.0, bottom: 8.0),
                                  child: Text(
                                    "Linha ${leftStyle.shortLabel}",
                                    style: TextStyle(
                                      color: leftStyle.accent,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                ...teamRed.map(
                                  (p) => MatchPlayerTile(
                                    player: p,
                                    isRed: true,
                                    matchStats: allStats[pidOf(p)]!,
                                    onTap: () => onPlayerTap(p, true),
                                    eventIcons:
                                        buildEventIconsList(allStats[pidOf(p)]!),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(
                                    top: 12.0, bottom: 8.0),
                                child: Text(
                                  "Linha ${rightStyle.shortLabel}",
                                  style: TextStyle(
                                    color: rightStyle.accent,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                              ...teamWhite.map(
                                (p) => MatchPlayerTile(
                                  player: p,
                                  isRed: false,
                                  matchStats: allStats[pidOf(p)]!,
                                  onTap: () => onPlayerTap(p, false),
                                  eventIcons:
                                      buildEventIconsList(allStats[pidOf(p)]!),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12.0, vertical: 16.0),
                      child: Row(
                        children: [
                          _buildGkTile(true),
                          const SizedBox(width: 12),
                          _buildGkTile(false),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Positioned.fill(
            child: MatchEventsPanel(
              events: matchEvents,
              onEventTap: onEventTap,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPitchListToggle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: _viewModeChip(
              selected: showTacticalPitch,
              icon: Icons.sports_soccer,
              label: 'Campo tático',
              onTap: () => onSetShowTacticalPitch(true),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: _viewModeChip(
              selected: !showTacticalPitch,
              icon: Icons.view_list,
              label: 'Lista',
              onTap: () => onSetShowTacticalPitch(false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _viewModeChip({
    required bool selected,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? AppColors.accentBlue : AppColors.surfaceSubtle,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? AppColors.accentBlue : AppColors.borderSubtle,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.textWhite : AppColors.textMuted,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.textWhite : AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGkTile(bool isRed) {
    final gk = isRed ? activeGkRed : activeGkWhite;
    final sideStyle = isRed ? leftStyle : rightStyle;
    final teamColor = sideStyle.accent;
    final borderColor = isRed
        ? sideStyle.accent.withValues(alpha: 0.4)
        : AppColors.borderSubtle;

    return Expanded(
      child: GestureDetector(
        onTap: () => onGkTap(isRed),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.sports_handball, color: teamColor, size: 16),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  gk != null ? gk['name'] : "Goleiro",
                  style: TextStyle(
                    color: gk != null ? AppColors.textWhite : AppColors.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
