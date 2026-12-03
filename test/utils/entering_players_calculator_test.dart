import 'package:app_do_fut/utils/entering_players_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> p(String id, {bool desistiu = false}) =>
    {'id': id, 'name': id, if (desistiu) 'desistiu': true};

List<String> ids(List<Map<String, dynamic>> l) =>
    l.map((e) => e['id'] as String).toList();

void main() {
  final red = [p('A'), p('B'), p('C'), p('D')];
  final white = [p('E'), p('F'), p('G'), p('H')];

  test('8 jogadores, tirar o Branco: ninguém entra (não há fila)', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(r, isEmpty);
  });

  test('fila menor que quem sai: entra só quem existe', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white, p('I'), p('J')],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(ids(r), ['I', 'J']);
  });

  test('fila maior: entram só os primeiros; desistente nunca entra', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [
        ...red, ...white, p('I', desistiu: true), p('J'), p('K'), p('L'),
        p('M'), p('N')
      ],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(ids(r), ['J', 'K', 'L', 'M']);
  });

  test('sair os 2 times com fila vazia: lista vazia', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white],
      teamRed: red,
      teamWhite: white,
      leavers: [...red, ...white],
    );
    expect(r, isEmpty);
  });

  test('dividir vencedor: fila primeiro, depois perdedores', () {
    final r = EnteringPlayersCalculator.forSplit(
      presentPlayers: [...red, ...white, p('I'), p('J')],
      winners: red,
      losers: white,
      totalPlayers: 4,
    );
    // vagas = 8 - 4 = 4: I, J e depois os 2 primeiros perdedores
    expect(ids(r), ['I', 'J', 'E', 'F']);
  });

  test('dividir vencedor sem fila: só perdedores, em ordem', () {
    final r = EnteringPlayersCalculator.forSplit(
      presentPlayers: [...red, ...white],
      winners: red,
      losers: white,
      totalPlayers: 4,
    );
    expect(ids(r), ['E', 'F', 'G', 'H']);
  });
}
