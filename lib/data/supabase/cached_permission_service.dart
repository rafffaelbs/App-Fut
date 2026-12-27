import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/services/permission_service.dart';
import '../../services/offline_cooldown.dart';
import 'supabase_config.dart';

/// Guarda no aparelho o último resultado de "sou admin?" (por usuário e grupo).
///
/// Serve **só para a tela**: sem internet, quem é admin continua vendo as
/// configurações do grupo. Não dá poder nenhum: quem manda de verdade é o
/// servidor (RLS do Supabase rejeita qualquer gravação de quem não é admin).
///
/// - Com internet: pergunta ao servidor e grava a resposta (true OU false).
/// - Sem internet e com resposta guardada: usa a guardada.
/// - Sem internet e sem resposta guardada: false (seguro).
/// - [requireAdmin] continua exigindo o servidor: ações que exigem admin
///   (apagar, editar membros etc.) não funcionam offline.
class CachedPermissionService implements PermissionService {
  /// Prefixo da chave nova no SharedPreferences. Não mexe em nenhuma chave antiga.
  static const String keyPrefix = 'admin_cache_v1';
  static const Duration _netTimeout = Duration(seconds: 8);

  final PermissionService _inner;
  final String? Function() _currentUserId;

  CachedPermissionService(
    this._inner, {
    String? Function()? currentUserId,
  }) : _currentUserId = currentUserId ?? (() => SupabaseConfig.currentUserId);

  static String keyFor(String userId, String groupId) =>
      '$keyPrefix:$userId:$groupId';

  @override
  Future<bool> isAdmin(String groupId) async {
    final userId = _currentUserId();
    if (userId == null) return _inner.isAdmin(groupId);

    if (OfflineCooldown.isOffline) {
      final cached = await _read(userId, groupId);
      if (cached != null) return cached;
      return false;
    }

    try {
      final result = await _inner.isAdmin(groupId).timeout(_netTimeout);
      OfflineCooldown.markOnline();
      await _save(userId, groupId, result);
      return result;
    } catch (e) {
      OfflineCooldown.recordError(e);
      // Sem internet (ou erro do servidor): usa o último valor conhecido.
      final cached = await _read(userId, groupId);
      if (cached != null) return cached;
      rethrow;
    }
  }

  @override
  Future<void> requireAdmin(String groupId, [String? message]) =>
      _inner.requireAdmin(groupId, message);

  Future<void> _save(String userId, String groupId, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(keyFor(userId, groupId), value);
    } catch (_) {
      // Guardar é um bônus: nunca atrapalha a checagem.
    }
  }

  Future<bool?> _read(String userId, String groupId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(keyFor(userId, groupId));
    } catch (_) {
      return null;
    }
  }
}
