import 'dart:math';

import 'team_balancer.dart';

/// ============================================================
/// queue_balancer.dart
/// ============================================================
/// Equilíbrio da FILA no fim de partida, sem dependência de Flutter (só
/// `dart:math` e o [TeamBalancer]), para poder ser testado e simulado.
///
/// Duas ideias, ambas pensadas para NÃO prejudicar a ordem da fila:
///
///  1. [QueueBalancer.interleaveLeavers] -- quem acabou de sair vai para o fim
///     da fila. Como todos saíram juntos, a ordem entre eles é livre; em vez
///     de aleatória, alterna forte/fraco (em pares sorteados), para que os
///     próximos grupos formados com eles não fiquem "só craques" ou "só
///     fracos". Cada jogador continua com a mesma chance de voltar cedo.
///
///  2. [QueueBalancer.pickEntering] -- quem entra são os primeiros da fila,
///     EXCETO as últimas [flex] vagas, que podem ser trocadas por alguém
///     logo atrás se isso deixar os times bem mais parecidos. Quem foi
///     pulado entra garantido no jogo seguinte ([QueueEntry.skippedLast]),
///     ou seja, ninguém espera mais do que UM jogo a mais.
/// ============================================================

/// Jogador na fila de espera (já na ordem da fila).
class QueueEntry {
  final BalancePlayer player;

  /// Foi pulado na última vez que a fila andou: entra garantido agora.
  final bool skippedLast;

  const QueueEntry(this.player, {this.skippedLast = false});
}

/// Resultado de [QueueBalancer.pickEntering].
class EnteringPick {
  /// Quem entra, na ordem da fila.
  final List<BalancePlayer> entering;

  /// Quem estava entre os primeiros da fila mas foi pulado (entra no
  /// próximo jogo). Vazio = a fila andou normalmente.
  final List<String> skippedIds;

  /// Melhor equilíbrio possível com quem foi escolhido (null se não deu
  /// para avaliar: sem fila sobrando, vagas que não fecham, grupo grande).
  final FillEvaluation? evaluation;

  /// Equilíbrio que daria sem mexer na ordem da fila.
  final FillEvaluation? defaultEvaluation;

  const EnteringPick({
    required this.entering,
    this.skippedIds = const [],
    this.evaluation,
    this.defaultEvaluation,
  });

  bool get changed => skippedIds.isNotEmpty;
}

class QueueBalancer {
  QueueBalancer._();

  /// Vagas "flexíveis" padrão: com 4 ou mais vagas, as 2 últimas; senão 1.
  static int defaultFlex(int needed) => needed >= 4 ? 2 : 1;

  /// Ordena [leavers] alternando forte/fraco: forma pares (mais forte com
  /// mais fraco, 2º mais forte com 2º mais fraco...), sorteia a ordem dos
  /// pares e de quem vai primeiro dentro de cada par. Se sobrar um (número
  /// ímpar), ele entra como um "par" de um só.
  static List<T> interleaveLeavers<T>(
    List<T> leavers,
    double Function(T) rating, {
    Random? random,
  }) {
    if (leavers.length < 3) {
      // 0, 1 ou 2: só embaralha (não há o que alternar).
      return List<T>.from(leavers)..shuffle(random ?? Random());
    }
    final rnd = random ?? Random();
    final sorted = List<T>.from(leavers)
      ..sort((a, b) => rating(b).compareTo(rating(a)));
    final groups = <List<T>>[];
    int lo = 0, hi = sorted.length - 1;
    while (lo < hi) {
      final pair = [sorted[lo], sorted[hi]];
      if (rnd.nextBool()) pair.setAll(0, pair.reversed.toList());
      groups.add(pair);
      lo++;
      hi--;
    }
    if (lo == hi) groups.add([sorted[lo]]);
    groups.shuffle(rnd);
    return [for (final g in groups) ...g];
  }

