import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('A9: PlayerDetailScreen exibe botão Compartilhar carta', (tester) async {
    setupTestAppServices(
      features: const AppFeatures.personal(),
      players: StubPlayersRepository(
        players: [PlayerModel(id: 'p1', name: 'Enzo')],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const PlayerDetailScreen(
          groupId: 'g1',
          playerId: 'p1',
          initialPlayerName: 'Enzo',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Compartilhar carta'), findsOneWidget);
  });
}
