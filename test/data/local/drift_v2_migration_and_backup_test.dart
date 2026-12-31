import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_backup_service.dart';
import 'package:app_do_fut/data/local/local_matches_repository.dart';

/// Cria um arquivo SQLite no formato exato da schemaVersion 1 (sem a coluna
/// `extras` na tabela `matches`), populado com 1 grupo, 1 pelada, 2 jogadores
/// e 1 partida antiga.
void _createV1DatabaseFile(String path) {
  final rawDb = sqlite.sqlite3.open(path);
  try {
    rawDb.execute('PRAGMA foreign_keys = ON;');
    rawDb.execute('''
      CREATE TABLE groups (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        sync_code TEXT NULL,
        created_at TEXT NOT NULL,
        require_gk INTEGER NOT NULL DEFAULT 0,
        show_tactical_pitch INTEGER NOT NULL DEFAULT 1,
        creator_id TEXT NULL,
        invite_code TEXT NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE players (
        id TEXT NOT NULL PRIMARY KEY,
        name TEXT NOT NULL,
        icon TEXT NULL,
        rating REAL NOT NULL DEFAULT 6.5,
        total_games INTEGER NOT NULL DEFAULT 0,
        games INTEGER NULL, wins INTEGER NULL, draws INTEGER NULL, losses INTEGER NULL,
        goals INTEGER NULL, assists INTEGER NULL, yellow_cards INTEGER NULL, red_cards INTEGER NULL,
        own_goals INTEGER NULL, clean_sheets INTEGER NULL, hat_tricks INTEGER NULL,
        total_team_goals INTEGER NULL, biggest_win_margin INTEGER NULL, biggest_win_score TEXT NULL,
        biggest_loss_margin INTEGER NULL, biggest_loss_score TEXT NULL,
        current_unbeaten INTEGER NULL, max_unbeaten INTEGER NULL,
        advanced_stats TEXT NULL, manual_badges TEXT NULL,
        created_at TEXT NOT NULL, creator_id TEXT NULL, email TEXT NULL, goal_sound_url TEXT NULL,
        name_effect TEXT NULL, monthly_highlight INTEGER NOT NULL DEFAULT 0,
        community_pac INTEGER NULL, community_sho INTEGER NULL, community_pas INTEGER NULL,
        community_dri INTEGER NULL, community_def INTEGER NULL, community_phy INTEGER NULL,
        community_rating_override REAL NULL, golden_ball INTEGER NOT NULL DEFAULT 0,
        monthly_star_count INTEGER NOT NULL DEFAULT 0
      );
    ''');
    rawDb.execute('''
      CREATE TABLE group_members (
        id TEXT NOT NULL PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
        role TEXT NOT NULL DEFAULT 'member',
        joined_at TEXT NOT NULL,
        UNIQUE(group_id, player_id)
      );
    ''');
    rawDb.execute('''
      CREATE TABLE seasons (
        id TEXT NOT NULL PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        start_date TEXT NOT NULL,
        end_date TEXT NOT NULL,
        is_pre_season INTEGER NOT NULL DEFAULT 0,
        parent_season_id TEXT NULL REFERENCES seasons(id),
        is_active INTEGER NOT NULL DEFAULT 1
      );
    ''');
    rawDb.execute('''
      CREATE TABLE sessions (
        id TEXT NOT NULL PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        season_id TEXT NULL REFERENCES seasons(id),
        title TEXT NOT NULL,
        session_date TEXT NOT NULL,
        started_at TEXT NULL, status TEXT NULL, player_count INTEGER NULL,
        match_duration_minutes INTEGER NULL, win_limit INTEGER NULL, streak_action TEXT NULL,
        draft_mode INTEGER NULL DEFAULT 0, is_running INTEGER NULL DEFAULT 0,
        is_overtime INTEGER NULL DEFAULT 0, seconds_played INTEGER NULL DEFAULT 0,
        score_red INTEGER NULL DEFAULT 0, score_white INTEGER NULL DEFAULT 0,
        red_streak INTEGER NULL DEFAULT 0, white_streak INTEGER NULL DEFAULT 0
      );
    ''');
    rawDb.execute('''
      CREATE TABLE session_arrivals (
        id TEXT NOT NULL PRIMARY KEY,
        session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
        player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
        arrival_order INTEGER NOT NULL DEFAULT 0,
        desistiu INTEGER NOT NULL DEFAULT 0,
        team TEXT NULL, is_goalkeeper INTEGER NULL, updated_at TEXT NOT NULL,
        UNIQUE(session_id, player_id)
      );
    ''');
    // Tabela matches v1: SEM a coluna `extras`!
    rawDb.execute('''
      CREATE TABLE matches (
        id TEXT NOT NULL PRIMARY KEY,
        session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        played_at TEXT NOT NULL,
        duration_seconds INTEGER NULL,
        score_red INTEGER NOT NULL DEFAULT 0,
        score_white INTEGER NOT NULL DEFAULT 0
      );
    ''');
    rawDb.execute('''
      CREATE TABLE match_lineups (
        id TEXT NOT NULL PRIMARY KEY,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        player_id TEXT NOT NULL REFERENCES players(id),
        team TEXT NOT NULL,
        is_goalkeeper INTEGER NULL,
        rating_snapshot REAL NULL,
        total_games_snapshot INTEGER NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE match_events (
        id TEXT NOT NULL PRIMARY KEY,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        player_id TEXT NOT NULL REFERENCES players(id),
        assist_player_id TEXT NULL REFERENCES players(id),
        event_type TEXT NOT NULL,
        team TEXT NULL,
        event_time TEXT NULL
      );
    ''');
    rawDb.execute('''
      CREATE TABLE custom_badges (
        id TEXT NOT NULL PRIMARY KEY,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        color TEXT NULL,
        icon TEXT NULL,
        description TEXT NULL,
        created_at TEXT NOT NULL
      );
    ''');

    rawDb.execute(
      "INSERT INTO groups (id, name, created_at) VALUES ('g1', 'Pelada v1', '2026-01-01T00:00:00Z');",
    );
    rawDb.execute(
      "INSERT INTO players (id, name, created_at) VALUES ('p1', 'Ana', '2026-01-01T00:00:00Z'), ('p2', 'Beto', '2026-01-01T00:00:00Z');",
    );
    rawDb.execute(
      "INSERT INTO sessions (id, group_id, title, session_date) VALUES ('s1', 'g1', 'Pelada Antiga', '2026-01-10T18:00:00Z');",
    );
    rawDb.execute(
      "INSERT INTO matches (id, session_id, group_id, played_at, duration_seconds, score_red, score_white) "
      "VALUES ('m-v1', 's1', 'g1', '2026-01-10T18:10:00Z', 480, 3, 2);",
    );
    rawDb.execute(
      "INSERT INTO match_lineups (id, match_id, player_id, team, is_goalkeeper) "
      "VALUES ('l1', 'm-v1', 'p1', 'red', 0), ('l2', 'm-v1', 'p2', 'white', 0);",
    );
    rawDb.execute('PRAGMA user_version = 1;');
  } finally {
    rawDb.close();
  }
}

