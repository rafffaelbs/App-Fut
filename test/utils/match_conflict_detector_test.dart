import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/utils/duplicate_detector.dart';
import 'package:app_do_fut/utils/match_conflict_detector.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MatchConflictDetector.isDuplicateMatch', () {
    final t0 = DateTime.utc(2027, 1, 1, 19, 0);

    test('detecta cruzamento com > 60s e >= 70% de jogadores em comum', () {
      final playersA = {'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8', 'p9', 'p10'};
      final playersB = {'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p11', 'p12', 'p13'};

      expect(
        MatchConflictDetector.isDuplicateMatch(
          startA: t0,
          durationSecondsA: 420,
          playerIdsA: playersA,
          startB: t0.add(const Duration(minutes: 2)),
          durationSecondsB: 420,
          playerIdsB: playersB,
        ),
        isTrue,
      );
    });

    test('não acusa conflito se sobreposição de jogadores for < 70%', () {
      final playersA = {'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p7', 'p8', 'p9', 'p10'};
      final playersB = {'p1', 'p2', 'p3', 'p4', 'p5', 'p6', 'p11', 'p12', 'p13', 'p14'};

      expect(
        MatchConflictDetector.isDuplicateMatch(
          startA: t0,
          durationSecondsA: 420,
          playerIdsA: playersA,
          startB: t0.add(const Duration(minutes: 1)),
          durationSecondsB: 420,
          playerIdsB: playersB,
        ),
        isFalse,
      );
    });

    test('não acusa conflito se uma das partidas tiver <= 60s', () {
      final players = {'p1', 'p2', 'p3', 'p4'};
      expect(
        MatchConflictDetector.isDuplicateMatch(
          startA: t0,
          durationSecondsA: 60,
          playerIdsA: players,
          startB: t0,
          durationSecondsB: 300,
          playerIdsB: players,
        ),
        isFalse,
      );
    });

    test('não acusa conflito se horários não se cruzam', () {
      final players = {'p1', 'p2', 'p3', 'p4'};
      expect(
        MatchConflictDetector.isDuplicateMatch(
          startA: t0,
          durationSecondsA: 300,
          playerIdsA: players,
          startB: t0.add(const Duration(minutes: 10)),
          durationSecondsB: 300,
          playerIdsB: players,
        ),
        isFalse,
      );
    });
  });

  group('MatchConflictDetector.activeOtherEditor', () {
    final now = DateTime.utc(2027, 1, 1, 20, 0);

    test('retorna outro editor dentro de 3 horas', () {
      final extras = {
        'v': 1,
        'editor': {
          'device_id': 'dev-2',
          'name': 'Enzo',
          'at': now.subtract(const Duration(minutes: 15)).toIso8601String(),
        },
      };
      final other = MatchConflictDetector.activeOtherEditor(
        extras,
        myDeviceId: 'dev-1',
        now: now,
      );
      expect(other, isNotNull);
      expect(other!.name, 'Enzo');
    });

    test('ignora se for o mesmo aparelho ou mais de 3 horas', () {
      final sameDevice = {
        'editor': {
          'device_id': 'dev-1',
          'name': 'Enzo',
          'at': now.subtract(const Duration(minutes: 5)).toIso8601String(),
        },
      };
      expect(
        MatchConflictDetector.activeOtherEditor(sameDevice, myDeviceId: 'dev-1', now: now),
        isNull,
      );

      final expired = {
        'editor': {
          'device_id': 'dev-2',
          'name': 'Enzo',
          'at': now.subtract(const Duration(hours: 3, minutes: 1)).toIso8601String(),
        },
      };
      expect(
        MatchConflictDetector.activeOtherEditor(expired, myDeviceId: 'dev-1', now: now),
        isNull,
      );
    });
  });

  group('DuplicateDetector', () {
    test('detecta nomes repetidos ignorando acentos e maiúsculas', () {
      final players = [
        PlayerModel(id: '1', name: 'João Pedro'),
        PlayerModel(id: '2', name: 'joao   pedro'),
        PlayerModel(id: '3', name: 'Carlos'),
      ];
      expect(DuplicateDetector.findDuplicatePlayerName('JOÃO PEDRO', players), isNotNull);
      expect(DuplicateDetector.groupDuplicatePlayers(players), hasLength(1));
    });

    test('detecta peladas na mesma data', () {
      final sessions = [
        SessionModel(id: 's1', groupId: 'g1', seasonId: 'se1', title: 'Sábado 1', sessionDate: DateTime(2027, 1, 2, 18, 0)),
        SessionModel(id: 's2', groupId: 'g1', seasonId: 'se1', title: 'Sábado 2', sessionDate: DateTime(2027, 1, 2, 20, 0)),
        SessionModel(id: 's3', groupId: 'g1', seasonId: 'se1', title: 'Domingo', sessionDate: DateTime(2027, 1, 3, 18, 0)),
      ];
      expect(DuplicateDetector.findDuplicateSessionDate(DateTime(2027, 1, 2), sessions), isNotNull);
      expect(DuplicateDetector.groupDuplicateSessions(sessions), hasLength(1));
    });
  });
}
