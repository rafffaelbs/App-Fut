import 'package:flutter/foundation.dart';

import '../../domain/repositories/matches_repository.dart';
import '../../domain/services/match_outbox.dart';

/// Implementação local de [MatchOutbox] para o app público offline.
///
/// Como o armazenamento já é o SQLite local, [enqueue] grava a partida
/// diretamente via [MatchesRepository.savePendingMatch] (em transação),
/// sem fila em `SharedPreferences` e sem pendências de rede.
class LocalMatchOutbox implements MatchOutbox {
  final MatchesRepository _matchesRepository;

  final ValueNotifier<int> _pending = ValueNotifier<int>(0);
  final ValueNotifier<int> _failed = ValueNotifier<int>(0);
  final ValueNotifier<String?> _lastError = ValueNotifier<String?>(null);

  LocalMatchOutbox({required MatchesRepository matchesRepository})
      : _matchesRepository = matchesRepository;

  @override
  ValueListenable<int> get pending => _pending;

  @override
  ValueListenable<int> get failed => _failed;

  @override
  ValueListenable<String?> get lastError => _lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) async {
    final matchId = job['match_id']?.toString() ?? '';
    final match = Map<String, dynamic>.from(job['match'] as Map);
    final lineups = (job['lineups'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    final events = (job['events'] as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    await _matchesRepository.savePendingMatch(
      matchId: matchId,
      match: match,
      lineups: lineups,
      events: events,
    );
  }

  @override
  Future<void> flush() async {}

  @override
  Future<void> refreshCounts() async {}

  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => const [];

  @override
  Future<void> retryFailed(String matchId) async {}

  @override
  Future<void> discardFailed(String matchId) async {}

  @override
  Future<void> removeByMatchId(String matchId) async {}
}