void main() {
  test('migração drift 1 -> 2 adiciona matches.extras, preserva partida antiga e grava/lê extras sem duplicar no reenvio',
      () async {
    final tmpDir = await Directory.systemTemp.createTemp('peladex_v1_mig_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final dbPath = p.join(tmpDir.path, 'app_do_fut.db');
    _createV1DatabaseFile(dbPath);

    final db = AppDatabase.forTesting(NativeDatabase(File(dbPath)));
    addTearDown(() async => db.close());

    final repo = LocalMatchesRepository(db);

    // 1. Partida antiga da v1 continua legível e sem extras
    final before = await repo.getMatchesBySession('s1');
    expect(before.length, 1);
    expect(before.first.id, 'm-v1');
    expect(before.first.extras, isNull);

    // 2. Grava nova partida com extras (trocas + coringas)
    final extrasPayload = {
      'v': 1,
      'subs': [
        {'out': 'p1', 'in': 'p2', 'team': 'red', 'gk': false, 'min': '02:30'},
      ],
      'coringas': ['p2'],
    };
    await repo.savePendingMatch(
      matchId: 'm-v2',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'played_at': '2026-01-10T18:25:00Z',
        'duration_seconds': 420,
        'score_red': 1,
        'score_white': 0,
        'extras': extrasPayload,
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p2', 'team': 'red', 'is_goalkeeper': false},
      ],
      events: const [],
    );

    // 3. Reenvio com o mesmo matchId não duplica
    await repo.savePendingMatch(
      matchId: 'm-v2',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'played_at': '2026-01-10T18:25:00Z',
        'duration_seconds': 420,
        'score_red': 1,
        'score_white': 0,
        'extras': extrasPayload,
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p2', 'team': 'red', 'is_goalkeeper': false},
      ],
      events: const [],
      isRetry: true,
    );

    final after = await repo.getMatchesBySession('s1');
    expect(after.length, 2);
    final m2 = after.firstWhere((m) => m.id == 'm-v2');
    expect(m2.extraSubstitutions.length, 1);
    expect(m2.extraSubstitutions.first.outId, 'p1');
    expect(m2.extraCoringaIds, {'p2'});
  });

  test('importação de backup v1 funciona no app v2 e migra ao reabrir', () async {
    final tmpDir = await Directory.systemTemp.createTemp('peladex_v1_bkp_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final backupV1Path = p.join(tmpDir.path, 'backup_v1.db');
    _createV1DatabaseFile(backupV1Path);

    final activeDbFile = File(p.join(tmpDir.path, 'active.db'));
    AppDatabase db = AppDatabase.forTesting(NativeDatabase(activeDbFile));
    // Garante que o banco ativo v2 foi criado no disco.
    await db.select(db.groups).get();

    final backupService = LocalBackupService(
      databaseProvider: () => db,
      closeDatabase: () async => db.close(),
      reopenDatabase: () async {
        db = AppDatabase.forTesting(NativeDatabase(activeDbFile));
      },
      databaseFileProvider: () async => activeDbFile,
      safetyBackupDirectoryProvider: () async =>
          Directory(p.join(tmpDir.path, 'backups')),
      clearCaches: () async {},
    );

    final validation = await backupService.validateBackup(backupV1Path);
    expect(validation.isValid, isTrue, reason: validation.errorMessage);
    expect(validation.schemaVersion, 1);

    await backupService.importBackup(backupV1Path);

    // Após importar backup v1 e reabrir com AppDatabase v2, migração 1 -> 2 roda
    // e a partida antiga + novas partidas com extras funcionam.
    final repo = LocalMatchesRepository(db);
    final imported = await repo.getMatchesBySession('s1');
    expect(imported.length, 1);
    expect(imported.first.id, 'm-v1');

    await db.close();
  });
}
