import 'dart:async';
import '../domain/services/setup_outbox_info.dart' show SetupQueueException;

/// Transforma um erro técnico numa frase simples para o usuário.
/// [acao] completa "Não foi possível ..." (ex.: "criar a pelada").
String friendlyError(Object e, {required String acao}) {
  if (e is SetupQueueException) return e.message;
  final raw = e.toString();
  final low = raw.toLowerCase();
  if (e is TimeoutException ||
      low.contains('socketexception') ||
      low.contains('failed host lookup') ||
      low.contains('clientexception') ||
      low.contains('network is unreachable')) {
    return 'Sem internet. Não foi possível $acao. Tente de novo quando a conexão voltar.';
  }
  if (low.contains('42501') ||
      low.contains('row-level security') ||
      low.contains('permission denied') ||
      low.contains('acesso negado')) {
    return 'Sem permissão: só administradores do grupo podem $acao.';
  }
  return 'Não foi possível $acao. Detalhe: $raw';
}
