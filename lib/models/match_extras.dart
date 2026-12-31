import 'dart:convert';

import '../services/troca_store.dart';

/// Dados extras de uma partida finalizada (`matches.extras`).
///
/// Formato v1:
/// `{"v":1,"subs":[{"out":id,"in":id,"team":"red|white","gk":bool,"min":"mm:ss"}],"coringas":[ids]}`
class MatchExtras {
  static const int currentVersion = 1;

  final List<TrocaRecord> subs;
  final Set<String> coringaIds;

  const MatchExtras({
    this.subs = const [],
    this.coringaIds = const {},
  });

  bool get isEmpty => subs.isEmpty && coringaIds.isEmpty;
  bool get isNotEmpty => !isEmpty;

  /// Monta o mapa pronto para `matches.extras`, ou `null` se não houver
  /// nenhuma troca nem coringa (evita enviar a chave desnecessariamente).
  static Map<String, dynamic>? buildMap({
    List<TrocaRecord> subs = const [],
    Iterable<String> coringaIds = const [],
  }) {
    final cleanCoringas = coringaIds
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toSet()
        .toList();
    if (subs.isEmpty && cleanCoringas.isEmpty) return null;
    return <String, dynamic>{
      'v': currentVersion,
      'subs': TrocaStore.toCloudList(subs),
      'coringas': cleanCoringas,
    };
  }

  /// Decodifica `matches.extras` a partir de um `Map` (jsonb do Supabase) ou
  /// `String` JSON (TEXT no SQLite/drift). Nunca lança em entrada inválida.
  static MatchExtras fromDynamic(dynamic raw) {
    final map = decodeJsonMap(raw);
    if (map == null) return const MatchExtras();
    final parsedSubs = TrocaStore.parseList(map['subs']);
    final rawCoringas = map['coringas'];
    final parsedCoringas = <String>{};
    if (rawCoringas is List) {
      for (final item in rawCoringas) {
        final id = item?.toString().trim() ?? '';
        if (id.isNotEmpty) parsedCoringas.add(id);
      }
    }
    return MatchExtras(subs: parsedSubs, coringaIds: parsedCoringas);
  }

  static Map<String, dynamic>? decodeJsonMap(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }
    if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          return Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    return null;
  }

  Map<String, dynamic>? toJson() => buildMap(subs: subs, coringaIds: coringaIds);

  String? toJsonString() {
    final map = toJson();
    return map == null ? null : jsonEncode(map);
  }
}

/// Estado extra de uma pelada em andamento (`sessions.live_extras`).
///
/// Formato v1:
/// `{"v":1,"coringa_enabled":bool,"max_per_team":n,"coringas":[],"resting":[],"pending":[],"gk_red":id,"gk_white":id}`
class LiveSessionExtras {
  static const int currentVersion = 1;

  final bool coringaEnabled;
  final int maxPerTeam;
  final List<String> coringas;
  final List<String> resting;
  final List<String> pending;
  final String? gkRed;
  final String? gkWhite;

  const LiveSessionExtras({
    this.coringaEnabled = false,
    this.maxPerTeam = 1,
    this.coringas = const [],
    this.resting = const [],
    this.pending = const [],
    this.gkRed,
    this.gkWhite,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'v': currentVersion,
        'coringa_enabled': coringaEnabled,
        'max_per_team': maxPerTeam < 1 ? 1 : maxPerTeam,
        'coringas': coringas,
        'resting': resting,
        'pending': pending,
        'gk_red': gkRed,
        'gk_white': gkWhite,
      };

  static LiveSessionExtras? fromDynamic(dynamic raw) {
    final map = MatchExtras.decodeJsonMap(raw);
    if (map == null) return null;

    List<String> parseIdList(dynamic value) {
      if (value is! List) return const [];
      return value
          .map((e) => e?.toString().trim() ?? '')
          .where((e) => e.isNotEmpty)
          .toSet()
          .toList();
    }

    String? parseOptionalId(dynamic value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    final rawMax = map['max_per_team'];
    final parsedMax = rawMax is num
        ? rawMax.toInt()
        : int.tryParse(rawMax?.toString() ?? '') ?? 1;

    return LiveSessionExtras(
      coringaEnabled: map['coringa_enabled'] == true,
      maxPerTeam: parsedMax < 1 ? 1 : parsedMax,
      coringas: parseIdList(map['coringas']),
      resting: parseIdList(map['resting']),
      pending: parseIdList(map['pending']),
      gkRed: parseOptionalId(map['gk_red']),
      gkWhite: parseOptionalId(map['gk_white']),
    );
  }
}
