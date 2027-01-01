import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/screens/manage_badges_screen.dart';
import 'package:app_do_fut/screens/match/create_player_quick_dialog.dart';
import 'package:app_do_fut/theme/neutral_theme.dart';
import 'package:app_do_fut/widgets/player/player_audio_picker_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late String groupId;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await bootstrapPublic(database: db);
    final group = await AppServices.instance.groups.createGroup(
      name: 'Peladex Audio Test',
      adminPlayerName: 'Dono',
    );
    groupId = group.id;
  });

  tearDown(() async {
    await PublicAppState.closeDatabase();
  });

  testWidgets(
    'showGoalAudioPickerModal exibe só assets locais e não tem campo de URL',
    (tester) async {
      String? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  showGoalAudioPickerModal(
                    context: context,
                    currentGoalSoundUrl: null,
                    onSaveGoalSound: (val) => saved = val,
                  );
                },
                child: const Text('Abrir sons'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir sons'));
      await tester.pumpAndSettle();

      expect(find.text('Escolher Som de Gol'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.byType(TextFormField), findsNothing);
      expect(find.text('Arroganti Montagem'), findsOneWidget);

      await tester.tap(find.text('Arroganti Montagem'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Salvar Som Selecionado'));
      await tester.pumpAndSettle();

      expect(saved, 'arroganti_montagem.mp3');
    },
  );

  testWidgets(
    'Criar jogador na hora no Peladex permite escolher som local e persiste no SQLite',
    (tester) async {
      Map<String, dynamic>? createdMap;
      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  createdMap = await showCreatePlayerQuickDialog(
                    context: context,
                    groupId: groupId,
                    existingPlayers: const [],
                    isAdmin: true,
                  );
                },
                child: const Text('Abrir dialogo'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir dialogo'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('quick_create_goal_sound_button')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('quick_create_player_name_field')),
        'Beto',
      );
      await tester.tap(find.byKey(const Key('quick_create_goal_sound_button')));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(BottomSheet),
          matching: find.byType(TextField),
        ),
        findsNothing,
      );
      await tester.tap(find.text('Arroganti Montagem'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salvar Som Selecionado'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quick_create_player_save_button')));
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      expect(createdMap, isNotNull);
      expect(createdMap!['name'], 'Beto');
      expect(createdMap!['goal_sound_url'], 'arroganti_montagem.mp3');

      final players = await tester.runAsync(
        () => AppServices.instance.players.getPlayersByGroup(groupId),
      );
      final beto = players!.firstWhere((p) => p.name == 'Beto');
      expect(beto.goalSoundUrl, 'arroganti_montagem.mp3');
    },
  );

  testWidgets(
    'ManageBadgesScreen no Peladex mostra aba Áudios com som salvo e sem aba Efeitos',
    (tester) async {
      final p = await tester.runAsync(
        () => AppServices.instance.players.createGhostPlayer(
          groupId: groupId,
          name: 'Caio',
        ),
      );
      await tester.runAsync(
        () => AppServices.instance.players.setGoalSound(
          playerId: p!.id,
          audioFileName: 'arroganti_montagem.mp3',
          groupId: groupId,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: NeutralTheme.dark,
          home: ManageBadgesScreen(groupId: groupId),
        ),
      );
      await tester.runAsync(
        () => Future.delayed(const Duration(milliseconds: 150)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Troféus e Sons de Gol'), findsOneWidget);
      expect(find.text('Troféus'), findsOneWidget);
      expect(find.text('Áudios'), findsOneWidget);
      expect(find.text('Efeitos'), findsNothing);

      await tester.tap(find.text('Áudios'));
      await tester.pumpAndSettle();

      expect(find.text('Caio'), findsOneWidget);
      expect(find.text('Arroganti Montagem'), findsOneWidget);
      expect(find.text('Novo Áudio'), findsOneWidget);
      expect(find.text('Novo Efeito'), findsNothing);
    },
  );
}
