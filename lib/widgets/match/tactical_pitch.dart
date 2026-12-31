import 'dart:math' as math;
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../constants/app_colors.dart';
import '../../services/team_style_manager.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/overall_calculator.dart';
import '../../utils/pitch_layout.dart';
import '../../utils/player_identity.dart';
import '../../utils/tactical_formation.dart';
import '../player/fifa_card.dart';
import '../shared/player_avatar_frame.dart';

const _emptyStats = {
  'nota': 0.0,
  'goals': 0,
  'assists': 0,
  'ownGoals': 0,
  'yellow': 0,
  'red': 0,
};

/// Campo tático em perspectiva com cartas "billboard": o gramado é um
/// trapézio, mas as cartas ficam de frente e são posicionadas por
/// [PitchLayout], que garante que nenhuma se sobreponha.
///
/// Toque na faixa de um time faz zoom nele; toque de novo (ou duplo toque no
/// campo) volta à visão geral. O foco é estado local: não reconstrói a tela.
class TacticalPitch extends StatefulWidget {
  final int teamSize;
  final List<Map<String, dynamic>> teamRed;
  final List<Map<String, dynamic>> teamWhite;
  final Map<String, dynamic>? gkRed;
  final Map<String, dynamic>? gkWhite;
  final Map<String, Map<String, dynamic>> allStats;
  final String? motmPlayerId;
  final void Function(Map<String, dynamic> player, bool isRed) onPlayerTap;
  final VoidCallback onGkRedTap;
  final VoidCallback onGkWhiteTap;
  final List<Widget> Function(Map<String, dynamic> stats) eventIconsOf;

  /// Mostra chips (foto) em vez de cartas. Acima de 7 de linha é automático.
  final bool useChips;

  /// Orientação do campo: horizontal (padrão) ou vertical.
  final bool isHorizontal;

  /// Jogador destacado (ex.: toque num evento da timeline).
  final ValueListenable<String?>? highlightedPlayerId;

  /// Altura disponível para o campo; o campo nunca fica menor que o mínimo
  /// necessário para as cartas não se sobreporem.
  final double availableHeight;

  const TacticalPitch({
    super.key,
    required this.teamSize,
    required this.teamRed,
    required this.teamWhite,
    required this.gkRed,
    required this.gkWhite,
    required this.allStats,
    required this.motmPlayerId,
    required this.onPlayerTap,
    required this.onGkRedTap,
    required this.onGkWhiteTap,
    required this.eventIconsOf,
    this.highlightedPlayerId,
    this.availableHeight = 0,
    this.useChips = false,
    this.isHorizontal = true,
  });

  @override
  State<TacticalPitch> createState() => _TacticalPitchState();
}

class _TacticalPitchState extends State<TacticalPitch> {
  static const _anim = Duration(milliseconds: 300);

  PitchFocus _focus = PitchFocus.both;
  int _formationIndex = 0;

  // Cache do layout: só recalcula quando tamanho, formato ou foco mudam.
  Size? _cachedSize;
  int? _cachedN;
  int? _cachedFormation;
  bool? _cachedChips;
  bool? _cachedHorizontal;
  PitchFocus? _cachedFocus;
  PitchLayoutResult? _both;
  PitchLayoutResult? _focused;

  @override
  void initState() {
    super.initState();
    _loadPreferredFormation();
  }

