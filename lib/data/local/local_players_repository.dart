import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/players_repository.dart';
import '../../models/player_badge_model.dart';
import '../../models/player_model.dart';
import '../../utils/overall_calculator.dart';
import 'app_database.dart';

/// Repositório local (SQLite/drift) para a tabela `players` e vínculo em `group_members`.
class LocalPlayersRepository implements PlayersRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LocalPlayersRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  static List<dynamic> _decodeBadges(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded : const [];
    } catch (_) {
      return const [];
    }
  }

  static Map<String, dynamic> _decodeAdvancedStats(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : const {};
    } catch (_) {
      return const {};
    }
  }

  static PlayerModel _fromRow(PlayerRow row) {
    return PlayerModel.fromMap({
      'id': row.id,
      'creator_id': row.creatorId,
      'name': row.name,
      'email': row.email,
      'created_at': row.createdAt,
      'icon': row.icon,
      'rating': row.rating,
      'totalGames': row.totalGames,
      'manual_badges': _decodeBadges(row.manualBadges),
      'goal_sound_url': row.goalSoundUrl,
      'name_effect': row.nameEffect,
      'monthly_highlight': row.monthlyHighlight,
      'golden_ball': row.goldenBall,
      'monthly_star_count': row.monthlyStarCount,
      'advanced_stats': _decodeAdvancedStats(row.advancedStats),
      'community_pac': row.communityPac,
      'community_sho': row.communitySho,
      'community_pas': row.communityPas,
      'community_dri': row.communityDri,
      'community_def': row.communityDef,
      'community_phy': row.communityPhy,
      'community_rating_override': row.communityRatingOverride,
    });
  }

  Future<PlayerModel> _requirePlayer(String playerId) async {
    final row = await (_db.select(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .getSingleOrNull();
    if (row == null) {
      throw Exception('Jogador não encontrado');
    }
    return _fromRow(row);
  }

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      null;

  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async {
    final query = _db.select(_db.players).join([
      innerJoin(
        _db.groupMembers,
        _db.groupMembers.playerId.equalsExp(_db.players.id),
      ),
    ])
      ..where(_db.groupMembers.groupId.equals(groupId));

    final rows = await query.get();
    return rows.map((r) => _fromRow(r.readTable(_db.players))).toList();
  }

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) async {
    final playerId = _uuid.v4();
    final memberId = _uuid.v4();
    final now = DateTime.now().toUtc().toIso8601String();
    final badgesJson =
        badges.isEmpty ? null : jsonEncode(badges.map((b) => b.toMap()).toList());

    final row = await _db.transaction(() async {
      await _db.into(_db.players).insert(
            PlayersCompanion.insert(
              id: playerId,
              name: name.trim(),
              creatorId: const Value(null),
              icon: Value(avatarUrl),
              manualBadges: Value(badgesJson),
              createdAt: now,
            ),
          );

      await _db.into(_db.groupMembers).insert(
            GroupMembersCompanion.insert(
              id: memberId,
              groupId: groupId,
              playerId: playerId,
              role: const Value('member'),
              joinedAt: now,
            ),
          );

      return (_db.select(_db.players)..where((t) => t.id.equals(playerId)))
          .getSingle();
    });

    return _fromRow(row);
  }

  @override
  Future<PlayerModel> updatePlayer(PlayerModel player, {String? groupId}) async {
    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(player.id)))
        .write(
      PlayersCompanion(
        name: Value(player.name.trim()),
        icon: Value(player.icon),
        manualBadges: Value(
          jsonEncode(player.manualBadges.map((b) => b.toMap()).toList()),
        ),
      ),
    );

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(player.id);
  }

  @override
  Future<PlayerModel> setPlayerIcon({
    required String playerId,
    required String? iconPath,
  }) async {
    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .write(PlayersCompanion(icon: Value(iconPath)));

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(playerId);
  }

  @override
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) async {
    final soundVal = (audioFileName != null && audioFileName.isNotEmpty)
        ? audioFileName
        : null;

    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .write(PlayersCompanion(goalSoundUrl: Value(soundVal)));

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(playerId);
  }

  @override
  Future<void> removePlayerFromGroup({
    required String groupId,
    required String playerId,
  }) async {
    await (_db.delete(_db.groupMembers)
          ..where(
            (t) => t.groupId.equals(groupId) & t.playerId.equals(playerId),
          ))
        .go();
  }

  @override
  Future<PlayerModel?> getPlayerById(String playerId) async {
    final row = await (_db.select(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .getSingleOrNull();
    return row != null ? _fromRow(row) : null;
  }

  @override
  Future<PlayerModel> setNameEffect({
    required String groupId,
    required String playerId,
    required String? effect,
  }) async {
    if (effect != null && !PlayersRepository.validNameEffects.contains(effect)) {
      throw ArgumentError('Efeito de nome inválido: $effect');
    }

    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .write(PlayersCompanion(nameEffect: Value(effect)));

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(playerId);
  }

  @override
  Future<PlayerModel> setMonthlyHighlight({
    required String groupId,
    required String playerId,
    required bool value,
  }) async {
    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .write(PlayersCompanion(monthlyHighlight: Value(value)));

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(playerId);
  }

  @override
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) async {
    for (final key in kAttributeKeys) {
      final v = attributes.valueOf(key);
      if (v != null && (v < 0 || v > 100)) {
        throw ArgumentError('${kAttributeLabels[key]} deve estar entre 0 e 100.');
      }
    }
    final o = attributes.ratingOverride;
    if (o != null && (o < 0 || o > 100)) {
      throw ArgumentError(
        'A nota da comunidade (override) deve estar entre 0 e 100.',
      );
    }

    final updatedCount = await (_db.update(_db.players)
          ..where((t) => t.id.equals(playerId)))
        .write(
      PlayersCompanion(
        communityPac: Value(attributes.pac),
        communitySho: Value(attributes.sho),
        communityPas: Value(attributes.pas),
        communityDri: Value(attributes.dri),
        communityDef: Value(attributes.def),
        communityPhy: Value(attributes.phy),
        communityRatingOverride: Value(attributes.ratingOverride),
      ),
    );

    if (updatedCount == 0) {
      throw Exception('Jogador não encontrado');
    }

    return _requirePlayer(playerId);
  }

  @override
  Future<PlayerModel> setAdvancedStat({
    required String groupId,
    required String playerId,
    required Map<String, dynamic> patch,
  }) async {
    return _db.transaction(() async {
      final current = await _requirePlayer(playerId);
      final merged = <String, dynamic>{
        ...current.advancedStats,
        ...patch,
      };
      merged.removeWhere((_, v) => v == null);

      await (_db.update(_db.players)..where((t) => t.id.equals(playerId)))
          .write(PlayersCompanion(advancedStats: Value(jsonEncode(merged))));

      return _requirePlayer(playerId);
    });
  }
}
