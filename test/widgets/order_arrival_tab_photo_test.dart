import 'package:app_do_fut/widgets/match/order_arrival_tab.dart';
import 'package:app_do_fut/widgets/shared/player_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('OrderArrivalTab renderiza PlayerImage para foto da nuvem (https) e foto local (foto:)', (tester) async {
    final players = <Map<String, dynamic>>[
      {
        'id': 'p1',
        'name': 'Enzo',
        'icon': 'https://example.com/enzo.png',
        'overall': 85,
      },
      {
        'id': 'p2',
        'name': 'Carlos',
        'icon': 'foto:local-123',
        'overall': 80,
      },
    ];

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: OrderArrivalTab(
            presentPlayers: players,
            totalPlayersPerTeam: 5,
            pidOf: (p) => p['id'].toString(),
            onReorder: (_) {},
            onSwipeAbsent: (_) {},
            onSwipeArrived: (_) {},
            onTapPlayer: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(PlayerImage), findsNWidgets(2));
    expect(find.text('Enzo'), findsOneWidget);
    expect(find.text('Carlos'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
