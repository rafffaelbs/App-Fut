import 'package:app_do_fut/data/supabase/players_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('createGhostPlayerFlow (S1b)', () {
    test('insere jogador, vincula ao grupo e só depois lê o jogador', () async {
      final calls = <String>[];
      final result = await createGhostPlayerFlow<String>(
        insertPlayer: () async => calls.add('insert_player'),
        insertGroupMember: () async => calls.add('insert_group_member'),
        fetchPlayer: () async {
          calls.add('fetch_player');
          return 'jogador';
        },
        invalidateCache: () async => calls.add('invalidate_cache'),
      );
      expect(result, 'jogador');
      expect(calls, [
        'insert_player',
        'insert_group_member',
        'fetch_player',
        'invalidate_cache',
      ]);
    });

    test('se vincular ao grupo falhar, não lê nem invalida e propaga o erro',
        () async {
      final calls = <String>[];
      await expectLater(
        createGhostPlayerFlow<String>(
          insertPlayer: () async => calls.add('insert_player'),
          insertGroupMember: () async => throw Exception('falhou'),
          fetchPlayer: () async {
            calls.add('fetch_player');
            return 'x';
          },
          invalidateCache: () async => calls.add('invalidate_cache'),
        ),
        throwsException,
      );
      expect(calls, ['insert_player']);
    });

    test('se a leitura final falhar, o erro não é escondido', () async {
      await expectLater(
        createGhostPlayerFlow<String>(
          insertPlayer: () async {},
          insertGroupMember: () async {},
          fetchPlayer: () async => throw Exception('leitura'),
          invalidateCache: () async {},
        ),
        throwsException,
      );
    });
  });
}
