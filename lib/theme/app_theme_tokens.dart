import 'package:flutter/material.dart';

/// Os estilos visuais do App do Fut.
/// A estrutura das telas é sempre a mesma; o estilo muda cantos, bordas,
/// sombras, degradês e voz tipográfica.
enum AppStyle {
  sumula('sumula', 'Súmula', 'Limpo, estilo placar'),
  estadio('estadio', 'Estádio', 'Degradê e títulos de transmissão'),
  suave('suave', 'Suave', 'Arredondado com sombra leve'),
  varzea('varzea', 'Várzea', 'Cartaz, borda forte e sombra dura'),
  figurinha('figurinha', 'Figurinha', 'Álbum com moldura branca'),
  jornal('jornal', 'Jornal', 'Caderno de esportes'),
  vidro('vidro', 'Vidro', 'Cartões translúcidos');

  final String id;
  final String label;
  final String description;

  const AppStyle(this.id, this.label, this.description);

  static AppStyle fromId(String? id, {AppStyle fallback = AppStyle.sumula}) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return fallback;
  }
}

/// As 7 cores de destaque disponíveis (fácil adicionar novas no futuro).
enum AppThemeColor {
  azul('azul', 'Azul'),
  verde('verde', 'Verde'),
  vermelho('vermelho', 'Vermelho'),
  pretoBranco('preto_branco', 'Preto e branco'),
  petroleo('petroleo', 'Petróleo'),
  dourado('dourado', 'Dourado'),
  laranja('laranja', 'Laranja');

  final String id;
  final String label;

  const AppThemeColor(this.id, this.label);

  static AppThemeColor fromId(
    String? id, {
    AppThemeColor fallback = AppThemeColor.azul,
  }) {
    for (final value in values) {
      if (value.id == id) return value;
    }
    return fallback;
  }

  /// Paleta derivada da cor escolhida.
  AppAccentPalette get palette {
    switch (this) {
      case AppThemeColor.azul:
        return const AppAccentPalette(
          main: Color(0xFF1D4ED8),
          deep: Color(0xFF1E3A8A),
          light: Color(0xFF93C5FD),
          pale: Color(0xFFDBEAFE),
          ink: Color(0xFF172554),
        );
      case AppThemeColor.verde:
        return const AppAccentPalette(
          main: Color(0xFF047857),
          deep: Color(0xFF064E3B),
          light: Color(0xFF6EE7B7),
          pale: Color(0xFFD1FAE5),
          ink: Color(0xFF052E22),
        );
      case AppThemeColor.vermelho:
        // Vinho/framboesa distinto do vermelho semântico de erro/cartão (#DC2626 / #EF4444).
        return const AppAccentPalette(
          main: Color(0xFFBE123C),
          deep: Color(0xFF881337),
          light: Color(0xFFFDA4AF),
          pale: Color(0xFFFFE4E6),
          ink: Color(0xFF3F0A1A),
        );
      case AppThemeColor.pretoBranco:
        return const AppAccentPalette(
          main: Color(0xFF111827),
          deep: Color(0xFF000000),
          light: Color(0xFFF1F5F9),
          pale: Color(0xFFE5E7EB),
          ink: Color(0xFF2A303B),
        );
      case AppThemeColor.petroleo:
        return const AppAccentPalette(
          main: Color(0xFF0E7490),
          deep: Color(0xFF155E75),
          light: Color(0xFF67E8F9),
          pale: Color(0xFFCFFAFE),
          ink: Color(0xFF083344),
        );
      case AppThemeColor.dourado:
        return const AppAccentPalette(
          main: Color(0xFF7C5E0A),
          deep: Color(0xFF5C4505),
          light: Color(0xFFFCD34D),
          pale: Color(0xFFFBF0C4),
          ink: Color(0xFF332704),
        );
      case AppThemeColor.laranja:
        return const AppAccentPalette(
          main: Color(0xFFC2410C),
          deep: Color(0xFF9A3412),
          light: Color(0xFFFDBA74),
          pale: Color(0xFFFFEDD5),
          ink: Color(0xFF431407),
        );
    }
  }
}

