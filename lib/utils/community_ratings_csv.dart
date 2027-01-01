import '../models/player_model.dart';
import 'duplicate_detector.dart';
import 'overall_calculator.dart';

/// Formato detectado para importação de notas da comunidade via CSV.
enum CsvImportFormat {
  /// Arquivo único consolidado (ex.: `medias.csv`).
  consolidated,

  /// Um ou mais arquivos de votos individuais (modelo Peladex).
  peladexVotes,
}

/// Situação de associação de uma linha/jogador do CSV com o elenco atual.
enum CsvMatchStatus {
  /// Associado automaticamente a um único jogador do grupo.
  matched,

  /// Mais de um jogador do grupo tem o mesmo nome normalizado.
  ambiguous,

  /// Nenhum jogador do grupo foi encontrado.
  notFound,
}

/// Arquivo CSV lido em memória (sem depender de `dart:io`).
class NamedCsvFile {
  final String name;
  final String content;

  const NamedCsvFile({
    required this.name,
    required this.content,
  });
}

/// Linha recusada durante a importação (nota vazia, inválida ou fora de 0–100).
class CsvRejectedRow {
  final int lineNumber;
  final String? fileName;
  final String rawName;
  final String? rawPlayerId;
  final String reason;

  const CsvRejectedRow({
    required this.lineNumber,
    this.fileName,
    required this.rawName,
    this.rawPlayerId,
    required this.reason,
  });
}

/// Entrada válida pronta para conferência do admin antes de aplicar.
class CsvParsedEntry {
  final String key;
  final String rawName;
  final String? rawPlayerId;
  final CommunityAttributes attributes;
  final int voteCount;
  final int selfVotesIgnored;
  final CsvMatchStatus status;
  final PlayerModel? matchedPlayer;
  final List<PlayerModel> candidates;
  final bool matchedById;

  const CsvParsedEntry({
    required this.key,
    required this.rawName,
    this.rawPlayerId,
    required this.attributes,
    this.voteCount = 1,
    this.selfVotesIgnored = 0,
    required this.status,
    this.matchedPlayer,
    this.candidates = const [],
    this.matchedById = false,
  });
}

/// Resultado completo do processamento de um ou mais arquivos CSV de notas.
class CsvImportResult {
  final CsvImportFormat format;
  final List<CsvParsedEntry> entries;
  final List<CsvRejectedRow> rejected;
  final int selfVotesIgnoredTotal;
  final int filesProcessed;

  const CsvImportResult({
    required this.format,
    required this.entries,
    this.rejected = const [],
    this.selfVotesIgnoredTotal = 0,
    this.filesProcessed = 1,
  });

  List<CsvParsedEntry> get recognized =>
      entries.where((e) => e.status == CsvMatchStatus.matched).toList();

  List<CsvParsedEntry> get needsReview =>
      entries.where((e) => e.status != CsvMatchStatus.matched).toList();
}

const Map<String, String> _kConsolidatedColumns = {
  'pac': 'avg_pac',
  'sho': 'avg_sho',
  'pas': 'avg_pas',
  'dri': 'avg_dri',
  'def': 'avg_def',
  'phy': 'avg_phy',
};

const Map<String, String> _kPtAttrLabels = {
  'pac': 'RIT',
  'sho': 'FIN',
  'pas': 'PAS',
  'dri': 'DRI',
  'def': 'DEF',
  'phy': 'FIS',
};

/// Remove BOM UTF-8 (`\uFEFF`) se presente no início do texto.
String stripUtf8Bom(String input) {
  if (input.startsWith('\uFEFF')) {
    return input.substring(1);
  }
  return input;
}

