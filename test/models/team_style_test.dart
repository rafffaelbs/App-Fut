import 'package:app_do_fut/models/team_style.dart';
import 'package:app_do_fut/services/team_style_manager.dart';
import 'package:app_do_fut/widgets/shared/team_kit_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TeamStyleManager.instance.resetForTest();
  });

  test('padrão = camisa vermelha x camisa branca (visual antigo)', () {
    final m = TeamStyleManager.instance;
    expect(m.left.fullLabel, 'Time Vermelho');
    expect(m.right.fullLabel, 'Time Branco');
    expect(m.styleOf('Vermelho'), m.left);
    expect(m.styleOf('red'), m.left);
    expect(m.styleOf('Branco'), m.right);
    expect(m.styleOf('white'), m.right);
  });

  test('rótulos de cada uniforme', () {
    expect(const TeamStyle(TeamKit.vest, TeamColor.blue).shortLabel,
        'Colete Azul');
    expect(const TeamStyle(TeamKit.bare, TeamColor.red).fullLabel,
        'Time sem camisa');
    expect(const TeamStyle(TeamKit.plain, TeamColor.red).fullLabel,
        'Time sem colete');
    expect(const TeamStyle(TeamKit.shirt, TeamColor.green).abbr, 'VRD');
  });

  test('sem camisa ignora a cor ao comparar lados', () {
    const a = TeamStyle(TeamKit.bare, TeamColor.red);
    const b = TeamStyle(TeamKit.bare, TeamColor.blue);
    expect(a.sameLookAs(b), isTrue);
    expect(
      const TeamStyle(TeamKit.shirt, TeamColor.red)
          .sameLookAs(const TeamStyle(TeamKit.vest, TeamColor.red)),
      isFalse,
    );
  });

  test('salva e recarrega; inverter lados troca os dois', () async {
    final m = TeamStyleManager.instance;
    await m.setLeft(const TeamStyle(TeamKit.vest, TeamColor.yellow));
    await m.setRight(const TeamStyle(TeamKit.bare, TeamColor.white));
    await m.swapSides();
    expect(m.left.kit, TeamKit.bare);
    expect(m.right.shortLabel, 'Colete Amarelo');

    m.resetForTest();
    await m.load();
    expect(m.left.kit, TeamKit.bare);
    expect(m.right.shortLabel, 'Colete Amarelo');

    await m.resetToDefault();
    expect(m.left, TeamStyle.defaultLeft);
    expect(m.right, TeamStyle.defaultRight);
  });

  test('valor salvo inválido volta ao padrão', () async {
    SharedPreferences.setMockInitialValues({
      TeamStyleManager.leftKey: 'lixo',
      TeamStyleManager.rightKey: 'x:y',
    });
    final m = TeamStyleManager.instance;
    await m.load();
    expect(m.left, TeamStyle.defaultLeft);
    expect(m.right, TeamStyle.defaultRight);
  });

  testWidgets('ícone desenha os 4 uniformes sem erro', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Row(children: [
        for (final k in TeamKit.values)
          TeamKitIcon(style: TeamStyle(k, TeamColor.black), size: 40),
      ]),
    ));
    expect(find.byType(TeamKitIcon), findsNWidgets(4));
    expect(tester.takeException(), isNull);
  });
}
