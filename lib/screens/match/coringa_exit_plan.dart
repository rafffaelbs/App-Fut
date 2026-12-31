import '../../utils/coringa_calculator.dart';

/// Plano determinístico de fim de partida para coringas (SH11).
///
/// A mesma função [planCoringaEndOfMatch] é usada na prévia do diálogo de
/// encerramento ("Entra:") e na confirmação, garantindo que quem aparece na
/// prévia seja exatamente quem entra ou continua em campo.
class CoringaEndOfMatchPlan {
  final List<Map<String, dynamic>> toRed;
  final List<Map<String, dynamic>> toWhite;

  /// Lista de coringas que entram/continuam sem atribuir lado (usada quando o
  /// lado ainda não é conhecido: "misturar" ou dividir após empate).
  final List<Map<String, dynamic>> enteringNoSide;

  /// Lista de `presentPlayers` já atualizada (pendências aplicadas, descanso
  /// limpo/marcado e coringas que saíram movidos para o fim da fila).
  final List<Map<String, dynamic>> updatedPresentPlayers;

  /// Estado final de `coringaEnabled` após aplicar eventual desativação pendente.
  final bool coringaEnabledAfter;

  const CoringaEndOfMatchPlan({
    required this.toRed,
    required this.toWhite,
    required this.enteringNoSide,
    required this.updatedPresentPlayers,
    required this.coringaEnabledAfter,
  });

  List<Map<String, dynamic>> get entering => [...toRed, ...toWhite];
  bool get hasEntering =>
      toRed.isNotEmpty || toWhite.isNotEmpty || enteringNoSide.isNotEmpty;
}

/// Calcula o plano completo de coringas no fim da partida sem mutar as listas
/// recebidas.
CoringaEndOfMatchPlan planCoringaEndOfMatch({
  required bool coringaEnabled,
  required bool pendingCoringaQueueDisable,
  required int coringaMaxPerTeam,
  required List<Map<String, dynamic>> presentPlayers,
  required List<Map<String, dynamic>> nextTeamRed,
  required List<Map<String, dynamic>> nextTeamWhite,
  required List<Map<String, dynamic>> exitingCoringas,
  required bool restCoringas,
  required double Function(Map<String, dynamic>) ratingOf,
}) {
  final clonedPresent = [
    for (final p in presentPlayers) Map<String, dynamic>.from(p),
  ];

  if (!coringaEnabled) {
    return CoringaEndOfMatchPlan(
      toRed: const [],
      toWhite: const [],
      enteringNoSide: const [],
      updatedPresentPlayers: clonedPresent,
      coringaEnabledAfter: false,
    );
  }

  // 1. Efetiva quem virou coringa enquanto jogava (coringa pendente).
  var updated = CoringaCalculator.applyPendingCoringas(clonedPresent);

  // 2. Desativação pendente da fila de coringa (SH11 item 16).
  if (pendingCoringaQueueDisable) {
    updated = CoringaCalculator.deactivateCoringaQueueForSession(updated);
    return CoringaEndOfMatchPlan(
      toRed: const [],
      toWhite: const [],
      enteringNoSide: const [],
      updatedPresentPlayers: updated,
      coringaEnabledAfter: false,
    );
  }

  // 3. Descanso de coringa (SH11 item 14): vale apenas para a partida seguinte.
  //    (a) Limpa somente o descanso que já foi cumprido na partida que acabou.
  updated = updated.map((p) {
    if (p['coringa_descanso_usado'] == true) {
      final copy = Map<String, dynamic>.from(p);
      copy.remove(kCoringaRestingField);
      copy.remove('coringa_descanso_usado');
      return copy;
    }
    return p;
  }).toList();

  //    (b) Se a caixa "Coringas descansam na próxima" foi marcada, marca todos
  //        os coringas para descansar na próxima partida.
  if (restCoringas) {
    updated = CoringaCalculator.setAllCoringasResting(updated, true)
        .map((p) =>
            Map<String, dynamic>.from(p)..remove('coringa_descanso_usado'))
        .toList();
  }

  // 4. Coringas que saíram vão para o fim da fila de coringas (se não houver
  //    outro esperando, o que saiu volta, salvo se descansando).
  if (exitingCoringas.isNotEmpty) {
    updated = CoringaCalculator.sendCoringasToQueueEnd(
      updated,
      exitingCoringas,
    );
  }

  // 5. Seleciona e distribui os próximos coringas sobre os times normais.
  final selected = CoringaCalculator.selectEnteringCoringas(
    presentPlayers: updated,
    teamRed: nextTeamRed,
    teamWhite: nextTeamWhite,
    maxPerTeam: coringaMaxPerTeam,
    coringaEnabled: true,
  );
  final dist = CoringaCalculator.distributeCoringas(
    enteringCoringas: selected,
    teamRed: nextTeamRed,
    teamWhite: nextTeamWhite,
    maxPerTeam: coringaMaxPerTeam,
    ratingOf: ratingOf,
    coringaEnabled: true,
  );

  // 6. Marca que o descanso ativo agora está sendo cumprido nesta partida
  //    (será limpo no fim dela).
  updated = updated.map((p) {
    if (CoringaCalculator.isCoringaResting(p)) {
      return {...p, 'coringa_descanso_usado': true};
    }
    return p;
  }).toList();

  return CoringaEndOfMatchPlan(
    toRed: dist.toRed,
    toWhite: dist.toWhite,
    enteringNoSide: selected,
    updatedPresentPlayers: updated,
    coringaEnabledAfter: true,
  );
}