/// Faz o parse RFC-4180 simples de linhas CSV separadas por vírgula.
///
/// Trata BOM UTF-8, quebras `\r\n`/`\r`/`\n`, campos entre aspas e aspas
/// escapadas (`""`). Linhas totalmente vazias são ignoradas e cada linha
/// preservada carrega seu número original (base 1).
List<({int lineNumber, List<String> fields})> parseCsvRowsWithLineNumbers(
  String input,
) {
  final text = stripUtf8Bom(input);
  final result = <({int lineNumber, List<String> fields})>[];
  final row = <String>[];
  final field = StringBuffer();

  bool inQuotes = false;
  int currentLine = 1;
  int rowStartLine = 1;

  void finishRow() {
    row.add(field.toString());
    field.clear();
    final hasContent = row.any((c) => c.trim().isNotEmpty);
    if (hasContent) {
      result.add((lineNumber: rowStartLine, fields: List<String>.from(row)));
    }
    row.clear();
    rowStartLine = currentLine;
  }

  for (int i = 0; i < text.length; i++) {
    final ch = text[i];

    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        if (ch == '\r') {
          if (i + 1 < text.length && text[i + 1] == '\n') i++;
          currentLine++;
          field.write('\n');
        } else if (ch == '\n') {
          currentLine++;
          field.write('\n');
        } else {
          field.write(ch);
        }
      }
      continue;
    }

    if (ch == '"') {
      inQuotes = true;
    } else if (ch == ',') {
      row.add(field.toString());
      field.clear();
    } else if (ch == '\r') {
      if (i + 1 < text.length && text[i + 1] == '\n') i++;
      currentLine++;
      finishRow();
    } else if (ch == '\n') {
      currentLine++;
      finishRow();
    } else {
      field.write(ch);
    }
  }

  if (field.isNotEmpty || row.isNotEmpty) {
    finishRow();
  }

  return result;
}

/// Detecta automaticamente o formato do CSV a partir do cabeçalho.
CsvImportFormat? detectCsvFormat(String content) {
  final rows = parseCsvRowsWithLineNumbers(content);
  if (rows.isEmpty) return null;
  final headers = rows.first.fields.map((h) => h.trim().toLowerCase()).toSet();

  if (_kConsolidatedColumns.values.every(headers.contains)) {
    return CsvImportFormat.consolidated;
  }
  if (kAttributeKeys.every(headers.contains) && headers.contains('jogador')) {
    return CsvImportFormat.peladexVotes;
  }
  return null;
}

/// Processa 1 arquivo consolidado ou 1+ arquivos de votos individuais (Peladex).
CsvImportResult parseRatingsCsvFiles(
  List<NamedCsvFile> files,
  List<PlayerModel> players,
) {
  if (files.isEmpty) {
    throw const FormatException('Nenhum arquivo CSV selecionado.');
  }

  final formats = <CsvImportFormat?>[
    for (final f in files) detectCsvFormat(f.content),
  ];

  if (formats.any((f) => f == null)) {
    throw const FormatException(
      'Cabeçalho CSV não reconhecido. Use o formato consolidado '
      '(avg_pac..avg_phy) ou a planilha modelo do Peladex (jogador,pac..phy).',
    );
  }

  if (formats.contains(CsvImportFormat.consolidated)) {
    if (files.length > 1) {
      throw const FormatException(
        'O formato consolidado aceita apenas 1 arquivo por vez.',
      );
    }
    return parseConsolidatedRatingsCsv(
      files.single.content,
      players,
      fileName: files.single.name,
    );
  }

  return parsePeladexVotesCsvFiles(files, players);
}

