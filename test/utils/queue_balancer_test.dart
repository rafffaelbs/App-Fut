import 'dart:math';

import 'package:app_do_fut/utils/queue_balancer.dart';
import 'package:app_do_fut/utils/team_balancer.dart';
import 'package:flutter_test/flutter_test.dart';

BalancePlayer bp(String id, double r) => BalancePlayer(id, r);

List<QueueEntry> q(List<BalancePlayer> l, {Set<String> skipped = const {}}) =>
    [for (final p in l) QueueEntry(p, skippedLast: skipped.contains(p.id))];

List<String> ids(List<BalancePlayer> l) => l.map((p) => p.id).toList();

void main() {
  group('interleaveLeavers', () {
    test('mantém os mesmos jogadores e junta forte com fraco em pares', () {
      final players = [
        bp('A', 90), bp('B', 85), bp('C', 80), bp('D', 70), bp('E', 65),
        bp('F', 60),
      ];
      final out = QueueBalancer.interleaveLeavers<BalancePlayer>(
        players,
        (p) => p.rating,
        random: Random(1),
      );
      expect(ids(out)..sort(), ids(players)..sort());
      // Cada par consecutivo tem um do grupo forte (>=80) e um do fraco (<80).
      for (int i = 0; i < out.length; i += 2) {
        final strong = [out[i], out[i + 1]].where((p) => p.rating >= 80);
        expect(strong.length, 1);
      }
    });

    test('número ímpar: ninguém some', () {
      final players = [bp('A', 90), bp('B', 80), bp('C', 70), bp('D', 60), bp('E', 50)];
      final out = QueueBalancer.interleaveLeavers<BalancePlayer>(
        players,
        (p) => p.rating,
        random: Random(7),
      );
      expect(out.length, 5);
      expect(ids(out)..sort(), ['A', 'B', 'C', 'D', 'E']);
    });

    test('listas pequenas não quebram', () {
      expect(
        QueueBalancer.interleaveLeavers<BalancePlayer>([], (p) => p.rating),
        isEmpty,
      );
      expect(
        QueueBalancer.interleaveLeavers<BalancePlayer>(
            [bp('A', 80)], (p) => p.rating).length,
        1,
      );
    });
  });

  group('pickEntering', () {
    final stayers = [bp('S1', 80), bp('S2', 80), bp('S3', 80), bp('S4', 80)];

    test('fila do tamanho das vagas (ou menor): entra todo mundo, sem pular', () {
      final queue = [bp('A', 60), bp('B', 60), bp('C', 60), bp('D', 60)];
      final r = QueueBalancer.pickEntering(
        queue: q(queue),
        stayersA: const [],
        stayersB: stayers,
        capA: 4,
        capB: 0,
      );
      expect(ids(r.entering), ['A', 'B', 'C', 'D']);
      expect(r.changed, isFalse);
    });

    test('fila desequilibrada: troca as vagas flexíveis por quem está logo atrás', () {
      final queue = [
        bp('A', 60), bp('B', 60), bp('C', 60), bp('D', 60),
        bp('E', 85), bp('F', 85),
      ];
      final r = QueueBalancer.pickEntering(
        queue: q(queue),
        stayersA: const [],
        stayersB: stayers,
        capA: 4,
        capB: 0,
      );
      // Os 2 primeiros da fila são garantidos; as 2 últimas vagas vão para E e F.
      expect(ids(r.entering), ['A', 'B', 'E', 'F']);
      expect(r.skippedIds, ['C', 'D']);
      expect(r.evaluation!.diff, lessThan(r.defaultEvaluation!.diff));
    });

    test('fila equilibrada desligada (flex 0): ordem pura, mas mostra o equilíbrio', () {
      final queue = [
        bp('A', 60), bp('B', 60), bp('C', 60), bp('D', 60),
        bp('E', 85), bp('F', 85),
      ];
      final r = QueueBalancer.pickEntering(
        queue: q(queue, skipped: {'E'}),
        stayersA: const [],
        stayersB: stayers,
        capA: 4,
        capB: 0,
        flex: 0,
      );
      expect(ids(r.entering), ['A', 'B', 'C', 'D']);
      expect(r.skippedIds, isEmpty);
      expect(r.evaluation, isNotNull);
    });

    test('quem foi pulado da última vez entra garantido', () {
      final queue = [
        bp('C', 60), bp('D', 60), bp('A', 60), bp('B', 60),
        bp('E', 85), bp('F', 85),
      ];
      final r = QueueBalancer.pickEntering(
        queue: q(queue, skipped: {'C', 'D'}),
        stayersA: const [],
        stayersB: stayers,
        capA: 4,
        capB: 0,
      );
      expect(ids(r.entering).toSet().containsAll(['C', 'D']), isTrue);
    });

    test('ninguém é pulado duas vezes seguidas', () {
      var queue = [
        bp('A', 60), bp('B', 60), bp('C', 60), bp('D', 60),
        bp('E', 85), bp('F', 85), bp('G', 85), bp('H', 85),
      ];
      var skipped = <String>{};
      final skippedTwice = <String>[];
      for (int round = 0; round < 4 && queue.length > 4; round++) {
        final r = QueueBalancer.pickEntering(
          queue: q(queue, skipped: skipped),
          stayersA: const [],
          stayersB: stayers,
          capA: 4,
          capB: 0,
        );
        for (final id in r.skippedIds) {
          if (skipped.contains(id)) skippedTwice.add(id);
        }
        final enterIds = ids(r.entering).toSet();
        skipped = {...skipped.difference(enterIds), ...r.skippedIds};
        queue = queue.where((p) => !enterIds.contains(p.id)).toList();
        // quem saiu volta para o fim
        queue.addAll(r.entering);
      }
      expect(skippedTwice, isEmpty);
    });

    test('ganho pequeno não mexe na fila', () {
      final queue = [
        bp('A', 80), bp('B', 80), bp('C', 80), bp('D', 80),
        bp('E', 80.5), bp('F', 80.5),
      ];
      final r = QueueBalancer.pickEntering(
        queue: q(queue),
        stayersA: const [],
        stayersB: stayers,
        capA: 4,
        capB: 0,
      );
      expect(ids(r.entering), ['A', 'B', 'C', 'D']);
      expect(r.changed, isFalse);
    });

    test('é determinístico (preview = confirmação)', () {
      final queue = [
        bp('A', 60), bp('B', 61), bp('C', 62), bp('D', 63),
        bp('E', 85), bp('F', 88), bp('G', 70),
      ];
      final a = QueueBalancer.pickEntering(
        queue: q(queue), stayersA: const [], stayersB: stayers, capA: 4, capB: 0);
      final b = QueueBalancer.pickEntering(
        queue: q(queue), stayersA: const [], stayersB: stayers, capA: 4, capB: 0);
      expect(ids(a.entering), ids(b.entering));
      expect(a.skippedIds, b.skippedIds);
    });

    test('poucas vagas: só a última é flexível, o primeiro da fila é garantido', () {
      final queue = [bp('A', 60), bp('B', 60), bp('C', 85)];
      final r = QueueBalancer.pickEntering(
        queue: q(queue),
        stayersA: const [],
        stayersB: stayers,
        capA: 2,
        capB: 0,
      );
      expect(ids(r.entering), ['A', 'C']);
      expect(r.skippedIds, ['B']);
    });
  });
}