/// Família tonal de uma cor de destaque.
class AppAccentPalette {
  final Color main;
  final Color deep;
  final Color light;
  final Color pale;
  final Color ink;

  const AppAccentPalette({
    required this.main,
    required this.deep,
    required this.light,
    required this.pale,
    required this.ink,
  });
}

/// Combinação completa de tema escolhida pelo usuário.
@immutable
class AppThemeSelection {
  final AppStyle style;
  final AppThemeColor color;
  final ThemeMode mode;

  const AppThemeSelection({
    required this.style,
    required this.color,
    required this.mode,
  });

  bool get isDark => mode != ThemeMode.light;

  /// Padrão do app pessoal (e do site somente leitura).
  static const personalDefault = AppThemeSelection(
    style: AppStyle.sumula,
    color: AppThemeColor.azul,
    mode: ThemeMode.dark,
  );

  /// Padrão do app público offline (Peladex).
  static const publicDefault = AppThemeSelection(
    style: AppStyle.sumula,
    color: AppThemeColor.verde,
    mode: ThemeMode.dark,
  );

  /// Tema fixo do site somente leitura.
  static const webFixed = personalDefault;

  AppThemeSelection copyWith({
    AppStyle? style,
    AppThemeColor? color,
    ThemeMode? mode,
  }) {
    return AppThemeSelection(
      style: style ?? this.style,
      color: color ?? this.color,
      mode: mode ?? this.mode,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AppThemeSelection &&
          style == other.style &&
          color == other.color &&
          mode == other.mode;

  @override
  int get hashCode => Object.hash(style, color, mode);

  @override
  String toString() =>
      'AppThemeSelection(style: ${style.id}, color: ${color.id}, mode: ${mode.name})';
}

/// Tokens visuais completos expostos via [ThemeExtension] em `Theme.of(context)`.
@immutable
class AppThemeTokens extends ThemeExtension<AppThemeTokens> {
  final AppStyle style;
  final AppThemeColor themeColor;
  final Brightness brightness;

  // Fundos e superfícies
  final Color bg;
  final Gradient? bgGradient;
  final Color surface;
  final Color surfaceAlt;

  // Bordas
  final Color border;
  final double borderWidth;

  // Textos
  final Color textPrimary;
  final Color textMuted;

  // Cor de destaque
  final Color accent;
  final Color accentDeep;
  final Color accentSoft;
  final Color accentText;
  final Color onAccent;
  final Gradient? accentGradient;

  // Cabeçalho
  final Color headerBg;
  final Gradient? headerGradient;
  final Color headerText;
  final Color headerBorderColor;
  final double headerBorderWidth;
  final double headerBottomRadius;

  // Raios e sombras
  final double cardRadius;
  final double controlRadius;
  final double chipRadius;
  final List<BoxShadow> cardShadow;

  // Moldura do pódio (Figurinha)
  final double podiumFrameWidth;
  final Color podiumFrameColor;

  // Tipografia
  final String displayFontFamily;
  final String bodyFontFamily;
  final bool headerUppercase;
  final bool headerItalic;
  final double headerLetterSpacing;
  final FontWeight headerFontWeight;
  final bool highlightFirstPodium;

  // Cores semânticas fixas (com leitura garantida no modo claro e escuro)
  final Color success;
  final Color warning;
  final Color error;
  final Color info;
  final Color whiteTeamBorder;

  const AppThemeTokens({
    required this.style,
    required this.themeColor,
    required this.brightness,
    required this.bg,
    required this.bgGradient,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderWidth,
    required this.textPrimary,
    required this.textMuted,
    required this.accent,
    required this.accentDeep,
    required this.accentSoft,
    required this.accentText,
    required this.onAccent,
    required this.accentGradient,
    required this.headerBg,
    required this.headerGradient,
    required this.headerText,
    required this.headerBorderColor,
    required this.headerBorderWidth,
    this.headerBottomRadius = 0,
    required this.cardRadius,
    required this.controlRadius,
    required this.chipRadius,
    required this.cardShadow,
    this.podiumFrameWidth = 0,
    this.podiumFrameColor = Colors.transparent,
    required this.displayFontFamily,
    required this.bodyFontFamily,
    required this.headerUppercase,
    required this.headerItalic,
    required this.headerLetterSpacing,
    required this.headerFontWeight,
    required this.highlightFirstPodium,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
    required this.whiteTeamBorder,
  });

  bool get isDark => brightness == Brightness.dark;

  /// Raio de borda padrão das pílulas de nota (COM-05: 0 no Várzea, 2 no Jornal, 6 nos demais).
  double get ratingPillRadius => switch (style) {
        AppStyle.varzea => 0,
        AppStyle.jornal => 2,
        _ => 6,
      };

  /// Formata título de página / AppBar respeitando [headerUppercase] (ES-03).
  String formatTitle(String text) =>
      headerUppercase ? text.toUpperCase() : text;

  /// Estilo de texto para títulos de página e cabeçalhos.
  TextStyle displayStyle({
    double fontSize = 22,
    Color? color,
    FontWeight? fontWeight,
  }) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight ?? headerFontWeight,
      fontStyle: headerItalic ? FontStyle.italic : FontStyle.normal,
      letterSpacing: headerLetterSpacing,
      color: color ?? headerText,
    );
  }

