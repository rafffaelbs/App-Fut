import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/history_match_view.dart';

/// Registro local de uma troca/substituição durante uma partida.
///
/// Toda leitura e gravação local passa por [TrocaStore].
/// O formato JSON curto ([toCloudJson]) segue o contrato da Onda 2:
/// `{"out": id, "in": id, "team": "red|white", "gk": bool, "min": "mm:ss"}`.
class TrocaRecord {
  final String outId;
  final String outName;
  final String inId;
  final String inName;

  /// `'red'` ou `'white'`.
  final String team;
  final bool isGoalkeeper;

  /// Minuto no formato `"mm:ss"` (ou vazio).
  final String minute;

  const TrocaRecord({
    required this.outId,
    required this.outName,
    required this.inId,
    required this.inName,
    required this.team,
    this.isGoalkeeper = false,
    this.minute = '',
  });

  /// Segundos para ordenação cronológica na timeline (sem minuto vai para o fim).
  int get sortSeconds {
    final m = RegExp(r'^(\d+):(\d{1,2})').firstMatch(minute);
    if (m == null) return 1 << 30;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }

  /// Formato completo para persistência local (inclui nomes como fallback).
  Map<String, dynamic> toJson() => {
        'out': outId,
        if (outName.isNotEmpty) 'out_name': outName,
        'in': inId,
        if (inName.isNotEmpty) 'in_name': inName,
        'team': team == 'white' ? 'white' : 'red',
        'gk': isGoalkeeper,
        'min': minute,
      };

  /// Formato enxuto para `matches.extras['subs']` (Onda 2).
  Map<String, dynamic> toCloudJson() => {
        'out': outId,
        'in': inId,
        'team': team == 'white' ? 'white' : 'red',
        'gk': isGoalkeeper,
        'min': minute,
      };

  factory TrocaRecord.fromJson(Map<String, dynamic> map) {
    final rawTeam = (map['team']?.toString() ?? '').toLowerCase();
    final normalizedTeam =
        (rawTeam == 'white' || rawTeam.contains('branco')) ? 'white' : 'red';
    return TrocaRecord(
      outId: map['out']?.toString() ?? '',
      outName: map['out_name']?.toString() ?? '',
      inId: map['in']?.toString() ?? '',
      inName: map['in_name']?.toString() ?? '',
      team: normalizedTeam,
      isGoalkeeper: map['gk'] == true,
      minute: map['min']?.toString() ?? '',
    );
  }

  String resolvedOutName(Map<String, String> namesById) {
    final mapped = namesById[outId]?.trim();
    if (mapped != null && mapped.isNotEmpty) return mapped;
    if (outName.trim().isNotEmpty) return outName.trim();
    return 'Jogador';
  }

  String resolvedInName(Map<String, String> namesById) {
    final mapped = namesById[inId]?.trim();
    if (mapped != null && mapped.isNotEmpty) return mapped;
    if (inName.trim().isNotEmpty) return inName.trim();
    return 'Jogador';
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrocaRecord &&
          outId == other.outId &&
          outName == other.outName &&
          inId == other.inId &&
          inName == other.inName &&
          team == other.team &&
          isGoalkeeper == other.isGoalkeeper &&
          minute == other.minute;

  @override
  int get hashCode =>
      Object.hash(outId, outName, inId, inName, team, isGoalkeeper, minute);
}

/// Ponto único de leitura e gravação local das trocas de partida.
///
/// Usa apenas chaves locais NOVAS em [SharedPreferences]:
/// - `trocas_current_<sessionId>`: trocas da partida em andamento
///   (sobrevive fechar e abrir o app).
/// - `trocas_match_<matchId>`: trocas de uma partida finalizada, indexadas
///   por `matchId` (consumidas pelo histórico e preparadas para a Onda 2).
class TrocaStore {
  TrocaStore._();

  static const String currentKeyPrefix = 'trocas_current_';
  static const String byMatchKeyPrefix = 'trocas_match_';

  static String currentKey(String sessionId) => '$currentKeyPrefix$sessionId';
  static String matchKey(String matchId) => '$byMatchKeyPrefix$matchId';

  static List<TrocaRecord> _decodeList(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      return parseList(decoded);
    } catch (_) {
      return const [];
    }
  }

  /// Converte uma lista decodificada (local ou de `matches.extras['subs']`)
  /// em [TrocaRecord]s válidos.
  static List<TrocaRecord> parseList(dynamic decoded) {
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((e) => TrocaRecord.fromJson(Map<String, dynamic>.from(e)))
        .where((r) => r.outId.isNotEmpty && r.inId.isNotEmpty)
        .toList();
  }

