import 'dart:math';

import 'player_identity.dart';

/// Campo na lista de presentes indicando que o jogador está marcado como
/// coringa nesta pelada (mesmo padrão do campo `'desistiu'`).
const String kCoringaField = 'coringa';

/// Campo indicando que o coringa está descansando na próxima partida.
/// Descansar não desativa o estado de coringa e mantém o lugar dele na fila.
const String kCoringaRestingField = 'coringa_descansando';

/// Campo indicando que o organizador ativou coringa para um jogador que estava
/// em campo. A mudança só passa a valer no fim da partida.
const String kCoringaPendingField = 'coringa_pendente';

/// Resultado da distribuição de coringas entre os dois times.
class CoringaDistribution {
  final List<Map<String, dynamic>> toRed;
  final List<Map<String, dynamic>> toWhite;
  final List<Map<String, dynamic>> waiting;

  const CoringaDistribution({
    required this.toRed,
    required this.toWhite,
    required this.waiting,
  });

  List<Map<String, dynamic>> get entering => [...toRed, ...toWhite];
}

/// Resultado de ligar/desligar o estado de coringa de um jogador.
class CoringaToggleResult {
  final List<Map<String, dynamic>> presentPlayers;
  final bool appliedImmediately;
  final bool blocked;

  const CoringaToggleResult({
    required this.presentPlayers,
    required this.appliedImmediately,
    required this.blocked,
  });
}

/// Cálculos puros da regra SH11 (jogador coringa).
///
/// Sem dependência de Flutter, banco de dados ou SharedPreferences.
class CoringaCalculator {
  CoringaCalculator._();

  // ───────────────────────── Estado do jogador ─────────────────────────

  /// Verdadeiro se o mapa do jogador carrega a marca `coringa == true`,
  /// mesmo que a fila de coringas esteja temporariamente desativada na pelada.
  static bool isCoringaMarked(Map<String, dynamic> player) =>
      player[kCoringaField] == true;

  /// Verdadeiro se o jogador atua como coringa agora (marca ligada E fila
  /// de coringas ativada na pelada).
  static bool isCoringa(
    Map<String, dynamic> player, {
    bool coringaEnabled = true,
  }) =>
      coringaEnabled && isCoringaMarked(player);

  /// Verdadeiro se o jogador está descansando (não entra até ser liberado,
  /// mas mantém seu lugar na fila de coringas).
  static bool isCoringaResting(Map<String, dynamic> player) =>
      player[kCoringaRestingField] == true;

  /// Verdadeiro se o jogador foi marcado como coringa enquanto estava em campo
  /// e aguarda o fim da partida para ir para a fila de coringas.
  static bool isCoringaPending(Map<String, dynamic> player) =>
      player[kCoringaPendingField] == true;

  /// Verdadeiro se o jogador conta como normal no momento.
  static bool isNormalPlayer(
    Map<String, dynamic> player, {
    bool coringaEnabled = true,
  }) =>
      !isCoringa(player, coringaEnabled: coringaEnabled);

  // ───────────────────────── Filtros e vagas ─────────────────────────

  /// Retorna apenas os jogadores normais da lista.
  static List<Map<String, dynamic>> normalPlayers(
    List<Map<String, dynamic>> players, {
    bool coringaEnabled = true,
  }) =>
      players
          .where((p) => isNormalPlayer(p, coringaEnabled: coringaEnabled))
          .toList();

  /// Retorna apenas os coringas ativos da lista.
  static List<Map<String, dynamic>> coringaPlayers(
    List<Map<String, dynamic>> players, {
    bool coringaEnabled = true,
  }) =>
      players
          .where((p) => isCoringa(p, coringaEnabled: coringaEnabled))
          .toList();

  /// Quantidade de jogadores normais em [players].
  static int normalCount(
    List<Map<String, dynamic>> players, {
    bool coringaEnabled = true,
  }) =>
      players
          .where((p) => isNormalPlayer(p, coringaEnabled: coringaEnabled))
          .length;

