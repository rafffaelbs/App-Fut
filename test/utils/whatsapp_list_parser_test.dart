import 'package:app_do_fut/services/session_confirmed_store.dart';
import 'package:app_do_fut/services/whatsapp_alias_store.dart';
import 'package:app_do_fut/utils/whatsapp_list_parser.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WhatsappListParser', () {
    test('ignora título, horário, local, regras (>), separadores e números vazios', () {
      const text = '''
Futsal 19/12 Sábado
09:00 as 12:00
📍Quadra
> 8 min ou 3 gols (3 vitorias no max)
1. Ana
2.
3. Beto✅
--- Lista Fechada ---

Suplentes
1. Caio
2.   
5. Dani ✅
''';

      final entries = WhatsappListParser.parse(text);
      expect(entries.length, 4);

      expect(entries[0].number, 1);
      expect(entries[0].name, 'Ana');
      expect(entries[0].hasCheckmark, isFalse);
      expect(entries[0].isSubstitute, isFalse);

      expect(entries[1].number, 3);
      expect(entries[1].name, 'Beto');
      expect(entries[1].hasCheckmark, isTrue);
      expect(entries[1].isSubstitute, isFalse);

      expect(entries[2].number, 1);
      expect(entries[2].name, 'Caio');
      expect(entries[2].isSubstitute, isTrue);

      expect(entries[3].number, 5);
      expect(entries[3].name, 'Dani');
      expect(entries[3].hasCheckmark, isTrue);
      expect(entries[3].isSubstitute, isTrue);
    });

    test('reconhece cabeçalho de suplentes sem diferenciar acentos/caixa', () {
      const text = '''
1. Ana
LISTA DE SUPLENTES:
1. Eva
''';
      final entries = WhatsappListParser.parse(text);
      expect(entries.length, 2);
      expect(entries[0].isSubstitute, isFalse);
      expect(entries[1].isSubstitute, isTrue);
    });

    test('aceita separadores alternativos sem confundir horário', () {
      const text = '''
09:00 as 11:00
1) Ana
2 - Beto
4 Caio
''';
      final entries = WhatsappListParser.parse(text);
      expect(entries.map((e) => e.name).toList(), ['Ana', 'Beto', 'Caio']);
      expect(entries.map((e) => e.number).toList(), [1, 2, 4]);
    });
  });

  group('WhatsappListMatcher', () {
    final existing = <Map<String, dynamic>>[
      {'id': 'p1', 'name': 'João Silva'},
      {'id': 'p2', 'name': 'Beto Souza'},
      {'id': 'p3', 'name': 'Ana Clara'},
    ];

    test('classifica exato (sem acento/caixa/check), parecido, apelido e não encontrado', () {
      const text = '''
1. joao silva✅
2. Beto
3. Jao
4. Zeca
''';
      final entries = WhatsappListParser.parse(text);
      final results = WhatsappListMatcher.classify(
        entries: entries,
        existingPlayers: existing,
        pidOf: (p) => p['id'].toString(),
        savedAliases: {'jao': 'p1'},
      );

      expect(results[0].status, WhatsappMatchStatus.matched);
      expect(results[0].matchedPlayer?['id'], 'p1');
      expect(results[0].matchedByAlias, isFalse);

      expect(results[1].status, WhatsappMatchStatus.similar);
      expect(results[1].candidates.first.player['id'], 'p2');

      expect(results[2].status, WhatsappMatchStatus.matched);
      expect(results[2].matchedPlayer?['id'], 'p1');
      expect(results[2].matchedByAlias, isTrue);

      expect(results[3].status, WhatsappMatchStatus.notFound);
    });
  });

  group('WhatsappAliasStore e SessionConfirmedStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('salva e lê apelidos por grupo com normalização', () async {
      await WhatsappAliasStore.saveAlias('g1', 'Betão✅', 'p2');
      final aliases = await WhatsappAliasStore.read('g1');
      expect(aliases['betao'], 'p2');

      final other = await WhatsappAliasStore.read('g2');
      expect(other, isEmpty);
    });

    test('salva, adiciona sem duplicar e remove confirmados por sessão', () async {
      await SessionConfirmedStore.add('s1', [
        {'id': 'p1', 'name': 'Ana'},
        {'id': 'p2', 'name': 'Beto'},
      ]);
      await SessionConfirmedStore.add('s1', [
        {'id': 'p2', 'name': 'Beto'},
        {'id': 'p3', 'name': 'Caio'},
      ]);
      final list = await SessionConfirmedStore.read('s1');
      expect(list.map((p) => p['id']).toList(), ['p1', 'p2', 'p3']);

      await SessionConfirmedStore.removeByIds('s1', {'p2'});
      final afterRemove = await SessionConfirmedStore.read('s1');
      expect(afterRemove.map((p) => p['id']).toList(), ['p1', 'p3']);
    });
  });
}
