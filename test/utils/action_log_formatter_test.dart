import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/models/action_log_entry.dart';
import 'package:app_do_fut/utils/action_log_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ActionLogFormatter', () {
    test('resolve nome por actorPlayerId, depois actorId, depois Admin', () {
      final byPlayer = ActionLogEntry(
        id: '1',
        groupId: 'g1',
        actorId: 'u1',
        actorPlayerId: 'p1',
        action: ActionLogsRepository.actionMatchDelete,
        details: {'score_red': 3, 'score_white': 2},
        createdAt: DateTime(2027, 1, 1, 10, 30),
      );
      expect(
        ActionLogFormatter.formatMessage(
          byPlayer,
          playerNamesById: {'p1': 'Enzo'},
        ),
        'Enzo excluiu a partida 3 x 2',
      );

      final legacy = ActionLogEntry(
        id: '2',
        groupId: 'g1',
        actorId: 'u2',
        action: ActionLogsRepository.actionSessionCreate,
        details: {'title': 'Pelada de sábado', 'offline': true},
        createdAt: DateTime(2027, 1, 1, 10, 30),
      );
      expect(
        ActionLogFormatter.formatMessage(
          legacy,
          memberNamesByUserId: {'u2': 'Carlos'},
        ),
        'Carlos criou a pelada "Pelada de sábado" (sem internet)',
      );

      final unknownActor = ActionLogEntry(
        id: '3',
        groupId: 'g1',
        actorId: 'u99',
        action: 'acao_desconhecida',
        createdAt: DateTime(2027, 1, 1, 10, 30),
      );
      expect(
        ActionLogFormatter.formatMessage(unknownActor),
        'Admin: acao_desconhecida',
      );
    });

    test('formata ações de link do site sem expor token', () {
      final entry = ActionLogEntry(
        id: '4',
        groupId: 'g1',
        actorId: 'u1',
        actorPlayerId: 'p1',
        action: ActionLogsRepository.actionShareLinkRotate,
        createdAt: DateTime(2027, 1, 1, 12, 0),
      );
      expect(
        ActionLogFormatter.formatMessage(
          entry,
          playerNamesById: {'p1': 'Enzo'},
        ),
        'Enzo gerou um novo link do site',
      );
    });

    test('formata data e hora no padrão dd/MM/yyyy HH:mm', () {
      expect(
        ActionLogFormatter.formatDateTime(DateTime(2027, 1, 5, 9, 7)),
        '05/01/2027 09:07',
      );
    });
  });
}
