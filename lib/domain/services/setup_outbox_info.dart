// Textos e tipos da fila de peladas/jogadores criados offline.
// Sem dependência de Supabase: telas compartilhadas podem importar.

/// Erro mostrado ao usuário quando não dá para guardar a ação no aparelho
/// (ex.: sem internet e sem confirmação de que ele é administrador).
class SetupQueueException implements Exception {
  final String message;
  const SetupQueueException(this.message);
  @override
  String toString() => message;
}

/// Tipos de operação guardados na fila de "preparação" da pelada.
const String setupKindCreatePlayer = 'create_player';
const String setupKindCreateSession = 'create_session';

/// Texto simples (em português) para o usuário entender por que o envio falhou.
String formatSetupErrorMessage(String? code, String? rawMsg, {String? kind}) {
  final what = kind == setupKindCreateSession ? 'esta pelada' : 'este jogador';
  switch (code) {
    case '42501':
      return 'Você não tem mais permissão de administrador do grupo para '
          'criar $what. Peça a um administrador para criar ou liberar o acesso.';
    case '23503':
      return kind == setupKindCreateSession
          ? 'O grupo ou a temporada desta pelada não existe mais no servidor.'
          : 'O grupo deste jogador não existe mais no servidor.';
    case '23502':
      return 'Faltam dados obrigatórios para criar $what no servidor.';
    case '23514':
      return 'Os dados de $what violam uma regra do banco de dados.';
    case '22P02':
      return 'Formato de identificador ou dado inválido para $what.';
    default:
      if (rawMsg != null && rawMsg.trim().isNotEmpty) return rawMsg;
      return 'Erro permanente ao enviar $what.';
  }
}

/// Descrição curta de um item da fila (para o diálogo de pendências).
String describeSetupJob(Map<String, dynamic> job) {
  final payload = job['payload'];
  final title = payload is Map
      ? (payload['title'] ?? payload['name'] ?? '').toString()
      : '';
  switch (job['kind']) {
    case setupKindCreateSession:
      return 'Pelada nova: ${title.isEmpty ? '(sem nome)' : title}';
    case setupKindCreatePlayer:
      return 'Jogador novo: ${title.isEmpty ? '(sem nome)' : title}';
    default:
      return 'Item pendente';
  }
}
