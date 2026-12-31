import '../models/match_event_model.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';

/// Visão "pronta para exibir" das partidas do histórico (tela do app e do site).
/// Tudo aqui é puro (sem Flutter) para poder ser testado.

final RegExp _uuidLike = RegExp(r'^[0-9a-fA-F-]{20,}$');

String _teamKey(String? raw) {
  final t = (raw ?? '').toLowerCase();
  if (t.contains('white') || t.contains('branco') || t == 'team b') {
    return 'white';
  }
  return 'red';
}

String _otherTeam(String team) => team == 'red' ? 'white' : 'red';

class HistoryPlayer {
  final String id;
  final String name;
  final String? icon;
  final bool isGoalkeeper;
  const HistoryPlayer({
    required this.id,
    required this.name,
    this.icon,
    this.isGoalkeeper = false,
  });
}

class HistoryEvent {
  final String type; // goal | own_goal | yellow_card | red_card
  /// Time DO JOGADOR do evento ('red' | 'white').
  final String team;
  final String playerId;
  final String playerName;
  final String? assistId;
  final String? assistName;
  final String minute; // "MM:SS" (ou vazio)

  const HistoryEvent({
    required this.type,
    required this.team,
    required this.playerId,
    required this.playerName,
    this.assistId,
    this.assistName,
    this.minute = '',
  });

  bool get isGoal => type == 'goal';
  bool get isOwnGoal => type == 'own_goal';
  bool get isCard => type == 'yellow_card' || type == 'red_card';

  /// Time que PONTUOU (gol contra conta para o adversário). Cartão: null.
  String? get scoringTeam {
    if (isGoal) return team;
    if (isOwnGoal) return _otherTeam(team);
    return null;
  }

  int get sortSeconds {
    final m = RegExp(r'^(\d+):(\d{1,2})').firstMatch(minute);
    if (m == null) return 1 << 30;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }
}

/// Linha de artilheiros de um time ("Enzo 2", "Pedro (contra)").
class ScorerLine {
  final String name;
  final int count;
  final bool ownGoal;

  /// Quem deu assistência nos gols desta linha, um nome por gol que teve
  /// assistência (vazio se nenhum teve). Pode repetir o mesmo nome.
  final List<String> assists;
  const ScorerLine(this.name, this.count,
      {this.ownGoal = false, this.assists = const []});

  /// "Pedro" ou "Pedro, João x2" (nomes repetidos viram "x2").
  String get assistsLabel {
    final counts = <String, int>{};
    for (final a in assists) {
      counts[a] = (counts[a] ?? 0) + 1;
    }
    return counts.entries
        .map((e) => e.value > 1 ? '${e.key} x${e.value}' : e.key)
        .join(', ');
  }
}

class HistoryMatch {
  final String id;
  final int number; // Jogo 1 = o mais antigo
  final DateTime? playedAt;
  final String durationLabel;
  final int scoreRed;
  final int scoreWhite;
  final List<HistoryPlayer> red;
  final List<HistoryPlayer> white;
  final List<HistoryEvent> events; // em ordem cronológica
  final Set<String> coringaIds;

  const HistoryMatch({
    required this.id,
    required this.number,
    required this.playedAt,
    required this.durationLabel,
    required this.scoreRed,
    required this.scoreWhite,
    required this.red,
    required this.white,
    required this.events,
    this.coringaIds = const {},
  });

  /// 'red' | 'white' | null (empate)
  String? get winner => scoreRed == scoreWhite
      ? null
      : (scoreRed > scoreWhite ? 'red' : 'white');

  HistoryPlayer? get goalkeeperRed =>
      red.where((p) => p.isGoalkeeper).firstOrNull;
  HistoryPlayer? get goalkeeperWhite =>
      white.where((p) => p.isGoalkeeper).firstOrNull;

  String get timeLabel {
    final d = playedAt?.toLocal();
    if (d == null) return '';
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  /// Quem fez os gols de [team] (gols contra do adversário entram marcados).
  List<ScorerLine> scorersOf(String team) {
    final counts = <String, int>{};
    final own = <String, int>{};
    final assistsByKey = <String, List<String>>{};
    final order = <String>[];
    for (final e in events) {
      if (e.scoringTeam != team) continue;
      final map = e.isOwnGoal ? own : counts;
      final key = '${e.isOwnGoal ? 'og' : 'g'}|${e.playerId}|${e.playerName}';
      if (!map.containsKey(key)) order.add(key);
      map[key] = (map[key] ?? 0) + 1;
      final assist = e.assistName?.trim() ?? '';
      if (e.isGoal && assist.isNotEmpty) {
        (assistsByKey[key] ??= []).add(assist);
      }
    }
    return [
      for (final key in order)
        ScorerLine(
          key.split('|').skip(2).join('|'),
          (counts[key] ?? own[key])!,
          ownGoal: key.startsWith('og|'),
          assists: assistsByKey[key] ?? const [],
        ),
    ];
  }
}

class HistorySummary {
  final int games;
  final int goals;
  final int redWins;
  final int whiteWins;
  final int draws;
  final String? topScorer;
  final int topScorerGoals;
  final String? topAssister;
  final int topAssists;

  const HistorySummary({
    required this.games,
    required this.goals,
    required this.redWins,
    required this.whiteWins,
    required this.draws,
    this.topScorer,
    this.topScorerGoals = 0,
    this.topAssister,
    this.topAssists = 0,
  });
}

class HistoryViewBuilder {
  HistoryViewBuilder._();

