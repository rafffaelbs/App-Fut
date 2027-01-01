import '../../models/group_conflict_model.dart';

/// Interface para gerenciamento de conflitos de partidas repetidas (SH6 2.2).
/// Disponível apenas no app pessoal (null no Peladex e na web).
abstract class ConflictsRepository {
  /// Grava um conflito de partida (ignora se `group_id + item_id` já existir).
  /// Retorna `false` se a tabela `group_conflicts` não existir no servidor.
  Future<bool> createMatchConflict({
    required String groupId,
    required String? sessionId,
    required String itemId,
    required String existingId,
    required Map<String, dynamic> payload,
    String? uploadedByName,
  });

  /// Lista todos os conflitos (pendentes e resolvidos) do grupo.
  Future<List<GroupConflictModel>> getConflicts(String groupId);

  /// Conta quantos conflitos estão pendentes no grupo.
  Future<int> countPending(String groupId);

  /// Tenta reivindicar a decisão de um conflito (`update ... where status = 'pending'`).
  /// Retorna `true` se este admin conseguiu travar o conflito; `false` se outro
  /// admin já decidiu antes.
  Future<bool> claimDecision({
    required String conflictId,
    required String decision,
    String? decidedByName,
  });

  /// Volta o conflito para `pending` caso a execução da decisão falhe.
  Future<void> revertToPending(String conflictId);
}