  /// Escolhe quem entra. Determinístico (o mesmo resultado no preview do
  /// diálogo e na hora de confirmar).
  ///
  /// * [queue]: fila de espera, na ordem (sem quem está em campo nem quem
  ///   desistiu).
  /// * [stayersA]/[stayersB]: quem continua em campo em cada time.
  /// * [capA]/[capB]: vagas a preencher em cada time.
  /// * [flex]: quantas vagas podem ser trocadas por alguém atrás na fila.
  /// * [extra]: quantos jogadores além das vagas são olhados na fila.
  /// * [minGain]: só mexe na fila se o score melhorar pelo menos isso
  ///   (~pontos de Overall de diferença de média); evita pular gente por
  ///   ganho irrelevante.
  static EnteringPick pickEntering({
    required List<QueueEntry> queue,
    required List<BalancePlayer> stayersA,
    required List<BalancePlayer> stayersB,
    required int capA,
    required int capB,
    int? flex,
    int extra = 2,
    double minGain = 0.75,
    BalanceWeights weights = const BalanceWeights(),
  }) {
    final int needed = (capA > 0 ? capA : 0) + (capB > 0 ? capB : 0);
    final defaultList =
        queue.take(needed).map((e) => e.player).toList(growable: false);

    FillEvaluation? evalOf(List<BalancePlayer> entering) =>
        TeamBalancer.evaluateFill(
          stayersA: stayersA,
          stayersB: stayersB,
          entering: entering,
          capA: capA,
          capB: capB,
          weights: weights,
        );

    final defaultEval = evalOf(defaultList);
    // Sem fila sobrando, não há o que escolher.
    if (needed == 0 || queue.length <= needed) {
      return EnteringPick(
        entering: defaultList,
        evaluation: defaultEval,
        defaultEvaluation: defaultEval,
      );
    }

    final flexCount = min(flex ?? defaultFlex(needed), needed);
    final windowEnd = min(queue.length, needed + max(0, extra));

    // Garantidos: os primeiros (needed - flex) e quem foi pulado da última vez.
    final forced = <int>[];
    for (int i = 0; i < windowEnd; i++) {
      if (i < needed - flexCount || queue[i].skippedLast) forced.add(i);
    }
    if (forced.length >= needed) {
      // Muita gente garantida: segue a ordem da fila.
      final fixed = forced.take(needed).toList();
      final list = [for (final i in fixed) queue[i].player];
      return _result(queue, needed, fixed, list, evalOf(list), defaultEval);
    }

    final optional = [
      for (int i = 0; i < windowEnd; i++)
        if (!forced.contains(i)) i,
    ];
    final free = needed - forced.length;

    int? bestSum;
    double bestScore = double.infinity;
    List<int>? bestIdx;
    final scored = <({List<int> idx, double score, int sum})>[];
    for (final combo in _combinations(optional, free)) {
      final idx = [...forced, ...combo]..sort();
      final ev = evalOf([for (final i in idx) queue[i].player]);
      if (ev == null) {
        // Não deu para avaliar: não mexe na fila.
        return EnteringPick(
          entering: defaultList,
          evaluation: defaultEval,
          defaultEvaluation: defaultEval,
        );
      }
      final sum = idx.fold<int>(0, (s, i) => s + i);
      scored.add((idx: idx, score: ev.score, sum: sum));
      if (ev.score < bestScore) bestScore = ev.score;
    }
    if (scored.isEmpty || defaultEval == null) {
      return EnteringPick(
        entering: defaultList,
        evaluation: defaultEval,
        defaultEvaluation: defaultEval,
      );
    }

    if (bestScore < defaultEval.score - minGain) {
      // Entre as quase melhores, a que menos mexe na ordem da fila.
      for (final s in scored) {
        if (s.score <= bestScore + 0.25 + 1e-9 &&
            (bestSum == null || s.sum < bestSum)) {
          bestSum = s.sum;
          bestIdx = s.idx;
        }
      }
    }
    final chosenIdx = bestIdx ?? List<int>.generate(needed, (i) => i);
    final list = [for (final i in chosenIdx) queue[i].player];
    return _result(queue, needed, chosenIdx, list, evalOf(list), defaultEval);
  }

  static EnteringPick _result(
    List<QueueEntry> queue,
    int needed,
    List<int> chosenIdx,
    List<BalancePlayer> chosen,
    FillEvaluation? eval,
    FillEvaluation? defaultEval,
  ) {
    final chosenSet = chosenIdx.toSet();
    final skipped = <String>[
      for (int i = 0; i < needed && i < queue.length; i++)
        if (!chosenSet.contains(i)) queue[i].player.id,
    ];
    return EnteringPick(
      entering: chosen,
      skippedIds: skipped,
      evaluation: eval,
      defaultEvaluation: defaultEval,
    );
  }

  static Iterable<List<int>> _combinations(List<int> items, int k) sync* {
    if (k == 0) {
      yield const [];
      return;
    }
    if (items.length < k) return;
    for (int i = 0; i <= items.length - k; i++) {
      for (final rest in _combinations(items.sublist(i + 1), k - 1)) {
        yield [items[i], ...rest];
      }
    }
  }
}
