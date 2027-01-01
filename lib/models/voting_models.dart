class VotePeriod {
  final String id;
  final String title;
  final DateTime opensAt;
  final DateTime closesAt;
  final bool open;

  const VotePeriod({
    required this.id,
    required this.title,
    required this.opensAt,
    required this.closesAt,
    required this.open,
  });

  factory VotePeriod.fromJson(Map<String, dynamic> json) {
    return VotePeriod(
      id: json['id'].toString(),
      title: (json['title'] ?? '').toString(),
      opensAt: DateTime.tryParse((json['opens_at'] ?? '').toString()) ??
          DateTime.now(),
      closesAt: DateTime.tryParse((json['closes_at'] ?? '').toString()) ??
          DateTime.now(),
      open: json['open'] == true,
    );
  }
}

class VoteTarget {
  final String id;
  final String name;
  final String? icon;

  const VoteTarget({
    required this.id,
    required this.name,
    this.icon,
  });

  factory VoteTarget.fromJson(Map<String, dynamic> json) {
    return VoteTarget(
      id: json['id'].toString(),
      name: (json['name'] ?? '').toString(),
      icon: json['icon']?.toString(),
    );
  }
}

class PlayerVote {
  final String targetId;
  final int pac;
  final int sho;
  final int pas;
  final int dri;
  final int def;
  final int phy;
  final String obs;

  const PlayerVote({
    required this.targetId,
    required this.pac,
    required this.sho,
    required this.pas,
    required this.dri,
    required this.def,
    required this.phy,
    this.obs = '',
  });

  factory PlayerVote.fromJson(Map<String, dynamic> json) {
    return PlayerVote(
      targetId: json['target'].toString(),
      pac: (json['pac'] as num).toInt(),
      sho: (json['sho'] as num).toInt(),
      pas: (json['pas'] as num).toInt(),
      dri: (json['dri'] as num).toInt(),
      def: (json['def'] as num).toInt(),
      phy: (json['phy'] as num).toInt(),
      obs: (json['obs'] ?? '').toString(),
    );
  }
}

class VoterProgress {
  final String name;
  final int count;

  const VoterProgress({
    required this.name,
    required this.count,
  });

  factory VoterProgress.fromJson(Map<String, dynamic> json) {
    return VoterProgress(
      name: (json['name'] ?? '').toString(),
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class VoteState {
  final bool isManager;
  final String? playerId;
  final VotePeriod? period;
  final bool canVote;
  final List<VoteTarget> targets;
  final List<PlayerVote> myVotes;
  final List<VoterProgress>? progress;

  const VoteState({
    required this.isManager,
    this.playerId,
    this.period,
    this.canVote = false,
    this.targets = const [],
    this.myVotes = const [],
    this.progress,
  });

  factory VoteState.fromJson(Map<String, dynamic> json) {
    final periodRaw = json['period'];
    final targetsRaw = json['targets'];
    final myVotesRaw = json['my_votes'];
    final progressRaw = json['progress'];

    return VoteState(
      isManager: json['is_manager'] == true,
      playerId: json['player_id']?.toString(),
      period: periodRaw is Map
          ? VotePeriod.fromJson(Map<String, dynamic>.from(periodRaw))
          : null,
      canVote: json['can_vote'] == true,
      targets: targetsRaw is List
          ? targetsRaw
              .whereType<Map>()
              .map((m) => VoteTarget.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : const [],
      myVotes: myVotesRaw is List
          ? myVotesRaw
              .whereType<Map>()
              .map((m) => PlayerVote.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : const [],
      progress: progressRaw is List
          ? progressRaw
              .whereType<Map>()
              .map((m) => VoterProgress.fromJson(Map<String, dynamic>.from(m)))
              .toList()
          : null,
    );
  }
}

class ExportedVoteRow {
  final String votanteId;
  final String votante;
  final String jogadorId;
  final String jogador;
  final int pac;
  final int sho;
  final int pas;
  final int dri;
  final int def;
  final int phy;
  final String obs;

  const ExportedVoteRow({
    required this.votanteId,
    required this.votante,
    required this.jogadorId,
    required this.jogador,
    required this.pac,
    required this.sho,
    required this.pas,
    required this.dri,
    required this.def,
    required this.phy,
    this.obs = '',
  });

  factory ExportedVoteRow.fromJson(Map<String, dynamic> json) {
    return ExportedVoteRow(
      votanteId: (json['votante_id'] ?? '').toString(),
      votante: (json['votante'] ?? '').toString(),
      jogadorId: (json['jogador_id'] ?? '').toString(),
      jogador: (json['jogador'] ?? '').toString(),
      pac: (json['pac'] as num).toInt(),
      sho: (json['sho'] as num).toInt(),
      pas: (json['pas'] as num).toInt(),
      dri: (json['dri'] as num).toInt(),
      def: (json['def'] as num).toInt(),
      phy: (json['phy'] as num).toInt(),
      obs: (json['obs'] ?? '').toString(),
    );
  }
}
