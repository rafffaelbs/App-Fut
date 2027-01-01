import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/supabase/supabase_share_link_repository.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/models/action_log_entry.dart';
import 'package:app_do_fut/screens/action_logs_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: ThemeData.dark(),
    home: child,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('ActionLogsScreen mostra registros e trata erro de rede', (tester) async {
    final stubLogs = StubActionLogsRepository()
      ..entriesToReturn = [
        ActionLogEntry(
          id: '1',
          groupId: 'g1',
          actorId: 'u1',
          action: ActionLogsRepository.actionMatchDelete,
          details: {'score_red': 2, 'score_white': 1},
          createdAt: DateTime(2027, 1, 1, 18, 0),
        ),
      ];
    setupTestAppServices(
      features: const AppFeatures.personal(),
      actionLogs: stubLogs,
    );

    await tester.pumpWidget(_wrap(const ActionLogsScreen(groupId: 'g1')));
    await tester.pumpAndSettle();

    expect(find.text('Admin excluiu a partida 2 x 1'), findsOneWidget);

    stubLogs.throwOnGetLogs = true;
    await tester.tap(find.byTooltip('Atualizar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sem internet'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('SettingsScreen esconde Registro de ações no Peladex (hasAuditLog=false)', (tester) async {
    setupTestAppServices(
      features: const AppFeatures.public(),
      permissions: StubPermissionService(adminResult: true),
    );

    await tester.pumpWidget(_wrap(const SettingsScreen(groupId: 'g1')));
    await tester.pumpAndSettle();

    expect(find.text('Registro de ações'), findsNothing);
  });

  test('SupabaseShareLinkRepository registra rotate/revoke sem token', () async {
    final stubLogs = StubActionLogsRepository();
    final repo = SupabaseShareLinkRepository(
      rpcCaller: (fn, {params}) async => 'secret-token-xyz',
      logsRepo: stubLogs,
    );

    await repo.rotate('g1');
    await repo.revoke('g1');

    expect(stubLogs.logged, hasLength(2));
    expect(stubLogs.logged[0]['action'], ActionLogsRepository.actionShareLinkRotate);
    expect(stubLogs.logged[0]['details'].toString(), isNot(contains('secret-token-xyz')));
    expect(stubLogs.logged[1]['action'], ActionLogsRepository.actionShareLinkRevoke);
  });
}
