import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/seasons_repository.dart';
import '../../models/season_model.dart';
import 'app_database.dart';

/// Repositório local (SQLite/drift) para a tabela `seasons`.
class LocalSeasonsRepository implements SeasonsRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LocalSeasonsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  static String _formatDate(DateTime? date) {
    if (date == null) return '';
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }

  static SeasonModel _fromRow(SeasonRow row) {
    return SeasonModel(
      id: row.id,
      groupId: row.groupId,
      name: row.name,
      startDate: row.startDate.isEmpty ? null : DateTime.tryParse(row.startDate),
      endDate: row.endDate.isEmpty ? null : DateTime.tryParse(row.endDate),
      isActive: row.isActive,
    );
  }

  @override
  Future<List<SeasonModel>?> getCachedSeasons(String groupId) =>
      getSeasons(groupId);

  @override
  Future<List<SeasonModel>> getSeasons(String groupId) async {
    final rows = await (_db.select(_db.seasons)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([
            (t) => OrderingTerm.desc(t.isActive),
            (t) => OrderingTerm.desc(t.startDate),
          ]))
        .get();

    return rows.map(_fromRow).toList();
  }

  @override
  Future<SeasonModel?> getCurrentSeason(String groupId) async {
    final rows = await (_db.select(_db.seasons)
          ..where((t) => t.groupId.equals(groupId) & t.isActive.equals(true))
          ..limit(1))
        .get();

    if (rows.isEmpty) return null;
    return _fromRow(rows.first);
  }

  @override
  Future<SeasonModel> createSeason({
    required String groupId,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = true,
  }) async {
    final id = _uuid.v4();
    final trimmedName = name.trim();
    final startStr = _formatDate(startDate);
    final endStr = _formatDate(endDate);

    final row = await _db.transaction(() async {
      if (isActive) {
        await (_db.update(_db.seasons)
              ..where((t) => t.groupId.equals(groupId)))
            .write(const SeasonsCompanion(isActive: Value(false)));
      }

      await _db.into(_db.seasons).insert(
            SeasonsCompanion.insert(
              id: id,
              groupId: groupId,
              name: trimmedName,
              startDate: startStr,
              endDate: endStr,
              isActive: Value(isActive),
            ),
          );

      return (_db.select(_db.seasons)..where((t) => t.id.equals(id)))
          .getSingle();
    });

    return _fromRow(row);
  }

  @override
  Future<SeasonModel> updateSeason(SeasonModel season) async {
    final row = await _db.transaction(() async {
      if (season.isActive) {
        await (_db.update(_db.seasons)
              ..where((t) => t.groupId.equals(season.groupId)))
            .write(const SeasonsCompanion(isActive: Value(false)));
      }

      final updatedCount = await (_db.update(_db.seasons)
            ..where((t) => t.id.equals(season.id)))
          .write(
        SeasonsCompanion(
          groupId: Value(season.groupId),
          name: Value(season.name),
          startDate: Value(_formatDate(season.startDate)),
          endDate: Value(_formatDate(season.endDate)),
          isActive: Value(season.isActive),
        ),
      );

      if (updatedCount == 0) {
        throw Exception('Temporada não encontrada');
      }

      return (_db.select(_db.seasons)..where((t) => t.id.equals(season.id)))
          .getSingle();
    });

    return _fromRow(row);
  }

  @override
  Future<void> deleteSeason({
    required String groupId,
    required String seasonId,
  }) async {
    await (_db.delete(_db.seasons)
          ..where((t) => t.id.equals(seasonId) & t.groupId.equals(groupId)))
        .go();
  }
}
