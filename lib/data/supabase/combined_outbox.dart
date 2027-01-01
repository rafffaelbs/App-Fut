import 'package:flutter/foundation.dart';
import '../../domain/services/match_outbox.dart';
import 'supabase_match_outbox.dart';
import 'supabase_setup_outbox.dart';

/// Junta a fila de preparação (jogadores e peladas criados offline) com a
/// fila de partidas. É o que o resto do app enxerga como `outbox`.
///
/// Ordem do envio: 1º jogadores, 2º peladas, 3º partidas. As partidas só
/// sobem depois que não resta nada pendente na preparação (assim nunca dá
/// erro 23503 por referenciar pelada/jogador que ainda não existe no servidor).
/// Os números do selo (pending/failed) somam as duas filas.
class CombinedOutbox implements MatchOutbox, MatchOutboxDeletionGuard {
  CombinedOutbox({
    required SupabaseSetupOutbox setup,
    required MatchOutbox matches,
  }) : _setup = setup,
       _matches = matches {
    _setup.flushHook = flush;
    if (_matches is SupabaseMatchOutbox) {
      _matches.flushHook = flush;
    }
    for (final l in [
      _setup.pending,
      _setup.failed,
      _matches.pending,
      _matches.failed,
    ]) {
      l.addListener(_recount);
    }
    for (final l in [_setup.lastError, _matches.lastError]) {
      l.addListener(_recount);
    }
    _recount();
  }

  final SupabaseSetupOutbox _setup;
  final MatchOutbox _matches;

  final ValueNotifier<int> _pending = ValueNotifier<int>(0);
  final ValueNotifier<int> _failed = ValueNotifier<int>(0);
  final ValueNotifier<String?> _lastError = ValueNotifier<String?>(null);

  bool _flushing = false;
  bool _flushAgain = false;

  void _recount() {
    _pending.value = _setup.pending.value + _matches.pending.value;
    _failed.value = _setup.failed.value + _matches.failed.value;
    _lastError.value = _setup.lastError.value ?? _matches.lastError.value;
  }

  @override
  ValueListenable<int> get pending => _pending;

  @override
  ValueListenable<int> get failed => _failed;

  @override
  ValueListenable<String?> get lastError => _lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) => _matches.enqueue(job);

  @override
  Future<void> flush() async {
    if (_flushing) {
      _flushAgain = true;
      return;
    }
    _flushing = true;
    try {
      do {
        _flushAgain = false;
        await _setup.flush();
        // Partidas esperam a preparação terminar (jogadores e peladas antes).
        if (_setup.pending.value == 0) {
          await _matches.flush();
        }
      } while (_flushAgain);
    } finally {
      _flushing = false;
    }
  }

  @override
  Future<void> refreshCounts() async {
    await _setup.refreshCounts();
    await _matches.refreshCounts();
    _recount();
  }

  @override
  Future<List<Map<String, dynamic>>> failedJobs() async {
    final setup = await _setup.failedJobs();
    final matches = await _matches.failedJobs();
    return [...setup, ...matches];
  }

  @override
  Future<void> retryFailed(String id) async {
    if (await _setup.hasFailed(id)) {
      await _setup.retryFailed(id);
    } else {
      await _matches.retryFailed(id);
    }
  }

  @override
  Future<void> discardFailed(String id) async {
    if (await _setup.hasFailed(id)) {
      await _setup.discardFailed(id);
    } else {
      await _matches.discardFailed(id);
    }
  }

  @override
  Future<void> beginDeleteMatch(String matchId) async {
    final matches = _matches;
    if (matches is MatchOutboxDeletionGuard) {
      await (matches as MatchOutboxDeletionGuard).beginDeleteMatch(matchId);
    }
  }

  @override
  void cancelDeleteMatch(String matchId) {
    final matches = _matches;
    if (matches is MatchOutboxDeletionGuard) {
      (matches as MatchOutboxDeletionGuard).cancelDeleteMatch(matchId);
    }
  }

  @override
  Future<void> removeByMatchId(String matchId) =>
      _matches.removeByMatchId(matchId);
}