  /// Converte registros para o formato enxuto de `matches.extras['subs']`.
  static List<Map<String, dynamic>> toCloudList(List<TrocaRecord> records) =>
      records.map((r) => r.toCloudJson()).toList();

  static List<TrocaRecord> readCurrent(
    SharedPreferences prefs,
    String sessionId,
  ) {
    return _decodeList(prefs.getString(currentKey(sessionId)));
  }

  static Future<void> saveCurrent(
    String sessionId,
    List<TrocaRecord> records,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (records.isEmpty) {
      await prefs.remove(currentKey(sessionId));
      return;
    }
    await prefs.setString(
      currentKey(sessionId),
      jsonEncode(records.map((r) => r.toJson()).toList()),
    );
  }

  static Future<void> clearCurrent(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(currentKey(sessionId));
  }

  static List<TrocaRecord> readByMatch(
    SharedPreferences prefs,
    String matchId,
  ) {
    if (matchId.isEmpty) return const [];
    return _decodeList(prefs.getString(matchKey(matchId)));
  }

  static Future<void> saveForMatch(
    String matchId,
    List<TrocaRecord> records,
  ) async {
    if (matchId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (records.isEmpty) {
      await prefs.remove(matchKey(matchId));
      return;
    }
    await prefs.setString(
      matchKey(matchId),
      jsonEncode(records.map((r) => r.toJson()).toList()),
    );
  }

  static Future<void> deleteForMatch(String matchId) async {
    if (matchId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(matchKey(matchId));
  }

  static Map<String, List<TrocaRecord>> readAllForMatches(
    SharedPreferences prefs,
    Iterable<String> matchIds,
  ) {
    final result = <String, List<TrocaRecord>>{};
    for (final id in matchIds) {
      final list = readByMatch(prefs, id);
      if (list.isNotEmpty) {
        result[id] = list;
      }
    }
    return result;
  }
}

/// Linha de exibição da escalação no histórico.
///
/// Sem troca: [chain] tem 1 jogador (`[A]`).
/// Com troca: [chain] tem 2 ou mais jogadores (`[A, B]` ou `[A, B, C]`),
/// onde o primeiro começou e o último terminou.
class HistoryLineupRow {
  final List<HistoryPlayer> chain;
  final bool isGoalkeeper;

  const HistoryLineupRow({
    required this.chain,
    required this.isGoalkeeper,
  });

  HistoryPlayer get starter => chain.first;
  HistoryPlayer get finisher => chain.last;
  bool get hasSubstitution => chain.length > 1;
}

/// Monta as linhas de exibição da escalação de um time no histórico, juntando
/// trocas em uma linha só (`A → B` ou `A → B → C`).
///
/// Regras:
/// - Sem trocas registradas: devolve exatamente a escalação original.
/// - Troca de linha (`!isGoalkeeper`): só junta se ambos `outId` e `inId`
///   ainda estiverem em [lineup] (se após edição da partida alguém saiu da
///   escalação ou mudou de time, não junta).
/// - Troca de goleiro (`isGoalkeeper`): vale mesmo quando quem entrou não
///   está na escalação gravada ("Trocar goleiro" não altera estatísticas);
///   só exige que quem saiu esteja em [lineup] (ou seja o fim de uma cadeia
///   de goleiro já iniciada em [lineup]) e que quem entrou não tenha sido
///   movido para [otherTeamLineup].
/// - É só exibição: não altera estatísticas, placar nem edição de partida.
List<HistoryLineupRow> buildHistoryLineupRows({
  required String team,
  required List<HistoryPlayer> lineup,
  required List<HistoryPlayer> otherTeamLineup,
  required List<TrocaRecord> substitutions,
  HistoryPlayer? Function(String playerId, String fallbackName)? resolvePlayer,
}) {
  final teamSubs = substitutions.where((s) => s.team == team).toList();
  if (teamSubs.isEmpty) {
    return [
      for (final p in lineup)
        HistoryLineupRow(chain: [p], isGoalkeeper: p.isGoalkeeper),
    ];
  }

  final byId = <String, HistoryPlayer>{
    for (final p in lineup) p.id: p,
  };
  final otherIds = <String>{
    for (final p in otherTeamLineup) p.id,
  };

  HistoryPlayer buildIncomingPlayer(TrocaRecord sub) {
    final existing = byId[sub.inId];
    if (existing != null) return existing;
    final resolved = resolvePlayer?.call(sub.inId, sub.inName);
    if (resolved != null) {
      return HistoryPlayer(
        id: resolved.id,
        name: resolved.name,
        icon: resolved.icon,
        isGoalkeeper: sub.isGoalkeeper || resolved.isGoalkeeper,
      );
    }
    return HistoryPlayer(
      id: sub.inId,
      name: sub.inName.trim().isNotEmpty ? sub.inName.trim() : 'Jogador',
      isGoalkeeper: sub.isGoalkeeper,
    );
  }

  // Cadeias construídas em ordem cronológica das trocas.
  // Cada cadeia é uma lista de HistoryPlayer + flag se é de goleiro.
  final chains = <({List<HistoryPlayer> players, bool isGk})>[];
  final consumedIds = <String>{};

  int findChainEndingWith(String playerId) {
    for (int i = 0; i < chains.length; i++) {
      if (chains[i].players.last.id == playerId) return i;
    }
    return -1;
  }

  for (final sub in teamSubs) {
    if (sub.outId == sub.inId) continue;
    final existingChainIdx = findChainEndingWith(sub.outId);

    if (sub.isGoalkeeper) {
      // Quem saiu precisa estar na escalação deste time OU ser o fim de uma
      // cadeia já validada (ex.: A -> B -> C onde B não estava gravado).
      final outValid =
          existingChainIdx != -1 || byId.containsKey(sub.outId);
      // Quem entrou não pode ter sido movido para o outro time na edição.
      final inValid = !otherIds.contains(sub.inId);
      if (!outValid || !inValid) continue;

      final inPlayer = buildIncomingPlayer(sub);
      if (existingChainIdx != -1) {
        final c = chains[existingChainIdx];
        final inAlreadyInThisChain = c.players.any((p) => p.id == sub.inId);
        if (inAlreadyInThisChain || !consumedIds.contains(sub.inId)) {
          c.players.add(inPlayer);
          chains[existingChainIdx] = (players: c.players, isGk: true);
          consumedIds.add(sub.inId);
        }
      } else {
        final outPlayer = byId[sub.outId]!;
        if (consumedIds.contains(sub.outId) || consumedIds.contains(sub.inId)) {
          continue;
        }
        chains.add((players: [outPlayer, inPlayer], isGk: true));
        consumedIds.add(sub.outId);
        consumedIds.add(sub.inId);
      }
    } else {
      // Troca de linha: ambos precisam estar na escalação gravada deste time.
      final outInLineup = byId.containsKey(sub.outId);
      final inInLineup = byId.containsKey(sub.inId);
      if (!outInLineup || !inInLineup) continue;

      final inPlayer = byId[sub.inId]!;
      if (existingChainIdx != -1) {
        final c = chains[existingChainIdx];
        final inAlreadyInThisChain = c.players.any((p) => p.id == sub.inId);
        if (inAlreadyInThisChain || !consumedIds.contains(sub.inId)) {
          c.players.add(inPlayer);
          chains[existingChainIdx] = (
            players: c.players,
            isGk: c.isGk || inPlayer.isGoalkeeper,
          );
          consumedIds.add(sub.inId);
        }
      } else {
        if (consumedIds.contains(sub.outId) || consumedIds.contains(sub.inId)) {
          continue;
        }
        final outPlayer = byId[sub.outId]!;
        chains.add((
          players: [outPlayer, inPlayer],
          isGk: outPlayer.isGoalkeeper || inPlayer.isGoalkeeper,
        ));
        consumedIds.add(sub.outId);
        consumedIds.add(sub.inId);
      }
    }
  }

  final rows = <HistoryLineupRow>[
    for (final c in chains)
      HistoryLineupRow(chain: c.players, isGoalkeeper: c.isGk),
    for (final p in lineup)
      if (!consumedIds.contains(p.id))
        HistoryLineupRow(chain: [p], isGoalkeeper: p.isGoalkeeper),
  ];

  // Mantém a mesma ordenação da escalação: goleiro primeiro, depois alfabética
  // pelo nome de quem começou.
  rows.sort((a, b) {
    if (a.isGoalkeeper != b.isGoalkeeper) return a.isGoalkeeper ? -1 : 1;
    return a.starter.name
        .toLowerCase()
        .compareTo(b.starter.name.toLowerCase());
  });

  return rows;
}
