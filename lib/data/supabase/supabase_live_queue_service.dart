import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/services/live_queue_service.dart';
import '../../models/match_extras.dart';
import 'supabase_config.dart';

/// Implementação Supabase (app pessoal) de [LiveQueueService].
///
/// Lê `session_arrivals` e `sessions.live_extras` da pelada do grupo com
/// chegada atualizada nas últimas 12 horas. Se a coluna `live_extras` ainda
/// não existir no banco, degrada graciosamente (mostra times e fila sem
/// marcas de coringa).
class SupabaseLiveQueueService implements LiveQueueService {
  final SupabaseClient _client;
  static const Duration _timeout = Duration(seconds: 10);

  SupabaseLiveQueueService({SupabaseClient? client})
      : _client = client ?? supabase;

  @override
  Future<LiveQueueSnapshot?> fetchLiveQueue(String groupId) async {
    if (groupId.isEmpty) return null;

    final cutoff =
        DateTime.now().toUtc().subtract(const Duration(hours: 12)).toIso8601String();

    // 1. Encontra a pelada do grupo com chegada mais recente nas últimas 12h.
    final latestResp = await _client
        .from('session_arrivals')
        .select('session_id, updated_at, sessions!inner(id, title, group_id)')
        .eq('sessions.group_id', groupId)
        .gt('updated_at', cutoff)
        .order('updated_at', ascending: false)
        .limit(1)
        .timeout(_timeout);

    final latestList = latestResp as List;
    if (latestList.isEmpty) return null;

    final latestRow = Map<String, dynamic>.from(latestList.first as Map);
    final sessionId = latestRow['session_id']?.toString() ?? '';
    if (sessionId.isEmpty) return null;

    final updatedAt = latestRow['updated_at'] != null
        ? DateTime.tryParse(latestRow['updated_at'].toString())
        : null;
    final sessionObj = latestRow['sessions'];
    final sessionTitle = (sessionObj is Map
            ? sessionObj['title']?.toString().trim()
            : null) ??
        'Pelada em andamento';

    // 2. Carrega todas as chegadas dessa pelada na ordem + nomes/ícones.
    final arrivalsResp = await _client
        .from('session_arrivals')
        .select(
          'player_id, arrival_order, desistiu, team, is_goalkeeper, players(name, icon)',
        )
        .eq('session_id', sessionId)
        .order('arrival_order', ascending: true)
        .timeout(_timeout);

    final arrivals = (arrivalsResp as List).whereType<Map>().map((raw) {
      final row = Map<String, dynamic>.from(raw);
      final playerObj = row['players'];
      final playerMap =
          playerObj is Map ? Map<String, dynamic>.from(playerObj) : null;
      return LiveQueuePlayer.fromMap({
        'player_id': row['player_id'],
        'name': playerMap?['name'],
        'icon': playerMap?['icon'],
        'arrival_order': row['arrival_order'],
        'desistiu': row['desistiu'],
        'team': row['team'],
        'is_goalkeeper': row['is_goalkeeper'],
      });
    }).toList();

    // 3. Lê live_extras em consulta separada (se a coluna não existir, ignora).
    LiveSessionExtras? liveExtras;
    try {
      final extrasResp = await _client
          .from('sessions')
          .select('live_extras')
          .eq('id', sessionId)
          .maybeSingle()
          .timeout(_timeout);
      if (extrasResp != null) {
        liveExtras = LiveSessionExtras.fromDynamic(extrasResp['live_extras']);
      }
    } catch (_) {
      liveExtras = null;
    }

    return LiveQueueSnapshot.fromRaw(
      sessionId: sessionId,
      sessionTitle: sessionTitle,
      updatedAt: updatedAt,
      arrivals: arrivals,
      liveExtras: liveExtras,
    );
  }
}
