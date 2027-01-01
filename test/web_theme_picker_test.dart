import 'package:app_do_fut/bootstrap_web.dart';
import 'package:app_do_fut/data/supabase/readonly/snapshot_source.dart';
import 'package:app_do_fut/main_web.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<BootstrapWebResult> validResult() async {
    final source = SnapshotSource(
      token: 'token-tema',
      initialData: {
        'group': {'id': 'grp-1', 'name': 'Grupo Teste'},
        'seasons': [],
        'sessions': [],
        'players': [],
        'members': [],
        'matches': [],
        'lineups': [],
        'events': [],
      },
    );
    await bootstrapWeb(
      tokenOverride: 'token-tema',
      snapshotSourceOverride: source,
      initializeFlutterBinding: false,
    );
    return BootstrapWebResult.success(
      group: const GroupModel(id: 'grp-1', name: 'Grupo Teste'),
      snapshotSource: source,
    );
  }

  Future<void> initTheme(Brightness device) => ThemeManager.instance.init(
        defaultSelection: AppThemeSelection.webFixed,
        deviceBrightness: device,
      );

  // O cliente do Supabase liga um relógio próprio ao nascer; criá-lo fora dos
  // testes de tela evita relógio pendente.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await bootstrapWeb(tokenOverride: '');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.instance.resetForTest();
  });

  test('sem escolha salva, segue o claro/escuro do aparelho sem gravar',
      () async {
    await initTheme(Brightness.light);
    expect(ThemeManager.instance.current.mode, ThemeMode.light);

    ThemeManager.instance.followDeviceBrightness(Brightness.dark);
    expect(ThemeManager.instance.current.mode, ThemeMode.dark);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), isEmpty);
  });

  test('escolha salva vence o aparelho na próxima visita', () async {
    await initTheme(Brightness.light);
    await ThemeManager.instance.setMode(ThemeMode.dark);
    await ThemeManager.instance.setColor(AppThemeColor.verde);
    await ThemeManager.instance.setStyle(AppStyle.varzea);

    // Nova visita: estado em memória zerado, só o armazenamento permanece.
    ThemeManager.instance.resetForTest();
    await initTheme(Brightness.light);

    expect(
      ThemeManager.instance.current,
      const AppThemeSelection(
        style: AppStyle.varzea,
        color: AppThemeColor.verde,
        mode: ThemeMode.dark,
      ),
    );

    ThemeManager.instance.followDeviceBrightness(Brightness.light);
    expect(ThemeManager.instance.current.mode, ThemeMode.dark);
  });

  testWidgets('site tem ícone de paleta que troca o tema, sem aviso',
      (tester) async {
    await initTheme(Brightness.dark);
    await tester.pumpWidget(AppWeb(result: await validResult()));
    await tester.pumpAndSettle();

    // Nenhum balão ou banner ao abrir.
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(MaterialBanner), findsNothing);

    await tester.tap(find.byIcon(Icons.palette_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Estilo, Cor e Modo'), findsOneWidget);
    expect(find.textContaining('neste navegador'), findsOneWidget);

    await tester.tap(find.text('Claro'));
    await tester.pumpAndSettle();

    expect(ThemeManager.instance.current.mode, ThemeMode.light);
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.theme!.brightness, Brightness.light);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(ThemePrefsKeys.mode), 'light');
  });
}
