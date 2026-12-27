import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../utils/bench_time_calculator.dart';
import '../shared/player_avatar_frame.dart';
import 'waiting_player_card.dart';

class NextTeamsTab extends StatelessWidget {
  final List<Map<String, dynamic>> waitingPlayers;
  final int teamSize;
  final List<FinishedMatchInfo> finishedMatches;
  final DateTime? sessionStartTime;
  final String Function(Map<String, dynamic>) pidOf;
  final String? Function(Map<String, dynamic>) goalkeeperNoteOf;
  final void Function(int oldIndex, int newIndex) onReorder;
  final void Function(Map<String, dynamic> player) onTapPlayer;

  const NextTeamsTab({
    super.key,
    required this.waitingPlayers,
    required this.teamSize,
    required this.finishedMatches,
    required this.sessionStartTime,
    required this.pidOf,
    required this.goalkeeperNoteOf,
    required this.onReorder,
    required this.onTapPlayer,
  });

  @override
  Widget build(BuildContext context) {
    if (waitingPlayers.isEmpty) {
      return const Center(
        child: Text(
          "Todos os jogadores estão jogando!",
          style: TextStyle(color: Colors.white38),
        ),
      );
    }
    return ReorderableListView(
      padding: const EdgeInsets.all(16),
      buildDefaultDragHandles: false,
      onReorder: onReorder,
      children: _buildIndividualPlayerCards(),
    );
  }

  List<Widget> _buildIndividualPlayerCards() {
    final List<Widget> cards = [];
    final int numCompleteTeams = waitingPlayers.length ~/ teamSize;
    final int remainingPlayers = waitingPlayers.length % teamSize;
    for (int teamIndex = 0; teamIndex < numCompleteTeams; teamIndex++) {
      final int startIndex = teamIndex * teamSize;
      for (int i = 0; i < teamSize; i++) {
        final playerIndex = startIndex + i;
        cards.add(
          _buildIndividualPlayerCard(
            player: waitingPlayers[playerIndex],
            index: playerIndex,
            isCompleteTeam: true,
            isFirstPlayerInTeam: i == 0,
            isLastPlayerInTeam: i == teamSize - 1,
            teamBatch: teamIndex + 1,
          ),
        );
      }
    }
    if (remainingPlayers > 0) {
      final int startIndex = numCompleteTeams * teamSize;
      for (int i = 0; i < remainingPlayers; i++) {
        final playerIndex = startIndex + i;
        cards.add(
          _buildIndividualPlayerCard(
            player: waitingPlayers[playerIndex],
            index: playerIndex,
            isCompleteTeam: false,
            isFirstPlayerInTeam: true,
            isLastPlayerInTeam: true,
            teamBatch: 0,
          ),
        );
      }
    }
    return cards;
  }

  Widget _buildIndividualPlayerCard({
    required Map<String, dynamic> player,
    required int index,
    required bool isCompleteTeam,
    required bool isFirstPlayerInTeam,
    required bool isLastPlayerInTeam,
    required int teamBatch,
  }) {
    const batchColors = [
      AppColors.accentBlue,
      AppColors.orangeStreak,
      AppColors.goldAccent,
      AppColors.success,
    ];
    final stats = BenchTimeCalculator.calculate(
      playerId: pidOf(player),
      finishedMatches: finishedMatches,
      sessionStartTime: sessionStartTime,
    );
    return WaitingPlayerCard(
      key: ValueKey(pidOf(player)),
      player: player,
      position: index + 1,
      dragIndex: index,
      benchStats: stats,
      waitingSince: stats.waitingSince ?? DateTime.now(),
      frame: resolvePlayerFrame(player),
      batchColor: isCompleteTeam
          ? batchColors[(teamBatch - 1) % batchColors.length]
          : null,
      isFirstInBatch: isFirstPlayerInTeam,
      isLastInBatch: isLastPlayerInTeam,
      goalkeeperNote: goalkeeperNoteOf(player),
      onTap: () => onTapPlayer(player),
    );
  }
}