  /// Quantidade de vagas abertas para jogadores normais em [team],
  /// desconsiderando coringas (eles são sempre jogadores a mais).
  static int normalOpenSlots(
    List<Map<String, dynamic>> team, {
    required int totalPlayers,
    bool coringaEnabled = true,
  }) {
    final open =
        totalPlayers - normalCount(team, coringaEnabled: coringaEnabled);
    return open < 0 ? 0 : open;
  }

  /// Fila normal: presentes que não desistiram, são normais e estão fora de
  /// campo, na ordem de chegada/fila.
  static List<Map<String, dynamic>> normalQueue(
    List<Map<String, dynamic>> presentPlayers, {
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    bool coringaEnabled = true,
  }) {
    final inField = _idsOf(teamRed)..addAll(_idsOf(teamWhite));
    return presentPlayers
        .where((p) =>
            p['desistiu'] != true &&
            !inField.contains(playerIdFromObject(p)) &&
            isNormalPlayer(p, coringaEnabled: coringaEnabled))
        .toList();
  }

  /// Fila de coringas: presentes que não desistiram, são coringas ativos e
  /// estão fora de campo, na ordem própria.
  ///
  /// Quando [excludeResting] é `true`, remove quem está descansando.
  static List<Map<String, dynamic>> coringaQueue(
    List<Map<String, dynamic>> presentPlayers, {
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    bool coringaEnabled = true,
    bool excludeResting = false,
  }) {
    if (!coringaEnabled) return const [];
    final inField = _idsOf(teamRed)..addAll(_idsOf(teamWhite));
    return presentPlayers
        .where((p) =>
            p['desistiu'] != true &&
            !inField.contains(playerIdFromObject(p)) &&
            isCoringa(p, coringaEnabled: true) &&
            (!excludeResting || !isCoringaResting(p)))
        .toList();
  }

  /// Próximo coringa disponível para entrar no meio da partida (troca SH8 ou
  /// adição manual). Ignora quem está descansando.
  static Map<String, dynamic>? nextWaitingCoringa(
    List<Map<String, dynamic>> presentPlayers, {
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    bool coringaEnabled = true,
  }) {
    final queue = coringaQueue(
      presentPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      coringaEnabled: coringaEnabled,
      excludeResting: true,
    );
    return queue.isEmpty ? null : queue.first;
  }

  /// Verdadeiro se ainda cabe mais um coringa em [team] sem ultrapassar
  /// [maxPerTeam].
  static bool canAddCoringaToTeam(
    List<Map<String, dynamic>> team, {
    required int maxPerTeam,
    bool coringaEnabled = true,
  }) {
    if (!coringaEnabled || maxPerTeam <= 0) return false;
    return coringaPlayers(team, coringaEnabled: true).length < maxPerTeam;
  }

  // ───────────────────────── Seleção e distribuição ─────────────────────────

  /// Seleciona quem entra da fila de coringas para preencher as vagas livres
  /// (até [maxPerTeam] por time).
  ///
  /// Regras:
  /// - [justExitedCoringas] vão para o fim da fila antes da seleção. Assim,
  ///   se houver outro coringa esperando, ele entra antes; se NÃO houver outro
  ///   coringas esperando, o que acabou de sair volta (salvo se descansando).
  /// - Descanso: quem está descansando (`coringa_descansando == true` ou em
  ///   [restingIds]) mantém seu lugar na fila e reserva a própria vaga, de modo
  ///   que nenhum outro coringa entra no lugar dele automaticamente.
  static List<Map<String, dynamic>> selectEnteringCoringas({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    required int maxPerTeam,
    bool coringaEnabled = true,
    List<Map<String, dynamic>> justExitedCoringas = const [],
    Set<String> restingIds = const {},
  }) {
    if (!coringaEnabled || maxPerTeam <= 0) return const [];

    final capRed = max(
      0,
      maxPerTeam - coringaPlayers(teamRed, coringaEnabled: true).length,
    );
    final capWhite = max(
      0,
      maxPerTeam - coringaPlayers(teamWhite, coringaEnabled: true).length,
    );
    final totalSlots = capRed + capWhite;
    if (totalSlots == 0) return const [];

    final ordered = justExitedCoringas.isEmpty
        ? presentPlayers
        : sendCoringasToQueueEnd(presentPlayers, justExitedCoringas);

    final fullQueue = coringaQueue(
      ordered,
      teamRed: teamRed,
      teamWhite: teamWhite,
      coringaEnabled: true,
      excludeResting: false,
    );

    final reserved = fullQueue.take(totalSlots);
    return reserved.where((p) {
      final id = playerIdFromObject(p);
      return !isCoringaResting(p) && !restingIds.contains(id);
    }).toList();
  }

