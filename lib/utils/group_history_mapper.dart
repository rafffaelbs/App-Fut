import 'package:collection/collection.dart';

import '../models/match_lineup_model.dart';
import '../models/match_model.dart';

/// Converte partidas e jogadores (ex.: lidos do cache local) no mesmo formato
/// de mapa consumido por `calculateGlobalStats`, `PlayerDetailScreen` e
/// `PlayerComparisonScreen`, sem depender da rede nem alterar
/// `stats_calculator.dart`.
List<dynamic> mapMatchesToLegacyHistory(
  List<MatchModel> matches,
  List<dynamic> players,
) {
  final Map<String, String> namesById = {
    for (final p in players) p.id.toString(): p.name.toString(),
  };

  final List<dynamic> allHistory = matches.map((MatchModel m) {
    final List<MatchLineupModel> lineups = m.lineups;
    final events = m.events;
    String nameFor(String playerId, dynamic player) =>
        player?.name ?? namesById[playerId] ?? playerId;
    final dateIso =
        m.startTime?.toIso8601String() ?? m.timestamp.toIso8601String();
    return {
      'id': m.id,
      'sessionId': m.sessionId,
      'scoreRed': m.teamAScore,
      'scoreWhite': m.teamBScore,
      'session_date': dateIso,
      'date': dateIso,
      'events': events
          .map((ev) => {
                'player': ev.playerId,
                'playerId': ev.playerId,
                'assist': ev.assistPlayerId ?? '',
                'assistId': ev.assistPlayerId ?? '',
                'type': ev.eventType,
                'time': ev.team ?? '',
                'minute': ev.minute,
              })
          .toList(),
      'players': {
        'red': lineups
            .where((l) => l.isTeamA && !l.isGoalkeeper)
            .map((l) => {
                  'id': l.playerId,
                  'name': nameFor(l.playerId, l.player),
                  'icon': l.player?.avatarUrl,
                })
            .toList(),
        'white': lineups
            .where((l) => l.isTeamB && !l.isGoalkeeper)
            .map((l) => {
                  'id': l.playerId,
                  'name': nameFor(l.playerId, l.player),
                  'icon': l.player?.avatarUrl,
                })
            .toList(),
        'gk_red': lineups
            .where((l) => l.isTeamA && l.isGoalkeeper)
            .map((l) => {
                  'id': l.playerId,
                  'name': nameFor(l.playerId, l.player),
                  'icon': l.player?.avatarUrl,
                })
            .firstOrNull,
        'gk_white': lineups
            .where((l) => l.isTeamB && l.isGoalkeeper)
            .map((l) => {
                  'id': l.playerId,
                  'name': nameFor(l.playerId, l.player),
                  'icon': l.player?.avatarUrl,
                })
            .firstOrNull,
      },
      'isExactCurrentSeason': true,
    };
  }).toList();

  allHistory.sort((a, b) {
    final String dateA = (a as Map)['session_date'] ?? a['date'] ?? '';
    final String dateB = (b as Map)['session_date'] ?? b['date'] ?? '';
    return dateA.compareTo(dateB);
  });
  return allHistory;
}
