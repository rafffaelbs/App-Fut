import 'package:app_do_fut/utils/coringa_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _player(
  String id, {
  double rating = 70,
  bool coringa = false,
  bool resting = false,
  bool pending = false,
  bool desistiu = false,
}) =>
    {
      'id': id,
      'name': id,
      'overall': rating,
      if (coringa) kCoringaField: true,
      if (resting) kCoringaRestingField: true,
      if (pending) kCoringaPendingField: true,
      if (desistiu) 'desistiu': true,
    };

double _rating(Map<String, dynamic> p) => (p['overall'] as num).toDouble();

List<String> _ids(List<Map<String, dynamic>> list) =>
    [for (final p in list) p['id'] as String];

void main() {
  group('CoringaCalculator — filtros e contagem de vagas', () {
    test('separa fila normal e fila de coringas sem misturar desistentes ou em campo', () {
      final n1 = _player('n1');
      final n2 = _player('n2');
      final n3 = _player('n3', desistiu: true);
      final c1 = _player('c1', coringa: true);
      final c2 = _player('c2', coringa: true);
      final c3 = _player('c3', coringa: true, resting: true);
      final c4 = _player('c4', coringa: true, desistiu: true);
      final present = [n1, c1, n2, c2, n3, c3, c4];

      expect(
        _ids(CoringaCalculator.normalQueue(
          present,
          teamRed: [n1],
          teamWhite: [c1],
        )),
        ['n2'],
      );

      expect(
        _ids(CoringaCalculator.coringaQueue(
          present,
          teamRed: [n1],
          teamWhite: [c1],
        )),
        ['c2', 'c3'],
      );

      expect(
        _ids(CoringaCalculator.coringaQueue(
          present,
          teamRed: [n1],
          teamWhite: [c1],
          excludeResting: true,
        )),
        ['c2'],
      );
    });

    test('vagas abertas contam apenas jogadores normais', () {
      final team = [
        _player('n1'),
        _player('n2'),
        _player('n3'),
        _player('c1', coringa: true),
        _player('c2', coringa: true),
      ];

      expect(CoringaCalculator.normalOpenSlots(team, totalPlayers: 5), 2);
      expect(
        CoringaCalculator.normalOpenSlots(
          team,
          totalPlayers: 5,
          coringaEnabled: false,
        ),
        0,
      );
    });

    test('fila desativada trata todos como normais', () {
      final c1 = _player('c1', coringa: true);
      final n1 = _player('n1');
      final present = [c1, n1];

      expect(
        _ids(CoringaCalculator.normalQueue(
          present,
          teamRed: const [],
          teamWhite: const [],
          coringaEnabled: false,
        )),
        ['c1', 'n1'],
      );
      expect(
        CoringaCalculator.coringaQueue(
          present,
          teamRed: const [],
          teamWhite: const [],
          coringaEnabled: false,
        ),
        isEmpty,
      );
      expect(
        CoringaCalculator.canAddCoringaToTeam(
          const [],
          maxPerTeam: 2,
          coringaEnabled: false,
        ),
        isFalse,
      );
    });
  });

  group('CoringaCalculator — seleção e distribuição (max 1 e 2)', () {
    test('0 coringas: nada entra', () {
      final red = [_player('r1', rating: 80)];
      final white = [_player('w1', rating: 70)];
      final plan = CoringaCalculator.planCoringasForNextMatch(
        presentPlayers: [...red, ...white],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        ratingOf: _rating,
      );
      expect(plan.toRed, isEmpty);
      expect(plan.toWhite, isEmpty);
      expect(plan.waiting, isEmpty);
    });

    test('1 coringa vai para o time mais fraco (6 contra 5)', () {
      final red = [
        for (int i = 0; i < 5; i++) _player('r$i', rating: 80),
      ];
      final white = [
        for (int i = 0; i < 5; i++) _player('w$i', rating: 70),
      ];
      final c1 = _player('c1', rating: 75, coringa: true);
      final plan = CoringaCalculator.planCoringasForNextMatch(
        presentPlayers: [...red, ...white, c1],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        ratingOf: _rating,
      );

      expect(plan.toRed, isEmpty);
      expect(_ids(plan.toWhite), ['c1']);
      expect(plan.waiting, isEmpty);
    });

    test('2 coringas (max 1): distribui por igual, mais forte no mais fraco', () {
      final red = [
        for (int i = 0; i < 5; i++) _player('r$i', rating: 82),
      ];
      final white = [
        for (int i = 0; i < 5; i++) _player('w$i', rating: 70),
      ];
      final cWeak = _player('cWeak', rating: 60, coringa: true);
      final cStrong = _player('cStrong', rating: 90, coringa: true);

      final plan = CoringaCalculator.planCoringasForNextMatch(
        presentPlayers: [...red, ...white, cWeak, cStrong],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        ratingOf: _rating,
      );

      expect(_ids(plan.toWhite), ['cStrong']);
      expect(_ids(plan.toRed), ['cWeak']);
      expect(plan.waiting, isEmpty);
    });

    test('3 coringas com max 1: 2 entram e 1 espera', () {
      final red = [_player('r1', rating: 80)];
      final white = [_player('w1', rating: 70)];
      final c1 = _player('c1', rating: 65, coringa: true);
      final c2 = _player('c2', rating: 85, coringa: true);
      final c3 = _player('c3', rating: 95, coringa: true);

      final entering = CoringaCalculator.selectEnteringCoringas(
        presentPlayers: [...red, ...white, c1, c2, c3],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
      );
      expect(_ids(entering), ['c1', 'c2']);

      final dist = CoringaCalculator.distributeCoringas(
        enteringCoringas: entering,
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        ratingOf: _rating,
      );
      expect(_ids(dist.toWhite), ['c2']);
      expect(_ids(dist.toRed), ['c1']);
    });

    test('3 coringas com max 2: distribui 2 no mais fraco e 1 no mais forte', () {
      final red = [_player('r1', rating: 85)];
      final white = [_player('w1', rating: 70)];
      final c1 = _player('c1', rating: 90, coringa: true);
      final c2 = _player('c2', rating: 80, coringa: true);
      final c3 = _player('c3', rating: 60, coringa: true);

      final plan = CoringaCalculator.planCoringasForNextMatch(
        presentPlayers: [...red, ...white, c1, c2, c3],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 2,
        ratingOf: _rating,
      );

      expect(_ids(plan.toWhite), ['c1', 'c3']);
      expect(_ids(plan.toRed), ['c2']);
    });

    test('5 coringas com max 2: 4 entram (2 em cada time) e 1 espera', () {
      final red = [_player('r1', rating: 85)];
      final white = [_player('w1', rating: 70)];
      final coringas = [
        _player('c1', rating: 90, coringa: true),
        _player('c2', rating: 80, coringa: true),
        _player('c3', rating: 75, coringa: true),
        _player('c4', rating: 65, coringa: true),
        _player('c5', rating: 99, coringa: true),
      ];

      final entering = CoringaCalculator.selectEnteringCoringas(
        presentPlayers: [...red, ...white, ...coringas],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 2,
      );
      expect(_ids(entering), ['c1', 'c2', 'c3', 'c4']);

      final dist = CoringaCalculator.distributeCoringas(
        enteringCoringas: entering,
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 2,
        ratingOf: _rating,
      );
      expect(_ids(dist.toWhite), ['c1', 'c3']);
      expect(_ids(dist.toRed), ['c2', 'c4']);
    });

    test('força do time ignora coringas já em campo', () {
      final red = [
        _player('r1', rating: 80),
        _player('cRed', rating: 10, coringa: true),
      ];
      final white = [
        _player('w1', rating: 70),
      ];
      expect(
        CoringaCalculator.normalTeamStrength(red, ratingOf: _rating),
        80,
      );
      expect(
        CoringaCalculator.normalTeamStrength(white, ratingOf: _rating),
        70,
      );
      expect(
        CoringaCalculator.canAddCoringaToTeam(red, maxPerTeam: 1),
        isFalse,
      );
      expect(
        CoringaCalculator.canAddCoringaToTeam(white, maxPerTeam: 1),
        isTrue,
      );
    });
  });

  group('CoringaCalculator — volta sem fila e descanso', () {
    test('único coringa que acabou de sair volta se não estiver descansando', () {
      final red = [_player('r1', rating: 80)];
      final white = [_player('w1', rating: 70)];
      final c1 = _player('c1', rating: 75, coringa: true);

      final entering = CoringaCalculator.selectEnteringCoringas(
        presentPlayers: [...red, ...white, c1],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        justExitedCoringas: [c1],
      );
      expect(_ids(entering), ['c1']);
    });

    test('coringa descansando mantém lugar na fila e nenhum outro entra no lugar dele', () {
      final red = [_player('r1', rating: 80)];
      final white = [_player('w1', rating: 70)];
      final c1 = _player('c1', coringa: true, resting: true);
      final c2 = _player('c2', coringa: true);
      final c3 = _player('c3', coringa: true);

      final entering = CoringaCalculator.selectEnteringCoringas(
        presentPlayers: [...red, ...white, c1, c2, c3],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
      );
      // 2 vagas totais: ocupadas por c1 (descansando) e c2. c3 NÃO entra!
      expect(_ids(entering), ['c2']);
    });

    test('coringa que acabou de sair fica atrás de quem já estava esperando', () {
      final red = [_player('r1', rating: 80)];
      final white = [_player('w1', rating: 70)];
      final c1 = _player('c1', coringa: true);
      final c2 = _player('c2', coringa: true);
      final c3 = _player('c3', coringa: true);

      final entering = CoringaCalculator.selectEnteringCoringas(
        presentPlayers: [c1, c2, c3, ...red, ...white],
        teamRed: red,
        teamWhite: white,
        maxPerTeam: 1,
        justExitedCoringas: [c1],
      );
      expect(_ids(entering), ['c2', 'c3']);
    });

    test('nextWaitingCoringa ignora quem está descansando', () {
      final c1 = _player('c1', coringa: true, resting: true);
      final c2 = _player('c2', coringa: true);
      final next = CoringaCalculator.nextWaitingCoringa(
        [c1, c2],
        teamRed: const [],
        teamWhite: const [],
      );
      expect(next?['id'], 'c2');
    });
  });

  group('CoringaCalculator — liga/desliga, pendente e desativar fila', () {
    test('ativar coringa na fila aplica na hora e move para o fim', () {
      final present = [_player('p1'), _player('p2'), _player('p3')];
      final res = CoringaCalculator.toggleCoringa(
        presentPlayers: present,
        playerId: 'p1',
        value: true,
        isInField: false,
      );

      expect(res.appliedImmediately, isTrue);
      expect(res.blocked, isFalse);
      expect(_ids(res.presentPlayers), ['p2', 'p3', 'p1']);
      expect(res.presentPlayers.last[kCoringaField], isTrue);
    });

    test('ativar coringa em campo fica pendente até o fim da partida', () {
      final present = [_player('p1'), _player('p2')];
      final res = CoringaCalculator.toggleCoringa(
        presentPlayers: present,
        playerId: 'p1',
        value: true,
        isInField: true,
      );

      expect(res.appliedImmediately, isFalse);
      expect(res.blocked, isFalse);
      expect(res.presentPlayers.first[kCoringaField], isNot(true));
      expect(res.presentPlayers.first[kCoringaPendingField], isTrue);

      final after = CoringaCalculator.applyPendingCoringas(res.presentPlayers);
      expect(_ids(after), ['p2', 'p1']);
      expect(after.last[kCoringaField], isTrue);
      expect(after.last[kCoringaPendingField], isFalse);
    });

    test('desativar coringa em campo durante a partida é bloqueado', () {
      final present = [_player('c1', coringa: true), _player('p2')];
      final res = CoringaCalculator.toggleCoringa(
        presentPlayers: present,
        playerId: 'c1',
        value: false,
        isInField: true,
        allowDeactivateInField: false,
      );

      expect(res.blocked, isTrue);
      expect(res.appliedImmediately, isFalse);
      expect(res.presentPlayers.first[kCoringaField], isTrue);
    });

    test('desativar coringa no fim da partida aplica e move para o fim da fila normal', () {
      final present = [_player('c1', coringa: true), _player('p2')];
      final res = CoringaCalculator.toggleCoringa(
        presentPlayers: present,
        playerId: 'c1',
        value: false,
        isInField: true,
        allowDeactivateInField: true,
      );

      expect(res.blocked, isFalse);
      expect(res.appliedImmediately, isTrue);
      expect(_ids(res.presentPlayers), ['p2', 'c1']);
      expect(res.presentPlayers.last[kCoringaField], isFalse);
    });

    test('setCoringaResting e setAllCoringasResting preservam ordem e estado de coringa', () {
      final present = [
        _player('c1', coringa: true),
        _player('p2'),
        _player('c2', coringa: true),
      ];
      final one = CoringaCalculator.setCoringaResting(present, 'c1', true);
      expect(_ids(one), ['c1', 'p2', 'c2']);
      expect(one[0][kCoringaField], isTrue);
      expect(one[0][kCoringaRestingField], isTrue);
      expect(one[2][kCoringaRestingField], isNot(true));

      final all = CoringaCalculator.setAllCoringasResting(one, true);
      expect(all[0][kCoringaRestingField], isTrue);
      expect(all[1][kCoringaRestingField], isNot(true));
      expect(all[2][kCoringaRestingField], isTrue);
    });

    test('deactivateCoringaQueueForSession move coringas ao fim e lembra as marcas', () {
      final present = [
        _player('c1', coringa: true, resting: true),
        _player('p1'),
        _player('c2', coringa: true, pending: true),
        _player('p2'),
      ];
      final after = CoringaCalculator.deactivateCoringaQueueForSession(present);
      expect(_ids(after), ['p1', 'p2', 'c1', 'c2']);
      expect(after[2][kCoringaField], isTrue);
      expect(after[2][kCoringaRestingField], isFalse);
      expect(after[3][kCoringaField], isTrue);
      expect(after[3][kCoringaPendingField], isFalse);
    });

    test('extrair e remover coringas do time preserva apenas os normais', () {
      final team = [_player('n1'), _player('c1', coringa: true), _player('n2')];
      expect(_ids(CoringaCalculator.removeCoringasFromTeam(team)), ['n1', 'n2']);
      expect(_ids(CoringaCalculator.extractCoringasFromTeam(team)), ['c1']);
    });
  });
}
