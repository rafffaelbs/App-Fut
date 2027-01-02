import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:app_do_fut/data/supabase/supabase_voting_repository.dart';

List<Map<String, dynamic>> _buildRows(int count) {
  return List.generate(
    count,
    (i) => {
      'voter_id': 'v-${i ~/ 40}',
      'voter_name': 'Votante ${i ~/ 40}',
      'target_id': 't-${i % 40}',
      'target_name': 'Jogador ${i % 40}',
      'pac': 70 + (i % 20),
      'sho': 75,
      'pas': 72,
      'dri': 74,
      'def': 68,
      'phy': 71,
      'obs': 'obs-$i',
    },
  );
}

void main() {
  group('SupabaseVotingRepository.exportVotes (paginação .range)', () {
    test('busca todas as 1600 linhas em páginas de 1000 usando Range', () async {
      final dataset = _buildRows(1600);
      final receivedPages = <String>[];

      final mockHttp = MockClient((request) async {
        final offsetStr = request.url.queryParameters['offset'];
        final limitStr = request.url.queryParameters['limit'];
        final int start;
        final int end;
        if (offsetStr != null && limitStr != null) {
          start = int.parse(offsetStr);
          final limit = int.parse(limitStr);
          end = start + limit - 1;
        } else {
          final range = request.headers['range'] ?? request.headers['Range'] ?? '';
          final parts = range.split('-');
          start = int.parse(parts[0]);
          end = int.parse(parts[1]);
        }
        receivedPages.add('$start-$end');

        if (start >= dataset.length) {
          return http.Response(
            jsonEncode(const []),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }

        final safeEnd = end >= dataset.length ? dataset.length - 1 : end;
        final slice = dataset.sublist(start, safeEnd + 1);
        return http.Response(
          jsonEncode(slice),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: mockHttp,
      );
      final repo = SupabaseVotingRepository(client: client);

      final rows = await repo.exportVotes('period-1');

      expect(rows.length, 1600);
      expect(receivedPages, ['0-999', '1000-1999']);
      expect(rows.first.obs, 'obs-0');
      expect(rows.last.obs, 'obs-1599');
    });

    test('para corretamente quando total é múltiplo exato de 1000 (2000 linhas)', () async {
      final dataset = _buildRows(2000);
      final receivedPages = <String>[];

      final mockHttp = MockClient((request) async {
        final offsetStr = request.url.queryParameters['offset'];
        final limitStr = request.url.queryParameters['limit'];
        final int start;
        final int end;
        if (offsetStr != null && limitStr != null) {
          start = int.parse(offsetStr);
          final limit = int.parse(limitStr);
          end = start + limit - 1;
        } else {
          final range = request.headers['range'] ?? request.headers['Range'] ?? '';
          final parts = range.split('-');
          start = int.parse(parts[0]);
          end = int.parse(parts[1]);
        }
        receivedPages.add('$start-$end');

        if (start >= dataset.length) {
          return http.Response(
            jsonEncode(const []),
            200,
            request: request,
            headers: {'content-type': 'application/json'},
          );
        }

        final safeEnd = end >= dataset.length ? dataset.length - 1 : end;
        final slice = dataset.sublist(start, safeEnd + 1);
        return http.Response(
          jsonEncode(slice),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        httpClient: mockHttp,
      );
      final repo = SupabaseVotingRepository(client: client);

      final rows = await repo.exportVotes('period-2');

      expect(rows.length, 2000);
      expect(receivedPages, ['0-999', '1000-1999', '2000-2999']);
    });
  });
}