  /// Estilo de texto para números (placares, notas, OVR, posições).
  TextStyle numberStyle({
    double fontSize = 16,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: displayFontFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? textPrimary,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  /// Cor fixa da pílula de nota (sempre com texto branco).
  static Color ratingPillColor(double rating) {
    if (rating >= 8.5) return const Color(0xFF1D4ED8);
    if (rating >= 7.0) return const Color(0xFF15803D);
    if (rating >= 6.0) return const Color(0xFFA16207);
    return const Color(0xFFB91C1C);
  }

  /// Constrói os tokens para qualquer uma das 98 combinações
  /// (7 estilos × 7 cores × 2 modos).
  factory AppThemeTokens.fromSelection(AppThemeSelection selection) {
    final style = selection.style;
    final color = selection.color;
    final dark = selection.isDark;
    final brightness = dark ? Brightness.dark : Brightness.light;
    final p = color.palette;

    // Cores semânticas fixas com contraste >= 4.5:1 no claro e ótima leitura no escuro.
    final success = dark ? const Color(0xFF22C55E) : const Color(0xFF15803D);
    final warning = dark ? const Color(0xFFEAB308) : const Color(0xFFA16207);
    final error = dark ? const Color(0xFFEF4444) : const Color(0xFFDC2626);
    final info = dark ? const Color(0xFF60A5FA) : const Color(0xFF1D4ED8);
    final whiteTeamBorder =
        dark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);

    // Base neutra (Súmula, Estádio, Suave)
    Color bg = dark ? const Color(0xFF0C1016) : const Color(0xFFF3F5F8);
    Gradient? bgGradient;
    Color surface = dark ? const Color(0xFF151B24) : const Color(0xFFFFFFFF);
    Color surfaceAlt = dark ? const Color(0xFF1C2430) : const Color(0xFFEAEEF4);
    Color border = dark ? const Color(0xFF273142) : const Color(0xFFD7DDE6);
    double borderWidth = 1.0;
    Color textPrimary = dark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
    Color textMuted = dark ? const Color(0xFF9AA8BC) : const Color(0xFF475569);

    final isMonoDark = color == AppThemeColor.pretoBranco && dark;
    final accent = isMonoDark ? const Color(0xFFF1F5F9) : p.main;
    final accentSoft = dark ? p.ink : p.pale;
    final accentText = dark ? p.light : p.deep;
    final onAccent =
        isMonoDark ? const Color(0xFF0F172A) : const Color(0xFFFFFFFF);
    const onColoredHeader = Color(0xFFFFFFFF);
    Gradient? accentGradient;

    Color headerBg = surface;
    Gradient? headerGradient;
    Color headerText = textPrimary;
    Color headerBorderColor = border;
    double headerBorderWidth = 1.0;
    double headerBottomRadius = 0.0;

    double cardRadius = 12;
    double controlRadius = 8;
    double chipRadius = 8;
    List<BoxShadow> cardShadow = const [];
    double podiumFrameWidth = 0.0;
    Color podiumFrameColor = Colors.transparent;

    String displayFontFamily = 'Oswald';
    String bodyFontFamily = 'Inter';
    bool headerUppercase = false;
    bool headerItalic = false;
    double headerLetterSpacing = 0.0;
    FontWeight headerFontWeight = FontWeight.w600;
    bool highlightFirstPodium = false;

    switch (style) {
      case AppStyle.sumula:
        break;
      case AppStyle.estadio:
        headerBg = p.main;
        headerGradient = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [p.deep, p.main],
        );
        headerText = onColoredHeader;
        headerBorderColor = p.light;
        headerBorderWidth = 3.0;
        accentGradient = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: isMonoDark
              ? const [Color(0xFFF1F5F9), Color(0xFFCBD5E1)]
              : [p.main, p.deep],
        );
        cardRadius = 4;
        controlRadius = 2;
        chipRadius = 2;
        displayFontFamily = 'Barlow Condensed';
        headerUppercase = true;
        headerItalic = true;
        headerLetterSpacing = 0.5;
        headerFontWeight = FontWeight.w700;
        highlightFirstPodium = true;
      case AppStyle.suave:
        bg = dark ? const Color(0xFF0C1016) : const Color(0xFFF8FAFC);
        bgGradient = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.45],
          colors: [
            dark ? p.ink : p.pale,
            bg,
          ],
        );
        surfaceAlt = dark ? const Color(0xFF1D2634) : const Color(0xFFEEF2F7);
        border = dark ? const Color(0xFF2B3547) : const Color(0xFFE2E8F0);
        headerBg = Colors.transparent;
        headerBorderColor = Colors.transparent;
        headerBorderWidth = 0.0;
        cardRadius = 20;
        controlRadius = 18;
        chipRadius = 20;
        cardShadow = dark
            ? const []
            : const [
                BoxShadow(
                  color: Color(0x140F172A),
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ];
        displayFontFamily = 'Plus Jakarta Sans';
        bodyFontFamily = 'Plus Jakarta Sans';
        headerLetterSpacing = -0.3;
        headerFontWeight = FontWeight.w600;
      case AppStyle.varzea:
        bg = dark ? const Color(0xFF171412) : const Color(0xFFF6F0E1);
        surface = dark ? const Color(0xFF221E1B) : const Color(0xFFFFFAF0);
        surfaceAlt = dark ? const Color(0xFF2E2823) : const Color(0xFFEDE5D1);
        border = dark ? const Color(0xFFE7E0CF) : const Color(0xFF1C1917);
        borderWidth = 2.0;
        textPrimary = dark ? const Color(0xFFF5EFE0) : const Color(0xFF1C1917);
        textMuted = dark ? const Color(0xFFC3BAA6) : const Color(0xFF57534E);
        headerBg = p.main;
        headerText = onColoredHeader;
        headerBorderColor = border;
        headerBorderWidth = 3.0;
        cardRadius = 0;
        controlRadius = 0;
        chipRadius = 0;
        cardShadow = [
          BoxShadow(
            color: border,
            blurRadius: 0,
            offset: const Offset(3, 3),
          ),
        ];
        displayFontFamily = 'Archivo Black';
        bodyFontFamily = 'Space Grotesk';
        headerUppercase = true;
        headerLetterSpacing = 1.0;
        headerFontWeight = FontWeight.w400;
        highlightFirstPodium = true;
      case AppStyle.figurinha:
        final frameColor =
            dark ? const Color(0xFFE8E4DA) : const Color(0xFFFFFFFF);
        bg = dark ? const Color(0xFF191B22) : const Color(0xFFECE5D6);
        surface = dark ? const Color(0xFF252833) : const Color(0xFFFFFFFF);
        surfaceAlt = dark ? const Color(0xFF303443) : const Color(0xFFE2D8C3);
        border = dark ? const Color(0xFF3A3F4F) : const Color(0xFFD6CCB5);
        borderWidth = 1.0;
        textPrimary = dark ? const Color(0xFFF1F5F9) : const Color(0xFF1E1B16);
        textMuted = dark ? const Color(0xFFB3BAC9) : const Color(0xFF524B3F);
        headerBg = p.main;
        headerText = onColoredHeader;
        headerBorderColor = frameColor;
        headerBorderWidth = 6.0;
        headerBottomRadius = 18.0;
        cardRadius = 10;
        controlRadius = 10;
        chipRadius = 10;
        cardShadow = [
          BoxShadow(
            color: dark ? const Color(0x59000000) : const Color(0x29463719),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ];
        podiumFrameWidth = 5.0;
        podiumFrameColor = frameColor;
        displayFontFamily = 'Baloo 2';
        bodyFontFamily = 'Nunito Sans';
        headerFontWeight = FontWeight.w800;
        highlightFirstPodium = true;
      case AppStyle.jornal:
        final inkRule =
            dark ? const Color(0xFFEDEDED) : const Color(0xFF161616);
        bg = dark ? const Color(0xFF121212) : const Color(0xFFFBFBF8);
        surface = bg;
        surfaceAlt = dark ? const Color(0xFF1D1D1D) : const Color(0xFFF1F1EC);
        border = inkRule;
        borderWidth = 1.0;
        textPrimary = dark ? const Color(0xFFF2F2F2) : const Color(0xFF161616);
        textMuted = dark ? const Color(0xFFB4B4B4) : const Color(0xFF4A4A4A);
        headerBg = bg;
        headerText = textPrimary;
        headerBorderColor = inkRule;
        headerBorderWidth = 6.0;
        cardRadius = 0;
        controlRadius = 0;
        chipRadius = 0;
        cardShadow = const [];
        displayFontFamily = 'Source Serif 4';
        bodyFontFamily = 'Source Serif 4';
        headerFontWeight = FontWeight.w900;
        highlightFirstPodium = true;
      case AppStyle.vidro:
        bg = dark ? const Color(0xFF0A0F16) : const Color(0xFFE9EEF4);
        bgGradient = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          stops: const [0.0, 0.5, 1.0],
          colors: [
            Color.alphaBlend(
              (isMonoDark ? p.light : p.main)
                  .withValues(alpha: isMonoDark ? 0.14 : (dark ? 0.34 : 0.24)),
              bg,
            ),
            bg,
            Color.alphaBlend(
              (isMonoDark ? p.light : (dark ? p.deep : p.light))
                  .withValues(alpha: isMonoDark ? 0.10 : (dark ? 0.34 : 0.24)),
              bg,
            ),
          ],
        );
        surface = dark
            ? const Color(0x17FFFFFF) // branco 9%
            : const Color(0x9EFFFFFF); // branco 62%
        surfaceAlt = dark
            ? const Color(0x21FFFFFF) // branco 13%
            : const Color(0xC7FFFFFF); // branco 78%
        border = dark
            ? const Color(0x2EFFFFFF) // branco 18%
            : const Color(0xF2FFFFFF); // branco 95%
        borderWidth = 1.0;
        textPrimary = dark ? const Color(0xFFF1F5F9) : const Color(0xFF0F172A);
        textMuted = dark ? const Color(0xFFB3C0D1) : const Color(0xFF334155);
        headerBg = Colors.transparent;
        headerText = textPrimary;
        headerBorderColor = Colors.transparent;
        headerBorderWidth = 0.0;
        cardRadius = 18;
        controlRadius = 14;
        chipRadius = 14;
        cardShadow = [
          BoxShadow(
            color: dark ? const Color(0x40000000) : const Color(0x140F172A),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ];
        displayFontFamily = 'Plus Jakarta Sans';
        bodyFontFamily = 'Plus Jakarta Sans';
        headerLetterSpacing = -0.3;
        headerFontWeight = FontWeight.w600;
    }

    return AppThemeTokens(
      style: style,
      themeColor: color,
      brightness: brightness,
      bg: bg,
      bgGradient: bgGradient,
      surface: surface,
      surfaceAlt: surfaceAlt,
      border: border,
      borderWidth: borderWidth,
      textPrimary: textPrimary,
      textMuted: textMuted,
      accent: accent,
      accentDeep: p.deep,
      accentSoft: accentSoft,
      accentText: accentText,
      onAccent: onAccent,
      accentGradient: accentGradient,
      headerBg: headerBg,
      headerGradient: headerGradient,
      headerText: headerText,
      headerBorderColor: headerBorderColor,
      headerBorderWidth: headerBorderWidth,
      headerBottomRadius: headerBottomRadius,
      cardRadius: cardRadius,
      controlRadius: controlRadius,
      chipRadius: chipRadius,
      cardShadow: cardShadow,
      podiumFrameWidth: podiumFrameWidth,
      podiumFrameColor: podiumFrameColor,
      displayFontFamily: displayFontFamily,
      bodyFontFamily: bodyFontFamily,
      headerUppercase: headerUppercase,
      headerItalic: headerItalic,
      headerLetterSpacing: headerLetterSpacing,
      headerFontWeight: headerFontWeight,
      highlightFirstPodium: highlightFirstPodium,
      success: success,
      warning: warning,
      error: error,
      info: info,
      whiteTeamBorder: whiteTeamBorder,
    );
  }

  static final fallbackDark =
      AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);

  static final fallbackLight = AppThemeTokens.fromSelection(
    AppThemeSelection.personalDefault.copyWith(mode: ThemeMode.light),
  );

  @override
  AppThemeTokens copyWith({
    AppStyle? style,
    AppThemeColor? themeColor,
    Brightness? brightness,
    Color? bg,
    Gradient? bgGradient,
    Color? surface,
    Color? surfaceAlt,
    Color? border,
    double? borderWidth,
    Color? textPrimary,
    Color? textMuted,
    Color? accent,
    Color? accentDeep,
    Color? accentSoft,
    Color? accentText,
    Color? onAccent,
    Gradient? accentGradient,
    Color? headerBg,
    Gradient? headerGradient,
    Color? headerText,
    Color? headerBorderColor,
    double? headerBorderWidth,
    double? headerBottomRadius,
    double? cardRadius,
    double? controlRadius,
    double? chipRadius,
    List<BoxShadow>? cardShadow,
    double? podiumFrameWidth,
    Color? podiumFrameColor,
    String? displayFontFamily,
    String? bodyFontFamily,
    bool? headerUppercase,
    bool? headerItalic,
    double? headerLetterSpacing,
    FontWeight? headerFontWeight,
    bool? highlightFirstPodium,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? whiteTeamBorder,
  }) {
    return AppThemeTokens(
      style: style ?? this.style,
      themeColor: themeColor ?? this.themeColor,
      brightness: brightness ?? this.brightness,
      bg: bg ?? this.bg,
      bgGradient: bgGradient ?? this.bgGradient,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      border: border ?? this.border,
      borderWidth: borderWidth ?? this.borderWidth,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      accentSoft: accentSoft ?? this.accentSoft,
      accentText: accentText ?? this.accentText,
      onAccent: onAccent ?? this.onAccent,
      accentGradient: accentGradient ?? this.accentGradient,
      headerBg: headerBg ?? this.headerBg,
      headerGradient: headerGradient ?? this.headerGradient,
      headerText: headerText ?? this.headerText,
      headerBorderColor: headerBorderColor ?? this.headerBorderColor,
      headerBorderWidth: headerBorderWidth ?? this.headerBorderWidth,
      headerBottomRadius: headerBottomRadius ?? this.headerBottomRadius,
      cardRadius: cardRadius ?? this.cardRadius,
      controlRadius: controlRadius ?? this.controlRadius,
      chipRadius: chipRadius ?? this.chipRadius,
      cardShadow: cardShadow ?? this.cardShadow,
      podiumFrameWidth: podiumFrameWidth ?? this.podiumFrameWidth,
      podiumFrameColor: podiumFrameColor ?? this.podiumFrameColor,
      displayFontFamily: displayFontFamily ?? this.displayFontFamily,
      bodyFontFamily: bodyFontFamily ?? this.bodyFontFamily,
      headerUppercase: headerUppercase ?? this.headerUppercase,
      headerItalic: headerItalic ?? this.headerItalic,
      headerLetterSpacing: headerLetterSpacing ?? this.headerLetterSpacing,
      headerFontWeight: headerFontWeight ?? this.headerFontWeight,
      highlightFirstPodium: highlightFirstPodium ?? this.highlightFirstPodium,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      error: error ?? this.error,
      info: info ?? this.info,
      whiteTeamBorder: whiteTeamBorder ?? this.whiteTeamBorder,
    );
  }

  @override
  AppThemeTokens lerp(ThemeExtension<AppThemeTokens>? other, double t) {
    if (other is! AppThemeTokens) return this;
    return AppThemeTokens(
      style: t < 0.5 ? style : other.style,
      themeColor: t < 0.5 ? themeColor : other.themeColor,
      brightness: t < 0.5 ? brightness : other.brightness,
      bg: Color.lerp(bg, other.bg, t)!,
      bgGradient: t < 0.5 ? bgGradient : other.bgGradient,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderWidth: _lerpDouble(borderWidth, other.borderWidth, t),
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      accentSoft: Color.lerp(accentSoft, other.accentSoft, t)!,
      accentText: Color.lerp(accentText, other.accentText, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      accentGradient: t < 0.5 ? accentGradient : other.accentGradient,
      headerBg: Color.lerp(headerBg, other.headerBg, t)!,
      headerGradient: t < 0.5 ? headerGradient : other.headerGradient,
      headerText: Color.lerp(headerText, other.headerText, t)!,
      headerBorderColor:
          Color.lerp(headerBorderColor, other.headerBorderColor, t)!,
      headerBorderWidth:
          _lerpDouble(headerBorderWidth, other.headerBorderWidth, t),
      headerBottomRadius:
          _lerpDouble(headerBottomRadius, other.headerBottomRadius, t),
      cardRadius: _lerpDouble(cardRadius, other.cardRadius, t),
      controlRadius: _lerpDouble(controlRadius, other.controlRadius, t),
      chipRadius: _lerpDouble(chipRadius, other.chipRadius, t),
      cardShadow: t < 0.5 ? cardShadow : other.cardShadow,
      podiumFrameWidth:
          _lerpDouble(podiumFrameWidth, other.podiumFrameWidth, t),
      podiumFrameColor: Color.lerp(podiumFrameColor, other.podiumFrameColor, t)!,
      displayFontFamily:
          t < 0.5 ? displayFontFamily : other.displayFontFamily,
      bodyFontFamily: t < 0.5 ? bodyFontFamily : other.bodyFontFamily,
      headerUppercase: t < 0.5 ? headerUppercase : other.headerUppercase,
      headerItalic: t < 0.5 ? headerItalic : other.headerItalic,
      headerLetterSpacing:
          _lerpDouble(headerLetterSpacing, other.headerLetterSpacing, t),
      headerFontWeight: t < 0.5 ? headerFontWeight : other.headerFontWeight,
      highlightFirstPodium:
          t < 0.5 ? highlightFirstPodium : other.highlightFirstPodium,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      error: Color.lerp(error, other.error, t)!,
      info: Color.lerp(info, other.info, t)!,
      whiteTeamBorder: Color.lerp(whiteTeamBorder, other.whiteTeamBorder, t)!,
    );
  }

  static double _lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

/// Extension de conveniência para ler tokens do tema atual com fallback seguro.
extension AppThemeContext on BuildContext {
  AppThemeTokens get appTokens {
    final theme = Theme.of(this);
    return theme.extension<AppThemeTokens>() ??
        (theme.brightness == Brightness.light
            ? AppThemeTokens.fallbackLight
            : AppThemeTokens.fallbackDark);
  }
}
