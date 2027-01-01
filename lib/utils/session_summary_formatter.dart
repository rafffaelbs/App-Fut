/// Utilitário puro (sem dependência de plataforma ou banco) para montar
/// o resumo da pelada em texto para o WhatsApp e extrair destaques para
/// as imagens de compartilhamento (completa e stories).
///
/// Usa exclusivamente os números já calculados pelo app, sem alterar
/// fórmulas dos calculators.
library;

String formatSessionDatePtBr(DateTime date) {
  final day = date.day.toString().padLeft(2, '0');
  final month = date.month.toString().padLeft(2, '0');
  final year = date.year.toString();
  return '$day/$month/$year';
}

/// Encontra a data mais representativa das partidas caso [explicitDate] seja nula.
DateTime? inferSessionDateFromMatches(List<Map<String, dynamic>> matches) {
  for (final match in matches) {
    final raw = match['date'] ?? match['startTime'] ?? match['timestamp'];
    if (raw is DateTime) return raw;
    if (raw is String && raw.isNotEmpty) {
      final parsed = DateTime.tryParse(raw);
      if (parsed != null) return parsed;
    }
  }
  return null;
}

/// Retorna a lista de artilheiros ordenada por gols decrescente (somente `goals > 0`).
List<Map<String, dynamic>> topScorersFromLeaderboard(
  List<Map<String, dynamic>> leaderboard, {
  int limit = 5,
}) {
  final scorers = leaderboard
      .where((p) => ((p['goals'] as num?)?.toInt() ?? 0) > 0)
      .toList();
  scorers.sort((a, b) {
    final cmpGoals = ((b['goals'] as num?)?.toInt() ?? 0)
        .compareTo((a['goals'] as num?)?.toInt() ?? 0);
    if (cmpGoals != 0) return cmpGoals;
    return ((b['nota'] as num?)?.toDouble() ?? 0)
        .compareTo((a['nota'] as num?)?.toDouble() ?? 0);
  });
  if (limit > 0 && scorers.length > limit) {
    return scorers.sublist(0, limit);
  }
  return scorers;
}

/// Retorna a lista de líderes de assistência ordenada por assistências decrescente
/// (somente `assists > 0`).
List<Map<String, dynamic>> topAssistersFromLeaderboard(
  List<Map<String, dynamic>> leaderboard, {
  int limit = 5,
}) {
  final assisters = leaderboard
      .where((p) => ((p['assists'] as num?)?.toInt() ?? 0) > 0)
      .toList();
  assisters.sort((a, b) {
    final cmpAst = ((b['assists'] as num?)?.toInt() ?? 0)
        .compareTo((a['assists'] as num?)?.toInt() ?? 0);
    if (cmpAst != 0) return cmpAst;
    return ((b['nota'] as num?)?.toDouble() ?? 0)
        .compareTo((a['nota'] as num?)?.toDouble() ?? 0);
  });
  if (limit > 0 && assisters.length > limit) {
    return assisters.sublist(0, limit);
  }
  return assisters;
}

/// Retorna as maiores notas da pelada ordenadas de forma decrescente.
List<Map<String, dynamic>> topRatingsFromLeaderboard(
  List<Map<String, dynamic>> leaderboard, {
  int limit = 5,
}) {
  final rated = List<Map<String, dynamic>>.from(leaderboard);
  rated.sort((a, b) {
    final cmpNota = ((b['nota'] as num?)?.toDouble() ?? 0)
        .compareTo((a['nota'] as num?)?.toDouble() ?? 0);
    if (cmpNota != 0) return cmpNota;
    final gaA = ((a['goals'] as num?)?.toInt() ?? 0) +
        ((a['assists'] as num?)?.toInt() ?? 0);
    final gaB = ((b['goals'] as num?)?.toInt() ?? 0) +
        ((b['assists'] as num?)?.toInt() ?? 0);
    return gaB.compareTo(gaA);
  });
  if (limit > 0 && rated.length > limit) {
    return rated.sublist(0, limit);
  }
  return rated;
}

