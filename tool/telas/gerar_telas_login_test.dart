// ignore_for_file: invalid_use_of_visible_for_testing_member

import 'dart:io';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/complete_profile_screen.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/join_group_screen.dart';
import 'package:app_do_fut/screens/login_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/shared/app_card.dart';
import 'package:app_do_fut/widgets/shared/app_page_header.dart';
import 'package:app_do_fut/widgets/shared/app_segmented_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../test/helpers/test_app_services.dart';

// ---------------------------------------------------------------------------
// Gerador de capturas de tela — Onda 1 (Login, Google e Entrada)
// Uso: flutter test --update-goldens tool/telas/gerar_telas_login_test.dart
// Salva em:
//   docs/design/telas/login_antes/
//   docs/design/telas/login_proposta/
// ---------------------------------------------------------------------------

const _antesPrefix = '../../docs/design/telas/login_antes';
const _propostaPrefix = '../../docs/design/telas/login_proposta';

const _defaultSelection = AppThemeSelection(
  style: AppStyle.sumula,
  color: AppThemeColor.azul,
  mode: ThemeMode.dark,
);

Future<void> _loadFontsAndIcons() async {
  Future<void> loadFamily(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final path in files) {
      final f = File(path);
      if (f.existsSync()) {
        final bytes = await f.readAsBytes();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }

  await loadFamily('Inter', [
    'assets/fonts/Inter-Regular.otf',
    'assets/fonts/Inter-SemiBold.otf',
  ]);
  await loadFamily('Oswald', [
    'assets/fonts/Oswald-Regular.ttf',
    'assets/fonts/Oswald-Medium.ttf',
    'assets/fonts/Oswald-SemiBold.ttf',
    'assets/fonts/Oswald-Bold.ttf',
  ]);
  await loadFamily('Barlow Condensed', [
    'assets/fonts/BarlowCondensed-Regular.ttf',
    'assets/fonts/BarlowCondensed-SemiBold.ttf',
    'assets/fonts/BarlowCondensed-Bold.ttf',
    'assets/fonts/BarlowCondensed-BoldItalic.ttf',
  ]);
  await loadFamily('Plus Jakarta Sans', [
    'assets/fonts/PlusJakartaSans-Regular.ttf',
    'assets/fonts/PlusJakartaSans-Medium.ttf',
    'assets/fonts/PlusJakartaSans-SemiBold.ttf',
    'assets/fonts/PlusJakartaSans-Bold.ttf',
  ]);
  await loadFamily('Archivo Black', [
    'assets/fonts/ArchivoBlack-Regular.ttf',
  ]);
  await loadFamily('Space Grotesk', [
    'assets/fonts/SpaceGrotesk-Regular.ttf',
    'assets/fonts/SpaceGrotesk-Medium.ttf',
    'assets/fonts/SpaceGrotesk-SemiBold.ttf',
    'assets/fonts/SpaceGrotesk-Bold.ttf',
  ]);

  final materialIconPath = _findMaterialIconsFont();
  if (materialIconPath != null) {
    await loadFamily('MaterialIcons', [materialIconPath]);
  }
}

String? _findMaterialIconsFont() {
  final candidates = <String>[];
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null && flutterRoot.isNotEmpty) {
    candidates.add(
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
  }
  final exe = File(Platform.resolvedExecutable).parent;
  var dir = exe;
  for (var i = 0; i < 8; i++) {
    candidates.add(
      '${dir.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    candidates.add(
      '${dir.path}/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (dir.parent.path == dir.path) break;
    dir = dir.parent;
  }
  for (final c in candidates) {
    if (File(c).existsSync()) return c;
  }
  return null;
}

Future<void> _captureWidget(
  WidgetTester tester, {
  required String path,
  required Widget child,
  AppThemeSelection selection = _defaultSelection,
  Size logicalSize = const Size(390, 844),
  Future<void> Function(WidgetTester)? afterPump,
}) async {
  tester.view.physicalSize = logicalSize * 2;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  ThemeManager.instance.selectionNotifier.value = selection;
  final theme = AppTheme.build(selection);

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: theme,
      darkTheme: theme,
      themeMode: selection.mode,
      home: child,
    ),
  );
  await tester.runAsync(() async {
    final ctx = tester.element(find.byType(MaterialApp));
    await precacheImage(const AssetImage('assets/images/logo.png'), ctx);
  });
  await tester.pumpAndSettle(const Duration(milliseconds: 250));

  if (afterPump != null) {
    await afterPump(tester);
    await tester.pumpAndSettle(const Duration(milliseconds: 250));
  }

  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile(path),
  );
}

