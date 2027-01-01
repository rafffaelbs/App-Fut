import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/services/device_id_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _EditorSessionsRepo extends StubSessionsRepository {
  Map<String, dynamic>? liveExtras;
  Map<String, dynamic>? lastUpdatedExtras;

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async =>
      liveExtras;

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> extras,
  ) async {
    lastUpdatedExtras = extras;
    liveExtras = extras;
  }
}

void main() {
  setUp(() {
    DeviceIdStore.clearMemoryCache();
    SharedPreferences.setMockInitialValues({
      'device_id_v1': 'meu-celular',
      'score_red_sess1': 4,
    });
  });

  testWidgets('A3: MatchScreen mostra "Fulano está anotando", permite Assumir e registra session_takeover', (tester) async {
    final sessionsRepo = _EditorSessionsRepo()
      ..liveExtras = {
        'v': 1,
        'editor': {
          'device_id': 'outro-celular',
          'name': 'Fulano',
          'at': DateTime.now()
              .toUtc()
              .subtract(const Duration(minutes: 5))
              .toIso8601String(),
        },
      };
    final stubLogs = StubActionLogsRepository();

    setupTestAppServices(
      features: const AppFeatures.personal(),
      sessions: sessionsRepo,
      actionLogs: stubLogs,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const MatchScreen(
          tournamentId: 'sess1',
          tournamentName: 'Pelada Teste',
          totalPlayers: 5,
          groupId: 'g1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Diálogo inicial aparece com "Fulano está anotando" e botões "Só olhar" e "Assumir".
    expect(find.textContaining('Fulano está anotando'), findsOneWidget);
    expect(find.text('Só olhar'), findsOneWidget);
    expect(find.text('Assumir'), findsOneWidget);

    await tester.tap(find.text('Assumir'));
    await tester.pumpAndSettle();

    // Diálogo de confirmação avisa que gols e trocas não vêm junto.
    expect(find.text('Assumir anotação?'), findsOneWidget);
    await tester.tap(find.text('Assumir').last);
    await tester.pumpAndSettle();

    // Gravou o novo editor no servidor e registrou session_takeover.
    expect(sessionsRepo.lastUpdatedExtras?['editor']?['device_id'], 'meu-celular');
    expect(
      stubLogs.logged.any(
        (l) => l['action'] == ActionLogsRepository.actionSessionTakeover,
      ),
      isTrue,
    );
  });
}