  /// Aplica a formação padrão escolhida em Configurações > Formações
  /// (chave `default_formation_N`, só leitura).
  Future<void> _loadPreferredFormation() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final preferred = FormationManager.getPreferredFormation(
      widget.teamSize,
      prefs,
    );
    final label = formationRowsLabel(preferred);
    final index = _presets.indexWhere((p) => formationRowsLabel(p) == label);
    if (index > 0 && index != _formationIndex) {
      setState(() => _formationIndex = index);
    }
  }

  void _toggleFocus(PitchFocus tapped) {
    setState(() => _focus = _focus == tapped ? PitchFocus.both : tapped);
  }

  void _resetFocus() {
    if (_focus != PitchFocus.both) setState(() => _focus = PitchFocus.both);
  }

  int get _effectiveTeamSize => math.max(
        widget.teamSize,
        math.max(widget.teamRed.length, widget.teamWhite.length),
      );

  void _ensureLayout(Size size) {
    final effectiveN = _effectiveTeamSize;
    if (_formationIndex >= _presets.length) _formationIndex = 0;
    if (_cachedSize == size &&
        _cachedN == effectiveN &&
        _cachedFormation == _formationIndex &&
        _cachedChips == widget.useChips &&
        _cachedHorizontal == widget.isHorizontal &&
        _cachedFocus == _focus) {
      return;
    }
    _cachedSize = size;
    _cachedN = effectiveN;
    _cachedFormation = _formationIndex;
    _cachedChips = widget.useChips;
    _cachedHorizontal = widget.isHorizontal;
    _cachedFocus = _focus;
    _both = PitchLayout.compute(
      lineCount: effectiveN,
      field: size,
      formation: _rows,
      chips: widget.useChips,
      isHorizontal: widget.isHorizontal,
    );
    _focused = _focus == PitchFocus.both
        ? null
        : PitchLayout.compute(
            lineCount: effectiveN,
            field: size,
            focus: _focus,
            formation: _rows,
            chips: widget.useChips,
            isHorizontal: widget.isHorizontal,
          );
  }

  List<List<int>> get _presets => formationPresets(_effectiveTeamSize);

  List<int> get _rows {
    final p = _presets;
    return p[_formationIndex < p.length ? _formationIndex : 0];
  }

  /// Altura que ajusta o campo às cartas: usa a maior densidade que cabe na
  /// altura e na largura disponíveis, em vez de esticar o gramado.
  double _fitHeight(double width) {
    final rows = _rows;
    final effectiveN = _effectiveTeamSize;
    final avail =
        widget.availableHeight > 68 ? widget.availableHeight - 68 : 0.0;

    if (widget.isHorizontal) {
      final order = PitchLayout.candidates(effectiveN,
          chips: widget.useChips, isHorizontal: true);
      for (final c in order) {
        final h = PitchLayout.minHeightHorizontal(effectiveN,
            density: c.density, scale: c.scale, formation: rows);
        if (avail > 0 && h > avail) continue;
        final r = PitchLayout.compute(
            lineCount: effectiveN,
            field: Size(width, h),
            formation: rows,
            chips: widget.useChips,
            isHorizontal: true);
        if (r.scale == c.scale) {
          final idealH = width * 0.62;
          final targetH = h > idealH ? h : idealH;
          return avail > 0 && targetH > avail ? avail : targetH;
        }
      }
      final c = order.last;
      final h = PitchLayout.minHeightHorizontal(effectiveN,
          density: c.density, scale: c.scale, formation: rows);
      final idealH = width * 0.62;
      final targetH = h > idealH ? h : idealH;
      return avail > 0 && targetH > avail ? avail : targetH;
    }

    final order =
        PitchLayout.candidates(effectiveN, chips: widget.useChips);
    for (final c in order) {
      final h = PitchLayout.minHeight(effectiveN,
          density: c.density, scale: c.scale, formation: rows);
      if (avail > 0 && h > avail) continue;
      final r = PitchLayout.compute(
          lineCount: effectiveN,
          field: Size(width, h),
          formation: rows,
          chips: widget.useChips);
      if (r.scale == c.scale) return h;
    }
    final c = order.last;
    final h = PitchLayout.minHeight(effectiveN,
        density: c.density, scale: c.scale, formation: rows);
    return h > avail ? h : avail;
  }

  Widget _formationPicker() {
    final presets = _presets;
    if (presets.length < 2) return const SizedBox.shrink();
    final tokens = context.appTokens;
    final currentLabel = formationRowsLabel(_rows);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
      child: Align(
        alignment: Alignment.centerRight,
        child: PopupMenuButton<int>(
          tooltip: 'Escolher formação',
          color: tokens.surface,
          initialValue: _formationIndex,
          onSelected: (i) => setState(() => _formationIndex = i),
          itemBuilder: (context) => [
            for (int i = 0; i < presets.length; i++)
              PopupMenuItem<int>(
                value: i,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 18,
                      child: i == _formationIndex
                          ? Icon(Icons.check, size: 16, color: tokens.accentText)
                          : null,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      formationRowsLabel(presets[i]),
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight: i == _formationIndex
                            ? FontWeight.w700
                            : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
          ],
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(tokens.chipRadius),
              border: Border.all(color: tokens.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Formação: $currentLabel',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(
                  Icons.arrow_drop_down,
                  size: 18,
                  color: tokens.textMuted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _teamHeaderBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(child: _teamBadge(isRed: true)),
          const SizedBox(width: 8),
          Flexible(child: _teamBadge(isRed: false)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasPicker = _presets.length > 1;
    return LayoutBuilder(
      builder: (context, outer) {
        final height = _fitHeight(outer.maxWidth - 20);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (hasPicker) _formationPicker(),
            _teamHeaderBar(),
            _pitch(height),
          ],
        );
      },
    );
  }

  Widget _pitch(double height) {
    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.fromLTRB(10, 2, 10, 8),
      height: height,
      decoration: BoxDecoration(
        color: AppColors.pitchEdge,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.border, width: 1.5),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, constraints.maxHeight);
            _ensureLayout(size);
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onDoubleTap: _resetFocus,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: CustomPaint(
                        painter: _PitchPainter(
                          isHorizontal: widget.isHorizontal,
                        ),
                      ),
                    ),
                  ),
                  ..._cards(size),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _teamBadge({required bool isRed}) {
    final hidden = _focus == (isRed ? PitchFocus.white : PitchFocus.red);
    final style = TeamStyleManager.instance.bySide(isLeft: isRed);
    final color = style.color;
    final textColor = style.onColor;
    final focused = _focus == (isRed ? PitchFocus.red : PitchFocus.white);
    final tokens = context.appTokens;
    final isLight = color.computeLuminance() > 0.8;

    return AnimatedOpacity(
      duration: _anim,
      opacity: hidden ? 0.35 : 1,
      child: GestureDetector(
        onTap: () =>
            _toggleFocus(isRed ? PitchFocus.red : PitchFocus.white),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
            border: isLight ? Border.all(color: tokens.whiteTeamBorder) : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Text(
                  style.fullLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                focused ? Icons.zoom_out_map : Icons.zoom_in,
                size: 12,
                color: textColor,
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cards(Size size) {
    final both = _both!;
    final focused = _focused;
    final widgets = <_Placed>[];

    PitchSlotRect? find(PitchLayoutResult? r, bool isRed, int index) {
      if (r == null) return null;
      for (final s in r.slots) {
        if (s.isRed == isRed && s.index == index) return s;
      }
      return null;
    }

    void add(bool isRed, int index) {
      final hidden = _focus == (isRed ? PitchFocus.white : PitchFocus.red);
      final slot = (hidden
          ? find(both, isRed, index)
          : find(focused ?? both, isRed, index))!;
      final isGk = index < 0;
      final team = isRed ? widget.teamRed : widget.teamWhite;
      final player = isGk
          ? (isRed ? widget.gkRed : widget.gkWhite)
          : (index < team.length ? team[index] : null);
      widgets.add(
        _Placed(
          key: ValueKey('${isRed ? 'r' : 'w'}$index'),
          slot: slot,
          hidden: hidden,
          child: _PitchCard(
            player: player,
            isRed: isRed,
            isGk: isGk,
            density: slot.density,
            stats: player == null
                ? _emptyStats
                : widget.allStats[playerIdFromObject(player)] ?? _emptyStats,
            isMotm:
                player != null &&
                playerIdFromObject(player) == widget.motmPlayerId,
            highlighted: widget.highlightedPlayerId,
            eventIconsOf: widget.eventIconsOf,
            onTap: isGk
                ? (isRed ? widget.onGkRedTap : widget.onGkWhiteTap)
                : () => widget.onPlayerTap(player!, isRed),
            onEmptyTap: isGk
                ? (isRed ? widget.onGkRedTap : widget.onGkWhiteTap)
                : null,
          ),
        ),
      );
    }

    for (final isRed in const [true, false]) {
      add(isRed, -1);
      for (var i = 0; i < _effectiveTeamSize; i++) {
        add(isRed, i);
      }
    }

    // Do fundo para a frente: a carta da frente nunca é encoberta.
    widgets.sort(
      (a, b) => a.slot.rect.center.dy.compareTo(b.slot.rect.center.dy),
    );
    return [
      for (final w in widgets)
        AnimatedPositioned(
          key: w.key,
          duration: _anim,
          curve: Curves.easeOutCubic,
          left: w.slot.itemRect.left,
          top: w.slot.itemRect.top,
          width: w.slot.itemRect.width,
          height: w.slot.itemRect.height,
          child: AnimatedOpacity(
            duration: _anim,
            opacity: w.hidden ? 0.35 : 1,
            child: IgnorePointer(ignoring: w.hidden, child: w.child),
          ),
        ),
    ];
  }
}

class _Placed {
  final Key key;
  final PitchSlotRect slot;
  final bool hidden;
  final Widget child;
  const _Placed({
    required this.key,
    required this.slot,
    required this.hidden,
    required this.child,
  });
}

/// Carta no campo: carta + trilha de eventos/nota logo abaixo, sem sobrepor.
class _PitchCard extends StatefulWidget {
  final Map<String, dynamic>? player;
  final bool isRed;
  final bool isGk;
  final CardDensity density;
  final Map<String, dynamic> stats;
  final bool isMotm;
  final ValueListenable<String?>? highlighted;
  final List<Widget> Function(Map<String, dynamic> stats) eventIconsOf;
  final VoidCallback onTap;
  final VoidCallback? onEmptyTap;

  const _PitchCard({
    required this.player,
    required this.isRed,
    required this.isGk,
    required this.density,
    required this.stats,
    required this.isMotm,
    required this.highlighted,
    required this.eventIconsOf,
    required this.onTap,
    required this.onEmptyTap,
  });

  @override
  State<_PitchCard> createState() => _PitchCardState();
}

class _PitchCardState extends State<_PitchCard> {
  double _scale = 1;

  @override
  void didUpdateWidget(covariant _PitchCard old) {
    super.didUpdateWidget(old);
    final before = (old.stats['goals'] as num?)?.toInt() ?? 0;
    final now = (widget.stats['goals'] as num?)?.toInt() ?? 0;
    if (now > before) _pulse();
  }

  // 1.0 → 1.08 → 1.0 em 250ms, só nesta carta.
  Future<void> _pulse() async {
    setState(() => _scale = 1.08);
    await Future<void>.delayed(const Duration(milliseconds: 125));
    if (mounted) setState(() => _scale = 1);
  }

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    return LayoutBuilder(
      builder: (context, c) {
        final cardH = c.maxHeight - PitchLayout.eventTrail;
        return Column(
          children: [
            SizedBox(
              width: c.maxWidth,
              height: cardH,
              child: player == null ? _empty() : _card(player),
            ),
            SizedBox(
              height: PitchLayout.eventTrail,
              child: player == null ? null : _trail(player),
            ),
          ],
        );
      },
    );
  }

  Widget _empty() {
    final color = widget.isGk
        ? TeamStyleManager.instance.bySide(isLeft: widget.isRed).color
        : AppColors.textDim;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onEmptyTap,
      child: CustomPaint(
        painter: _DashedRRect(color.withValues(alpha: 0.7)),
        child: Center(
          child: widget.isGk
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'GK',
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Icon(Icons.add, size: 14, color: color),
                  ],
                )
              : Icon(
                  Icons.person_outline,
                  size: 20,
                  color: AppColors.textDim.withValues(alpha: 0.3),
                ),
        ),
      ),
    );
  }

  Widget _card(Map<String, dynamic> player) {
    final overall = playerOverallOf(player).round();
    final community = player['community'] is CommunityAttributes
        ? player['community'] as CommunityAttributes
        : CommunityAttributes.fromMap(player);
    final teamColor = TeamStyleManager.instance.bySide(isLeft: widget.isRed).color;
    final pid = playerIdFromObject(player);

    Widget card = FittedBox(
      fit: BoxFit.contain,
      child: FifaCard(
        name: player['name']?.toString() ?? '',
        iconPath: player['icon']?.toString(),
        overall: overall,
        attributes: community,
        frame: resolvePlayerFrame(player),
        density: widget.density,
        onTap: widget.onTap,
      ),
    );

    if (widget.highlighted != null) {
      card = ValueListenableBuilder<String?>(
        valueListenable: widget.highlighted!,
        builder: (context, id, child) => DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: id == pid
                ? Border.all(color: context.appTokens.accent, width: 2)
                : null,
          ),
          child: child,
        ),
        child: card,
      );
    }

    return AnimatedScale(
      scale: _scale,
      duration: const Duration(milliseconds: 125),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: card),
            Positioned(
              top: widget.isMotm ? 10 : 1,
              right: 1,
              child: widget.isGk
                  ? Container(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E293B),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: const Color(0xFF94A3B8),
                          width: 1,
                        ),
                      ),
                      child: const Text(
                        'GK',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  : Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: teamColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFF0F172A), width: 1),
                      ),
                    ),
            ),
            if (widget.isMotm)
              const Positioned(
                top: -6,
                right: -4,
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.goldAccent,
                  size: 14,
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Nota + eventos numa trilha abaixo da carta (máx. 3 ícones, depois "+N").
  Widget _trail(Map<String, dynamic> player) {
    final nota = (widget.stats['nota'] as num?)?.toDouble() ?? 0;
    final icons = widget.eventIconsOf(widget.stats);
    final shown = icons.take(3).toList();
    final extra = icons.length - shown.length;
    if (nota <= 0 && icons.isEmpty) return const SizedBox.shrink();
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
            if (nota > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: AppThemeTokens.ratingPillColor(nota),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                nota.toStringAsFixed(1),
                style: const TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (nota > 0 && shown.isNotEmpty) const SizedBox(width: 3),
          ...shown,
          if (extra > 0)
            Padding(
              padding: const EdgeInsets.only(left: 2),
              child: Text(
                '+$extra',
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _DashedRRect extends CustomPainter {
  final Color color;
  const _DashedRRect(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(8)),
      );
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRRect old) => old.color != color;
}

/// Gramado com suporte a desenho horizontal (padrão) ou vertical.
class _PitchPainter extends CustomPainter {
  final bool isHorizontal;
  const _PitchPainter({this.isHorizontal = true});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final rect = Offset.zero & size;

    if (isHorizontal) {
      _paintHorizontal(canvas, size, w, h, rect);
    } else {
      _paintVertical(canvas, size, w, h, rect);
    }
  }

  void _paintHorizontal(
      Canvas canvas, Size size, double w, double h, Rect rect) {
    // Listras verticais alternadas, sutis.
    const stripes = 12;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(w * i / stripes, 0, w / stripes + 0.5, h),
        Paint()
          ..color = i.isEven ? AppColors.pitchStripeA : AppColors.pitchStripeB,
      );
    }

    // Vinheta nas bordas (preto 25%).
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [
            Colors.transparent,
            AppColors.pitchEdge.withValues(alpha: 0.5),
          ],
        ).createShader(rect),
    );

    final line = Paint()
      ..color = AppColors.textWhite.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final soft = Paint()
      ..color = AppColors.textWhite.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const top = 0.04, bottom = 0.96, l = 0.03, r = 0.97;
    // Borda externa do campo
    canvas.drawRect(Rect.fromLTRB(w * l, h * top, w * r, h * bottom), line);
    // Linha divisória de meio de campo
    canvas.drawLine(
        Offset(w * 0.5, h * top), Offset(w * 0.5, h * bottom), line);

    // Círculo central e ponto do meio
    final c = Offset(w * 0.5, h * 0.5);
    final circleRadius = math.min(w, h) * 0.18;
    canvas.drawCircle(c, circleRadius, soft);
    canvas.drawCircle(c, 2.5, line);

    // Áreas e gols nas duas extremidades (esquerda = Red, direita = White)
    for (final isLeft in const [true, false]) {
      final goalLineX = isLeft ? w * l : w * r;
      final penaltyBoxDepth = w * 0.14;
      final penaltyBoxW = isLeft
          ? goalLineX + penaltyBoxDepth
          : goalLineX - penaltyBoxDepth;
      final boxLeft = math.min(goalLineX, penaltyBoxW);
      final boxRight = math.max(goalLineX, penaltyBoxW);

      // Grande área
      canvas.drawRect(
        Rect.fromLTRB(boxLeft, h * 0.22, boxRight, h * 0.78),
        line,
      );

      // Pequena área
      final smallBoxDepth = w * 0.055;
      final smallBoxW =
          isLeft ? goalLineX + smallBoxDepth : goalLineX - smallBoxDepth;
      canvas.drawRect(
        Rect.fromLTRB(
          math.min(goalLineX, smallBoxW),
          h * 0.36,
          math.max(goalLineX, smallBoxW),
          h * 0.64,
        ),
        line,
      );

      // Marca do pênalti
      final penaltySpotX =
          isLeft ? goalLineX + w * 0.095 : goalLineX - w * 0.095;
      canvas.drawCircle(Offset(penaltySpotX, h * 0.5), 2.0, line);

      // Trave do gol
      final goalDepth = w * 0.015;
      final goalX = isLeft ? goalLineX - goalDepth : goalLineX + goalDepth;
      canvas.drawRect(
        Rect.fromLTRB(
          math.min(goalLineX, goalX),
          h * 0.40,
          math.max(goalLineX, goalX),
          h * 0.60,
        ),
        line,
      );
    }
  }

  void _paintVertical(
      Canvas canvas, Size size, double w, double h, Rect rect) {
    // Ponto do campo (fx 0..1 na largura, fy 0..1 de fundo a frente).
    Offset pt(double fx, double fy) {
      final ws = PitchLayout.widthScale(fy);
      return Offset(w * (0.5 + (fx - 0.5) * ws), h * fy);
    }

    Path poly(List<Offset> p) => Path()..addPolygon(p, true);

    // Listras alternadas, sutis.
    const stripes = 10;
    for (var i = 0; i < stripes; i++) {
      canvas.drawRect(
        Rect.fromLTWH(0, h * i / stripes, w, h / stripes + 0.5),
        Paint()
          ..color = i.isEven ? AppColors.pitchStripeA : AppColors.pitchStripeB,
      );
    }

    // Vinheta nas bordas (preto 25%).
    canvas.drawRect(
      rect,
      Paint()
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [
            Colors.transparent,
            AppColors.pitchEdge.withValues(alpha: 0.5),
          ],
        ).createShader(rect),
    );

    final line = Paint()
      ..color = AppColors.textWhite.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final soft = Paint()
      ..color = AppColors.textWhite.withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    const top = 0.03, bottom = 0.97, l = 0.03, r = 0.97;
    canvas.drawPath(
      poly([pt(l, top), pt(r, top), pt(r, bottom), pt(l, bottom)]),
      line,
    );
    canvas.drawLine(pt(l, 0.5), pt(r, 0.5), line);

    // Círculo central (decorativo, 25%): elipse achatada pela perspectiva.
    final c = pt(0.5, 0.5);
    canvas.drawOval(
      Rect.fromCenter(center: c, width: w * 0.30, height: h * 0.07),
      soft,
    );

    // Áreas e gols nas duas extremidades.
    for (final back in const [true, false]) {
      double y(double d) => back ? top + d : bottom - d;
      canvas.drawPath(
        poly([
          pt(0.25, y(0)),
          pt(0.75, y(0)),
          pt(0.75, y(0.1)),
          pt(0.25, y(0.1)),
        ]),
        line,
      );
      canvas.drawPath(
        poly([
          pt(0.38, y(0)),
          pt(0.62, y(0)),
          pt(0.62, y(0.04)),
          pt(0.38, y(0.04)),
        ]),
        line,
      );
      final g = back ? top : bottom;
      final dir = back ? -1.0 : 1.0;
      canvas.drawPath(
        poly([
          pt(0.42, g),
          pt(0.42, g + dir * 0.012),
          pt(0.58, g + dir * 0.012),
          pt(0.58, g),
        ]),
        line,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PitchPainter old) =>
      old.isHorizontal != isHorizontal;
}
