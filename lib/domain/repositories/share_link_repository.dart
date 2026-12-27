/// Exceção lançada quando um usuário sem permissão de administrador tenta
/// consultar, gerar, girar ou desativar o link público do site do grupo.
class ShareLinkAccessDenied implements Exception {
  const ShareLinkAccessDenied([
    this.message =
        'Acesso negado: apenas administradores podem gerenciar o link do site.',
  ]);

  final String message;

  @override
  String toString() => message;
}

/// Contrato para gerenciamento do link secreto somente leitura do grupo.
abstract class ShareLinkRepository {
  /// Retorna o token atual do grupo, ou `null` se o link estiver desativado.
  Future<String?> getToken(String groupId);

  /// Cria um novo token (ou substitui o atual) e retorna o novo valor.
  Future<String> rotate(String groupId);

  /// Desativa (apaga) o link atual do grupo.
  Future<void> revoke(String groupId);
}
