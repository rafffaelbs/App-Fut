import '../models/match_event_model.dart';
import '../models/match_lineup_model.dart';
import 'history_match_view.dart';

/// Estado editável de uma partida do histórico (escalação + lances + placar).
/// Tudo puro (sem Flutter) para poder ser testado. A tela só mostra e chama
/// estes métodos.

class EditablePlayer {
  final String id;
  final String name;
  final String? icon;
  final String team; // 'red' | 'white'
  final bool isGoalkeeper;

  const EditablePlayer({
    required this.id,
    required this.name,
    this.icon,
    required this.team,
    this.isGoalkeeper = false,
  });

  EditablePlayer copyWith({
    String? id,
    String? name,
    String? icon,
    String? team,
    bool? isGoalkeeper,
  }) =>
      EditablePlayer(
        id: id ?? this.id,
        name: name ?? this.name,
        icon: icon ?? this.icon,
        team: team ?? this.team,
        isGoalkeeper: isGoalkeeper ?? this.isGoalkeeper,
      );
}

class EditableEvent {
  final String type; // goal | own_goal | yellow_card | red_card
  final String playerId;
  final String? assistId;
  final String minute; // MM:SS

  /// Time usado só se o jogador não estiver na escalação (dados antigos).
  final String fallbackTeam;

  const EditableEvent({
    required this.type,
    required this.playerId,
    this.assistId,
    this.minute = '00:00',
    this.fallbackTeam = 'red',
  });

  bool get isGoalType => type == 'goal';

  EditableEvent copyWith({
    String? type,
    String? playerId,
    String? assistId,
    bool clearAssist = false,
    String? minute,
    String? fallbackTeam,
  }) =>
      EditableEvent(
        type: type ?? this.type,
        playerId: playerId ?? this.playerId,
        assistId: clearAssist ? null : (assistId ?? this.assistId),
        minute: minute ?? this.minute,
        fallbackTeam: fallbackTeam ?? this.fallbackTeam,
      );

  int get sortSeconds {
    final m = RegExp(r'^(\d+):(\d{1,2})').firstMatch(minute);
    if (m == null) return 1 << 30;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }
}

class MatchEditState {
  final List<EditablePlayer> players;
  final List<EditableEvent> events;
  final int originalRed;
  final int originalWhite;

  /// true = o placar é digitado à mão; false = soma dos lances.
  bool manualScore;
  int manualRed;
  int manualWhite;

  late final String _initialSignature;
  late final String _initialLineupSignature;

  MatchEditState({
    required List<EditablePlayer> players,
    required List<EditableEvent> events,
    required this.originalRed,
    required this.originalWhite,
    bool? manualScore,
  })  : players = List.of(players),
        events = List.of(events),
        manualScore = false,
        manualRed = originalRed,
        manualWhite = originalWhite {
    // Se o placar salvo não bate com os lances, preserva o placar salvo
    // (modo manual) em vez de mudá-lo sem o admin perceber.
    final d = derivedScore;
    this.manualScore =
        manualScore ?? (d.red != originalRed || d.white != originalWhite);
    _initialSignature = signature;
    _initialLineupSignature = lineupSignature;
  }

  factory MatchEditState.fromHistory(HistoryMatch m) {
    EditablePlayer toEditable(HistoryPlayer p, String team) => EditablePlayer(
          id: p.id,
          name: p.name,
          icon: p.icon,
          team: team,
          isGoalkeeper: p.isGoalkeeper,
        );
    return MatchEditState(
      players: [
        for (final p in m.red) toEditable(p, 'red'),
        for (final p in m.white) toEditable(p, 'white'),
      ],
      events: [
        for (final e in m.events)
          EditableEvent(
            type: e.type,
            playerId: e.playerId,
            assistId: e.assistId,
            minute: e.minute.isEmpty ? '00:00' : e.minute,
            fallbackTeam: e.team,
          ),
      ],
      originalRed: m.scoreRed,
      originalWhite: m.scoreWhite,
    );
  }

  // ───────────── leitura ─────────────

  List<EditablePlayer> team(String t) =>
      players.where((p) => p.team == t).toList();

  EditablePlayer? byId(String id) {
    for (final p in players) {
      if (p.id == id) return p;
    }
    return null;
  }

  String teamOfEvent(EditableEvent e) =>
      byId(e.playerId)?.team ?? e.fallbackTeam;

  /// Quantos lances (como autor ou assistente) o jogador tem.
  int eventCountOf(String playerId) => events
      .where((e) => e.playerId == playerId || e.assistId == playerId)
      .length;

  ({int red, int white}) get derivedScore {
    int r = 0, w = 0;
    for (final e in events) {
      final t = teamOfEvent(e);
      if (e.type == 'goal') {
        t == 'red' ? r++ : w++;
      } else if (e.type == 'own_goal') {
        t == 'red' ? w++ : r++;
      }
    }
    return (red: r, white: w);
  }

