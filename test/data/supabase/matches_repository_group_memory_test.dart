import 'dart:convert';
import 'dart:io';

import 'package:app_do_fut/data/supabase/cache_store.dart';
import 'package:app_do_fut/data/supabase/matches_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servidor local que imita o Supabase e conta quantas vezes o histórico de
/// partidas do grupo foi pedido.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late HttpServer server;
  late SupabaseClient client;
  late SupabaseMatchesRepository repo;
  int matchesGets = 0;
  int writes = 0;

  setUp(() async {
    HttpOverrides.global = null; // o flutter_test bloqueia rede por padrão
    SharedPreferences.setMockInitialValues({});
    matchesGets = 0;
    writes = 0;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      await req.drain<void>();
      if (req.uri.path.endsWith('/matches') &&
          req.method == 'GET' &&
          req.uri.queryParameters.containsKey('group_id')) {
        matchesGets++;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        req.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode([]));
      } else {
        if (req.method != 'GET') writes++;
        req.response
          ..headers.contentType = ContentType.json
          ..write(jsonEncode([]));
      }
      await req.response.close();
    });
    client = SupabaseClient('http://127.0.0.1:${server.port}', 'anon-key');
    repo = SupabaseMatchesRepository(client: client, cache: CacheStore());
  });

  tearDown(() async {
    await client.dispose();
    await server.close(force: true);
  });

  test('pedidos simultâneos do histórico do grupo viram uma só busca',
      () async {
    await Future.wait([
      repo.getMatchesByGroup('g1'),
      repo.getMatchesByGroup('g1'),
      repo.getMatchesByGroup('g1'),
    ]);
    expect(matchesGets, 1);
  });

  test('pedido logo em seguida reaproveita a memória curta', () async {
    await repo.getMatchesByGroup('g1');
    await repo.getMatchesByGroup('g1');
    expect(matchesGets, 1);
  });

  test('grupos diferentes não se misturam', () async {
    await repo.getMatchesByGroup('g1');
    await repo.getMatchesByGroup('g2');
    expect(matchesGets, 2);
  });

  test('excluir uma partida apaga a memória e busca de novo', () async {
    await repo.getMatchesByGroup('g1');
    await repo.deleteMatch('m1');
    expect(writes, greaterThan(0));
    await repo.getMatchesByGroup('g1');
    expect(matchesGets, 2);
  });

  test('salvar uma partida da fila apaga a memória e busca de novo', () async {
    await repo.getMatchesByGroup('g1');
    await repo.savePendingMatch(
      matchId: 'm2',
      match: {'group_id': 'g1'},
      lineups: const [],
      events: const [],
    );
    await repo.getMatchesByGroup('g1');
    expect(matchesGets, 2);
  });
}
