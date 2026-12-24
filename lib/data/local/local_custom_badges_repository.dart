import 'package:drift/drift.dart';

import '../../domain/repositories/custom_badges_repository.dart';
import 'app_database.dart';

/// Implementação SQLite (drift) de [CustomBadgesRepository] usando a tabela
/// `custom_badges` do [AppDatabase].
class LocalCustomBadgesRepository implements CustomBadgesRepository {
  LocalCustomBadgesRepository(this._db);

  final AppDatabase _db;

  /// Marca grupos para os quais `saveCustomBadges` já foi chamado nesta sessão
  /// (mesmo com lista vazia), preservando o comportamento de `hasCustomBadges`
  /// do [PrefsCustomBadgesRepository] sem alterar o schema v1 do banco.
  final Set<String> _savedGroups = <String>{};

  @override
  Future<bool> hasCustomBadges(String groupId) async {
    if (_savedGroups.contains(groupId)) {
      return true;
    }
    final existing = await (_db.select(_db.customBadges)
          ..where((t) => t.groupId.equals(groupId))
          ..limit(1))
        .getSingleOrNull();
    return existing != null;
  }

  @override
  Future<List<Map<String, dynamic>>> getCustomBadges(String groupId) async {
    final rows = await (_db.select(_db.customBadges)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
        .get();

    return rows
        .map(
          (row) => <String, dynamic>{
            'id': row.id,
            'title': row.title,
            'desc': row.desc,
            'icon': row.icon,
            'created_at': row.createdAt,
          },
        )
        .toList();
  }

  @override
  Future<void> saveCustomBadges(
    String groupId,
    List<Map<String, dynamic>> badges,
  ) async {
    await _db.transaction(() async {
      await (_db.delete(_db.customBadges)
            ..where((t) => t.groupId.equals(groupId)))
          .go();

      for (var i = 0; i < badges.length; i++) {
        final badge = badges[i];
        await _db.into(_db.customBadges).insert(
              CustomBadgesCompanion.insert(
                id: (badge['id'] ?? '').toString(),
                groupId: groupId,
                title: (badge['title'] ?? '').toString(),
                desc: Value((badge['desc'] ?? '').toString()),
                icon: (badge['icon'] ?? '').toString(),
                createdAt: Value(badge['created_at']?.toString()),
                sortOrder: Value(i),
              ),
            );
      }
    });

    _savedGroups.add(groupId);
  }
}
