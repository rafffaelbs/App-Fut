import 'dart:typed_data';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/player_photos_repository.dart';
import 'app_database.dart';

/// Implementação local (SQLite/drift) de [PlayerPhotosRepository] para o Peladex (SH3).
///
/// Sem limite de 50 fotos. As fotos ficam na tabela `player_photos` e entram
/// automaticamente no backup `.db`.
class LocalPlayerPhotosRepository implements PlayerPhotosRepository {
  LocalPlayerPhotosRepository(this._db);

  static const _uuid = Uuid();
  final AppDatabase _db;

  @override
  bool get isCloud => false;

  @override
  Future<bool> isAvailable(String groupId) async => true;

  @override
  Future<String> uploadPhoto({
    required String groupId,
    required Uint8List pngBytes,
  }) async {
    final id = _uuid.v4();
    await _db.into(_db.playerPhotos).insert(
          PlayerPhotosCompanion.insert(
            id: id,
            bytes: pngBytes,
            createdAt: DateTime.now().toUtc().toIso8601String(),
          ),
        );
    return '${PlayerPhotosRepository.localPhotoPrefix}$id';
  }

  @override
  Future<List<PlayerPhotoItem>> listPhotos(String groupId) async {
    final rows = await (_db.select(_db.playerPhotos)
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
    return rows
        .map(
          (r) => PlayerPhotoItem(
            path: r.id,
            url: '${PlayerPhotosRepository.localPhotoPrefix}${r.id}',
            createdAt: DateTime.tryParse(r.createdAt)?.toLocal(),
          ),
        )
        .toList();
  }

  @override
  Future<void> deletePhoto({
    required String groupId,
    required String photoIdOrPath,
  }) async {
    final id = photoIdOrPath.startsWith(PlayerPhotosRepository.localPhotoPrefix)
        ? photoIdOrPath
            .substring(PlayerPhotosRepository.localPhotoPrefix.length)
        : photoIdOrPath;
    await (_db.delete(_db.playerPhotos)..where((t) => t.id.equals(id))).go();
  }

  @override
  Future<Uint8List?> loadLocalPhoto(String photoId) async {
    final row = await (_db.select(_db.playerPhotos)
          ..where((t) => t.id.equals(photoId)))
        .getSingleOrNull();
    return row?.bytes;
  }
}
