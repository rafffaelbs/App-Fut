import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/conflicts_repository.dart';
import 'package:app_do_fut/models/group_conflict_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/conflicts_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _StubConflictsRepo implements ConflictsRepository {
  _StubConflictsRepo(this.items);
  final List<GroupConflictModel> items;

  @override
  Future<bool> createMatchConflict({
    required String groupId,
    required String? sessionId,
    required String itemId,
    required String existingId,
    required Map<String, dynamic> payload,
    String? uploadedByName,
  }) async =>
      true;

  @override
  Future<List<GroupConflictModel>> getConflicts(String groupId) async => items;

  @override
  Future<int> countPending(String groupId) async =>
      items.where((c) => c.isPending).length;

  @override
  Future<bool> claimDecision({
    required String conflictId,
    required String decision,
    String? decidedByName,
  }) async =>
      true;

  @override
  Future<void> revertToPending(String conflictId) async {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('A6: SettingsScreen mostra selo de pendentes e ConflictsScreen mostra horário, times e lances', (tester) async {
    final conflict = GroupConflictModel(
      id: 'c1',
      groupId: 'g1',
      sessionId: 's1',
      kind: 'match',
      itemId: 'm2',
      existingId: 'm1',
      payload: {
        'match': {
          'score_red': 2,
          'score_white': 1,
          'played_at': DateTime.utc(2027, 1, 1, 19, 30).toIso8601String(),
        },
        'lineups': [
          {'player_id': 'p1', 'team': 'red'},
          {'player_id': 'p2', 'team': 'white'},
        ],
        'events': [
          {'player_id': 'p1', 'event_type': 'goal'},
        ],
      },
      uploadedBy: 'u1',
      uploadedByName: 'Enzo',
      uploadedAt: DateTime(2027, 1, 1, 19, 40),
      status: GroupConflictModel.statusPending,
    );

    setupTestAppServices(
      features: const AppFeatures.personal(),
      conflicts: _StubConflictsRepo([conflict]),
      players: StubPlayersRepository(
        players: [
          PlayerModel(id: 'p1', name: 'Carlos'),
          PlayerModel(id: 'p2', name: 'Lucas'),
        ],
      ),
    );

    tester.view.physicalSize = const Size(1080, 3200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const SettingsScreen(groupId: 'g1', isAdmin: true),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Revisar conflitos (1 pendente)'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const ConflictsScreen(groupId: 'g1'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('Horário:'), findsNWidgets(2));
    expect(find.textContaining('Carlos'), findsWidgets);
    expect(find.textContaining('Lucas'), findsWidgets);
    expect(find.textContaining('Gol: Carlos'), findsOneWidget);
  });
}
