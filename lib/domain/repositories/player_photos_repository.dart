import 'dart:typed_data';

/// Item listado na aba "Cloud" de fotos do grupo (SH3).
class PlayerPhotoItem {
  const PlayerPhotoItem({
    required this.path,
    required this.url,
    this.createdAt,
  });

  final String path;
  final String url;
  final DateTime? createdAt;
}

/// Interface para armazenamento de fotos próprias de jogadores (SH3).
///
/// - No app pessoal: bucket `player-photos` no Supabase (`icon = URL pública`).
/// - No Peladex offline: tabela local `player_photos` no SQLite (`icon = "foto:<id>"`).
/// - Na web somente leitura: `null` em `AppServices` (fotos da nuvem são exibidas via URL).
abstract class PlayerPhotosRepository {
  static const int maxCloudPhotosPerGroup = 50;
  static const int maxPhotoBytes = 524288; // 512 KB
  static const String localPhotoPrefix = 'foto:';

  /// `true` quando usa armazenamento em nuvem (exibe aba "Cloud").
  bool get isCloud;

  /// Verifica se o armazenamento está disponível (no pessoal, se o bucket existe).
  Future<bool> isAvailable(String groupId);

  /// Salva a foto (já recortada em PNG <= 512 KB) e devolve o valor para `player.icon`.
  Future<String> uploadPhoto({
    required String groupId,
    required Uint8List pngBytes,
  });

  /// Lista fotos já enviadas do grupo (usado na aba "Cloud" do app pessoal).
  Future<List<PlayerPhotoItem>> listPhotos(String groupId);

  /// Apaga uma foto do armazenamento.
  Future<void> deletePhoto({
    required String groupId,
    required String photoIdOrPath,
  });

  /// Carrega bytes de uma foto local (`icon = "foto:<id>"`).
  Future<Uint8List?> loadLocalPhoto(String photoId);
}