  /// Soma das forças dos jogadores NORMAIS de [team]. Coringas nunca entram
  /// no cálculo de força/equilíbrio.
  static double normalTeamStrength(
    List<Map<String, dynamic>> team, {
    required double Function(Map<String, dynamic>) ratingOf,
    bool coringaEnabled = true,
  }) {
    double sum = 0;
    for (final p in team) {
      if (isNormalPlayer(p, coringaEnabled: coringaEnabled)) {
        sum += ratingOf(p);
      }
    }
    return sum;
  }

  /// Distribui [enteringCoringas] entre vermelho e branco, respeitando
  /// [maxPerTeam] por time:
  /// - 1 coringa: vai para o time mais fraco (menor força dos normais).
  /// - 2+: distribuídos por igual entre os times, o mais forte no time mais
  ///   fraco (baseado apenas na força dos jogadores normais).
  static CoringaDistribution distributeCoringas({
    required List<Map<String, dynamic>> enteringCoringas,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    required int maxPerTeam,
    required double Function(Map<String, dynamic>) ratingOf,
    bool coringaEnabled = true,
  }) {
    if (!coringaEnabled || maxPerTeam <= 0 || enteringCoringas.isEmpty) {
      return CoringaDistribution(
        toRed: const [],
        toWhite: const [],
        waiting: List<Map<String, dynamic>>.from(enteringCoringas),
      );
    }

    int countRed = coringaPlayers(teamRed, coringaEnabled: true).length;
    int countWhite = coringaPlayers(teamWhite, coringaEnabled: true).length;
    final capRed = max(0, maxPerTeam - countRed);
    final capWhite = max(0, maxPerTeam - countWhite);
    final totalSlots = capRed + capWhite;

    final selected = enteringCoringas.take(totalSlots).toList()
      ..sort((a, b) => ratingOf(b).compareTo(ratingOf(a)));
    final waiting = enteringCoringas.skip(totalSlots).toList();

    final strengthRed = normalTeamStrength(
      teamRed,
      ratingOf: ratingOf,
      coringaEnabled: true,
    );
    final strengthWhite = normalTeamStrength(
      teamWhite,
      ratingOf: ratingOf,
      coringaEnabled: true,
    );

    final toRed = <Map<String, dynamic>>[];
    final toWhite = <Map<String, dynamic>>[];
    int leftRed = capRed;
    int leftWhite = capWhite;

    for (final p in selected) {
      final canRed = leftRed > 0;
      final canWhite = leftWhite > 0;
      if (!canRed && !canWhite) {
        waiting.add(p);
        continue;
      }

      final bool goRed;
      if (canRed && !canWhite) {
        goRed = true;
      } else if (!canRed && canWhite) {
        goRed = false;
      } else if (countRed != countWhite) {
        // Distribui por igual: coloca no time com menos coringas.
        goRed = countRed < countWhite;
      } else {
        // Mesma quantidade de coringas: vai para o time normal mais fraco.
        goRed = strengthRed <= strengthWhite;
      }

      if (goRed) {
        toRed.add(p);
        countRed++;
        leftRed--;
      } else {
        toWhite.add(p);
        countWhite++;
        leftWhite--;
      }
    }

    return CoringaDistribution(
      toRed: toRed,
      toWhite: toWhite,
      waiting: waiting,
    );
  }

