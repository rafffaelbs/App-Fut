import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/constants.dart';
import '../utils/match_lineup_builder.dart';
import '../utils/player_identity.dart';

/// Snapshot completo do estado local da partida em andamento salvo em
/// [SharedPreferences]. Mantém exatamente as mesmas 16 chaves e formatos
/// legados (ver `docs/ARCHITECTURE.md` seção 9).
class MatchRuntimeSnapshot {
  final List<Map<String, dynamic>> presentPlayers;
  final List<Map<String, dynamic>> teamRed;
  final List<Map<String, dynamic>> teamWhite;
  final int scoreRed;
  final int scoreWhite;
  final List<Map<String, dynamic>> matchEvents;
  final bool isOvertime;
  final int secondsPlayed;
  final bool isRunning;
  final DateTime? lastStartTime;
  final int redWinStreak;
  final int whiteWinStreak;
  final Map<String, dynamic>? activeGkRed;
  final Map<String, dynamic>? activeGkWhite;
  final Map<String, dynamic>? firstGkRed;
  final Map<String, dynamic>? firstGkWhite;

  const MatchRuntimeSnapshot({
    required this.presentPlayers,
    required this.teamRed,
    required this.teamWhite,
    required this.scoreRed,
    required this.scoreWhite,
    required this.matchEvents,
    required this.isOvertime,
    required this.secondsPlayed,
    required this.isRunning,
    required this.lastStartTime,
    required this.redWinStreak,
    required this.whiteWinStreak,
    required this.activeGkRed,
    required this.activeGkWhite,
    required this.firstGkRed,
    required this.firstGkWhite,
  });
}

/// Preferências locais de visualização/comportamento da tela de partida.
class MatchScreenPrefs {
  final bool showTacticalPitch;
  final bool pitchHorizontal;
  final bool pitchUseChips;
  final bool requireGk;
  final bool confirmTimerEnabled;
  final bool queueBalanceEnabled;

  const MatchScreenPrefs({
    required this.showTacticalPitch,
    required this.pitchHorizontal,
    required this.pitchUseChips,
    required this.requireGk,
    required this.confirmTimerEnabled,
    required this.queueBalanceEnabled,
  });
}

/// Dados legados opcionais lidos de `sessions_<groupId>`.
class LegacySessionSettings {
  final int winLimit;
  final bool? draftMode;
  final String? streakAction;

  const LegacySessionSettings({
    this.winLimit = 3,
    this.draftMode,
    this.streakAction,
  });
}

/// Responsável por gravar e ler o estado da partida em andamento em
/// [SharedPreferences], preservando ordem de gravação, chaves e formatos.
class MatchStateStore {
  bool _savingState = false;
  bool _saveStateQueued = false;

  /// Enfileira a gravação para que múltiplas chamadas seguidas virem no
  /// máximo duas passagens (sempre com o estado mais recente).
  Future<void> save(MatchRuntimeSnapshot Function() readLatest) async {
    if (_savingState) {
      _saveStateQueued = true;
      return;
    }
    _savingState = true;
    try {
      do {
        _saveStateQueued = false;
        await write(readLatest());
      } while (_saveStateQueued);
    } finally {
      _savingState = false;
    }
  }

  /// Grava as 16 chaves da partida na mesma ordem original.
  Future<void> write(MatchRuntimeSnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    final String id = sessionId;

    await prefs.setString(
      'present_players_$id',
      jsonEncode(snapshot.presentPlayers),
    );
    await prefs.setString('team_red_$id', jsonEncode(snapshot.teamRed));
    await prefs.setString('team_white_$id', jsonEncode(snapshot.teamWhite));
    await prefs.setInt('score_red_$id', snapshot.scoreRed);
    await prefs.setInt('score_white_$id', snapshot.scoreWhite);
    await prefs.setString(
      'match_events_$id',
      jsonEncode(snapshot.matchEvents),
    );
    await prefs.setBool('is_overtime_$id', snapshot.isOvertime);
    await prefs.setInt('seconds_played_$id', snapshot.secondsPlayed);
    await prefs.setBool('is_running_$id', snapshot.isRunning);

    if (snapshot.lastStartTime != null) {
      await prefs.setString(
        'start_timestamp_$id',
        snapshot.lastStartTime!.toIso8601String(),
      );
    } else {
      await prefs.remove('start_timestamp_$id');
    }

    await prefs.setInt('red_streak_$id', snapshot.redWinStreak);
    await prefs.setInt('white_streak_$id', snapshot.whiteWinStreak);

    if (snapshot.activeGkRed != null) {
      await prefs.setString(
        'active_gk_red_$id',
        jsonEncode(snapshot.activeGkRed),
      );
    } else {
      await prefs.remove('active_gk_red_$id');
    }
    if (snapshot.activeGkWhite != null) {
      await prefs.setString(
        'active_gk_white_$id',
        jsonEncode(snapshot.activeGkWhite),
      );
    } else {
      await prefs.remove('active_gk_white_$id');
    }
    if (snapshot.firstGkRed != null) {
      await prefs.setString(
        'first_gk_red_$id',
        jsonEncode(snapshot.firstGkRed),
      );
    } else {
      await prefs.remove('first_gk_red_$id');
    }
    if (snapshot.firstGkWhite != null) {
      await prefs.setString(
        'first_gk_white_$id',
        jsonEncode(snapshot.firstGkWhite),
      );
    } else {
      await prefs.remove('first_gk_white_$id');
    }
  }

