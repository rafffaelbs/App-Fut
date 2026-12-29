import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/widgets/player/player_badges_section.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

Map<String, dynamic> _autoBadge(int i) => {
      'title': 'Auto $i',
      'desc': 'Desc $i',
      'icon': 'assets/icons/inexistente.png',
      'color': Colors.blueAccent,
    };

Map<String, dynamic> _manualBadge(String id, String title) => {
      'id': id,
      'title': title,
      'icon': 'assets/icons/inexistente.png',
    };

void main() {
  testWidgets('estado vazio sem conquistas e sem permissão de admin',
      (tester) async {
    await tester.pumpWidget(_host(PlayerBadgesSection(
      autoBadges: const [],
      manualBadges: const [],
      canAdminister: false,
      onAddManualBadge: () {},
      onRemoveManualBadge: (_, __) {},
    )));

    expect(find.text('Sala de Troféus'), findsOneWidget);
    expect(
      find.text('Nenhuma conquista ainda. Continue jogando!'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.add_circle_outline), findsNothing);
    expect(find.text('Ver Todas'), findsNothing);
  });

  testWidgets('mostra 3 automáticas e "Ver Todas" abre modal completo',
      (tester) async {
    await tester.pumpWidget(_host(PlayerBadgesSection(
      autoBadges: [for (var i = 1; i <= 5; i++) _autoBadge(i)],
      manualBadges: const [],
      canAdminister: false,
      onAddManualBadge: () {},
      onRemoveManualBadge: (_, __) {},
    )));

    expect(find.text('Conquistas Automáticas'), findsOneWidget);
    expect(find.text('Auto 1'), findsOneWidget);
    expect(find.text('Auto 3'), findsOneWidget);
    expect(find.text('Auto 5'), findsNothing);
    expect(find.text('Ver Todas'), findsOneWidget);

    await tester.tap(find.text('Ver Todas'));
    await tester.pumpAndSettle();

    expect(find.text('Todas as Conquistas'), findsOneWidget);
    expect(find.text('Auto 5'), findsOneWidget);
  });

  testWidgets('admin consegue adicionar e remover prêmio manual',
      (tester) async {
    var addTapped = false;
    int? removedIndex;
    String? removedId;

    await tester.pumpWidget(_host(PlayerBadgesSection(
      autoBadges: const [],
      manualBadges: [_manualBadge('m1', 'MVP')],
      canAdminister: true,
      onAddManualBadge: () => addTapped = true,
      onRemoveManualBadge: (idx, id) {
        removedIndex = idx;
        removedId = id;
      },
    )));

    expect(find.text('Prêmios Especiais'), findsOneWidget);
    expect(find.text('MVP'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();
    expect(addTapped, isTrue);

    await tester.longPress(find.text('MVP'));
    await tester.pumpAndSettle();
    expect(removedIndex, 0);
    expect(removedId, 'm1');
  });

  testWidgets('não-admin não dispara remoção no toque longo', (tester) async {
    var removed = false;

    await tester.pumpWidget(_host(PlayerBadgesSection(
      autoBadges: const [],
      manualBadges: [_manualBadge('m1', 'MVP')],
      canAdminister: false,
      onAddManualBadge: () {},
      onRemoveManualBadge: (_, __) => removed = true,
    )));

    await tester.longPress(find.text('MVP'));
    await tester.pumpAndSettle();
    expect(removed, isFalse);
  });
}
