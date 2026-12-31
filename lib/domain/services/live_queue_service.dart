import '../../models/match_extras.dart';

/// Jogador presente na visualização somente leitura "Fila de agora".
class LiveQueuePlayer {
  final String id;
  final String name;
  final String? icon;
  final int arrivalOrder;
  final bool desistiu;

  /// `'red'`, `'white'` ou `null` (na fila).
  final String? team;
  final bool isGoalkeeper;

  const LiveQueuePlayer({
    required this.id,
    required this.name,
    this.icon,
    this.arrivalOrder = 0,
    this.desistiu = false,
    this.team,
    this.isGoalkeeper = false,
  });

  factory LiveQueuePlayer.fromMap(Map<String, dynamic> map) {
    final rawTeam = map['team']?.toString().trim().toLowerCase();
    final normalizedTeam =
        (rawTeam == 'red' || rawTeam == 'white') ? rawTeam : null;
    final rawOrder = map['arrival_order'];
    final order = rawOrder is num
        ? rawOrder.toInt()
        : int.tryParse(rawOrder?.toString() ?? '') ?? 0;
    final id = map['player_id']?.toString() ?? map['id']?.toString() ?? '';
    final rawName = map['name']?.toString().trim() ?? '';
    return LiveQueuePlayer(
      id: id,
      name: rawName.isNotEmpty ? rawName : 'Jogador',
      icon: map['icon']?.toString(),
      arrivalOrder: order,
      desistiu: map['desistiu'] == true,
      team: normalizedTeam,
      isGoalkeeper: map['is_goalkeeper'] == true,
    );
  }
}

/// Estado calculado da tela "Fila de agora" (somente leitura).
class LiveQueueSnapshot {
  final String sessionId;
  final String sessionTitle;
  final DateTime? updatedAt;
  final bool coringaEnabled;
  final int maxPerTeam;
  final List<LiveQueuePlayer> teamRed;
  final List<LiveQueuePlayer> teamWhite;
  final LiveQueuePlayer? gkRed;
  final LiveQueuePlayer? gkWhite;
  final List<LiveQueuePlayer> normalQueue;
  final List<LiveQueuePlayer> coringaQueue;
  final List<LiveQueuePlayer> restingCoringas;
  final Set<String> coringaIds;

  const LiveQueueSnapshot({
    required this.sessionId,
    required this.sessionTitle,
    this.updatedAt,
    this.coringaEnabled = false,
    this.maxPerTeam = 1,
    this.teamRed = const [],
    this.teamWhite = const [],
    this.gkRed,
    this.gkWhite,
    this.normalQueue = const [],
    this.coringaQueue = const [],
    this.restingCoringas = const [],
    this.coringaIds = const {},
  });

