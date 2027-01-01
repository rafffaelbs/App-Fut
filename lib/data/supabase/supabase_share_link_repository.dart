import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/action_logs_repository.dart';
import '../../domain/repositories/share_link_repository.dart';
import 'supabase_config.dart';

/// Assinatura interna usada para chamar RPCs (facilita testes unitários sem rede).
typedef ShareLinkRpcCaller = Future<dynamic> Function(
  String fnName, {
  Map<String, dynamic>? params,
});

/// Implementação Supabase do [ShareLinkRepository].
///
/// Usa exclusivamente as RPCs `get_group_share_token`,
/// `rotate_group_share_token` e `revoke_group_share_token`, todas com o
/// parâmetro `p_group_id`. Nunca registra o token em logs.
class SupabaseShareLinkRepository implements ShareLinkRepository {
  SupabaseShareLinkRepository({
    SupabaseClient? client,
    ShareLinkRpcCaller? rpcCaller,
    ActionLogsRepository? logsRepo,
  })  : _client = client,
        _rpcCaller = rpcCaller,
        _logs = logsRepo;

  final SupabaseClient? _client;
  final ShareLinkRpcCaller? _rpcCaller;
  final ActionLogsRepository? _logs;

  Future<dynamic> _callRpc(String fnName, String groupId) async {
    final params = <String, dynamic>{'p_group_id': groupId};
    final caller = _rpcCaller;
    try {
      if (caller != null) {
        return await caller(fnName, params: params);
      }
      final client = _client ?? SupabaseConfig.client;
      return await client.rpc(fnName, params: params);
    } on ShareLinkAccessDenied {
      rethrow;
    } catch (e) {
      if (_isAccessDeniedError(e)) {
        throw const ShareLinkAccessDenied();
      }
      rethrow;
    }
  }

  bool _isAccessDeniedError(Object error) {
    final text = error is PostgrestException
        ? '${error.message} ${error.details ?? ''} ${error.hint ?? ''}'
        : error.toString();
    return text.toLowerCase().contains('acesso negado');
  }

  @override
  Future<String?> getToken(String groupId) async {
    final result = await _callRpc('get_group_share_token', groupId);
    if (result == null) return null;
    final token = result.toString().trim();
    return token.isEmpty ? null : token;
  }

  @override
  Future<String> rotate(String groupId) async {
    final result = await _callRpc('rotate_group_share_token', groupId);
    final token = result?.toString().trim() ?? '';
    if (token.isEmpty) {
      throw Exception('Não foi possível gerar um novo link do site.');
    }
    await _logs?.log(
      groupId: groupId,
      action: ActionLogsRepository.actionShareLinkRotate,
    );
    return token;
  }

  @override
  Future<void> revoke(String groupId) async {
    await _callRpc('revoke_group_share_token', groupId);
    await _logs?.log(
      groupId: groupId,
      action: ActionLogsRepository.actionShareLinkRevoke,
    );
  }
}
