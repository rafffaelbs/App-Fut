import 'dart:convert';

import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/screens/web/home_dashboard_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'resumo aberto pela "Última pelada" mostra o Campo e não altera a pelada',
      (tester) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Sem plugin de áudio nos testes.
    final oldOnError = FlutterError.onError;
    final errors = <Object>[];
    FlutterError.onError = (details) {
      if (details.exception is! MissingPluginException) {
        errors.add(details.exception);
      }
    };
    for (final name in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          MethodChannel(name), (_) async => null);
    }

    SharedPreferences.setMockInitialValues({});
    DashboardStore.instance.reset();
    GroupBootstrap.instance.clearMemorySnapshots();
    await bootstrapPublic(database: AppDatabase.forTesting(NativeDatabase.memory()));
    addTearDown(() => tester.runAsync(PublicAppState.closeDatabase));

    final groupId = (await tester.runAsync(() async {
      final services = AppServices.instance;
      final group = await services.groups
          .createGroup(name: 'Grupo', adminPlayerName: 'Dono');
      await services.sessions.createSession(SessionModel(
          id: 's1',
          groupId: group.id,
          title: 'Pelada teste',
          sessionDate: DateTime.now(),
          status: SessionModel.statusInProgress,
          playerCount: 2));
      final ids = <String>[];
      for (final name in ['Ana', 'Beto', 'Caio']) {
        ids.add((await services.players
                .createGhostPlayer(groupId: group.id, name: name))
            .id);
      }
      await services.outbox.enqueue({
        'match_id': 'm1',
        'match': {
          'id': 'm1',
          'session_id': 's1',
          'group_id': group.id,
          'score_red': 1,
          'score_white': 0,
          'played_at': DateTime.now().toIso8601String(),
          'duration_seconds': 60,
        },
        'lineups': <Map<String, dynamic>>[],
        'events': <Map<String, dynamic>>[],
      });
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
          'present_players_s1',
          jsonEncode([
            {'id': ids[0], 'name': 'Ana'},
            {'id': ids[1], 'name': 'Beto'},
            {'id': ids[2], 'name': 'Caio'},
          ]));
      return group.id;
    }))!;

    Future<void> settle() async {
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<Map<String, Object?>> savedState() async {
      final prefs = await SharedPreferences.getInstance();
      return {
        for (final k in prefs.getKeys())
          if (k.endsWith('_s1')) k: prefs.get(k),
      };
    }

    final before = await savedState();

    await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: HomeDashboardScreen(groupId: groupId))));
    await settle();
    await tester.tap(find.textContaining('resumo completo'));
    await settle();

    // Com erro de tela as abas nem são desenhadas; o `expect` final acusa.
    for (final tab in ['PARTIDA', 'PRÓXIMOS', 'CHEGADA']) {
      if (errors.isNotEmpty) break;
      await tester.tap(find.text(tab));
      await settle();
    }
    final state = await savedState();
    final totalPlayers =
        tester.widget<MatchScreen>(find.byType(MatchScreen)).totalPlayers;
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    FlutterError.onError = oldOnError;

    expect(errors, isEmpty);
    expect(totalPlayers, 2);
    expect(state, before);
  });
}
