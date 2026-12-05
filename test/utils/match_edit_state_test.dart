import 'package:app_do_fut/utils/match_edit_state.dart';
import 'package:flutter_test/flutter_test.dart';

EditablePlayer p(String id, String team, {bool gk = false}) =>
    EditablePlayer(id: id, name: id.toUpperCase(), team: team, isGoalkeeper: gk);

EditableEvent ev(String type, String pid, {String? assist, String minute = '01:00'}) =>
    EditableEvent(type: type, playerId: pid, assistId: assist, minute: minute);

MatchEditState base({int sr = 2, int sw = 1, List<EditableEvent>? events}) =>
    MatchEditState(
      players: [p('a', 'red', gk: true), p('b', 'red'), p('c', 'white'), p('d', 'white')],
      events: events ??
          [
            ev('goal', 'a', assist: 'b', minute: '01:00'),
            ev('goal', 'b', minute: '02:00'),
            ev('goal', 'c', minute: '03:00'),
          ],
      originalRed: sr,
      originalWhite: sw,
    );

void main() {
  test('placar calculado pelos lances; gol contra vale para o adversário', () {
    final s = base(events: [
      ev('goal', 'a'),
      ev('own_goal', 'c'), // c é do branco: ponto do vermelho
      ev('goal', 'd'),
      ev('yellow_card', 'a'),
    ], sr: 2, sw: 1);
    expect(s.derivedScore.red, 2);
    expect(s.derivedScore.white, 1);
    expect(s.manualScore, isFalse);
  });

  test('placar salvo diferente dos lances começa em modo manual (não muda sozinho)', () {
    final s = base(sr: 5, sw: 0);
    expect(s.manualScore, isTrue);
    expect(s.scoreRed, 5);
    s.manualScore = false;
    expect(s.scoreRed, 2);
  });

  test('só um goleiro por time', () {
    final s = base();
    s.setGoalkeeper('b', true);
    expect(s.byId('a')!.isGoalkeeper, isFalse);
    expect(s.byId('b')!.isGoalkeeper, isTrue);
    expect(s.byId('c')!.isGoalkeeper, isFalse); // outro time intacto
    s.setGoalkeeper('b', false);
    expect(s.team('red').any((x) => x.isGoalkeeper), isFalse);
  });

  test('trocar jogador passa gols e assistências para o novo', () {
    final s = base();
    s.replacePlayer('a', p('z', 'white'), migrateEvents: true);
    final z = s.byId('z')!;
    expect(z.team, 'red'); // herda o time do antigo
    expect(z.isGoalkeeper, isTrue); // e o goleiro
    expect(s.byId('a'), isNull);
    expect(s.events.first.playerId, 'z');
    s.replacePlayer('b', p('y', 'red'), migrateEvents: true);
    expect(s.events.first.assistId, 'y');
    expect(s.derivedScore.red, 2);
  });

  test('trocar só na escalação mantém os lances do antigo', () {
    final s = base();
    s.replacePlayer('a', p('z', 'red'), migrateEvents: false);
    expect(s.events.first.playerId, 'a');
    expect(s.eventCountOf('a'), 1);
    expect(s.teamOfEvent(s.events.first), 'red'); // usa o time guardado
  });

  test('trocar por quem já está na escalação não faz nada', () {
    final s = base();
    s.replacePlayer('a', p('c', 'red'), migrateEvents: true);
    expect(s.byId('a'), isNotNull);
  });

  test('mover de time zera goleiro e muda o time dos lances dele', () {
    final s = base();
    s.movePlayer('a');
    expect(s.byId('a')!.team, 'white');
    expect(s.byId('a')!.isGoalkeeper, isFalse);
    expect(s.derivedScore.white, 2); // gol do 'a' agora é do branco
  });

  test('remover jogador com lances: apaga os lances e a assistência dele', () {
    final s = base();
    s.removePlayer('b', removeEvents: true);
    expect(s.byId('b'), isNull);
    expect(s.events.any((e) => e.playerId == 'b'), isFalse);
    expect(s.events.first.assistId, isNull);
  });

  test('detecta alterações e mudança de escalação', () {
    final s = base();
    expect(s.hasChanges, isFalse);
    s.upsertEvent(ev('goal', 'd', minute: '04:00'));
    expect(s.hasChanges, isTrue);
    expect(s.lineupChanged, isFalse);
    s.setGoalkeeper('c', true);
    expect(s.lineupChanged, isTrue);
  });

  test('modelos de gravação: time do lance vem da escalação, assistência só em gol', () {
    final s = base();
    s.upsertEvent(ev('yellow_card', 'c', assist: 'd', minute: '00:30'));
    final events = s.eventModels('m1');
    expect(events.first.minute, '00:30'); // em ordem de tempo
    expect(events.first.team, 'white');
    expect(events.first.assistPlayerId, isNull);
    final lineups = s.lineupModels('m1');
    expect(lineups.length, 4);
    expect(lineups.firstWhere((l) => l.playerId == 'a').isGoalkeeper, isTrue);
    expect(lineups.firstWhere((l) => l.playerId == 'c').isTeamB, isTrue);
  });
}
