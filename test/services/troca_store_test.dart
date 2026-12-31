import 'package:app_do_fut/services/troca_store.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('TrocaStore', () {
    test('salva, lê e limpa trocas da partida em andamento (sobrevive reabertura)',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const t1 = TrocaRecord(
        outId: 'p1',
        outName: 'Ana',
        inId: 'p2',
        inName: 'Beto',
        team: 'red',
        isGoalkeeper: false,
        minute: '03:15',
      );
      const t2 = TrocaRecord(
        outId: 'gk1',
        outName: 'Carlos',
        inId: 'gk2',
        inName: 'Dani',
        team: 'white',
        isGoalkeeper: true,
        minute: '05:00',
      );

      await TrocaStore.saveCurrent('sess-1', const [t1, t2]);

      final loaded = TrocaStore.readCurrent(prefs, 'sess-1');
      expect(loaded, [t1, t2]);
      expect(prefs.containsKey('trocas_current_sess-1'), isTrue);

      // Formato pronto para a Onda 2 (matches.extras['subs']).
      expect(TrocaStore.toCloudList(loaded), [
        {
          'out': 'p1',
          'in': 'p2',
          'team': 'red',
          'gk': false,
          'min': '03:15',
        },
        {
          'out': 'gk1',
          'in': 'gk2',
          'team': 'white',
          'gk': true,
          'min': '05:00',
        },
      ]);

      await TrocaStore.clearCurrent('sess-1');
      expect(TrocaStore.readCurrent(prefs, 'sess-1'), isEmpty);
      expect(prefs.containsKey('trocas_current_sess-1'), isFalse);
    });

    test('salva e lê trocas por matchId e readAllForMatches ignora vazios',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      const sub = TrocaRecord(
        outId: 'a',
        outName: 'Alice',
        inId: 'b',
        inName: 'Bruno',
        team: 'red',
        isGoalkeeper: false,
        minute: '02:00',
      );
      await TrocaStore.saveForMatch('m1', const [sub]);

      expect(TrocaStore.readByMatch(prefs, 'm1'), [sub]);
      expect(TrocaStore.readByMatch(prefs, 'm-antiga'), isEmpty);

      final all = TrocaStore.readAllForMatches(prefs, ['m1', 'm-antiga']);
      expect(all.keys, ['m1']);
      expect(all['m1'], [sub]);

      await TrocaStore.deleteForMatch('m1');
      expect(TrocaStore.readByMatch(prefs, 'm1'), isEmpty);
    });

    test('parseList aceita formato enxuto da nuvem (sem out_name/in_name)', () {
      final parsed = TrocaStore.parseList([
        {
          'out': 'p1',
          'in': 'p2',
          'team': 'white',
          'gk': true,
          'min': '04:10',
        },
      ]);
      expect(parsed.length, 1);
      expect(parsed.first.outId, 'p1');
      expect(parsed.first.inId, 'p2');
      expect(parsed.first.team, 'white');
      expect(parsed.first.isGoalkeeper, isTrue);
      expect(parsed.first.minute, '04:10');
      expect(
        parsed.first.resolvedOutName({'p1': 'João'}),
        'João',
      );
    });
  });

  group('buildHistoryLineupRows', () {
    HistoryPlayer hp(String id, String name, {bool gk = false}) =>
        HistoryPlayer(id: id, name: name, isGoalkeeper: gk);

    test('sem trocas (partida antiga): retorna escalação igual a hoje', () {
      final rows = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('g1', 'Goleiro', gk: true), hp('a', 'Ana'), hp('b', 'Beto')],
        otherTeamLineup: [hp('c', 'Caio')],
        substitutions: const [],
      );
      expect(rows.length, 3);
      expect(rows.every((r) => !r.hasSubstitution), isTrue);
      expect(rows.map((r) => r.starter.name), ['Goleiro', 'Ana', 'Beto']);
    });

    test('junta troca normal A -> B numa linha só', () {
      final rows = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('a', 'Ana'), hp('b', 'Beto'), hp('c', 'Carlos')],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'a',
            outName: 'Ana',
            inId: 'b',
            inName: 'Beto',
            team: 'red',
            minute: '03:00',
          ),
        ],
      );
      expect(rows.length, 2);
      final chained = rows.firstWhere((r) => r.hasSubstitution);
      expect(chained.chain.map((p) => p.name), ['Ana', 'Beto']);
      expect(rows.where((r) => !r.hasSubstitution).single.starter.name, 'Carlos');
    });

    test('junta trocas em sequência A -> B -> C numa linha só', () {
      final rows = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('a', 'Ana'), hp('b', 'Beto'), hp('c', 'Caio')],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'a',
            outName: 'Ana',
            inId: 'b',
            inName: 'Beto',
            team: 'red',
            minute: '02:00',
          ),
          TrocaRecord(
            outId: 'b',
            outName: 'Beto',
            inId: 'c',
            inName: 'Caio',
            team: 'red',
            minute: '05:00',
          ),
        ],
      );
      expect(rows.length, 1);
      expect(rows.single.chain.map((p) => p.name), ['Ana', 'Beto', 'Caio']);
    });

    test('troca de goleiro junta A -> B -> C mesmo quando B e C não estão na escalação gravada',
        () {
      final rows = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('g1', 'G1', gk: true), hp('a', 'Ana')],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'g1',
            outName: 'G1',
            inId: 'g2',
            inName: 'G2',
            team: 'red',
            isGoalkeeper: true,
            minute: '02:30',
          ),
          TrocaRecord(
            outId: 'g2',
            outName: 'G2',
            inId: 'g3',
            inName: 'G3',
            team: 'red',
            isGoalkeeper: true,
            minute: '06:00',
          ),
        ],
      );
      expect(rows.length, 2);
      expect(rows.first.isGoalkeeper, isTrue);
      expect(rows.first.chain.map((p) => p.name), ['G1', 'G2', 'G3']);
      expect(rows[1].starter.name, 'Ana');
    });

    test('após edição da partida: se um saiu da escalação ou mudou de time, não junta',
        () {
      // Caso 1: B foi removido da escalação na edição.
      final rowsRemoved = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('a', 'Ana'), hp('c', 'Caio')],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'a',
            outName: 'Ana',
            inId: 'b',
            inName: 'Beto',
            team: 'red',
            minute: '03:00',
          ),
        ],
      );
      expect(rowsRemoved.every((r) => !r.hasSubstitution), isTrue);
      expect(rowsRemoved.map((r) => r.starter.name), ['Ana', 'Caio']);

      // Caso 2: B foi movido para o time branco na edição.
      final rowsMoved = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('a', 'Ana')],
        otherTeamLineup: [hp('b', 'Beto')],
        substitutions: const [
          TrocaRecord(
            outId: 'a',
            outName: 'Ana',
            inId: 'b',
            inName: 'Beto',
            team: 'red',
            minute: '03:00',
          ),
        ],
      );
      expect(rowsMoved.every((r) => !r.hasSubstitution), isTrue);

      // Caso 3: Goleiro B foi movido para o outro time na edição -> não junta.
      final rowsGkMoved = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('g1', 'G1', gk: true)],
        otherTeamLineup: [hp('g2', 'G2')],
        substitutions: const [
          TrocaRecord(
            outId: 'g1',
            outName: 'G1',
            inId: 'g2',
            inName: 'G2',
            team: 'red',
            isGoalkeeper: true,
            minute: '03:00',
          ),
        ],
      );
      expect(rowsGkMoved.every((r) => !r.hasSubstitution), isTrue);
    });

    test('R3: quando A sai para B e volta no lugar de B, mostra A -> B -> A',
        () {
      // Caso de jogador de linha.
      final rowsLine = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('a', 'Ana'), hp('b', 'Beto')],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'a',
            outName: 'Ana',
            inId: 'b',
            inName: 'Beto',
            team: 'red',
            minute: '02:00',
          ),
          TrocaRecord(
            outId: 'b',
            outName: 'Beto',
            inId: 'a',
            inName: 'Ana',
            team: 'red',
            minute: '05:00',
          ),
        ],
      );
      expect(rowsLine.length, 1);
      expect(rowsLine.single.chain.map((p) => p.name), ['Ana', 'Beto', 'Ana']);

      // Caso de goleiro.
      final rowsGk = buildHistoryLineupRows(
        team: 'red',
        lineup: [hp('g1', 'G1', gk: true)],
        otherTeamLineup: const [],
        substitutions: const [
          TrocaRecord(
            outId: 'g1',
            outName: 'G1',
            inId: 'g2',
            inName: 'G2',
            team: 'red',
            isGoalkeeper: true,
            minute: '02:00',
          ),
          TrocaRecord(
            outId: 'g2',
            outName: 'G2',
            inId: 'g1',
            inName: 'G1',
            team: 'red',
            isGoalkeeper: true,
            minute: '05:00',
          ),
        ],
      );
      expect(rowsGk.length, 1);
      expect(rowsGk.single.isGoalkeeper, isTrue);
      expect(rowsGk.single.chain.map((p) => p.name), ['G1', 'G2', 'G1']);
    });
  });
}
