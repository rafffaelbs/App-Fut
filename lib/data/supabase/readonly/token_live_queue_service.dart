import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/services/live_queue_service.dart';

/// Implementação web (somente leitura por token) de [LiveQueueService].
///
/// Chama apenas a RPC `get_group_live(p_token)` (poucos KB), sem baixar o
/// snapshot completo de novo.
class TokenLiveQueueService implements LiveQueueService {
  final SupabaseClient? client;
  final String token;
  final Future<Map<String, dynamic>?> Function(String token)? rpcCaller;

  static const Duration _timeout = Duration(seconds: 10);

  const TokenLiveQueueService({
    this.client,
    required this.token,
    this.rpcCaller,
  });

  @override
  Future<LiveQueueSnapshot?> fetchLiveQueue(String groupId) async {
    Map<dynamic, dynamic>? rawResponse;
    if (rpcCaller != null) {
      rawResponse = await rpcCaller!(token);
    } else {
      final c = client;
      if (c == null) {
        throw StateError('SupabaseClient não fornecido para TokenLiveQueueService.');
      }
      final resp = await c
          .rpc('get_group_live', params: {'p_token': token})
          .timeout(_timeout);
      if (resp is Map) {
        rawResponse = resp;
      }
    }

    if (rawResponse == null) return null;
    return LiveQueueSnapshot.fromRpcResponse(
      Map<String, dynamic>.from(rawResponse),
    );
  }
}
