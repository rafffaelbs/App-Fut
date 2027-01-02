import 'package:supabase_flutter/supabase_flutter.dart';
import '../../domain/repositories/voting_repository.dart';
import '../../models/voting_models.dart';
import 'supabase_config.dart';

class SupabaseVotingRepository implements VotingRepository {
  final SupabaseClient? _providedClient;

  SupabaseVotingRepository({SupabaseClient? client})
      : _providedClient = client;

  SupabaseClient get _client => _providedClient ?? SupabaseConfig.client;

  @override
  Future<VoteState> getVoteState(String groupId) async {
    final res = await _client.rpc(
      'get_vote_state',
      params: {'p_group_id': groupId},
    );
    if (res is Map) {
      return VoteState.fromJson(Map<String, dynamic>.from(res));
    }
    return const VoteState(isManager: false);
  }

  @override
  Future<void> castVote({
    required String periodId,
    required String targetPlayerId,
    required int pac,
    required int sho,
    required int pas,
    required int dri,
    required int def,
    required int phy,
    String obs = '',
  }) async {
    await _client.rpc(
      'cast_vote',
      params: {
        'p_period_id': periodId,
        'p_target': targetPlayerId,
        'p_pac': pac,
        'p_sho': sho,
        'p_pas': pas,
        'p_dri': dri,
        'p_def': def,
        'p_phy': phy,
        'p_obs': obs,
      },
    );
  }

  @override
  Future<void> removeVote({
    required String periodId,
    required String targetPlayerId,
  }) async {
    await _client.rpc(
      'remove_vote',
      params: {
        'p_period_id': periodId,
        'p_target': targetPlayerId,
      },
    );
  }

  @override
  Future<String> createVotePeriod({
    required String groupId,
    required String title,
    required List<String> seasonIds,
    String? baseSeasonId,
    int minGames = 20,
    int days = 7,
  }) async {
    final res = await _client.rpc(
      'create_vote_period',
      params: {
        'p_group_id': groupId,
        'p_title': title.trim(),
        'p_season_ids': seasonIds,
        'p_base_season_id': baseSeasonId,
        'p_min_games': minGames,
        'p_days': days,
      },
    );
    return res.toString();
  }

  @override
  Future<void> closeVotePeriod(String periodId) async {
    await _client.rpc(
      'close_vote_period',
      params: {'p_period_id': periodId},
    );
  }

  static const int exportPageSize = 1000;

  @override
  Future<List<ExportedVoteRow>> exportVotes(String periodId) async {
    final allRows = <ExportedVoteRow>[];
    var offset = 0;

    while (true) {
      final res = await _client
          .rpc(
            'export_votes',
            params: {'p_period_id': periodId},
          )
          .range(offset, offset + exportPageSize - 1);

      if (res is! List || res.isEmpty) {
        break;
      }

      final page = res
          .whereType<Map>()
          .map((m) => ExportedVoteRow.fromJson(Map<String, dynamic>.from(m)))
          .toList();
      allRows.addAll(page);

      if (res.length < exportPageSize) {
        break;
      }
      offset += exportPageSize;
    }

    return allRows;
  }
}
