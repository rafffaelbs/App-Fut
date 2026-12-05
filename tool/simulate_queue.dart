// Simulador de uma NOITE INTEIRA de pelada: compara a fila atual com as
// regras novas de equilíbrio da fila.
//
// Uso (na raiz do projeto):
//   dart run tool/simulate_queue.dart
//   dart run tool/simulate_queue.dart --team-size=5 --games=30 --nights=500
//   dart run tool/simulate_queue.dart --ratings=92,89,87,86,85,83,80,78,77,75,74,72,70,68,66,63,60,58
//
// Modos comparados:
//   atual     -> quem sai volta em ordem aleatória; entram os primeiros da fila.
//   saida     -> quem sai volta alternando forte/fraco (QueueBalancer.interleaveLeavers).
//   completo  -> saida + janela flexível (QueueBalancer.pickEntering).
//
// Regras simuladas: quem perde sai; empate ou [win-limit] vitórias seguidas =
// saem os dois times. O resultado do jogo é sorteado a partir da diferença de
// média de Overall (modelo simples; serve para comparar os modos, não para
// prever placares).
import 'dart:math';

import 'package:app_do_fut/utils/queue_balancer.dart';
import 'package:app_do_fut/utils/team_balancer.dart';

const List<double> _defaultRoster = [
  92, 89, 87, 86, 85, 83, 80, 78, 77, 75, 74, 72, 70, 68, 66, 63, 60, 58, //
];

enum _Mode { atual, saida, completo }

String _arg(List<String> args, String name, String fallback) {
  for (final a in args) {
    if (a.startsWith('--$name=')) return a.substring(name.length + 3);
  }
  return fallback;
}

class _NightResult {
  final List<double> diffs = [];
  final Map<String, int> plays = {};
  int maxBench = 0;
  int games = 0;
  int changedGames = 0;
}

double _mean(List<BalancePlayer> l) =>
    l.isEmpty ? 0 : l.map((p) => p.rating).reduce((a, b) => a + b) / l.length;

_NightResult _simulateNight(
  _Mode mode,
  List<double> ratings,
  int teamSize,
  int games,
  int winLimit,
  Random rnd,
) {
  final res = _NightResult();
  final all = [
    for (int i = 0; i < ratings.length; i++)
      BalancePlayer('J${i + 1}', ratings[i]),
  ];
  for (final p in all) {
    res.plays[p.id] = 0;
  }
  final benchRun = {for (final p in all) p.id: 0};

  // Ordem de chegada aleatória; primeiro jogo sorteado entre os 2N primeiros.
  final arrival = List<BalancePlayer>.from(all)..shuffle(rnd);
  final first = arrival.take(2 * teamSize).toList();
  final split = TeamBalancer.suggest(first, count: 1, tolerance: 1.0, random: rnd).first;
  var red = List<BalancePlayer>.from(split.a);
  var white = List<BalancePlayer>.from(split.b);
  var queue = arrival.skip(2 * teamSize).toList();
  final skipped = <String>{};
  int streakR = 0, streakW = 0;

  for (int g = 0; g < games; g++) {
    res.games++;
    res.diffs.add((_mean(red) - _mean(white)).abs());
    final onField = {for (final p in red) p.id, for (final p in white) p.id};
    for (final p in all) {
      if (onField.contains(p.id)) {
        res.plays[p.id] = res.plays[p.id]! + 1;
        benchRun[p.id] = 0;
      } else {
        benchRun[p.id] = benchRun[p.id]! + 1;
        res.maxBench = max(res.maxBench, benchRun[p.id]!);
      }
    }

    // Resultado: 15% de empate; o resto depende da diferença de força.
    final d = _mean(red) - _mean(white);
    final pRedDecisive = 1 / (1 + exp(-d / 6));
    final r = rnd.nextDouble();
    final bool tie = r < 0.15;
    final bool redWon = !tie && rnd.nextDouble() < pRedDecisive;

    List<BalancePlayer> leavers;
    bool both = false;
    if (tie) {
      streakR = 0;
      streakW = 0;
      both = true;
    } else if (redWon) {
      streakR++;
      streakW = 0;
      if (winLimit > 0 && streakR >= winLimit) both = true;
    } else {
      streakW++;
      streakR = 0;
      if (winLimit > 0 && streakW >= winLimit) both = true;
    }
    if (both) {
      streakR = 0;
      streakW = 0;
      leavers = [...red, ...white];
    } else {
      leavers = redWon ? List.from(white) : List.from(red);
    }

    final stayR = both || !redWon ? <BalancePlayer>[] : red;
    final stayW = both || redWon ? <BalancePlayer>[] : white;
    // (tie => both; red won => white leaves => red stays; white won => red leaves)
    final keepRed = both ? <BalancePlayer>[] : (redWon ? red : <BalancePlayer>[]);
    final keepWhite = both ? <BalancePlayer>[] : (!redWon ? white : <BalancePlayer>[]);
    // ignore: unused_local_variable
    final _ = (stayR, stayW);

    // Ordem em que quem saiu volta para o fim da fila.
    List<BalancePlayer> ordered;
    if (mode == _Mode.atual) {
      ordered = both ? (List<BalancePlayer>.from(leavers)..shuffle(rnd)) : leavers;
    } else {
      ordered = QueueBalancer.interleaveLeavers<BalancePlayer>(
        leavers,
        (p) => p.rating,
        random: rnd,
      );
    }

    final needed = leavers.length;
    final combined = [...queue, ...ordered];
    final capA = max(0, teamSize - keepRed.length);
    final capB = max(0, teamSize - keepWhite.length);

    List<BalancePlayer> entering;
    if (mode == _Mode.completo) {
      final pick = QueueBalancer.pickEntering(
        queue: [
          for (final p in combined)
            QueueEntry(p, skippedLast: skipped.contains(p.id)),
        ],
        stayersA: keepRed,
        stayersB: keepWhite,
        capA: capA,
        capB: capB,
      );
      entering = pick.entering;
      if (pick.changed) res.changedGames++;
      for (final id in pick.skippedIds) {
        skipped.add(id);
      }
      for (final p in entering) {
        skipped.remove(p.id);
      }
    } else {
      entering = combined.take(needed).toList();
    }

    final enterIds = entering.map((p) => p.id).toSet();
    queue = combined.where((p) => !enterIds.contains(p.id)).toList();

    final fill = TeamBalancer.fill(
      stayersA: keepRed,
      stayersB: keepWhite,
      entering: entering,
      capA: capA,
      capB: capB,
      random: rnd,
    );
    red = [...keepRed, ...fill.toA];
    white = [...keepWhite, ...fill.toB];
  }
  return res;
}

