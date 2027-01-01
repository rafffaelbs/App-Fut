import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

part 'app_database.g.dart';

/// Banco de dados SQLite local (drift) do app público offline.
@DriftDatabase(
  tables: [
    Groups,
    GroupMembers,
    Players,
    Seasons,
    Sessions,
    SessionArrivals,
    Matches,
    MatchLineups,
    MatchEvents,
    CustomBadges,
    PlayerPhotos,
    SessionPayments,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Nome padrão do arquivo SQLite no diretório de documentos do aparelho.
  static const String databaseFileName = 'app_do_fut.db';

  AppDatabase() : super(_openConnection());

  /// Construtor para testes (ex.: `NativeDatabase.memory()`).
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (Migrator m) async {
      await m.createAll();
    },
    onUpgrade: (Migrator m, int from, int to) async {
      if (from < 2) {
        await m.addColumn(matches, matches.extras);
      }
      if (from < 3) {
        await m.createTable(playerPhotos);
      }
      if (from < 4) {
        await m.createTable(sessionPayments);
      }
    },
    beforeOpen: (OpeningDetails details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, AppDatabase.databaseFileName));
    return NativeDatabase.createInBackground(file);
  });
}