// ---------------------------------------------------------------------------
// Ícone vetorial oficial do Google ("G") — sem pacote externo nem emoji
// ---------------------------------------------------------------------------

class _GoogleGIcon extends StatelessWidget {
  final double size;
  const _GoogleGIcon({this.size = 20});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _GoogleGPainter(),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.19;
    final rect = Rect.fromLTWH(
      stroke / 2,
      stroke / 2,
      size.width - stroke,
      size.height - stroke,
    );
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.butt;

    // Vermelho (topo)
    paint.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, -2.55, 1.85, false, paint);

    // Amarelo (esquerda)
    paint.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.55, 1.18, false, paint);

    // Verde (baixo)
    paint.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 0.52, 2.03, false, paint);

    // Azul (direita)
    paint.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.10, 0.68, false, paint);

    // Barra horizontal azul do G
    final barPaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final barTop = size.height * 0.42;
    canvas.drawRect(
      Rect.fromLTWH(
        size.width * 0.50,
        barTop,
        size.width * 0.46,
        stroke * 0.92,
      ),
      barPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// Componentes compartilhados da PROPOSTA (Onda 1)
// ---------------------------------------------------------------------------

InputDecoration _proposalInputDecoration(
  AppThemeTokens tokens, {
  required String label,
  String? hint,
  IconData? prefixIcon,
  Widget? suffixIcon,
}) {
  return InputDecoration(
    labelText: label,
    hintText: hint,
    labelStyle: TextStyle(color: tokens.textMuted, fontSize: 13),
    hintStyle: TextStyle(
      color: tokens.textMuted.withValues(alpha: 0.7),
      fontSize: 14,
    ),
    prefixIcon: prefixIcon != null
        ? Icon(prefixIcon, color: tokens.textMuted, size: 20)
        : null,
    suffixIcon: suffixIcon,
    filled: true,
    fillColor: tokens.surfaceAlt,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: tokens.border, width: tokens.borderWidth),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      borderSide: BorderSide(color: tokens.accent, width: 1.5),
    ),
  );
}

Widget _googleActionButton(
  AppThemeTokens tokens, {
  required String label,
  required VoidCallback onPressed,
}) {
  return SizedBox(
    width: double.infinity,
    height: 48,
    child: OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: tokens.surfaceAlt,
        foregroundColor: tokens.textPrimary,
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const _GoogleGIcon(size: 18),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontFamily: tokens.bodyFontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: tokens.textPrimary,
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _orDivider(AppThemeTokens tokens) {
  return Row(
    children: [
      Expanded(child: Divider(color: tokens.border, height: 1)),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          'ou com e-mail',
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: tokens.textMuted,
          ),
        ),
      ),
      Expanded(child: Divider(color: tokens.border, height: 1)),
    ],
  );
}

// ---------------------------------------------------------------------------
// 1 e 2. PROPOSTA: Login e Criar Conta (claramente separados por abas)
// ---------------------------------------------------------------------------

