import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'cached_permission_service.dart';
import 'supabase_config.dart';
import '../../domain/repositories/action_logs_repository.dart';
import '../../domain/services/setup_outbox_info.dart';

export '../../domain/services/setup_outbox_info.dart';

const _permanentSetupCodes = {'23503', '23502', '23514', '22P02', '42501'};

/// true só para erros que não adianta repetir (dado inválido ou sem permissão).
/// Falta de internet, timeout, 5xx e JWT expirado NÃO são permanentes.
bool isPermanentSetupError(Object error) {
  if (error is PostgrestException) {
    final code = error.code;
    return code != null && _permanentSetupCodes.contains(code);
  }
  return false;
}

/// Envia uma operação ao Supabase. Deve ser idempotente: repetir não duplica.
typedef SetupSender = Future<void> Function(Map<String, dynamic> job);

/// Fila ("outbox") de coisas CRIADAS sem internet: jogadores avulsos e peladas.
///
/// Chave própria (`pending_setup_v1`): não altera o formato de
/// `pending_matches_v1`. Os ids (UUID) são gerados no aparelho, então reenviar
/// não duplica: erro de chave duplicada (23505) conta como sucesso.
///
/// Ordem do envio: jogadores -> peladas. Depois disso a [CombinedOutbox]
/// libera as partidas (que dependem dos dois).
class SupabaseSetupOutbox {
  SupabaseSetupOutbox({
    SetupSender? sender,
    Future<bool> Function(String groupId)? isAdminCached,
    Duration sendTimeout = const Duration(seconds: 25),
    ActionLogsRepository? logsRepo,
  }) : _sender = sender ?? _defaultSender,
       _isAdminCached = isAdminCached ?? _defaultIsAdminCached,
       _sendTimeout = sendTimeout,
       _logs = logsRepo;

  static const prefsKey = 'pending_setup_v1';

  final SetupSender _sender;
  final Future<bool> Function(String groupId) _isAdminCached;
  final Duration _sendTimeout;
  final ActionLogsRepository? _logs;

  final ValueNotifier<int> pending = ValueNotifier<int>(0);
  final ValueNotifier<int> failed = ValueNotifier<int>(0);
  final ValueNotifier<String?> lastError = ValueNotifier<String?>(null);

  /// Quem deve ser chamado nas novas tentativas automáticas (a fila combinada
  /// coloca aqui o `flush` dela, para as partidas subirem logo depois).
  Future<void> Function()? flushHook;

  bool _flushing = false;
  Timer? _retryTimer;
  int _retryDelaySeconds = 5;

  @visibleForTesting
  Timer? get retryTimer => _retryTimer;

