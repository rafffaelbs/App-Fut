import '../../models/voting_models.dart';

abstract class VotingRepository {
  Future<VoteState> getVoteState(String groupId);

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
  });

  Future<void> removeVote({
    required String periodId,
    required String targetPlayerId,
  });

  Future<String> createVotePeriod({
    required String groupId,
    required String title,
    required List<String> seasonIds,
    String? baseSeasonId,
    int minGames = 20,
    int days = 7,
  });

  Future<void> closeVotePeriod(String periodId);

  Future<List<ExportedVoteRow>> exportVotes(String periodId);
}