void main(List<String> args) {
  final teamSize = int.parse(_arg(args, 'team-size', '5'));
  final games = int.parse(_arg(args, 'games', '30'));
  final nights = int.parse(_arg(args, 'nights', '400'));
  final winLimit = int.parse(_arg(args, 'win-limit', '3'));
  final seed = int.parse(_arg(args, 'seed', '42'));
  final ratingsArg = _arg(args, 'ratings', '');
  final ratings = ratingsArg.isEmpty
      ? _defaultRoster
      : ratingsArg.split(',').map((e) => double.parse(e.trim())).toList();

  print('Elenco: ${ratings.length} jogadores | $teamSize x $teamSize | '
      '$games jogos/noite | $nights noites | limite de vitórias: $winLimit\n');

  String pad(String s, int n) => s.padRight(n);
  print('${pad('Modo', 11)}${pad('Dif. média', 12)}${pad('P90', 7)}'
      '${pad('Pior', 7)}${pad('≤2 pts', 8)}${pad('Fila alterada', 15)}'
      '${pad('Espera máx.', 13)}${pad('Jogos top3', 12)}${pad('Jogos pior3', 13)}');

  // Ordem por rating para top3 / pior3.
  final order = List<int>.generate(ratings.length, (i) => i)
    ..sort((a, b) => ratings[b].compareTo(ratings[a]));
  final topIds = [for (final i in order.take(3)) 'J${i + 1}'];
  final bottomIds = [for (final i in order.reversed.take(3)) 'J${i + 1}'];

  for (final mode in _Mode.values) {
    final rnd = Random(seed);
    final diffs = <double>[];
    double sumMaxBench = 0;
    int absMaxBench = 0;
    int changed = 0, totalGames = 0;
    double topShare = 0, bottomShare = 0;
    for (int n = 0; n < nights; n++) {
      final r = _simulateNight(mode, ratings, teamSize, games, winLimit, rnd);
      diffs.addAll(r.diffs);
      sumMaxBench += r.maxBench;
      absMaxBench = max(absMaxBench, r.maxBench);
      changed += r.changedGames;
      totalGames += r.games;
      final avg = r.plays.values.reduce((a, b) => a + b) / r.plays.length;
      double avgOf(List<String> ids) =>
          ids.map((i) => r.plays[i]!).reduce((a, b) => a + b) / ids.length;
      topShare += avgOf(topIds) / avg;
      bottomShare += avgOf(bottomIds) / avg;
    }
    diffs.sort();
    final mean = diffs.reduce((a, b) => a + b) / diffs.length;
    final p90 = diffs[(diffs.length * 0.9).floor().clamp(0, diffs.length - 1)];
    final within2 = diffs.where((x) => x <= 2.0).length / diffs.length * 100;
    print('${pad(mode.name, 11)}'
        '${pad(mean.toStringAsFixed(2), 12)}'
        '${pad(p90.toStringAsFixed(2), 7)}'
        '${pad(diffs.last.toStringAsFixed(1), 7)}'
        '${pad('${within2.toStringAsFixed(0)}%', 8)}'
        '${pad('${(changed / totalGames * 100).toStringAsFixed(0)}%', 15)}'
        '${pad('${(sumMaxBench / nights).toStringAsFixed(1)} (máx $absMaxBench)', 13)}'
        '${pad('${(topShare / nights * 100).toStringAsFixed(0)}%', 12)}'
        '${pad('${(bottomShare / nights * 100).toStringAsFixed(0)}%', 13)}');
  }
  print('\nDif. = diferença de média de Overall entre os times no início do jogo.\n'
      'Fila alterada = % dos jogos em que alguém foi pulado.\n'
      'Espera máx. = maior sequência de jogos seguidos no banco (média por noite).\n'
      'Jogos top3 / pior3 = quanto os 3 melhores / 3 piores jogam em relação à '
      'média do grupo (100% = igual a todos).');
}