class _ProposalAuthScreen extends StatelessWidget {
  final bool isSignUp;
  const _ProposalAuthScreen({required this.isSignUp});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: Container(
        decoration: tokens.bgGradient != null
            ? BoxDecoration(gradient: tokens.bgGradient)
            : null,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Marca compacta e limpa (sem kicker/eyebrow)
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: tokens.accentSoft,
                        borderRadius:
                            BorderRadius.circular(tokens.controlRadius),
                        border: Border.all(
                          color: tokens.border,
                          width: tokens.borderWidth,
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/logo.png',
                        fit: BoxFit.contain,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tokens.formatTitle('App do Fut'),
                            style: tokens.displayStyle(
                              fontSize: 24,
                              color: tokens.textPrimary,
                            ),
                          ),
                          Text(
                            'Organize sua pelada, notas e ranking',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Abas segmentadas separando claramente Entrar vs Criar conta
                AppSegmentedTabs<bool>(
                  selected: isSignUp,
                  onChanged: (_) {},
                  items: const [
                    AppTabItem(value: false, label: 'Entrar'),
                    AppTabItem(value: true, label: 'Criar conta'),
                  ],
                ),
                const SizedBox(height: 16),

                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        isSignUp ? 'Crie sua conta' : 'Acesse sua conta',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSignUp
                            ? 'Use o Google ou um e-mail para entrar em um grupo ou criar o seu.'
                            : 'Entre para ver seus grupos, sua carta e votar nas notas.',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          fontSize: 13,
                          height: 1.4,
                          color: tokens.textMuted,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Botão Google em destaque limpo
                      _googleActionButton(
                        tokens,
                        label: isSignUp
                            ? 'Criar conta com Google'
                            : 'Entrar com Google',
                        onPressed: () {},
                      ),
                      const SizedBox(height: 16),
                      _orDivider(tokens),
                      const SizedBox(height: 16),

                      // E-mail
                      TextField(
                        controller: TextEditingController(
                          text: isSignUp ? '' : 'lucas.pereira@exemplo.com',
                        ),
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: _proposalInputDecoration(
                          tokens,
                          label: 'E-mail',
                          hint: 'seuemail@exemplo.com',
                          prefixIcon: Icons.email_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Senha
                      TextField(
                        controller: TextEditingController(
                          text: isSignUp ? '' : '••••••••',
                        ),
                        obscureText: true,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 14,
                        ),
                        decoration: _proposalInputDecoration(
                          tokens,
                          label: 'Senha',
                          hint: isSignUp ? 'Mínimo de 6 caracteres' : 'Sua senha',
                          prefixIcon: Icons.lock_outline_rounded,
                          suffixIcon: Icon(
                            Icons.visibility_off_outlined,
                            color: tokens.textMuted,
                            size: 20,
                          ),
                        ),
                      ),

                      if (isSignUp) ...[
                        const SizedBox(height: 12),
                        TextField(
                          obscureText: true,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: _proposalInputDecoration(
                            tokens,
                            label: 'Confirmar senha',
                            hint: 'Repita a senha',
                            prefixIcon: Icons.lock_outline_rounded,
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),

                      // Ação primária
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton(
                          onPressed: () {},
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.accent,
                            foregroundColor: tokens.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.controlRadius),
                            ),
                          ),
                          child: Text(
                            isSignUp ? 'Criar conta' : 'Entrar',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 14),
                Text(
                  isSignUp
                      ? 'Se você já jogava em um grupo com o mesmo e-mail, seu perfil é ligado automaticamente.'
                      : 'Já usava e-mail e senha? Você pode conectar o Google depois em Configurações.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    fontSize: 12,
                    height: 1.4,
                    color: tokens.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3. PROPOSTA: Completar o nome
// ---------------------------------------------------------------------------

class _ProposalCompleteProfileScreen extends StatelessWidget {
  const _ProposalCompleteProfileScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: tokens.accentSoft,
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                      border: Border.all(
                        color: tokens.border,
                        width: tokens.borderWidth,
                      ),
                    ),
                    child: Icon(
                      Icons.badge_outlined,
                      color: tokens.accentText,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          tokens.formatTitle('Como podemos te chamar?'),
                          style: tokens.displayStyle(
                            fontSize: 22,
                            color: tokens.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'lucas.pereira@exemplo.com',
                          style: TextStyle(
                            fontFamily: tokens.bodyFontFamily,
                            fontSize: 13,
                            color: tokens.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Esse nome vai aparecer nas peladas, no ranking e na sua carta.',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 13,
                        height: 1.4,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: TextEditingController(text: 'Lucas Pereira'),
                      style: TextStyle(color: tokens.textPrimary, fontSize: 15),
                      decoration: _proposalInputDecoration(
                        tokens,
                        label: 'Seu nome ou apelido',
                        hint: 'Ex.: Lucas',
                        prefixIcon: Icons.person_outline_rounded,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () {},
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                        child: const Text(
                          'Continuar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Aviso obrigatório para conta nova sem jogador
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.info.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(
                    color: tokens.info.withValues(alpha: 0.35),
                    width: tokens.borderWidth,
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded,
                        color: tokens.info, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Já tinha conta? Saia, entre com email e conecte o Google.',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          fontSize: 13,
                          height: 1.4,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton.icon(
                  onPressed: () {},
                  icon: Icon(Icons.logout_rounded,
                      size: 18, color: tokens.textMuted),
                  label: Text(
                    'Sair desta conta',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 4. PROPOSTA: Sem grupo
// ---------------------------------------------------------------------------

class _ProposalNoGroupScreen extends StatelessWidget {
  const _ProposalNoGroupScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: 'Meus Grupos',
              actions: [
                IconButton(
                  icon: Icon(Icons.logout_rounded, color: tokens.headerText),
                  tooltip: 'Sair',
                  onPressed: () {},
                ),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: tokens.accentSoft,
                                borderRadius:
                                    BorderRadius.circular(tokens.cardRadius),
                                border: Border.all(
                                  color: tokens.border,
                                  width: tokens.borderWidth,
                                ),
                              ),
                              child: Icon(
                                Icons.groups_rounded,
                                color: tokens.accentText,
                                size: 32,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Você ainda não está em nenhum grupo',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Entre usando o código de convite de uma pelada ou crie seu próprio grupo para organizar os jogos.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              height: 1.45,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 22),
                          SizedBox(
                            height: 48,
                            child: FilledButton.icon(
                              onPressed: () {},
                              icon: const Icon(Icons.group_add_rounded,
                                  size: 20),
                              label: const Text(
                                'Entrar com código de convite',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.accent,
                                foregroundColor: tokens.onAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      tokens.controlRadius),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 48,
                            child: OutlinedButton.icon(
                              onPressed: () {},
                              icon: Icon(Icons.add_circle_outline_rounded,
                                  size: 20, color: tokens.accentText),
                              label: Text(
                                'Criar meu grupo',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: tokens.accentText,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: tokens.border,
                                  width: tokens.borderWidth,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      tokens.controlRadius),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Conectado como lucas.pereira@exemplo.com',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 12,
                        color: tokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 5. PROPOSTA: Entrar com código
// ---------------------------------------------------------------------------

class _ProposalJoinGroupScreen extends StatelessWidget {
  const _ProposalJoinGroupScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Column(
          children: [
            AppPageHeader(
              title: 'Entrar em um grupo',
              leading: IconButton(
                icon: Icon(Icons.arrow_back, color: tokens.headerText),
                onPressed: () {},
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Digite o código de convite',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Peça o código ao organizador da pelada. Depois do pedido, ele aprova sua entrada.',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              height: 1.4,
                              color: tokens.textMuted,
                            ),
                          ),
                          const SizedBox(height: 18),
                          TextField(
                            controller: TextEditingController(text: 'FUT2027'),
                            style: tokens.numberStyle(
                              fontSize: 18,
                              color: tokens.textPrimary,
                            ).copyWith(letterSpacing: 2.0),
                            decoration: _proposalInputDecoration(
                              tokens,
                              label: 'Código de convite',
                              hint: 'Ex.: FUT2027',
                              prefixIcon: Icons.vpn_key_outlined,
                              suffixIcon: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: TextButton.icon(
                                  onPressed: () {},
                                  icon: Icon(
                                    Icons.content_paste_rounded,
                                    size: 16,
                                    color: tokens.accentText,
                                  ),
                                  label: Text(
                                    'Colar',
                                    style: TextStyle(
                                      color: tokens.accentText,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          TextField(
                            controller:
                                TextEditingController(text: 'Lucas Pereira'),
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 14,
                            ),
                            decoration: _proposalInputDecoration(
                              tokens,
                              label: 'Seu nome no grupo',
                              hint: 'Como o pessoal te conhece',
                              prefixIcon: Icons.person_outline_rounded,
                            ),
                          ),
                          const SizedBox(height: 20),
                          SizedBox(
                            height: 48,
                            child: FilledButton(
                              onPressed: () {},
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.accent,
                                foregroundColor: tokens.onAccent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(
                                      tokens.controlRadius),
                                ),
                              ),
                              child: const Text(
                                'Solicitar entrada',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. PROPOSTA: Aguardando aprovação (estado fixo)
// ---------------------------------------------------------------------------

class _ProposalPendingApprovalScreen extends StatelessWidget {
  const _ProposalPendingApprovalScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: tokens.warning.withValues(alpha: 0.14),
                          borderRadius:
                              BorderRadius.circular(tokens.cardRadius),
                          border: Border.all(
                            color: tokens.warning.withValues(alpha: 0.4),
                            width: tokens.borderWidth,
                          ),
                        ),
                        child: Icon(
                          Icons.hourglass_top_rounded,
                          color: tokens.warning,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      tokens.formatTitle('Aguardando aprovação'),
                      textAlign: TextAlign.center,
                      style: tokens.displayStyle(
                        fontSize: 22,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Seu pedido para entrar em "Pelada de Quinta" foi enviado. Assim que um organizador aprovar, toque em Atualizar.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        fontSize: 14,
                        height: 1.45,
                        color: tokens.textMuted,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: () {},
                        icon: const Icon(Icons.refresh_rounded, size: 20),
                        label: const Text(
                          'Atualizar',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {},
                        icon: Icon(Icons.logout_rounded,
                            size: 18, color: tokens.textMuted),
                        label: Text(
                          'Sair',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: tokens.textMuted,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(
                            color: tokens.border,
                            width: tokens.borderWidth,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Enviado com a conta lucas.pereira@exemplo.com',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  fontSize: 12,
                  color: tokens.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. PROPOSTA: Aviso "Conectar com o Google" na tela inicial do grupo
// ---------------------------------------------------------------------------

class _ProposalConnectGoogleBannerScreen extends StatelessWidget {
  const _ProposalConnectGoogleBannerScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg,
        elevation: 0,
        leading: Icon(Icons.menu_rounded, color: tokens.headerText),
        centerTitle: true,
        title: Text(
          tokens.formatTitle('Pelada de Quinta'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.notifications_outlined, color: tokens.headerText),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.account_circle, color: tokens.headerText),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(Icons.settings, color: tokens.headerText),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Cartão do aviso "Conectar com o Google"
          AppCard(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: tokens.surfaceAlt,
                        borderRadius:
                            BorderRadius.circular(tokens.controlRadius),
                        border: Border.all(
                          color: tokens.border,
                          width: tokens.borderWidth,
                        ),
                      ),
                      child: const Center(child: _GoogleGIcon(size: 20)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Conectar com o Google',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Entre com um toque sem precisar digitar senha. Seu jogador e seu histórico continuam iguais.',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              fontSize: 13,
                              height: 1.4,
                              color: tokens.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  height: 44,
                  child: FilledButton(
                    onPressed: () {},
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(tokens.controlRadius),
                      ),
                    ),
                    child: const Text(
                      'Conectar',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {},
                        child: Text(
                          'Mais tarde',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextButton(
                        onPressed: () {},
                        child: Text(
                          'Não exibir mais',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Contexto do Início abaixo para mostrar integração real
          AppCard(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded,
                    color: tokens.accentText, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Retrospectiva 2026',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: tokens.textPrimary,
                        ),
                      ),
                      Text(
                        'Veja seus números e destaques do ano',
                        style: TextStyle(fontSize: 12, color: tokens.textMuted),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: tokens.textMuted),
              ],
            ),
          ),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _miniMetric(tokens, '42', 'Partidas'),
                _miniMetric(tokens, '12', 'Peladas'),
                _miniMetric(tokens, '28', 'Jogadores'),
                _miniMetric(tokens, '134', 'Gols'),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accentSoft,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início'),
          NavigationDestination(
              icon: Icon(Icons.sports_soccer_outlined), label: 'Peladas'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined), label: 'Jogadores'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined), label: 'Estatísticas'),
        ],
      ),
    );
  }

  Widget _miniMetric(AppThemeTokens tokens, String value, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: tokens.numberStyle(fontSize: 22, color: tokens.textPrimary),
        ),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 11, color: tokens.textMuted)),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// 8. PROPOSTA: Cabeçalho do site com botão "Entrar"
// ---------------------------------------------------------------------------

class _ProposalSiteHeaderScreen extends StatelessWidget {
  const _ProposalSiteHeaderScreen();

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg,
        elevation: 0,
        centerTitle: false,
        title: Text(
          tokens.formatTitle('Pelada de Quinta'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.palette_outlined, color: tokens.headerText),
            tooltip: 'Aparência',
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12, left: 4),
            child: Center(
              child: SizedBox(
                height: 36,
                child: FilledButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.login_rounded, size: 16),
                  label: const Text(
                    'Entrar',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          AppCard(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Retrospectiva 2026',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Veja o resumo do grupo ou entre com sua conta para ver a sua retrospectiva individual.',
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: tokens.textMuted,
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () {},
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.accent,
                        foregroundColor: tokens.onAccent,
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(tokens.controlRadius),
                        ),
                      ),
                      child: const Text('Ver do grupo'),
                    ),
                    OutlinedButton(
                      onPressed: () {},
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.accentText,
                        side: BorderSide(color: tokens.border),
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(tokens.controlRadius),
                        ),
                      ),
                      child: const Text('Entre para ver a sua'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    Text('42',
                        style: tokens.numberStyle(
                            fontSize: 22, color: tokens.textPrimary)),
                    Text('Partidas',
                        style:
                            TextStyle(fontSize: 11, color: tokens.textMuted)),
                  ],
                ),
                Column(
                  children: [
                    Text('12',
                        style: tokens.numberStyle(
                            fontSize: 22, color: tokens.textPrimary)),
                    Text('Peladas',
                        style:
                            TextStyle(fontSize: 11, color: tokens.textMuted)),
                  ],
                ),
                Column(
                  children: [
                    Text('28',
                        style: tokens.numberStyle(
                            fontSize: 22, color: tokens.textPrimary)),
                    Text('Jogadores',
                        style:
                            TextStyle(fontSize: 11, color: tokens.textMuted)),
                  ],
                ),
                Column(
                  children: [
                    Text('134',
                        style: tokens.numberStyle(
                            fontSize: 22, color: tokens.textPrimary)),
                    Text('Gols',
                        style:
                            TextStyle(fontSize: 11, color: tokens.textMuted)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        backgroundColor: tokens.surface,
        indicatorColor: tokens.accentSoft,
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Início'),
          NavigationDestination(
              icon: Icon(Icons.sports_soccer_outlined), label: 'Peladas'),
          NavigationDestination(
              icon: Icon(Icons.groups_outlined), label: 'Jogadores'),
          NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined), label: 'Estatísticas'),
        ],
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('pt_BR');
    await _loadFontsAndIcons();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({
      WelcomeStore.prefsKey: true,
    });
    DashboardStore.instance.reset();
  });

  group('ANTES — telas atuais', () {
    testWidgets('01_login', (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());
      await _captureWidget(
        tester,
        path: '$_antesPrefix/01_login.png',
        child: const LoginScreen(),
      );
    });

    testWidgets('02_criar_conta', (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());
      await _captureWidget(
        tester,
        path: '$_antesPrefix/02_criar_conta.png',
        child: const LoginScreen(),
        afterPump: (t) async {
          await t.tap(find.text('Não tem conta? Criar agora'));
        },
      );
    });

    testWidgets('03_completar_nome', (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());
      await _captureWidget(
        tester,
        path: '$_antesPrefix/03_completar_nome.png',
        child: CompleteProfileScreen(
          initialEmail: 'lucas.pereira@exemplo.com',
          onDone: (_) {},
        ),
      );
    });

    testWidgets('04_sem_grupo', (tester) async {
      setupTestAppServices(
        features: const AppFeatures.personal(),
        groups: StubGroupsRepository(groups: const []),
      );
      await _captureWidget(
        tester,
        path: '$_antesPrefix/04_sem_grupo.png',
        child: const HomePage(autoOpenGroup: false),
      );
    });

    testWidgets('05_entrar_codigo', (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());
      await _captureWidget(
        tester,
        path: '$_antesPrefix/05_entrar_codigo.png',
        child: const JoinGroupScreen(defaultName: 'Lucas Pereira'),
      );
    });

    testWidgets('08_site_cabecalho', (tester) async {
      final group = GroupModel(id: 'grp-demo', name: 'Pelada de Quinta');
      setupTestAppServices(
        features: const AppFeatures.webReadonly(),
        groups: StubGroupsRepository(groups: [group]),
        players: StubPlayersRepository(
          players: [PlayerModel(id: 'p1', name: 'Lucas Pereira')],
        ),
        sessions: StubSessionsRepository(
          sessions: [
            SessionModel(
              id: 'sess-1',
              groupId: 'grp-demo',
              title: 'Pelada #1',
              sessionDate: DateTime(2027, 1, 1),
              playerCount: 5,
            ),
          ],
        ),
      );
      await _captureWidget(
        tester,
        path: '$_antesPrefix/08_site_cabecalho.png',
        child: const GroupDashboardScreen(
          groupId: 'grp-demo',
          groupName: 'Pelada de Quinta',
        ),
      );
    });
  });

  group('PROPOSTA — telas novas (Impeccable)', () {
    testWidgets('01_login', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/01_login.png',
        child: const _ProposalAuthScreen(isSignUp: false),
      );
    });

    testWidgets('02_criar_conta', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/02_criar_conta.png',
        child: const _ProposalAuthScreen(isSignUp: true),
      );
    });

    testWidgets('03_completar_nome', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/03_completar_nome.png',
        child: const _ProposalCompleteProfileScreen(),
      );
    });

    testWidgets('04_sem_grupo', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/04_sem_grupo.png',
        child: const _ProposalNoGroupScreen(),
      );
    });

    testWidgets('05_entrar_codigo', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/05_entrar_codigo.png',
        child: const _ProposalJoinGroupScreen(),
      );
    });

    testWidgets('06_aguardando_aprovacao', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/06_aguardando_aprovacao.png',
        child: const _ProposalPendingApprovalScreen(),
      );
    });

    testWidgets('07_aviso_conectar_google', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/07_aviso_conectar_google.png',
        child: const _ProposalConnectGoogleBannerScreen(),
      );
    });

    testWidgets('08_site_cabecalho_entrar', (tester) async {
      await _captureWidget(
        tester,
        path: '$_propostaPrefix/08_site_cabecalho_entrar.png',
        child: const _ProposalSiteHeaderScreen(),
      );
    });
  });
}