  /// Atalho que une [selectEnteringCoringas] e [distributeCoringas] em uma
  /// única chamada.
  static CoringaDistribution planCoringasForNextMatch({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    required int maxPerTeam,
    required double Function(Map<String, dynamic>) ratingOf,
    bool coringaEnabled = true,
    List<Map<String, dynamic>> justExitedCoringas = const [],
    Set<String> restingIds = const {},
  }) {
    final entering = selectEnteringCoringas(
      presentPlayers: presentPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      maxPerTeam: maxPerTeam,
      coringaEnabled: coringaEnabled,
      justExitedCoringas: justExitedCoringas,
      restingIds: restingIds,
    );
    return distributeCoringas(
      enteringCoringas: entering,
      teamRed: teamRed,
      teamWhite: teamWhite,
      maxPerTeam: maxPerTeam,
      ratingOf: ratingOf,
      coringaEnabled: coringaEnabled,
    );
  }

  // ───────────────────────── Fim de partida / fila ─────────────────────────

  /// Remove todos os coringas de [team] e retorna apenas os normais.
  static List<Map<String, dynamic>> removeCoringasFromTeam(
    List<Map<String, dynamic>> team, {
    bool coringaEnabled = true,
  }) =>
      normalPlayers(team, coringaEnabled: coringaEnabled);

  /// Extrai todos os coringas de [team] (por exemplo, ao fim da partida).
  static List<Map<String, dynamic>> extractCoringasFromTeam(
    List<Map<String, dynamic>> team, {
    bool coringaEnabled = true,
  }) =>
      coringaPlayers(team, coringaEnabled: coringaEnabled);

  /// Move os [coringas] para o fim de [presentPlayers] preservando a ordem
  /// relativa entre eles.
  static List<Map<String, dynamic>> sendCoringasToQueueEnd(
    List<Map<String, dynamic>> presentPlayers,
    List<Map<String, dynamic>> coringas,
  ) {
    final list = _clonePlayers(presentPlayers);
    for (final c in coringas) {
      final id = playerIdFromObject(c);
      final idx = list.indexWhere((p) => playerIdFromObject(p) == id);
      if (idx != -1) {
        list.add(list.removeAt(idx));
      }
    }
    return list;
  }

  // ───────────────────────── Liga / desliga / descanso ─────────────────────────

  /// Liga ou desliga o estado de coringa de [playerId].
  ///
  /// Regras:
  /// - Ativar esperando na fila: marca `coringa = true` e move para o fim da
  ///   fila de coringas (`appliedImmediately = true`).
  /// - Ativar em campo: marca `coringa_pendente = true`; só passa a valer no
  ///   fim da partida (`appliedImmediately = false`).
  /// - Desativar em campo durante a partida (`!allowDeactivateInField`):
  ///   bloqueado (`blocked = true`).
  /// - Desativar esperando na fila (ou no fim da partida, com
  ///   `allowDeactivateInField = true`): desmarca e move para o fim da fila
  ///   normal (`appliedImmediately = true`).
  static CoringaToggleResult toggleCoringa({
    required List<Map<String, dynamic>> presentPlayers,
    required String playerId,
    required bool value,
    required bool isInField,
    bool allowDeactivateInField = false,
  }) {
    final list = _clonePlayers(presentPlayers);
    final idx = list.indexWhere((p) => playerIdFromObject(p) == playerId);
    if (idx == -1) {
      return CoringaToggleResult(
        presentPlayers: list,
        appliedImmediately: false,
        blocked: false,
      );
    }

    if (value) {
      if (isInField) {
        list[idx][kCoringaPendingField] = true;
        return CoringaToggleResult(
          presentPlayers: list,
          appliedImmediately: false,
          blocked: false,
        );
      }
      final player = list.removeAt(idx);
      player[kCoringaField] = true;
      player[kCoringaPendingField] = false;
      player[kCoringaRestingField] = false;
      list.add(player);
      return CoringaToggleResult(
        presentPlayers: list,
        appliedImmediately: true,
        blocked: false,
      );
    }

    // Desativar coringa.
    if (isInField && !allowDeactivateInField) {
      return CoringaToggleResult(
        presentPlayers: list,
        appliedImmediately: false,
        blocked: true,
      );
    }

    final player = list.removeAt(idx);
    player[kCoringaField] = false;
    player[kCoringaPendingField] = false;
    player[kCoringaRestingField] = false;
    list.add(player);
    return CoringaToggleResult(
      presentPlayers: list,
      appliedImmediately: true,
      blocked: false,
    );
  }