/// Processa o formato consolidado (`medias.csv`).
///
/// Colunas usadas: `player_id` (opcional na ausência), `jogador`,
/// `avg_pac`, `avg_sho`, `avg_pas`, `avg_dri`, `avg_def`, `avg_phy`.
/// Outras colunas são ignoradas.
CsvImportResult parseConsolidatedRatingsCsv(
  String content,
  List<PlayerModel> players, {
  String? fileName,
}) {
  final rows = parseCsvRowsWithLineNumbers(content);
  if (rows.isEmpty) {
    throw const FormatException('O arquivo CSV está vazio.');
  }

  final headerIndex = _headerIndexMap(rows.first.fields);
  final missingCols = <String>[
    for (final col in _kConsolidatedColumns.values)
      if (!headerIndex.containsKey(col)) col,
  ];
  if (missingCols.isNotEmpty) {
    throw FormatException(
      'Faltam colunas obrigatórias no CSV consolidado: ${missingCols.join(', ')}.',
    );
  }

  final playerById = <String, PlayerModel>{
    for (final p in players)
      if (p.id.trim().isNotEmpty) p.id.trim(): p,
  };
  final playersByName = _indexPlayersByNormalizedName(players);

  final entries = <CsvParsedEntry>[];
  final rejected = <CsvRejectedRow>[];

  final idCol = headerIndex['player_id'];
  final nameCol = headerIndex['jogador'];

  for (int i = 1; i < rows.length; i++) {
    final row = rows[i];
    final rawId = _cell(row.fields, idCol);
    final rawName = _cell(row.fields, nameCol);

    if (rawId.isEmpty && rawName.isEmpty) {
      rejected.add(
        CsvRejectedRow(
          lineNumber: row.lineNumber,
          fileName: fileName,
          rawName: '(sem nome)',
          rawPlayerId: null,
          reason: 'Nome e player_id vazios.',
        ),
      );
      continue;
    }

    final parsedAttrs = <String, int>{};
    String? rejectReason;
    for (final key in kAttributeKeys) {
      final colName = _kConsolidatedColumns[key]!;
      final rawVal = _cell(row.fields, headerIndex[colName]);
      final label = _kPtAttrLabels[key]!;
      final parsed = _parseScore(rawVal, label);
      if (parsed.error != null) {
        rejectReason = parsed.error;
        break;
      }
      parsedAttrs[key] = parsed.value!;
    }

    if (rejectReason != null) {
      rejected.add(
        CsvRejectedRow(
          lineNumber: row.lineNumber,
          fileName: fileName,
          rawName: rawName.isEmpty ? rawId : rawName,
          rawPlayerId: rawId.isEmpty ? null : rawId,
          reason: rejectReason,
        ),
      );
      continue;
    }

    final match = _matchPlayer(
      rawId: rawId,
      rawName: rawName,
      playerById: playerById,
      playersByName: playersByName,
    );

    entries.add(
      CsvParsedEntry(
        key: 'row_${row.lineNumber}',
        rawName: rawName.isEmpty ? (match.player?.name ?? rawId) : rawName,
        rawPlayerId: rawId.isEmpty ? null : rawId,
        attributes: CommunityAttributes(
          pac: parsedAttrs['pac'],
          sho: parsedAttrs['sho'],
          pas: parsedAttrs['pas'],
          dri: parsedAttrs['dri'],
          def: parsedAttrs['def'],
          phy: parsedAttrs['phy'],
          ratingOverride: null,
        ),
        voteCount: 1,
        status: match.status,
        matchedPlayer: match.player,
        candidates: match.candidates,
        matchedById: match.byId,
      ),
    );
  }

  return CsvImportResult(
    format: CsvImportFormat.consolidated,
    entries: entries,
    rejected: rejected,
    filesProcessed: 1,
  );
}

/// Gera a planilha modelo CSV do Peladex com todos os jogadores do grupo e as
/// 6 colunas de atributos em branco.
String generatePeladexTemplateCsv(List<PlayerModel> players) {
  final sorted = [...players]
    ..sort(
      (a, b) => DuplicateDetector.normalizeName(a.name)
          .compareTo(DuplicateDetector.normalizeName(b.name)),
    );

  final buffer = StringBuffer();
  buffer.writeln('jogador,pac,sho,pas,dri,def,phy');
  for (final p in sorted) {
    buffer.writeln('${_escapeCsvField(p.name)},,,,,,');
  }
  return buffer.toString();
}