  static List<Map<String, dynamic>> _readFromPrefs(SharedPreferences prefs) {
    final raw = prefs.getString(prefsKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Lê tudo que está na fila (inclusive os com erro), sem rede. Os
  /// repositórios usam isso para não "sumir" com o que ainda não subiu.
  static Future<List<Map<String, dynamic>>> readAll() async {
    final prefs = await SharedPreferences.getInstance();
    return _readFromPrefs(prefs);
  }

  void _updateCounts(List<Map<String, dynamic>> jobs) {
    pending.value = jobs.where((j) => j['status'] != 'failed').length;
    failed.value = jobs.where((j) => j['status'] == 'failed').length;
  }

  Future<void> _write(
    SharedPreferences prefs,
    List<Map<String, dynamic>> jobs,
  ) async {
    await prefs.setString(prefsKey, jsonEncode(jobs));
    _updateCounts(jobs);
  }

  /// Guarda uma operação no aparelho. Só permite se o aparelho já soube, uma
  /// vez com internet, que este usuário é admin do grupo (o servidor continua
  /// sendo quem manda de verdade: sem permissão, o envio é recusado depois).
  Future<void> enqueue({
    required String kind,
    required String groupId,
    required Map<String, dynamic> payload,
  }) async {
    final isAdmin = await _isAdminCached(groupId);
    if (!isAdmin) {
      throw const SetupQueueException(
        'Sem internet. Para criar offline, o app precisa ter confirmado antes, '
        'com internet, que você é administrador deste grupo. '
        'Conecte-se e abra o grupo uma vez.',
      );
    }
    final prefs = await SharedPreferences.getInstance();
    final id = payload['id']?.toString() ?? '';
    final jobs = _readFromPrefs(prefs);
    // Mesmo id já na fila (ex.: segunda tentativa): não duplica.
    jobs.removeWhere((j) => j['op_id'] == '$kind:$id');
    jobs.add({
      'op_id': '$kind:$id',
      'kind': kind,
      'group_id': groupId,
      'payload': payload,
      'created_at': DateTime.now().toIso8601String(),
      'attempts': 0,
      'permanent_failures': 0,
    });
    await _write(prefs, jobs);
    _scheduleFlush(const Duration(seconds: 2));
  }

  /// Envia o que está pendente: jogadores primeiro, depois peladas.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      _updateCounts(_readFromPrefs(prefs));

      while (true) {
        final jobs = _readFromPrefs(prefs);
        final open = jobs.where((j) => j['status'] != 'failed').toList();
        if (open.isEmpty) break;
        // Jogadores antes de peladas (sort estável via índice).
        int rank(Map<String, dynamic> j) =>
            j['kind'] == setupKindCreatePlayer ? 0 : 1;
        final ordered = [...open]..sort((a, b) => rank(a).compareTo(rank(b)));
        final job = ordered.first;
        final opId = job['op_id'].toString();
        final attempts = (job['attempts'] as num?)?.toInt() ?? 0;
        final permanentFailures =
            (job['permanent_failures'] as num?)?.toInt() ?? 0;

        try {
          await _sender(job).timeout(_sendTimeout);
          final fresh = _readFromPrefs(prefs)
            ..removeWhere((j) => j['op_id'].toString() == opId);
          await _write(prefs, fresh);
          await _logOfflineJob(job);
          lastError.value = null;
          _retryDelaySeconds = 5;
        } catch (e) {
          debugPrint('SupabaseSetupOutbox: falha ao enviar $opId: $e');
          final fresh = _readFromPrefs(prefs);
          final target = fresh.where((j) => j['op_id'].toString() == opId);
          if (isPermanentSetupError(e)) {
            final n = permanentFailures + 1;
            for (final j in target) {
              j['permanent_failures'] = n;
              j['attempts'] = attempts + 1;
              if (n >= 2) {
                j['status'] = 'failed';
                if (e is PostgrestException) {
                  if (e.code != null) j['error_code'] = e.code;
                  j['error_message'] = e.message;
                } else {
                  j['error_message'] = e.toString();
                }
                j['failed_at'] = DateTime.now().toIso8601String();
              }
            }
            await _write(prefs, fresh);
            lastError.value = formatSetupErrorMessage(
              e is PostgrestException ? e.code : null,
              e.toString(),
              kind: job['kind']?.toString(),
            );
            if (n >= 2) continue; // segue para o próximo item
            _scheduleRetry();
            break;
          } else {
            for (final j in target) {
              j['permanent_failures'] = 0;
              j['attempts'] = attempts + 1;
            }
            await _write(prefs, fresh);
            lastError.value = e.toString();
            _scheduleRetry();
            break;
          }
        }
      }
    } finally {
      _flushing = false;
    }
  }

  Future<void> _logOfflineJob(Map<String, dynamic> job) async {
    final logs = _logs;
    if (logs == null) return;
    final groupId = job['group_id']?.toString() ?? '';
    if (groupId.isEmpty) return;
    final payload = job['payload'] is Map
        ? Map<String, dynamic>.from(job['payload'] as Map)
        : const <String, dynamic>{};
    final kind = job['kind']?.toString();
    if (kind == setupKindCreatePlayer) {
      await logs.log(
        groupId: groupId,
        action: ActionLogsRepository.actionPlayerCreate,
        targetPlayerId: payload['id']?.toString(),
        details: {
          if (payload['name'] != null) 'name': payload['name'],
          'offline': true,
        },
      );
    } else if (kind == setupKindCreateSession) {
      final rawDate = payload['session_date'] ?? payload['date'];
      await logs.log(
        groupId: groupId,
        action: ActionLogsRepository.actionSessionCreate,
        details: {
          if (payload['id'] != null) 'session_id': payload['id'],
          if (payload['title'] != null) 'title': payload['title'],
          if (rawDate != null) 'date': rawDate.toString().split('T').first,
          'offline': true,
        },
      );
    }
  }