  /// Efetiva no fim da partida os jogadores que tiveram `coringa_pendente`
  /// ativado em campo: marca `coringa = true`, limpa a pendência e move cada
  /// um para o fim da fila.
  static List<Map<String, dynamic>> applyPendingCoringas(
    List<Map<String, dynamic>> presentPlayers,
  ) {
    final list = _clonePlayers(presentPlayers);
    final pendingIds = <String>[];
    for (final p in list) {
      if (isCoringaPending(p)) {
        p[kCoringaField] = true;
        p[kCoringaPendingField] = false;
        p[kCoringaRestingField] = false;
        pendingIds.add(playerIdFromObject(p));
      }
    }
    for (final id in pendingIds) {
      final idx = list.indexWhere((p) => playerIdFromObject(p) == id);
      if (idx != -1) {
        list.add(list.removeAt(idx));
      }
    }
    return list;
  }

  /// Define descanso para um coringa específico sem alterar sua posição na fila
  /// e sem desativar o estado de coringa.
  static List<Map<String, dynamic>> setCoringaResting(
    List<Map<String, dynamic>> presentPlayers,
    String playerId,
    bool resting,
  ) {
    final list = _clonePlayers(presentPlayers);
    final idx = list.indexWhere((p) => playerIdFromObject(p) == playerId);
    if (idx != -1 && isCoringaMarked(list[idx])) {
      list[idx][kCoringaRestingField] = resting;
    }
    return list;
  }

  /// Define descanso para todos os coringas marcados sem alterar a ordem da
  /// fila e sem desativar o estado de coringa.
  static List<Map<String, dynamic>> setAllCoringasResting(
    List<Map<String, dynamic>> presentPlayers,
    bool resting,
  ) {
    final list = _clonePlayers(presentPlayers);
    for (final p in list) {
      if (isCoringaMarked(p)) {
        p[kCoringaRestingField] = resting;
      }
    }
    return list;
  }

  /// Desativa a fila de coringa na pelada (SH11 item 16):
  /// move quem era coringa para o fim da fila normal e limpa descanso/pendência,
  /// mas preserva `coringa = true` para lembrar as marcas caso a fila seja
  /// reativada depois.
  static List<Map<String, dynamic>> deactivateCoringaQueueForSession(
    List<Map<String, dynamic>> presentPlayers,
  ) {
    final list = _clonePlayers(presentPlayers);
    final markedIds = <String>[];
    for (final p in list) {
      if (isCoringaMarked(p) || isCoringaPending(p)) {
        p[kCoringaRestingField] = false;
        p[kCoringaPendingField] = false;
        markedIds.add(playerIdFromObject(p));
      }
    }
    for (final id in markedIds) {
      final idx = list.indexWhere((p) => playerIdFromObject(p) == id);
      if (idx != -1) {
        list.add(list.removeAt(idx));
      }
    }
    return list;
  }

  // ───────────────────────── Internos ─────────────────────────

  static Set<String> _idsOf(List<Map<String, dynamic>> players) => {
        for (final p in players) playerIdFromObject(p),
      };

  static List<Map<String, dynamic>> _clonePlayers(
    List<Map<String, dynamic>> players,
  ) =>
      [for (final p in players) Map<String, dynamic>.from(p)];
}
