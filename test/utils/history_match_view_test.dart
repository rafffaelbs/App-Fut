import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:flutter_test/flutter_test.dart';

PlayerModel pl(String id, String name) =>
    PlayerModel.fromMap({'id': id, 'name': name});

MatchLineupModel lu(String id, String team, {bool gk = false}) =>
    MatchLineupModel(matchId: 'm', playerId: id, team: team, isGoalkeeper: gk);

MatchEventModel ev(String type, String pid,
        {String? assist, String? team, String? minute}) =>
    MatchEventModel(
      matchId: 'm',
      playerId: pid,
      assistPlayerId: assist,
      eventType: type,
      team: team,
      minute: minute,
    );

void main() {
  final players = {
    'a': pl('a', 'Ana'),
    'b': pl('b', 'Beto'),
    'c': pl('c', 'Caio'),
    'd': pl('d', 'Dani'),
  };

  MatchModel match(String id, DateTime t,
          {int sr = 0,
          int sw = 0,
          List<MatchEventModel> events = const [],
          List<MatchLineupModel>? lineups}) =>
      MatchModel(
        id: id,
        sessionId: 's',
        startTime: t,
        teamAScore: sr,
        teamBScore: sw,
        durationSeconds: 450,
        lineups: lineups ??
            [lu('a', 'red', gk: true), lu('b', 'red'), lu('c', 'white'), lu('d', 'white', gk: true)],
        events: events,
      );

  test('numera do mais antigo para o mais novo e formata duração', () {
    final v = HistoryViewBuilder.build([
      match('m2', DateTime(2026, 1, 1, 21)),
      match('m1', DateTime(2026, 1, 1, 20)),
    ], players);
    expect(v.map((m) => m.id), ['m1', 'm2']);
    expect(v.map((m) => m.number), [1, 2]);
    expect(v.first.durationLabel, '07:30');
  });

  test('goleiros vêm primeiro e são identificados', () {
    final v = HistoryViewBuilder.build([match('m1', DateTime(2026))], players).first;
    expect(v.goalkeeperRed?.name, 'Ana');
    expect(v.goalkeeperWhite?.name, 'Dani');
    expect(v.red.first.isGoalkeeper, isTrue);
  });

  test('sem goleiro registrado: null', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), lineups: [lu('a', 'red'), lu('c', 'white')])
    ], players).first;
    expect(v.goalkeeperRed, isNull);
    expect(v.goalkeeperWhite, isNull);
  });

  test('time do evento vem da escalação (mesmo se o evento diz red)', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), sr: 0, sw: 1, events: [
        ev('goal', 'c', assist: 'd', team: 'red', minute: '03:00'),
      ])
    ], players).first;
    expect(v.events.single.team, 'white');
    expect(v.scorersOf('white').single.name, 'Caio');
    expect(v.scorersOf('red'), isEmpty);
    expect(v.events.single.assistName, 'Dani');
    expect(v.scorersOf('white').single.assistsLabel, 'Dani');
  });

  test('assistências por artilheiro: sem assistência fica vazio; repetida vira xN', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), sr: 3, events: [
        ev('goal', 'a', assist: 'b', minute: '01:00'),
        ev('goal', 'a', assist: 'b', minute: '02:00'),
        ev('goal', 'a', minute: '03:00'),
      ]),
      match('m2', DateTime(2026, 2), sr: 1, events: [ev('goal', 'a')]),
    ], players);
    expect(v[0].scorersOf('red').single.assists.length, 2);
    expect(v[0].scorersOf('red').single.assistsLabel, startsWith('${v[0].events.first.assistName} x2'));
    expect(v[1].scorersOf('red').single.assists, isEmpty);
    expect(v[1].scorersOf('red').single.assistsLabel, '');
  });

  test('gol contra conta para o adversário e vem marcado', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), sr: 1, events: [ev('own_goal', 'c')])
    ], players).first;
    final s = v.scorersOf('red').single;
    expect(s.name, 'Caio');
    expect(s.ownGoal, isTrue);
    expect(v.scorersOf('white'), isEmpty);
  });

  test('artilheiros somam gols e eventos ficam em ordem de tempo', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), sr: 2, events: [
        ev('goal', 'a', minute: '05:00'),
        ev('goal', 'b', minute: '01:00'),
        ev('goal', 'a', minute: '03:00'),
      ])
    ], players).first;
    expect(v.events.map((e) => e.minute), ['01:00', '03:00', '05:00']);
    final s = v.scorersOf('red');
    expect(s.map((e) => '${e.name}:${e.count}'), ['Beto:1', 'Ana:2']);
  });

  test('resumo: vitórias, empates, gols, artilheiro e garçom', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026, 1, 1, 20), sr: 2, events: [
        ev('goal', 'a', assist: 'b'),
        ev('goal', 'a', assist: 'b'),
      ]),
      match('m2', DateTime(2026, 1, 1, 21), sw: 1, events: [ev('goal', 'c')]),
      match('m3', DateTime(2026, 1, 1, 22)),
    ], players);
    final s = HistoryViewBuilder.summarize(v);
    expect(s.games, 3);
    expect(s.goals, 3);
    expect(s.redWins, 1);
    expect(s.whiteWins, 1);
    expect(s.draws, 1);
    expect(s.topScorer, 'Ana');
    expect(s.topScorerGoals, 2);
    expect(s.topAssister, 'Beto');
  });

  test('jogador desconhecido não vira uuid na tela', () {
    final v = HistoryViewBuilder.build([
      match('m1', DateTime(2026), events: [ev('goal', 'zzzzzzzz-zzzz-zzzz-zzzz-zzzzzzzzzzzz')])
    ], players).first;
    expect(v.events.single.playerName, 'Jogador');
  });
}