  /// Lê as preferências de exibição da tela de partida.
  static MatchScreenPrefs readPrefs(SharedPreferences prefs) {
    final bool useCards = prefs.getBool('pitch_use_cards') ??
        (!(prefs.getBool('pitch_use_chips') ?? false));
    final defaults = resolveMatchToggleDefaults(
      requireGkPref: prefs.getBool('require_gk'),
      queueBalancePref: prefs.getBool(kPrefQueueBalanceEnabled),
    );
    return MatchScreenPrefs(
      showTacticalPitch: prefs.getBool('show_tactical_pitch') ?? true,
      pitchHorizontal: prefs.getBool('pitch_horizontal') ?? true,
      pitchUseChips: !useCards,
      requireGk: defaults.requireGk,
      confirmTimerEnabled: prefs.getBool(kPrefConfirmTimerEnabled) ?? true,
      queueBalanceEnabled: defaults.queueBalanceEnabled,
    );
  }

  /// Lê o estado da partida em andamento salvo em [SharedPreferences].
  MatchRuntimeSnapshot readSnapshot(SharedPreferences prefs) {
    final String id = sessionId;

    final List<Map<String, dynamic>> presentPlayers =
        prefs.containsKey('present_players_$id')
            ? ensurePlayerIds(
                List<Map<String, dynamic>>.from(
                  jsonDecode(prefs.getString('present_players_$id')!),
                ),
              )
            : [];
    final List<Map<String, dynamic>> teamRed = prefs.containsKey('team_red_$id')
        ? ensurePlayerIds(
            List<Map<String, dynamic>>.from(
              jsonDecode(prefs.getString('team_red_$id')!),
            ),
          )
        : [];
    final List<Map<String, dynamic>> teamWhite =
        prefs.containsKey('team_white_$id')
            ? ensurePlayerIds(
                List<Map<String, dynamic>>.from(
                  jsonDecode(prefs.getString('team_white_$id')!),
                ),
              )
            : [];
    final List<Map<String, dynamic>> matchEvents =
        prefs.containsKey('match_events_$id')
            ? List<Map<String, dynamic>>.from(
                jsonDecode(prefs.getString('match_events_$id')!),
              )
            : [];

    final String? stamp = prefs.getString('start_timestamp_$id');
    final DateTime? lastStartTime = stamp != null ? DateTime.parse(stamp) : null;

    return MatchRuntimeSnapshot(
      presentPlayers: presentPlayers,
      teamRed: teamRed,
      teamWhite: teamWhite,
      scoreRed: prefs.getInt('score_red_$id') ?? 0,
      scoreWhite: prefs.getInt('score_white_$id') ?? 0,
      matchEvents: matchEvents,
      isOvertime: prefs.getBool('is_overtime_$id') ?? false,
      secondsPlayed: prefs.getInt('seconds_played_$id') ?? 0,
      isRunning: prefs.getBool('is_running_$id') ?? false,
      lastStartTime: lastStartTime,
      redWinStreak: prefs.getInt('red_streak_$id') ?? 0,
      whiteWinStreak: prefs.getInt('white_streak_$id') ?? 0,
      activeGkRed: prefs.containsKey('active_gk_red_$id')
          ? Map<String, dynamic>.from(
              jsonDecode(prefs.getString('active_gk_red_$id')!),
            )
          : null,
      activeGkWhite: prefs.containsKey('active_gk_white_$id')
          ? Map<String, dynamic>.from(
              jsonDecode(prefs.getString('active_gk_white_$id')!),
            )
          : null,
      firstGkRed: prefs.containsKey('first_gk_red_$id')
          ? Map<String, dynamic>.from(
              jsonDecode(prefs.getString('first_gk_red_$id')!),
            )
          : null,
      firstGkWhite: prefs.containsKey('first_gk_white_$id')
          ? Map<String, dynamic>.from(
              jsonDecode(prefs.getString('first_gk_white_$id')!),
            )
          : null,
    );
  }

