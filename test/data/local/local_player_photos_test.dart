import 'dart:typed_data';

import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_player_photos_repository.dart';
import 'package:app_do_fut/domain/repositories/player_photos_repository.dart';
import 'package:app_do_fut/widgets/shared/player_image.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalPlayerPhotosRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalPlayerPhotosRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  test('LocalPlayerPhotosRepository salva, lista, lê e apaga foto local', () async {
    expect(repo.isCloud, isFalse);
    expect(await repo.isAvailable('g1'), isTrue);

    final bytes = Uint8List.fromList([137, 80, 78, 71, 13, 10, 26, 10]);
    final iconVal = await repo.uploadPhoto(groupId: 'g1', pngBytes: bytes);

    expect(iconVal.startsWith(PlayerPhotosRepository.localPhotoPrefix), isTrue);
    final photoId = iconVal.substring(PlayerPhotosRepository.localPhotoPrefix.length);

    final loaded = await repo.loadLocalPhoto(photoId);
    expect(loaded, equals(bytes));

    final list = await repo.listPhotos('g1');
    expect(list, hasLength(1));
    expect(list.first.url, iconVal);

    await repo.deletePhoto(groupId: 'g1', photoIdOrPath: iconVal);
    expect(await repo.loadLocalPhoto(photoId), isNull);
  });

  test('PlayerImage classifica corretamente asset, foto local e URL', () {
    expect(PlayerImage.isBuiltInAsset('assets/icons/bola.png'), isTrue);
    expect(PlayerImage.isLocalPhoto('foto:abc-123'), isTrue);
    expect(PlayerImage.isNetworkUrl('https://example.com/a.png'), isTrue);
    expect(PlayerImage.isBuiltInAsset('foto:abc-123'), isFalse);
    expect(PlayerImage.isBuiltInAsset('https://example.com/a.png'), isFalse);
  });
}
