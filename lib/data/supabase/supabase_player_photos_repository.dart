import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/player_photos_repository.dart';
import 'supabase_config.dart';

/// Implementação Supabase de [PlayerPhotosRepository] (SH3 — app pessoal).
///
/// Usa o bucket público `player-photos` (script `006_fotos.sql`).
/// Limite de 50 fotos por grupo. Se o bucket ainda não existir, `isAvailable`
/// retorna `false` e a UI esconde "Galeria" e "Cloud" sem erro.
class SupabasePlayerPhotosRepository implements PlayerPhotosRepository {
  SupabasePlayerPhotosRepository({SupabaseClient? client})
      : _client = client ?? supabase;

  static const String bucketName = 'player-photos';
  static const _uuid = Uuid();

  final SupabaseClient _client;

  @override
  bool get isCloud => true;

  @override
  Future<bool> isAvailable(String groupId) async {
    try {
      await _client.storage.from(bucketName).list(path: groupId);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String> uploadPhoto({
    required String groupId,
    required Uint8List pngBytes,
  }) async {
    if (pngBytes.lengthInBytes > PlayerPhotosRepository.maxPhotoBytes) {
      throw Exception('Imagem grande demais (limite de 512 KB).');
    }

    final existing = await listPhotos(groupId);
    if (existing.length >= PlayerPhotosRepository.maxCloudPhotosPerGroup) {
      throw Exception(
        'Limite de 50 fotos. Fale com o admin para apagar alguma.',
      );
    }

    final filePath = '$groupId/${_uuid.v4()}.png';
    try {
      await _client.storage.from(bucketName).uploadBinary(
            filePath,
            pngBytes,
            fileOptions: const FileOptions(
              contentType: 'image/png',
              upsert: false,
            ),
          );
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('policy') || msg.contains('403') || msg.contains('limit')) {
        throw Exception(
          'Limite de 50 fotos. Fale com o admin para apagar alguma.',
        );
      }
      rethrow;
    }

    return _client.storage.from(bucketName).getPublicUrl(filePath);
  }

  @override
  Future<List<PlayerPhotoItem>> listPhotos(String groupId) async {
    try {
      final files = await _client.storage.from(bucketName).list(path: groupId);
      return files
          .where((f) => f.name.isNotEmpty && !f.name.startsWith('.'))
          .map((f) {
        final fullPath = '$groupId/${f.name}';
        final url = _client.storage.from(bucketName).getPublicUrl(fullPath);
        final createdAt = f.createdAt != null
            ? DateTime.tryParse(f.createdAt!)?.toLocal()
            : null;
        return PlayerPhotoItem(path: fullPath, url: url, createdAt: createdAt);
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> deletePhoto({
    required String groupId,
    required String photoIdOrPath,
  }) async {
    await _client.storage.from(bucketName).remove([photoIdOrPath]);
  }

  @override
  Future<Uint8List?> loadLocalPhoto(String photoId) async => null;
}