  /// Calcula times, goleiros, fila normal, fila de coringas e descanso a partir
  /// das chegadas (`session_arrivals`) e de `live_extras` (opcional).
  ///
  /// Regra da fila: não desistiu, sem time e não é goleiro em campo.
  factory LiveQueueSnapshot.fromRaw({
    required String sessionId,
    required String sessionTitle,
    DateTime? updatedAt,
    required List<LiveQueuePlayer> arrivals,
    LiveSessionExtras? liveExtras,
  }) {
    final sorted = List<LiveQueuePlayer>.from(arrivals)
      ..sort((a, b) => a.arrivalOrder.compareTo(b.arrivalOrder));

    final byId = <String, LiveQueuePlayer>{
      for (final p in sorted)
        if (p.id.isNotEmpty) p.id: p,
    };

    final active = sorted.where((p) => !p.desistiu).toList();

    LiveQueuePlayer? gkRed;
    LiveQueuePlayer? gkWhite;

    if (liveExtras?.gkRed != null) {
      final candidate = byId[liveExtras!.gkRed];
      if (candidate != null && !candidate.desistiu) {
        gkRed = candidate;
      }
    }
    if (liveExtras?.gkWhite != null) {
      final candidate = byId[liveExtras!.gkWhite];
      if (candidate != null && !candidate.desistiu) {
        gkWhite = candidate;
      }
    }

    // Fallback para `is_goalkeeper` vindo de session_arrivals caso live_extras
    // não tenha sido salvo ainda (ex.: script não rodado ou versão antiga).
    gkRed ??= active
        .where((p) => p.isGoalkeeper && p.team == 'red')
        .cast<LiveQueuePlayer?>()
        .firstWhere((_) => true, orElse: () => null);
    gkWhite ??= active
        .where((p) => p.isGoalkeeper && p.team == 'white')
        .cast<LiveQueuePlayer?>()
        .firstWhere((_) => true, orElse: () => null);

    final gkIds = <String>{
      if (gkRed != null) gkRed.id,
      if (gkWhite != null) gkWhite.id,
    };

    final teamRed = active.where((p) => p.team == 'red').toList();
    final teamWhite = active.where((p) => p.team == 'white').toList();

    final coringaEnabled = liveExtras?.coringaEnabled == true;
    final coringaSet = coringaEnabled
        ? (liveExtras?.coringas.where(byId.containsKey).toSet() ?? const <String>{})
        : const <String>{};
    final restingSet = coringaEnabled
        ? (liveExtras?.resting.where(byId.containsKey).toSet() ?? const <String>{})
        : const <String>{};

    final normalQueue = <LiveQueuePlayer>[];
    final coringaQueue = <LiveQueuePlayer>[];
    final restingCoringas = <LiveQueuePlayer>[];

    for (final p in active) {
      // Fila = não desistiu, sem time e não é goleiro em campo.
      if (p.team != null) continue;
      if (gkIds.contains(p.id)) continue;

      if (coringaEnabled && coringaSet.contains(p.id)) {
        if (restingSet.contains(p.id)) {
          restingCoringas.add(p);
        } else {
          coringaQueue.add(p);
        }
      } else {
        normalQueue.add(p);
      }
    }

    return LiveQueueSnapshot(
      sessionId: sessionId,
      sessionTitle: sessionTitle,
      updatedAt: updatedAt,
      coringaEnabled: coringaEnabled,
      maxPerTeam: liveExtras?.maxPerTeam ?? 1,
      teamRed: teamRed,
      teamWhite: teamWhite,
      gkRed: gkRed,
      gkWhite: gkWhite,
      normalQueue: normalQueue,
      coringaQueue: coringaQueue,
      restingCoringas: restingCoringas,
      coringaIds: coringaSet,
    );
  }

  /// Converte a resposta JSON da RPC `get_group_live(p_token)` em
  /// [LiveQueueSnapshot], ou `null` quando `session` for nulo.
  static LiveQueueSnapshot? fromRpcResponse(Map<String, dynamic> response) {
    final rawSession = response['session'];
    if (rawSession == null || rawSession is! Map) return null;
    final session = Map<String, dynamic>.from(rawSession);
    final sessionId = session['id']?.toString() ?? '';
    if (sessionId.isEmpty) return null;

    final title = session['title']?.toString().trim() ?? 'Pelada em andamento';
    final updatedAt = response['updated_at'] != null
        ? DateTime.tryParse(response['updated_at'].toString())
        : null;
    final liveExtras = LiveSessionExtras.fromDynamic(session['live_extras']);
    final rawArrivals = response['arrivals'];
    final arrivals = rawArrivals is List
        ? rawArrivals
            .whereType<Map>()
            .map((e) => LiveQueuePlayer.fromMap(Map<String, dynamic>.from(e)))
            .toList()
        : const <LiveQueuePlayer>[];

    return LiveQueueSnapshot.fromRaw(
      sessionId: sessionId,
      sessionTitle: title,
      updatedAt: updatedAt,
      arrivals: arrivals,
      liveExtras: liveExtras,
    );
  }
}

/// Serviço somente leitura da tela "Fila de agora".
///
/// Presente no app pessoal (Supabase) e no site (`get_group_live`); `null` no
/// Peladex offline.
abstract class LiveQueueService {
  /// Retorna a pelada com chegada atualizada nas últimas 12 horas, ou `null`
  /// se não houver pelada ativa no momento.
  Future<LiveQueueSnapshot?> fetchLiveQueue(String groupId);
}