  /// Monta as partidas em ordem CRONOLÓGICA (a mais antiga primeiro, número 1).
  static List<HistoryMatch> build(
    List<MatchModel> matches,
    Map<String, PlayerModel> players, {
    String defaultDuration = '—',
  }) {
    final sorted = List<MatchModel>.from(matches);
    // sort estável: sem data mantém a ordem original no fim.
    final indexed = [for (int i = 0; i < sorted.length; i++) (i, sorted[i])];
    indexed.sort((a, b) {
      final da = a.$2.startTime, db = b.$2.startTime;
      if (da == null && db == null) return a.$1.compareTo(b.$1);
      if (da == null) return 1;
      if (db == null) return -1;
      final c = da.compareTo(db);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });

    String nameOf(String id, PlayerModel? embedded) {
      final p = players[id];
      if (p != null) return p.displayName;
      final n = embedded?.name.trim() ?? '';
      if (n.isNotEmpty && !_uuidLike.hasMatch(n)) return n;
      return 'Jogador';
    }

    return [
      for (int i = 0; i < indexed.length; i++)
        _buildOne(indexed[i].$2, i + 1, players, nameOf, defaultDuration),
    ];
  }

  static HistoryMatch _buildOne(
    MatchModel m,
    int number,
    Map<String, PlayerModel> players,
    String Function(String, PlayerModel?) nameOf,
    String defaultDuration,
  ) {
    final red = <HistoryPlayer>[];
    final white = <HistoryPlayer>[];
    final teamOf = <String, String>{};
    for (final l in m.lineups) {
      if (l.playerId.isEmpty) continue;
      final team = l.isTeamB ? 'white' : 'red';
      teamOf[l.playerId] = team;
      final hp = HistoryPlayer(
        id: l.playerId,
        name: nameOf(l.playerId, l.player),
        icon: players[l.playerId]?.icon ?? l.player?.icon,
        isGoalkeeper: l.isGoalkeeper,
      );
      (team == 'white' ? white : red).add(hp);
    }
    // Goleiro primeiro em cada time; resto em ordem alfabética.
    int cmp(HistoryPlayer a, HistoryPlayer b) {
      if (a.isGoalkeeper != b.isGoalkeeper) return a.isGoalkeeper ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    }

    red.sort(cmp);
    white.sort(cmp);

    final events = <HistoryEvent>[];
    for (final MatchEventModel ev in m.events) {
      // O time vem da ESCALAÇÃO (mais confiável: edições antigas gravaram todos
      // os eventos como 'red'); só cai no campo do evento se o jogador não
      // estiver na escalação.
      final team = teamOf[ev.playerId] ?? _teamKey(ev.team);
      events.add(HistoryEvent(
        type: ev.eventType,
        team: team,
        playerId: ev.playerId,
        playerName: nameOf(ev.playerId, ev.player),
        assistId: ev.assistPlayerId,
        assistName: ev.assistPlayerId == null
            ? null
            : nameOf(ev.assistPlayerId!, ev.assistPlayer),
        minute: ev.minute ?? ev.timestamp ?? '',
      ));
    }
    final ordered = [for (int i = 0; i < events.length; i++) (i, events[i])]
      ..sort((a, b) {
        final c = a.$2.sortSeconds.compareTo(b.$2.sortSeconds);
        return c != 0 ? c : a.$1.compareTo(b.$1);
      });

    String duration = defaultDuration;
    final secs = m.resolvedDurationSeconds;
    if (secs != null && secs > 0) {
      duration =
          '${(secs ~/ 60).toString().padLeft(2, '0')}:${(secs % 60).toString().padLeft(2, '0')}';
    } else if (m.matchDuration != null && m.matchDuration!.isNotEmpty) {
      duration = m.matchDuration!;
    }

    return HistoryMatch(
      id: m.id,
      number: number,
      playedAt: m.startTime,
      durationLabel: duration,
      scoreRed: m.scoreRed,
      scoreWhite: m.scoreWhite,
      red: red,
      white: white,
      events: [for (final o in ordered) o.$2],
      coringaIds: m.extraCoringaIds,
    );
  }

  static HistorySummary summarize(List<HistoryMatch> matches) {
    int goals = 0, redWins = 0, whiteWins = 0, draws = 0;
    final scorers = <String, int>{};
    final assists = <String, int>{};
    for (final m in matches) {
      goals += m.scoreRed + m.scoreWhite;
      switch (m.winner) {
        case 'red':
          redWins++;
        case 'white':
          whiteWins++;
        default:
          draws++;
      }
      for (final e in m.events) {
        if (e.isGoal) {
          scorers[e.playerName] = (scorers[e.playerName] ?? 0) + 1;
          if (e.assistName != null) {
            assists[e.assistName!] = (assists[e.assistName!] ?? 0) + 1;
          }
        }
      }
    }
    MapEntry<String, int>? top(Map<String, int> m) {
      MapEntry<String, int>? best;
      for (final e in m.entries) {
        if (best == null || e.value > best.value) best = e;
      }
      return best;
    }

    final ts = top(scorers), ta = top(assists);
    return HistorySummary(
      games: matches.length,
      goals: goals,
      redWins: redWins,
      whiteWins: whiteWins,
      draws: draws,
      topScorer: ts?.key,
      topScorerGoals: ts?.value ?? 0,
      topAssister: ta?.key,
      topAssists: ta?.value ?? 0,
    );
  }
}