/// Monta o texto de resumo da pelada pronto para enviar no WhatsApp.
///
/// Inclui:
/// - Nome e data da pelada
/// - Placar de cada partida
/// - Artilheiros
/// - Assistências
/// - Goleiros (quando houver)
/// - Maiores notas
String buildSessionWhatsAppSummary({
  required String sessionName,
  DateTime? sessionDate,
  required List<Map<String, dynamic>> matches,
  required List<Map<String, dynamic>> leaderboard,
  List<Map<String, dynamic>> gkLeaderboard = const [],
  int highlightLimit = 5,
}) {
  final resolvedTitle =
      sessionName.trim().isNotEmpty ? sessionName.trim() : 'Pelada';
  final resolvedDate = sessionDate ?? inferSessionDateFromMatches(matches);
  final buffer = StringBuffer();

  buffer.writeln('🏆 *$resolvedTitle*');
  if (resolvedDate != null) {
    buffer.writeln('📅 ${formatSessionDatePtBr(resolvedDate)}');
  }
  buffer.writeln('🏟️ ${matches.length} ${matches.length == 1 ? 'partida' : 'partidas'}');

  // Placares
  if (matches.isNotEmpty) {
    buffer.writeln();
    buffer.writeln('*Placares:*');
    for (var i = 0; i < matches.length; i++) {
      final m = matches[i];
      final scoreRed = (m['scoreRed'] as num?)?.toInt() ??
          (m['team_a_score'] as num?)?.toInt() ??
          0;
      final scoreWhite = (m['scoreWhite'] as num?)?.toInt() ??
          (m['team_b_score'] as num?)?.toInt() ??
          0;
      buffer.writeln('• Jogo ${i + 1}: Vermelho $scoreRed x $scoreWhite Branco');
    }
  }

  // Artilheiros
  final scorers = topScorersFromLeaderboard(leaderboard, limit: highlightLimit);
  buffer.writeln();
  buffer.writeln('⚽ *Artilheiros:*');
  if (scorers.isEmpty) {
    buffer.writeln('• Nenhum gol registrado');
  } else {
    for (var i = 0; i < scorers.length; i++) {
      final p = scorers[i];
      final name = (p['name'] ?? 'Jogador').toString();
      final goals = (p['goals'] as num?)?.toInt() ?? 0;
      final label = goals == 1 ? 'gol' : 'gols';
      buffer.writeln('${i + 1}. $name — $goals $label');
    }
  }

  // Assistências
  final assisters =
      topAssistersFromLeaderboard(leaderboard, limit: highlightLimit);
  buffer.writeln();
  buffer.writeln('👟 *Assistências:*');
  if (assisters.isEmpty) {
    buffer.writeln('• Nenhuma assistência registrada');
  } else {
    for (var i = 0; i < assisters.length; i++) {
      final p = assisters[i];
      final name = (p['name'] ?? 'Jogador').toString();
      final assists = (p['assists'] as num?)?.toInt() ?? 0;
      final label = assists == 1 ? 'assistência' : 'assistências';
      buffer.writeln('${i + 1}. $name — $assists $label');
    }
  }

  // Goleiros
  if (gkLeaderboard.isNotEmpty) {
    final gks = List<Map<String, dynamic>>.from(gkLeaderboard);
    gks.sort((a, b) => ((b['nota'] as num?)?.toDouble() ?? 0)
        .compareTo((a['nota'] as num?)?.toDouble() ?? 0));
    buffer.writeln();
    buffer.writeln('🧤 *Goleiros:*');
    for (var i = 0; i < gks.length; i++) {
      final g = gks[i];
      final name = (g['name'] ?? 'Goleiro').toString();
      final games = (g['games'] as num?)?.toInt() ?? 0;
      final cs = (g['clean_sheets'] as num?)?.toInt() ?? 0;
      final conceded = (g['conceded'] as num?)?.toInt() ?? 0;
      final nota = ((g['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);
      final jLabel = games == 1 ? 'jogo' : 'jogos';
      buffer.writeln(
        '${i + 1}. $name — $games $jLabel · $cs CS · $conceded GS · Nota $nota',
      );
    }
  }

  // Maiores notas
  final ratings = topRatingsFromLeaderboard(leaderboard, limit: highlightLimit);
  if (ratings.isNotEmpty) {
    buffer.writeln();
    buffer.writeln('⭐ *Maiores notas:*');
    for (var i = 0; i < ratings.length; i++) {
      final p = ratings[i];
      final name = (p['name'] ?? 'Jogador').toString();
      final nota = ((p['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);
      buffer.writeln('${i + 1}. $name — $nota');
    }
  }

  return buffer.toString().trimRight();
}
