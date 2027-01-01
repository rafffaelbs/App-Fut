import 'dart:convert';

import 'package:app_do_fut/data/supabase/matches_repository.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../helpers/test_app_services.dart';

void main() {
  test('B3: match_create é registrado na segunda tentativa (isRetry=true) e não duplica em reenvio', () async {
    final mockHttp = MockClient((req) async {
      return http.Response(
        jsonEncode([]),
        200,
        request: req,
        headers: {'content-type': 'application/json'},
      );
    });
    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: mockHttp,
    );
    final stubLogs = StubActionLogsRepository();
    final repo = SupabaseMatchesRepository(client: client, logsRepo: stubLogs);

    final match = {
      'group_id': 'g1',
      'session_id': 's1',
      'score_red': 3,
      'score_white': 1,
    };

    // Simula que a 1ª tentativa falhou fora do repo e a 2ª chega com isRetry=true.
    await repo.savePendingMatch(
      matchId: 'm-retry-1',
      match: match,
      lineups: const [],
      events: const [],
      isRetry: true,
    );

    expect(stubLogs.logged, hasLength(1));
    expect(stubLogs.logged.first['action'], ActionLogsRepository.actionMatchCreate);
    expect((stubLogs.logged.first['details'] as Map)['offline'], isTrue);

    // Reenvio subsequente do mesmo matchId não duplica o log.
    await repo.savePendingMatch(
      matchId: 'm-retry-1',
      match: match,
      lineups: const [],
      events: const [],
      isRetry: true,
    );
    expect(stubLogs.logged, hasLength(1));
  });
}