  /// Lê configurações legadas de `sessions_<groupId>` (fallback).
  static LegacySessionSettings readLegacySessionSettings(
    SharedPreferences prefs, {
    required String groupId,
    required String sessionId,
  }) {
    final sessionsData = prefs.getString('sessions_$groupId');
    if (sessionsData == null) return const LegacySessionSettings();
    final List<dynamic> allSessions = jsonDecode(sessionsData);
    final currentSession = allSessions.firstWhere(
      (s) => s['id'] == sessionId,
      orElse: () => null,
    );
    if (currentSession == null || currentSession is! Map) {
      return const LegacySessionSettings();
    }
    return LegacySessionSettings(
      winLimit: currentSession.containsKey('win_limit')
          ? currentSession['win_limit']
          : 3,
      draftMode: currentSession.containsKey('draft_mode')
          ? currentSession['draft_mode']
          : null,
      streakAction: currentSession.containsKey('streak_action')
          ? currentSession['streak_action']
          : null,
    );
  }

  /// Persiste um rascunho recuperado da nuvem (sem iniciar o cronômetro).
  Future<void> writeRecoveredDraft({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    Map<String, dynamic>? runtimeRaw,
    Map<String, dynamic>? activeGkRed,
    Map<String, dynamic>? activeGkWhite,
    Map<String, dynamic>? firstGkRed,
    Map<String, dynamic>? firstGkWhite,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final String id = sessionId;

    await prefs.setString('present_players_$id', jsonEncode(presentPlayers));
    await prefs.setString('team_red_$id', jsonEncode(teamRed));
    await prefs.setString('team_white_$id', jsonEncode(teamWhite));

    if (activeGkRed != null) {
      await prefs.setString('active_gk_red_$id', jsonEncode(activeGkRed));
    }
    if (activeGkWhite != null) {
      await prefs.setString('active_gk_white_$id', jsonEncode(activeGkWhite));
    }
    if (firstGkRed != null) {
      await prefs.setString('first_gk_red_$id', jsonEncode(firstGkRed));
    }
    if (firstGkWhite != null) {
      await prefs.setString('first_gk_white_$id', jsonEncode(firstGkWhite));
    }

    if (runtimeRaw != null) {
      await prefs.setInt(
        'seconds_played_$id',
        (runtimeRaw['seconds_played'] as num?)?.toInt() ?? 0,
      );
      await prefs.setBool('is_running_$id', false);
      await prefs.setInt(
        'score_red_$id',
        (runtimeRaw['score_red'] as num?)?.toInt() ?? 0,
      );
      await prefs.setInt(
        'score_white_$id',
        (runtimeRaw['score_white'] as num?)?.toInt() ?? 0,
      );
      await prefs.setInt(
        'red_streak_$id',
        (runtimeRaw['red_streak'] as num?)?.toInt() ?? 0,
      );
      await prefs.setInt(
        'white_streak_$id',
        (runtimeRaw['white_streak'] as num?)?.toInt() ?? 0,
      );
      await prefs.setBool('is_overtime_$id', runtimeRaw['is_overtime'] == true);
      await prefs.remove('start_timestamp_$id');
    }
  }

  /// Descarta apenas o rascunho local desta pelada (as 16 chaves de estado
  /// da partida em andamento). NUNCA mexe nas filas de envio (`pending_matches_v1`,
  /// `pending_setup_v1`). Usado ao assumir a anotação de outro aparelho (SH6).
  Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    final id = sessionId;
    for (final key in [
      'present_players_$id',
      'team_red_$id',
      'team_white_$id',
      'score_red_$id',
      'score_white_$id',
      'match_events_$id',
      'is_overtime_$id',
      'seconds_played_$id',
      'is_running_$id',
      'start_timestamp_$id',
      'red_streak_$id',
      'white_streak_$id',
      'active_gk_red_$id',
      'active_gk_white_$id',
      'first_gk_red_$id',
      'first_gk_white_$id',
    ]) {
      await prefs.remove(key);
    }
  }

  final String sessionId;

  MatchStateStore(this.sessionId);
}