  Future<void> refreshCounts() async {
    final prefs = await SharedPreferences.getInstance();
    _updateCounts(_readFromPrefs(prefs));
  }

  Future<List<Map<String, dynamic>>> failedJobs() async {
    final prefs = await SharedPreferences.getInstance();
    final jobs = _readFromPrefs(prefs);
    _updateCounts(jobs);
    return jobs.where((j) => j['status'] == 'failed').toList();
  }

  /// true se [opId] está entre os itens com erro (para a fila combinada).
  Future<bool> hasFailed(String opId) async {
    final prefs = await SharedPreferences.getInstance();
    return _readFromPrefs(
      prefs,
    ).any((j) => j['op_id'] == opId && j['status'] == 'failed');
  }

  Future<void> retryFailed(String opId) async {
    final prefs = await SharedPreferences.getInstance();
    final jobs = _readFromPrefs(prefs);
    var found = false;
    for (final j in jobs) {
      if (j['op_id'] == opId && j['status'] == 'failed') {
        j.remove('status');
        j['permanent_failures'] = 0;
        j['attempts'] = math.max((j['attempts'] as num?)?.toInt() ?? 0, 1);
        j.remove('error_code');
        j.remove('error_message');
        j.remove('failed_at');
        found = true;
      }
    }
    if (found) {
      await _write(prefs, jobs);
      if (!_flushing) {
        await (flushHook ?? flush)();
      }
    }
  }

  Future<void> discardFailed(String opId) async {
    final prefs = await SharedPreferences.getInstance();
    final jobs = _readFromPrefs(prefs);
    final before = jobs.length;
    jobs.removeWhere((j) => j['op_id'] == opId && j['status'] == 'failed');
    if (jobs.length != before) await _write(prefs, jobs);
  }

  void _scheduleFlush(Duration d) {
    _retryTimer?.cancel();
    _retryTimer = Timer(d, () => (flushHook ?? flush)());
  }

  void _scheduleRetry() {
    _scheduleFlush(Duration(seconds: _retryDelaySeconds));
    _retryDelaySeconds = (_retryDelaySeconds * 2).clamp(5, 60);
  }

  // ---------------------------------------------------------------- padrão

  static Future<bool> _defaultIsAdminCached(String groupId) async {
    try {
      final uid = SupabaseConfig.currentUserId;
      if (uid == null) return false;
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(CachedPermissionService.keyFor(uid, groupId)) ??
          false;
    } catch (_) {
      return false;
    }
  }

  static bool _isDuplicate(Object e) =>
      e is PostgrestException && e.code == '23505';

  static Future<void> _insertIgnoringDuplicate(
    Future<dynamic> Function() insert,
  ) async {
    try {
      await insert();
    } catch (e) {
      if (!_isDuplicate(e)) rethrow;
    }
  }

  static Future<void> _defaultSender(Map<String, dynamic> job) async {
    final client = SupabaseConfig.client;
    final payload = Map<String, dynamic>.from(job['payload'] as Map);
    switch (job['kind']) {
      case setupKindCreatePlayer:
        await _insertIgnoringDuplicate(
          () => client.from('players').insert(payload),
        );
        await _insertIgnoringDuplicate(
          () => client.from('group_members').insert({
            'group_id': job['group_id'],
            'player_id': payload['id'],
            'role': 'member',
          }),
        );
        break;
      case setupKindCreateSession:
        await _insertIgnoringDuplicate(
          () => client.from('sessions').insert(payload),
        );
        break;
      default:
        throw PostgrestException(
          message: 'Tipo de item desconhecido: ${job['kind']}',
          code: '22P02',
        );
    }
  }
}