  int get scoreRed => manualScore ? manualRed : derivedScore.red;
  int get scoreWhite => manualScore ? manualWhite : derivedScore.white;

  String get lineupSignature => ([
        for (final p in players)
          '${p.id}|${p.team}|${p.isGoalkeeper ? 1 : 0}',
      ]..sort())
          .join(';');

  String get signature => [
        lineupSignature,
        [
          for (final e in events)
            '${e.type}|${e.playerId}|${e.assistId ?? ''}|${e.minute}',
        ].join(';'),
        '$manualScore|$scoreRed|$scoreWhite',
      ].join('#');

  bool get hasChanges => signature != _initialSignature;
  bool get lineupChanged => lineupSignature != _initialLineupSignature;

  // ───────────── escalação ─────────────

  void setGoalkeeper(String playerId, bool value) {
    final p = byId(playerId);
    if (p == null) return;
    for (int i = 0; i < players.length; i++) {
      final q = players[i];
      if (q.team != p.team) continue;
      if (q.id == playerId) {
        players[i] = q.copyWith(isGoalkeeper: value);
      } else if (value) {
        players[i] = q.copyWith(isGoalkeeper: false); // só 1 goleiro por time
      }
    }
  }

  void movePlayer(String playerId) {
    final i = players.indexWhere((p) => p.id == playerId);
    if (i < 0) return;
    final p = players[i];
    players[i] = p.copyWith(
      team: p.team == 'red' ? 'white' : 'red',
      isGoalkeeper: false,
    );
  }

  void addPlayer(EditablePlayer p) {
    if (byId(p.id) != null) return;
    players.add(p);
  }

  /// Remove o jogador. Se [removeEvents], apaga os lances dele (como autor) e
  /// tira a assistência dele dos gols dos outros.
  void removePlayer(String playerId, {required bool removeEvents}) {
    players.removeWhere((p) => p.id == playerId);
    if (!removeEvents) return;
    events.removeWhere((e) => e.playerId == playerId);
    for (int i = 0; i < events.length; i++) {
      if (events[i].assistId == playerId) {
        events[i] = events[i].copyWith(clearAssist: true);
      }
    }
  }

  /// "O jogador que jogou foi outro": troca [oldId] por [replacement] no mesmo
  /// time e (se [migrateEvents]) passa os gols/assistências/cartões dele.
  /// Se [replacement] já está na escalação, não faz nada.
  void replacePlayer(
    String oldId,
    EditablePlayer replacement, {
    required bool migrateEvents,
  }) {
    final i = players.indexWhere((p) => p.id == oldId);
    if (i < 0 || (byId(replacement.id) != null && replacement.id != oldId)) {
      return;
    }
    final old = players[i];
    players[i] = replacement.copyWith(
      team: old.team,
      isGoalkeeper: old.isGoalkeeper,
    );
    if (migrateEvents) {
      for (int k = 0; k < events.length; k++) {
        final e = events[k];
        events[k] = e.copyWith(
          playerId: e.playerId == oldId ? replacement.id : null,
          assistId: e.assistId == oldId ? replacement.id : null,
        );
      }
    }
  }

  // ───────────── lances ─────────────

  void upsertEvent(EditableEvent e, {int? index}) {
    final fixed = e.copyWith(fallbackTeam: teamOfEvent(e));
    if (index == null || index < 0 || index >= events.length) {
      events.add(fixed);
    } else {
      events[index] = fixed;
    }
  }

  void removeEventAt(int index) {
    if (index >= 0 && index < events.length) events.removeAt(index);
  }

  /// Lances em ordem de tempo (estável), com o índice original.
  List<(int, EditableEvent)> get eventsByTime {
    final l = [for (int i = 0; i < events.length; i++) (i, events[i])];
    l.sort((a, b) {
      final c = a.$2.sortSeconds.compareTo(b.$2.sortSeconds);
      return c != 0 ? c : a.$1.compareTo(b.$1);
    });
    return l;
  }

  // ───────────── gravação ─────────────

  List<MatchLineupModel> lineupModels(String matchId) => [
        for (final p in players)
          MatchLineupModel(
            matchId: matchId,
            playerId: p.id,
            team: p.team,
            isGoalkeeper: p.isGoalkeeper,
          ),
      ];

  List<MatchEventModel> eventModels(String matchId) => [
        for (final item in eventsByTime)
          MatchEventModel(
            matchId: matchId,
            playerId: item.$2.playerId,
            assistPlayerId: item.$2.type == 'goal' &&
                    (item.$2.assistId?.isNotEmpty ?? false)
                ? item.$2.assistId
                : null,
            eventType: item.$2.type,
            team: teamOfEvent(item.$2),
            minute: item.$2.minute,
          ),
      ];
}
