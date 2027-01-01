import 'dart:typed_data';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/player_photos_repository.dart';
import 'package:app_do_fut/widgets/shared/icon_picker_modal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_services.dart';

class _FakePlayerPhotosRepo implements PlayerPhotosRepository {
  _FakePlayerPhotosRepo({this.cloud = true, this.available = true});
  final bool cloud;
  final bool available;
  List<PlayerPhotoItem> photos = [
    const PlayerPhotoItem(path: 'g1/p1.png', url: 'https://example.com/p1.png'),
  ];
  int uploadCalls = 0;

  @override
  bool get isCloud => cloud;

  @override
  Future<bool> isAvailable(String groupId) async => available;

  @override
  Future<String> uploadPhoto({
    required String groupId,
    required Uint8List pngBytes,
  }) async {
    uploadCalls++;
    return 'https://example.com/new.png';
  }

  @override
  Future<List<PlayerPhotoItem>> listPhotos(String groupId) async => photos;

  @override
  Future<void> deletePhoto({
    required String groupId,
    required String photoIdOrPath,
  }) async {
    photos.removeWhere((p) => p.path == photoIdOrPath);
  }

  @override
  Future<Uint8List?> loadLocalPhoto(String photoId) async => null;
}

void main() {
  testWidgets('A1: admin no pessoal vê abas Ícones, Galeria e Cloud', (tester) async {
    final repo = _FakePlayerPhotosRepo(cloud: true, available: true);
    setupTestAppServices(
      features: const AppFeatures.personal(),
      playerPhotos: repo,
    );

    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showIconPickerModal(
                context: ctx,
                takenIcons: const [],
                groupId: 'g1',
                isAdmin: true,
                onSelected: (v) => picked = v,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Ícones'), findsOneWidget);
    expect(find.text('Galeria'), findsOneWidget);
    expect(find.text('Cloud'), findsOneWidget);

    await tester.tap(find.text('Galeria'));
    await tester.pumpAndSettle();
    expect(find.text('Escolher da galeria'), findsOneWidget);
    expect(find.textContaining('PNG de fundo transparente'), findsOneWidget);

    await tester.tap(find.text('Cloud'));
    await tester.pumpAndSettle();
    expect(find.text('1/50 fotos no grupo'), findsOneWidget);
    expect(picked, isNull);
  });

  testWidgets('A1: bucket inexistente esconde Galeria e Cloud sem erro', (tester) async {
    final repo = _FakePlayerPhotosRepo(cloud: true, available: false);
    setupTestAppServices(
      features: const AppFeatures.personal(),
      playerPhotos: repo,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showIconPickerModal(
                context: ctx,
                takenIcons: const [],
                groupId: 'g1',
                isAdmin: true,
                onSelected: (_) {},
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Galeria'), findsNothing);
    expect(find.text('Cloud'), findsNothing);
  });
}
