import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _TrackingPlayersRepo extends StubPlayersRepository {
  _TrackingPlayersRepo(List<PlayerModel> initial) : super(players: initial);
  int createCalls = 0;

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<dynamic>? badges,
  }) async {
    createCalls++;
    return PlayerModel(id: 'p-new', name: name);
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('A5: PlayersScreen avisa "Já existe um João. Criar mesmo assim?"', (tester) async {
    final repo = _TrackingPlayersRepo([
      PlayerModel(id: 'p1', name: 'João'),
    ]);
    setupTestAppServices(
      features: const AppFeatures.personal(),
      players: repo,
      permissions: StubPermissionService(adminResult: true),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const PlayersScreen(groupId: 'g1'),
      ),
    );
    await tester.pumpAndSettle();

    // Abre o diálogo de adicionar jogador.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'joao');
    await tester.tap(find.byType(ElevatedButton).last);
    await tester.pumpAndSettle();

    expect(find.text('Já existe um João. Criar mesmo assim?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(repo.createCalls, 0);
  });
}
