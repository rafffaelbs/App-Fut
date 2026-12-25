import '../../domain/repositories/player_account_repository.dart';
import '../../models/player_model.dart';

/// Implementação local mínima de [PlayerAccountRepository] para o app público
/// offline ("Pelada Raiz").
///
/// Como não há contas remotas nem vínculo de perfis fantasma por e-mail,
/// ambos os métodos retornam lista vazia.
class LocalPlayerAccountRepository implements PlayerAccountRepository {
  const LocalPlayerAccountRepository();

  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => const [];

  @override
  Future<List<PlayerModel>> getMyPlayers() async => const [];
}
