import 'dart:convert';

import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:app_do_fut/widgets/match/waiting_player_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> p(String id, String name) => {'id': id, 'name': name};

  testWidgets('goleiro ativo fica na fila, marcado e na posição dele', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // Sem plugin de áudio nos testes: os canais respondem vazio e o aviso dos
    // canais de evento (nomes aleatórios) é ignorado.
    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exception is MissingPluginException) return;
      oldOnError?.call(details);
    };
    for (final name in [
      'xyz.luan/audioplayers.global',
      'xyz.luan/audioplayers',
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (_) async => null,
      );
    }

    SharedPreferences.setMockInitialValues({});
    await bootstrapPublic(
      database: AppDatabase.forTesting(NativeDatabase.memory()),
    );
    addTearDown(() => tester.runAsync(PublicAppState.closeDatabase));

    // Grupo, pelada e jogadores de verdade no banco, para a partida ser gravada.
    final data = (await tester.runAsync(() async {
      final services = AppServices.instance;
      final group = await services.groups.createGroup(
        name: 'Grupo',
        adminPlayerName: 'Dono',
      );
      final session = await services.sessions.createSession(
        SessionModel(
          id: 's1',
          groupId: group.id,
          title: 'Pelada',
          sessionDate: DateTime.now(),
        ),
      );
      final players = <Map<String, dynamic>>[];
      for (final name in ['Ana', 'Beto', 'Goleiro', 'Caio']) {
        final created = await services.players.createGhostPlayer(
          groupId: group.id,
          name: name,
        );
        players.add(p(created.id, name));
      }
      return (groupId: group.id, sessionId: session.id, players: players);
    }))!;
    final present = data.players;
    final gk = present[2];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('present_players_s1', jsonEncode(present));
    await prefs.setString('team_red_s1', jsonEncode([present[0]]));
    await prefs.setString('team_white_s1', jsonEncode([present[1]]));
    await prefs.setString('active_gk_red_s1', jsonEncode(gk));
    await prefs.setBool('is_running_s1', true);

    await tester.pumpWidget(
      MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada',
          tournamentId: 's1',
          totalPlayers: 1,
          groupId: data.groupId,
        ),
      ),
    );
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 200)),
    );
    await tester.pump();
    await tester.tap(find.text('PRÓXIMOS'));
    await tester.pumpAndSettle();

    final cards = tester.widgetList<WaitingPlayerCard>(
      find.byType(WaitingPlayerCard),
    );
    final queueIds = [gk['id'], present[3]['id']];
    expect(cards.map((c) => c.player['id']), queueIds);
    expect(
      cards.first.goalkeeperNote,
      startsWith('Jogando de goleiro no time '),
    );
    expect(cards.last.goalkeeperNote, isNull);
    expect(find.text(cards.first.goalkeeperNote!), findsOneWidget);

    // Encerrando em 0 x 0, saem os 2 times: o preview "Entra:" tem de incluir
    // o primeiro da fila, que é o goleiro.
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ver Súmula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Encerrar Partida'));
    // A partida é gravada no banco antes de o diálogo abrir.
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    expect(find.textContaining('Entra:'), findsOneWidget);
    final dialog = find.byType(MatchFinishConfirmationDialog);
    final entering = tester
        .widget<MatchFinishConfirmationDialog>(dialog)
        .defaultAction
        .entering;
    expect(entering.map((e) => e['id']), queueIds);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    FlutterError.onError = oldOnError;
  });
}