/// Agrega 1 ou mais arquivos de votos individuais (modelo Peladex).
///
/// Calcula a média simples por nome normalizado (sem acentos/maiúsculas).
/// Quando há coluna `votante`, ignora o voto da pessoa nela mesma.
/// Linhas com todas as 6 notas em branco são ignoradas silenciosamente.
CsvImportResult parsePeladexVotesCsvFiles(
  List<NamedCsvFile> files,
  List<PlayerModel> players,
) {
  if (files.isEmpty) {
    throw const FormatException('Nenhum arquivo CSV selecionado.');
  }

  final playersByName = _indexPlayersByNormalizedName(players);
  final accumulators = <String, _VoteAccumulator>{};
  final rejected = <CsvRejectedRow>[];
  int selfVotesIgnoredTotal = 0;

  for (final file in files) {
    final rows = parseCsvRowsWithLineNumbers(file.content);
    if (rows.isEmpty) continue;

    final headerIndex = _headerIndexMap(rows.first.fields);
    final missingCols = <String>[
      if (!headerIndex.containsKey('jogador')) 'jogador',
      for (final key in kAttributeKeys)
        if (!headerIndex.containsKey(key)) key,
    ];
    if (missingCols.isNotEmpty) {
      throw FormatException(
        'Faltam colunas obrigatórias em "${file.name}": ${missingCols.join(', ')}.',
      );
    }

    final nameCol = headerIndex['jogador'];
    final voterCol = headerIndex['votante'];

    for (int i = 1; i < rows.length; i++) {
      final row = rows[i];
      final rawName = _cell(row.fields, nameCol);
      final rawVoter = _cell(row.fields, voterCol);

      if (rawName.isEmpty) {
        continue;
      }

      final normName = DuplicateDetector.normalizeName(rawName);
      if (normName.isEmpty) continue;

      final rawValues = <String, String>{
        for (final key in kAttributeKeys)
          key: _cell(row.fields, headerIndex[key]),
      };

      // Linha deixada totalmente em branco no modelo = não avaliou este jogador.
      if (rawValues.values.every((v) => v.isEmpty)) {
        continue;
      }

      // Ignora auto-voto quando a coluna `votante` coincide com `jogador`.
      if (rawVoter.isNotEmpty &&
          DuplicateDetector.normalizeName(rawVoter) == normName) {
        selfVotesIgnoredTotal++;
        final acc = accumulators.putIfAbsent(
          normName,
          () => _VoteAccumulator(rawName),
        );
        acc.selfVotesIgnored++;
        continue;
      }

      final parsedAttrs = <String, double>{};
      String? rejectReason;
      for (final key in kAttributeKeys) {
        final label = _kPtAttrLabels[key]!;
        final parsed = _parseScoreDouble(rawValues[key]!, label);
        if (parsed.error != null) {
          rejectReason = parsed.error;
          break;
        }
        parsedAttrs[key] = parsed.value!;
      }

      if (rejectReason != null) {
        rejected.add(
          CsvRejectedRow(
            lineNumber: row.lineNumber,
            fileName: file.name,
            rawName: rawName,
            reason: rejectReason,
          ),
        );
        continue;
      }

      final acc = accumulators.putIfAbsent(
        normName,
        () => _VoteAccumulator(rawName),
      );
      acc.addVote(parsedAttrs);
    }
  }

  final entries = <CsvParsedEntry>[];
  for (final entry in accumulators.entries) {
    final acc = entry.value;
    if (acc.voteCount == 0) continue;

    final match = _matchByName(
      normName: entry.key,
      playersByName: playersByName,
    );

    entries.add(
      CsvParsedEntry(
        key: 'vote_${entry.key}',
        rawName: acc.displayName,
        attributes: CommunityAttributes(
          pac: (acc.sums['pac']! / acc.voteCount).round().clamp(0, 100),
          sho: (acc.sums['sho']! / acc.voteCount).round().clamp(0, 100),
          pas: (acc.sums['pas']! / acc.voteCount).round().clamp(0, 100),
          dri: (acc.sums['dri']! / acc.voteCount).round().clamp(0, 100),
          def: (acc.sums['def']! / acc.voteCount).round().clamp(0, 100),
          phy: (acc.sums['phy']! / acc.voteCount).round().clamp(0, 100),
          ratingOverride: null,
        ),
        voteCount: acc.voteCount,
        selfVotesIgnored: acc.selfVotesIgnored,
        status: match.status,
        matchedPlayer: match.player,
        candidates: match.candidates,
        matchedById: false,
      ),
    );
  }

  return CsvImportResult(
    format: CsvImportFormat.peladexVotes,
    entries: entries,
    rejected: rejected,
    selfVotesIgnoredTotal: selfVotesIgnoredTotal,
    filesProcessed: files.length,
  );
}

