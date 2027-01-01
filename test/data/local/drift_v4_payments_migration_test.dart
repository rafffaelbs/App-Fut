import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as sqlite;

import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_backup_service.dart';
import 'package:app_do_fut/data/local/local_session_payments_repository.dart';
import 'package:app_do_fut/models/session_payment_model.dart';

/// Cria um arquivo SQLite no formato da schemaVersion 3 (com `matches.extras`
/// e `player_photos`, mas SEM a tabela `session_payments`).
void _createV3DatabaseFile(String path) {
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
    rawDb.execute('''
      CREATE TABLE matches (
        id TEXT NOT NULL PRIMARY KEY,
        session_id TEXT NOT NULL REFERENCES sessions(id) ON DELETE CASCADE,
        group_id TEXT NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
        played_at TEXT NOT NULL,
        duration_seconds INTEGER NULL,
        score_red INTEGER NOT NULL DEFAULT 0,
        score_white INTEGER NOT NULL DEFAULT 0,
        extras TEXT NULL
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
        title TEXT NOT NULL,
        desc TEXT NOT NULL DEFAULT '',
        icon TEXT NOT NULL,
        created_at TEXT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0
      );
    ''');
    rawDb.execute('''
      CREATE TABLE player_photos (
        id TEXT NOT NULL PRIMARY KEY,
        bytes BLOB NOT NULL,
        created_at TEXT NOT NULL
      );
    ''');

    rawDb.execute(
      "INSERT INTO groups (id, name, created_at) VALUES ('g1', 'Pelada v3', '2026-06-01T00:00:00Z');",
    );
    rawDb.execute(
      "INSERT INTO players (id, name, created_at) VALUES ('p1', 'Ana', '2026-06-01T00:00:00Z'), ('p2', 'Beto', '2026-06-01T00:00:00Z');",
    );
    rawDb.execute(
      "INSERT INTO sessions (id, group_id, title, session_date) VALUES ('s1', 'g1', 'Pelada Junho', '2026-06-10T18:00:00Z');",
    );
    rawDb.execute('PRAGMA user_version = 3;');
  } finally {
    rawDb.close();
  }
}

void main() {
  test('migração drift 3 -> 4 cria session_payments, preserva dados e salva/lê pagamento',
      () async {
    final tmpDir = await Directory.systemTemp.createTemp('peladex_v3_mig_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final dbPath = p.join(tmpDir.path, 'app_do_fut.db');
    _createV3DatabaseFile(dbPath);

    final db = AppDatabase.forTesting(NativeDatabase(File(dbPath)));
    addTearDown(() async => db.close());

    // Pelada v3 preservada.
    final sessions = await db.select(db.sessions).get();
    expect(sessions.length, 1);
    expect(sessions.first.id, 's1');
    expect(sessions.first.title, 'Pelada Junho');

    // Repositório salva e lê pagamento na nova tabela.
    final repo = LocalSessionPaymentsRepository(db);
    expect(await repo.load('s1'), isNull);

    await repo.save(
      const SessionPaymentData(
        sessionId: 's1',
        mode: PaymentBillingMode.splitTotal,
        totalCourtCents: 10000,
        pixKey: 'chave@exemplo.com',
        receiverName: 'Ana Silva',
        receiverCity: 'Recife',
        entries: [
          SessionPaymentEntry(playerId: 'p1', name: 'Ana', paid: true),
          SessionPaymentEntry(
            playerId: 'p2',
            name: 'Beto',
            exempt: true,
            exemptReason: 'Goleiro',
          ),
        ],
      ),
    );

    final loaded = await repo.load('s1');
    expect(loaded, isNotNull);
    expect(loaded!.mode, PaymentBillingMode.splitTotal);
    expect(loaded.totalCourtCents, 10000);
    expect(loaded.pixKey, 'chave@exemplo.com');
    expect(loaded.entries.length, 2);
    expect(loaded.entries.first.paid, isTrue);
    expect(loaded.entries.last.exemptReason, 'Goleiro');

    // Apagar a sessão faz cascade e limpa o pagamento.
    await (db.delete(db.sessions)..where((t) => t.id.equals('s1'))).go();
    expect(await repo.load('s1'), isNull);
  });

  test('importação de backup v3 funciona no app v4 e migra ao reabrir', () async {
    final tmpDir = await Directory.systemTemp.createTemp('peladex_v3_bkp_');
    addTearDown(() async {
      if (await tmpDir.exists()) await tmpDir.delete(recursive: true);
    });

    final backupV3Path = p.join(tmpDir.path, 'backup_v3.db');
    _createV3DatabaseFile(backupV3Path);

    final activeDbFile = File(p.join(tmpDir.path, 'active.db'));
    AppDatabase db = AppDatabase.forTesting(NativeDatabase(activeDbFile));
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

    final validation = await backupService.validateBackup(backupV3Path);
    expect(validation.isValid, isTrue, reason: validation.errorMessage);
    expect(validation.schemaVersion, 3);

    await backupService.importBackup(backupV3Path);

    final sessions = await db.select(db.sessions).get();
    expect(sessions.length, 1);
    expect(sessions.first.id, 's1');

    // Após importar v3 e reabrir v4, tabela session_payments existe e funciona.
    final repo = LocalSessionPaymentsRepository(db);
    await repo.save(
      const SessionPaymentData(
        sessionId: 's1',
        perPersonCents: 1500,
        entries: [
          SessionPaymentEntry(playerId: 'p1', name: 'Ana', paid: true),
        ],
      ),
    );
    final loaded = await repo.load('s1');
    expect(loaded?.perPersonCents, 1500);

    await db.close();
  });
}
