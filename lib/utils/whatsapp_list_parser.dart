import 'dart:math' as math;

import 'duplicate_detector.dart';

/// Normaliza nome para comparação da lista do WhatsApp:
/// ignora acentos, maiúsculas, `✅` (e variantes de check) e espaços extras.
String normalizeWhatsappName(String input) {
  final withoutChecks = input.replaceAll(RegExp(r'[✅✓☑✔]'), ' ');
  return DuplicateDetector.normalizeName(withoutChecks);
}

/// Remove símbolos de check do nome exibido/criado, preservando acentos e caixa.
String cleanWhatsappDisplayName(String input) {
  return input
      .replaceAll(RegExp(r'[✅✓☑✔]'), '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}

/// Item bruto lido de uma linha numerada da lista do WhatsApp.
class WhatsappListEntry {
  final String rawLine;
  final int number;
  final String name;
  final bool hasCheckmark;
  final bool isSubstitute;

  const WhatsappListEntry({
    required this.rawLine,
    required this.number,
    required this.name,
    this.hasCheckmark = false,
    this.isSubstitute = false,
  });

  String get normalizedName => normalizeWhatsappName(name);
}

/// Parser puro para listas coladas do WhatsApp.
///
/// Regras:
/// - Só contam linhas que começam com número (ex.: `1. Ana`, `3. Beto✅`).
/// - Título, horário (`09:00 as 12:00`), local, regras (`>`) e separadores
///   (`---`) são ignorados.
/// - Número sem nome é ignorado. Pular um número não é problema.
/// - Seção "Suplentes" (sem diferenciar maiúsculas/acentos) marca os itens
///   seguintes com `isSubstitute = true`.
class WhatsappListParser {
  const WhatsappListParser._();

  // Aceita `1. Nome`, `1) Nome`, `1 - Nome`, `1 Nome`.
  // Não casa `09:00 as 12:00` porque `:` não está na classe de separadores.
  static final RegExp _numberedLineRegex =
      RegExp(r'^\s*(\d+)\s*(?:[.)\-–—]+|\s+)\s*(.*)$');

  static final RegExp _checkmarkRegex = RegExp(r'[✅✓☑✔]');

  static bool _isSubstitutesHeader(String line) {
    final trimmed = line.trim();
    if (trimmed.isEmpty) return false;
    final norm = normalizeWhatsappName(trimmed)
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return norm == 'suplentes' ||
        norm == 'suplente' ||
        norm == 'lista de suplentes' ||
        norm == 'lista suplentes' ||
        norm == 'reservas';
  }

  static List<WhatsappListEntry> parse(String text) {
    if (text.trim().isEmpty) return const [];

    final entries = <WhatsappListEntry>[];
    bool inSubstitutes = false;

    for (final rawLine in text.split(RegExp(r'\r?\n'))) {
      final trimmed = rawLine.trim();
      if (trimmed.isEmpty) continue;

      if (trimmed.startsWith('>')) continue;

      if (_isSubstitutesHeader(trimmed)) {
        inSubstitutes = true;
        continue;
      }

      final match = _numberedLineRegex.firstMatch(rawLine);
      if (match == null) continue;

      final number = int.tryParse(match.group(1) ?? '');
      if (number == null) continue;

      final rawNamePart = match.group(2) ?? '';
      final hasCheck = _checkmarkRegex.hasMatch(rawNamePart);
      final cleanedName = cleanWhatsappDisplayName(rawNamePart);
      if (cleanedName.isEmpty) continue;

      entries.add(
        WhatsappListEntry(
          rawLine: rawLine,
          number: number,
          name: cleanedName,
          hasCheckmark: hasCheck,
          isSubstitute: inSubstitutes,
        ),
      );
    }

    return entries;
  }
}

enum WhatsappMatchStatus {
  matched,
  similar,
  notFound,
}

class WhatsappMatchCandidate {
  final Map<String, dynamic> player;
  final double score;

  const WhatsappMatchCandidate({
    required this.player,
    required this.score,
  });
}

class WhatsappMatchResult {
  final WhatsappListEntry entry;
  final WhatsappMatchStatus status;
  final Map<String, dynamic>? matchedPlayer;
  final List<WhatsappMatchCandidate> candidates;
  final bool matchedByAlias;

  const WhatsappMatchResult({
    required this.entry,
    required this.status,
    this.matchedPlayer,
    this.candidates = const [],
    this.matchedByAlias = false,
  });
}

/// Classifica os nomes lidos da lista em:
/// - **reconhecidos** (nome exato normalizado ou apelido salvo)
/// - **parecidos** (similaridade / substring / primeiro nome)
/// - **não encontrados**
class WhatsappListMatcher {
  const WhatsappListMatcher._();

  static const double minSimilarityThreshold = 0.55;
  static const int maxCandidates = 3;

  static List<WhatsappMatchResult> classify({
    required List<WhatsappListEntry> entries,
    required List<Map<String, dynamic>> existingPlayers,
    required String Function(Map<String, dynamic>) pidOf,
    Map<String, String> savedAliases = const {},
  }) {
    final byNormalizedName = <String, Map<String, dynamic>>{};
    final byId = <String, Map<String, dynamic>>{};

    for (final p in existingPlayers) {
      final id = pidOf(p);
      if (id.isNotEmpty) {
        byId[id] = p;
      }
      final norm = normalizeWhatsappName((p['name'] ?? '').toString());
      if (norm.isNotEmpty && !byNormalizedName.containsKey(norm)) {
        byNormalizedName[norm] = p;
      }
    }

    final results = <WhatsappMatchResult>[];
    for (final entry in entries) {
      final norm = entry.normalizedName;
      if (norm.isEmpty) continue;

      final exact = byNormalizedName[norm];
      if (exact != null) {
        results.add(
          WhatsappMatchResult(
            entry: entry,
            status: WhatsappMatchStatus.matched,
            matchedPlayer: exact,
          ),
        );
        continue;
      }

      final aliasPlayerId = savedAliases[norm];
      if (aliasPlayerId != null && byId.containsKey(aliasPlayerId)) {
        results.add(
          WhatsappMatchResult(
            entry: entry,
            status: WhatsappMatchStatus.matched,
            matchedPlayer: byId[aliasPlayerId],
            matchedByAlias: true,
          ),
        );
        continue;
      }

      final scored = <WhatsappMatchCandidate>[];
      for (final p in existingPlayers) {
        final pNorm = normalizeWhatsappName((p['name'] ?? '').toString());
        if (pNorm.isEmpty) continue;
        final score = computeSimilarity(norm, pNorm);
        if (score >= minSimilarityThreshold) {
          scored.add(WhatsappMatchCandidate(player: p, score: score));
        }
      }
      scored.sort((a, b) => b.score.compareTo(a.score));

      if (scored.isNotEmpty) {
        results.add(
          WhatsappMatchResult(
            entry: entry,
            status: WhatsappMatchStatus.similar,
            candidates: scored.take(maxCandidates).toList(),
          ),
        );
      } else {
        results.add(
          WhatsappMatchResult(
            entry: entry,
            status: WhatsappMatchStatus.notFound,
          ),
        );
      }
    }

    return results;
  }

  /// Calcula similaridade entre 0.0 e 1.0 para nomes já normalizados.
  static double computeSimilarity(String a, String b) {
    if (a == b) return 1.0;
    if (a.isEmpty || b.isEmpty) return 0.0;

    final maxLen = math.max(a.length, b.length);
    final dist = levenshteinDistance(a, b);
    double score = 1.0 - (dist / maxLen);

    // Dá peso alto quando um nome é prefixo/token do outro (ex.: "beto" / "beto silva").
    final tokensA = a.split(' ');
    final tokensB = b.split(' ');
    if (tokensA.first.length >= 3 && tokensA.first == tokensB.first) {
      score = math.max(score, 0.78);
    } else if (a.length >= 3 && b.contains(a)) {
      score = math.max(score, 0.72);
    } else if (b.length >= 3 && a.contains(b)) {
      score = math.max(score, 0.72);
    }

    return score;
  }

  static int levenshteinDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    final prev = List<int>.generate(b.length + 1, (i) => i);
    final curr = List<int>.filled(b.length + 1, 0);

    for (int i = 1; i <= a.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= b.length; j++) {
        final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
        curr[j] = math.min(
          math.min(curr[j - 1] + 1, prev[j] + 1),
          prev[j - 1] + cost,
        );
      }
      for (int j = 0; j <= b.length; j++) {
        prev[j] = curr[j];
      }
    }
    return prev[b.length];
  }
}
