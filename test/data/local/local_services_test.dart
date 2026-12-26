import 'package:app_do_fut/data/local/local_action_logs_repository.dart';
import 'package:app_do_fut/data/local/local_auth_service.dart';
import 'package:app_do_fut/data/local/local_permission_service.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocalAuthService', () {
    const auth = LocalAuthService();

    test('expõe usuário fixo local-owner sempre autenticado e sem e-mail', () {
      expect(auth.currentUserId, 'local-owner');
      expect(auth.currentUserEmail, isNull);
      expect(auth.isSignedIn, isTrue);
    });

    test('signedInChanges completa sem erro', () async {
      final events = await auth.signedInChanges.toList();
      expect(events, isEmpty);
    });

    test('signIn, signUp e signOut são no-op sem erro', () async {
      await expectLater(auth.signIn('a@b.com', '123456'), completes);
      await expectLater(auth.signUp('a@b.com', '123456'), completes);
      await expectLater(auth.signOut(), completes);
    });
  });

  group('LocalPermissionService', () {
    const permissions = LocalPermissionService();

    test('isAdmin retorna sempre true para qualquer grupo', () async {
      expect(await permissions.isAdmin('g1'), isTrue);
      expect(await permissions.isAdmin('qualquer-outro'), isTrue);
      expect(await permissions.isAdmin(''), isTrue);
    });

    test('requireAdmin nunca lança exceção', () async {
      await expectLater(permissions.requireAdmin('g1'), completes);
      await expectLater(
        permissions.requireAdmin('g1', 'Acesso negado'),
        completes,
      );
    });
  });

  group('LocalActionLogsRepository', () {
    const logs = LocalActionLogsRepository();

    test('log é no-op e completa sem erro', () async {
      await expectLater(
        logs.log(
          groupId: 'g1',
          action: ActionLogsRepository.actionNameEffectSet,
          targetPlayerId: 'p1',
          details: const {'effect': 'gold'},
        ),
        completes,
      );
    });
  });
}