class _VoteAccumulator {
  final String displayName;
  int voteCount = 0;
  int selfVotesIgnored = 0;
  final Map<String, double> sums = {
    for (final key in kAttributeKeys) key: 0.0,
  };

  _VoteAccumulator(this.displayName);

  void addVote(Map<String, double> values) {
    for (final key in kAttributeKeys) {
      sums[key] = sums[key]! + values[key]!;
    }
    voteCount++;
  }
}

Map<String, int> _headerIndexMap(List<String> headerFields) {
  final map = <String, int>{};
  for (int i = 0; i < headerFields.length; i++) {
    final key = headerFields[i].trim().toLowerCase();
    if (key.isNotEmpty && !map.containsKey(key)) {
      map[key] = i;
    }
  }
  return map;
}

String _cell(List<String> fields, int? index) {
  if (index == null || index < 0 || index >= fields.length) return '';
  return fields[index].trim();
}

Map<String, List<PlayerModel>> _indexPlayersByNormalizedName(
  List<PlayerModel> players,
) {
  final map = <String, List<PlayerModel>>{};
  for (final p in players) {
    final norm = DuplicateDetector.normalizeName(p.name);
    if (norm.isEmpty) continue;
    map.putIfAbsent(norm, () => []).add(p);
  }
  return map;
}

({
  CsvMatchStatus status,
  PlayerModel? player,
  List<PlayerModel> candidates,
  bool byId,
}) _matchPlayer({
  required String rawId,
  required String rawName,
  required Map<String, PlayerModel> playerById,
  required Map<String, List<PlayerModel>> playersByName,
}) {
  if (rawId.isNotEmpty) {
    final exact = playerById[rawId];
    if (exact != null) {
      return (
        status: CsvMatchStatus.matched,
        player: exact,
        candidates: const [],
        byId: true,
      );
    }
  }

  final normName = DuplicateDetector.normalizeName(rawName);
  return _matchByName(normName: normName, playersByName: playersByName);
}

({
  CsvMatchStatus status,
  PlayerModel? player,
  List<PlayerModel> candidates,
  bool byId,
}) _matchByName({
  required String normName,
  required Map<String, List<PlayerModel>> playersByName,
}) {
  final matches =
      normName.isEmpty ? const <PlayerModel>[] : (playersByName[normName] ?? []);
  if (matches.length == 1) {
    return (
      status: CsvMatchStatus.matched,
      player: matches.single,
      candidates: const [],
      byId: false,
    );
  }
  if (matches.length > 1) {
    return (
      status: CsvMatchStatus.ambiguous,
      player: null,
      candidates: matches,
      byId: false,
    );
  }
  return (
    status: CsvMatchStatus.notFound,
    player: null,
    candidates: const [],
    byId: false,
  );
}

({int? value, String? error}) _parseScore(String raw, String label) {
  final parsed = _parseScoreDouble(raw, label);
  if (parsed.error != null) return (value: null, error: parsed.error);
  return (value: parsed.value!.round(), error: null);
}

({double? value, String? error}) _parseScoreDouble(String raw, String label) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) {
    return (value: null, error: 'Nota vazia em $label.');
  }
  final normalized = trimmed.replaceAll(',', '.');
  final number = double.tryParse(normalized);
  if (number == null || !number.isFinite) {
    return (value: null, error: 'Nota inválida em $label ("$trimmed").');
  }
  if (number < 0 || number > 100) {
    return (
      value: null,
      error: 'Nota fora de 0 a 100 em $label ($trimmed).',
    );
  }
  return (value: number, error: null);
}

String _escapeCsvField(String value) {
  if (value.contains(',') || value.contains('"') || value.contains('\n')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
