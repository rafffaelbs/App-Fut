import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Como um lado (esquerda/direita) aparece na tela: cor + tipo de uniforme.
///
/// Isto é só VISUAL. Por dentro, o time da esquerda continua sendo 'red'
/// (Vermelho) e o da direita 'white' (Branco) no banco de dados — nada disso
/// muda. Só o que o usuário VÊ (nome, cor, ícone) segue esta configuração.

enum TeamKit {
  shirt, // time de camisa (com cor)
  vest, // time de colete (com cor)
  bare, // time sem camisa
  plain, // time sem colete (roupa livre)
  any; // time com camisa (qualquer cor)

  String get id => name;

  /// true se a cor escolhida importa para este uniforme.
  bool get usesColor => this == TeamKit.shirt || this == TeamKit.vest;

  String get label {
    switch (this) {
      case TeamKit.shirt:
        return 'Camisa';
      case TeamKit.vest:
        return 'Colete';
      case TeamKit.bare:
        return 'Sem camisa';
      case TeamKit.plain:
        return 'Sem colete';
      case TeamKit.any:
        return 'Com camisa';
    }
  }

  static TeamKit parse(String? v, {required TeamKit fallback}) {
    for (final k in TeamKit.values) {
      if (k.name == v) return k;
    }
    return fallback;
  }
}

enum TeamColor {
  red('Vermelho', 'VER', AppColors.redTeam),
  white('Branco', 'BRA', AppColors.whiteTeam),
  blue('Azul', 'AZU', Color(0xff3b82f6)),
  green('Verde', 'VRD', Color(0xff22c55e)),
  yellow('Amarelo', 'AMA', Color(0xfffacc15)),
  orange('Laranja', 'LAR', Color(0xfff97316)),
  black('Preto', 'PRE', Color(0xff1f2937)),
  pink('Rosa', 'ROS', Color(0xffec4899));

  final String label;
  final String abbr;
  final Color color;
  const TeamColor(this.label, this.abbr, this.color);

  static TeamColor parse(String? v, {required TeamColor fallback}) {
    for (final c in TeamColor.values) {
      if (c.name == v) return c;
    }
    return fallback;
  }
}

class TeamStyle {
  final TeamKit kit;
  final TeamColor teamColor;

  const TeamStyle(this.kit, this.teamColor);

  static const defaultLeft = TeamStyle(TeamKit.shirt, TeamColor.red);
  static const defaultRight = TeamStyle(TeamKit.shirt, TeamColor.white);

  static const Color _skin = Color(0xffe0a97d);
  static const Color _plain = Color(0xff94a3b8);
  static const Color _anyShirt = Color(0xffcbd5e1);

  /// Cor de destaque usada nos placares, bolinhas, bordas, etc.
  Color get color {
    switch (kit) {
      case TeamKit.shirt:
      case TeamKit.vest:
        return teamColor.color;
      case TeamKit.bare:
        return _skin;
      case TeamKit.plain:
        return _plain;
      case TeamKit.any:
        return _anyShirt;
    }
  }

  /// Cor legível POR CIMA de [color] (texto/ícone em fundo desta cor).
  Color get onColor {
    final lum = color.computeLuminance();
    return lum > 0.55 ? const Color(0xff0f172a) : Colors.white;
  }

  /// Cor de borda (cores claras precisam de contorno no fundo escuro).
  Color get outline {
    if (kit == TeamKit.any) return const Color(0xff475569);
    final lum = color.computeLuminance();
    if (lum > 0.7) return AppColors.whiteTeamBorder;
    if (lum < 0.12) return Colors.white54;
    return color.withValues(alpha: 0.55);
  }

  /// Cor para texto/bolinhas sobre o fundo escuro do app (o preto some no
  /// fundo, então clareia).
  Color get accent =>
      color.computeLuminance() < 0.12 ? const Color(0xff9ca3af) : color;

  /// Nome curto: "Vermelho", "Colete Azul", "Sem camisa", "Com camisa".
  String get shortLabel {
    switch (kit) {
      case TeamKit.shirt:
        return teamColor.label;
      case TeamKit.vest:
        return 'Colete ${teamColor.label}';
      case TeamKit.bare:
        return 'Sem camisa';
      case TeamKit.plain:
        return 'Sem colete';
      case TeamKit.any:
        return 'Com camisa';
    }
  }

  /// Sigla curta para etiquetas pequenas ("VER", "BRA", "S/C", "C/C").
  String get abbr {
    switch (kit) {
      case TeamKit.shirt:
      case TeamKit.vest:
        return teamColor.abbr;
      case TeamKit.bare:
        return 'S/C';
      case TeamKit.plain:
        return 'S/COL';
      case TeamKit.any:
        return 'C/C';
    }
  }

  /// Nome completo: "Time Vermelho", "Time Colete Azul", "Time sem camisa".
  String get fullLabel {
    switch (kit) {
      case TeamKit.shirt:
      case TeamKit.vest:
        return 'Time $shortLabel';
      case TeamKit.bare:
        return 'Time sem camisa';
      case TeamKit.plain:
        return 'Time sem colete';
      case TeamKit.any:
        return 'Time com camisa';
    }
  }

  /// Bolinha/emoji para textos corridos.
  String get dot {
    if (!kit.usesColor) return kit == TeamKit.bare ? '🟤' : '⚪';
    switch (teamColor) {
      case TeamColor.red:
        return '🔴';
      case TeamColor.white:
        return '⚪';
      case TeamColor.blue:
        return '🔵';
      case TeamColor.green:
        return '🟢';
      case TeamColor.yellow:
        return '🟡';
      case TeamColor.orange:
        return '🟠';
      case TeamColor.black:
        return '⚫';
      case TeamColor.pink:
        return '🟣';
    }
  }

  /// Dois lados iguais ficam impossíveis de distinguir na tela.
  bool sameLookAs(TeamStyle other) {
    if (kit != other.kit) return false;
    return kit.usesColor ? teamColor == other.teamColor : true;
  }

  String encode() => '${kit.id}:${teamColor.name}';

  static TeamStyle decode(String? raw, {required TeamStyle fallback}) {
    if (raw == null) return fallback;
    final parts = raw.split(':');
    if (parts.length != 2) return fallback;
    return TeamStyle(
      TeamKit.parse(parts[0], fallback: fallback.kit),
      TeamColor.parse(parts[1], fallback: fallback.teamColor),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TeamStyle && other.kit == kit && other.teamColor == teamColor;

  @override
  int get hashCode => Object.hash(kit, teamColor);
}
