import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/utils/community_ratings_csv.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final roster = [
    const PlayerModel(id: 'p1', name: 'Ana Clara'),
    const PlayerModel(id: 'p2', name: 'João Pedro'),
    const PlayerModel(id: 'p3', name: 'Carlos Eduardo'),
    const PlayerModel(id: 'p4', name: 'Carlos Eduardo'),
    const PlayerModel(id: 'p5', name: 'Beto Silva'),
  ];

  group('parseConsolidatedRatingsCsv', () {
    test('lê UTF-8 com BOM, ignora colunas extras e casa por player_id e nome sem acento/caixa', () {
      const csv = '\uFEFF'
          'player_id,jogador,votos_qtd,avg_pac,avg_sho,avg_pas,avg_dri,avg_def,avg_phy,obs\n'
          'p1,Nome Diferente,5,80,75,70,82,60,68,ok\n'
          ',joao pedro,4,70.4,65.6,68,72,55,60,ignorar\n'
          'id-inexistente,Carlos Eduardo,3,60,61,62,63,64,65,dup\n'
          ',Zé Ninguém,2,50,51,52,53,54,55,nao existe\n';

      final result = parseConsolidatedRatingsCsv(csv, roster, fileName: 'medias.csv');

      expect(result.format, CsvImportFormat.consolidated);
      expect(result.rejected, isEmpty);
      expect(result.entries, hasLength(4));

      // Match por player_id (mesmo com nome diferente)
      final byId = result.entries[0];
      expect(byId.status, CsvMatchStatus.matched);
      expect(byId.matchedById, isTrue);
      expect(byId.matchedPlayer?.id, 'p1');
      expect(byId.attributes.pac, 80);
      expect(byId.attributes.sho, 75);
      expect(byId.attributes.pas, 70);
      expect(byId.attributes.dri, 82);
      expect(byId.attributes.def, 60);
      expect(byId.attributes.phy, 68);
      expect(byId.attributes.ratingOverride, isNull);

      // Fallback por nome sem acento e caixa
      final byName = result.entries[1];
      expect(byName.status, CsvMatchStatus.matched);
      expect(byName.matchedById, isFalse);
      expect(byName.matchedPlayer?.id, 'p2');
      expect(byName.attributes.pac, 70);
      expect(byName.attributes.sho, 66);

      // Nome repetido -> ambíguo
      final ambiguous = result.entries[2];
      expect(ambiguous.status, CsvMatchStatus.ambiguous);
      expect(ambiguous.matchedPlayer, isNull);
      expect(ambiguous.candidates.map((p) => p.id).toList(), ['p3', 'p4']);

      // Não encontrado
      final notFound = result.entries[3];
      expect(notFound.status, CsvMatchStatus.notFound);
      expect(notFound.matchedPlayer, isNull);
    });

    test('recusa notas < 0, > 100, vazias e não numéricas com motivo claro', () {
      const csv =
          'player_id,jogador,avg_pac,avg_sho,avg_pas,avg_dri,avg_def,avg_phy\n'
          'p1,Ana Clara,-1,70,70,70,70,70\n'
          'p2,João Pedro,70,101,70,70,70,70\n'
          'p5,Beto Silva,70,70,,70,70,70\n'
          'p5,Beto Silva,70,70,70,abc,70,70\n'
          'p5,Beto Silva,70,70,70,70,70,70\n';

      final result = parseConsolidatedRatingsCsv(csv, roster);

      expect(result.entries, hasLength(1));
      expect(result.entries.single.matchedPlayer?.id, 'p5');

      expect(result.rejected, hasLength(4));
      expect(result.rejected[0].lineNumber, 2);
      expect(result.rejected[0].reason, contains('0 a 100'));
      expect(result.rejected[1].lineNumber, 3);
      expect(result.rejected[1].reason, contains('0 a 100'));
      expect(result.rejected[2].lineNumber, 4);
      expect(result.rejected[2].reason, contains('vazia'));
      expect(result.rejected[3].lineNumber, 5);
      expect(result.rejected[3].reason, contains('inválida'));
    });

    test('lança FormatException quando faltam colunas obrigatórias', () {
      const csv = 'player_id,jogador,avg_pac,avg_sho\np1,Ana Clara,80,70\n';

      expect(
        () => parseConsolidatedRatingsCsv(csv, roster),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('Peladex template e múltiplos votos', () {
    test('gera planilha modelo ordenada com as 6 colunas em branco', () {
      final csv = generatePeladexTemplateCsv([
        const PlayerModel(id: '1', name: 'Zico Teste'),
        const PlayerModel(id: '2', name: 'Ana Teste'),
        const PlayerModel(id: '3', name: 'Beto, Jr'),
      ]);

      final lines = csv.trim().split('\n');
      expect(lines[0], 'jogador,pac,sho,pas,dri,def,phy');
      expect(lines[1], 'Ana Teste,,,,,,');
      expect(lines[2], '"Beto, Jr",,,,,,');
      expect(lines[3], 'Zico Teste,,,,,,');
    });

    test('agrega múltiplos arquivos por média simples e ignora auto-voto (coluna votante)', () {
      const voto1 = 'votante,jogador,pac,sho,pas,dri,def,phy\n'
          'Ana Clara,Ana Clara,99,99,99,99,99,99\n'
          'Ana Clara,João Pedro,80,70,60,70,50,60\n'
          'Ana Clara,Beto Silva,,,,,,\n';

      const voto2 = 'votante,jogador,pac,sho,pas,dri,def,phy\n'
          'joao pedro,Ana Clara,70,60,80,75,65,70\n'
          'joao pedro,joao pedro,95,95,95,95,95,95\n'
          'joao pedro,Beto Silva,60,65,70,60,75,80\n';

      const voto3 = 'votante,jogador,pac,sho,pas,dri,def,phy\n'
          'Beto Silva,João Pedro,60,50,80,50,70,80\n'
          'Beto Silva,Ana Clara,80,80,60,65,55,70\n';

      final result = parseRatingsCsvFiles(
        const [
          NamedCsvFile(name: 'voto_ana.csv', content: voto1),
          NamedCsvFile(name: 'voto_joao.csv', content: voto2),
          NamedCsvFile(name: 'voto_beto.csv', content: voto3),
        ],
        roster,
      );

      expect(result.format, CsvImportFormat.peladexVotes);
      expect(result.filesProcessed, 3);
      expect(result.selfVotesIgnoredTotal, 2);
      expect(result.rejected, isEmpty);

      final ana = result.entries.firstWhere((e) => e.matchedPlayer?.id == 'p1');
      expect(ana.voteCount, 2);
      expect(ana.selfVotesIgnored, 1);
      // Média de voto2 (70,60,80,75,65,70) e voto3 (80,80,60,65,55,70)
      expect(ana.attributes.pac, 75);
      expect(ana.attributes.sho, 70);
      expect(ana.attributes.pas, 70);
      expect(ana.attributes.dri, 70);
      expect(ana.attributes.def, 60);
      expect(ana.attributes.phy, 70);
      expect(ana.attributes.ratingOverride, isNull);

      final joao = result.entries.firstWhere((e) => e.matchedPlayer?.id == 'p2');
      expect(joao.voteCount, 2);
      expect(joao.selfVotesIgnored, 1);
      // Média de voto1 (80,70,60,70,50,60) e voto3 (60,50,80,50,70,80)
      expect(joao.attributes.pac, 70);
      expect(joao.attributes.sho, 60);
      expect(joao.attributes.pas, 70);
      expect(joao.attributes.dri, 60);
      expect(joao.attributes.def, 60);
      expect(joao.attributes.phy, 70);

      final beto = result.entries.firstWhere((e) => e.matchedPlayer?.id == 'p5');
      expect(beto.voteCount, 1);
      expect(beto.attributes.pac, 60);
      expect(beto.attributes.phy, 80);
    });

    test('rejeita formato consolidado com mais de 1 arquivo', () {
      const csv = 'player_id,jogador,avg_pac,avg_sho,avg_pas,avg_dri,avg_def,avg_phy\n'
          'p1,Ana Clara,80,70,70,70,70,70\n';

      expect(
        () => parseRatingsCsvFiles(
          const [
            NamedCsvFile(name: 'a.csv', content: csv),
            NamedCsvFile(name: 'b.csv', content: csv),
          ],
          roster,
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
