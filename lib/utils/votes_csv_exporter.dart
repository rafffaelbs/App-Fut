import '../models/voting_models.dart';

/// Gera arquivos `votos_<nome>.csv` (um por votante) no formato esperado pelo
/// script de consolidação do organizador.
///
/// Regras:
/// - UTF-8 com BOM (`\uFEFF`)
/// - Cabeçalho exato: `votante_id,votante,jogador_id,jogador,pac,sho,pas,dri,def,phy,obs`
/// - Todos os campos de dados entre aspas duplas (escapando `"` como `""`)
/// - Nome repetido entre votantes distintos ganha o começo do `votante_id` no nome do arquivo
/// - Observação começando com `=`, `+`, `-` ou `@` recebe um apóstrofo (`'`) antes
class VotesCsvExporter {
  static const String utf8Bom = '\uFEFF';
  static const String header =
      'votante_id,votante,jogador_id,jogador,pac,sho,pas,dri,def,phy,obs';

  static Map<String, String> buildFilesByVoter(List<ExportedVoteRow> rows) {
    if (rows.isEmpty) return const {};

    // Agrupa por votante_id preservando a ordem recebida
    final byVoter = <String, List<ExportedVoteRow>>{};
    for (final row in rows) {
      byVoter.putIfAbsent(row.votanteId, () => []).add(row);
    }

    // Detecta nomes sanitizados duplicados entre votantes diferentes
    final baseNameByVoter = <String, String>{};
    final baseNameCounts = <String, int>{};
    for (final entry in byVoter.entries) {
      final rawName = entry.value.first.votante;
      final safeName = sanitizeFileName(rawName);
      baseNameByVoter[entry.key] = safeName;
      baseNameCounts[safeName] = (baseNameCounts[safeName] ?? 0) + 1;
    }

    final result = <String, String>{};
    for (final entry in byVoter.entries) {
      final voterId = entry.key;
      final baseName = baseNameByVoter[voterId]!;
      final isDuplicate = (baseNameCounts[baseName] ?? 0) > 1;
      final idPrefix = _shortId(voterId);
      final fileName = isDuplicate
          ? 'votos_${baseName}_$idPrefix.csv'
          : 'votos_$baseName.csv';

      final buffer = StringBuffer()
        ..write(utf8Bom)
        ..writeln(header);

      for (final r in entry.value) {
        final safeObs = sanitizeFormula(r.obs);
        final fields = <String>[
          _quote(r.votanteId),
          _quote(r.votante),
          _quote(r.jogadorId),
          _quote(r.jogador),
          _quote(r.pac.toString()),
          _quote(r.sho.toString()),
          _quote(r.pas.toString()),
          _quote(r.dri.toString()),
          _quote(r.def.toString()),
          _quote(r.phy.toString()),
          _quote(safeObs),
        ];
        buffer.writeln(fields.join(','));
      }

      result[fileName] = buffer.toString();
    }

    return result;
  }

  /// Prefixa observações perigosas (`=`, `+`, `-`, `@`) com apóstrofo para
  /// evitar formula injection em planilhas.
  static String sanitizeFormula(String obs) {
    if (obs.isEmpty) return '';
    final first = obs[0];
    if (first == '=' || first == '+' || first == '-' || first == '@') {
      return "'$obs";
    }
    return obs;
  }

  static String sanitizeFileName(String raw) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüçñÁÀÂÃÄÉÈÊËÍÌÎÏÓÒÔÕÖÚÙÛÜÇÑ';
    const to = 'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN';
    final normalized = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      final ch = raw[i];
      final idx = from.indexOf(ch);
      normalized.write(idx >= 0 ? to[idx] : ch);
    }
    final cleaned = normalized
        .toString()
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    return cleaned.isEmpty ? 'votante' : cleaned;
  }

  static String _shortId(String id) {
    final cleaned = id.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    if (cleaned.length <= 8) return cleaned.isEmpty ? 'id' : cleaned;
    return cleaned.substring(0, 8);
  }

  static String _quote(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
