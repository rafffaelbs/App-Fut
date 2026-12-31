import 'package:flutter/material.dart';
import '../../services/troca_store.dart';
import '../../theme/app_theme_tokens.dart';
import '../../services/team_style_manager.dart';
import '../shared/team_kit_icon.dart';

/// Timeline da partida em "peek": uma faixa de 56dp com o último evento
/// embaixo do campo; arrastar para cima (ou tocar) abre a lista completa.
/// Toque num evento chama [onEventTap] (destaca o jogador no campo).
///
/// Deve ficar num `Stack` com altura limitada (ocupa a parte de baixo).
class MatchEventsPanel extends StatelessWidget {
  static const double peekHeight = 56;

  final List<Map<String, dynamic>> events;
  final List<TrocaRecord> substitutions;
  final ValueChanged<Map<String, dynamic>>? onEventTap;

  const MatchEventsPanel({
    super.key,
    required this.events,
    this.substitutions = const [],
    this.onEventTap,
  });

  List<_TimelineItem> _buildTimeline() {
    int parseTimeSeconds(String? raw) {
      if (raw == null || raw.isEmpty) return 1 << 30;
      final m = RegExp(r'^(\d+):(\d{1,2})').firstMatch(raw);
      if (m == null) return 1 << 30;
      return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
    }

    final items = <_TimelineItem>[];
    int order = 0;
    for (final ev in events) {
      items.add(_TimelineItem.event(
        event: ev,
        sortSeconds: parseTimeSeconds(ev['time']?.toString()),
        order: order++,
      ));
    }
    for (final sub in substitutions) {
      items.add(_TimelineItem.substitution(
        sub: sub,
        sortSeconds: sub.sortSeconds,
        order: order++,
      ));
    }
    items.sort((a, b) {
      final c = a.sortSeconds.compareTo(b.sortSeconds);
      return c != 0 ? c : a.order.compareTo(b.order);
    });
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final timeline = _buildTimeline();
    return LayoutBuilder(
      builder: (context, c) {
        final minSize = (peekHeight / c.maxHeight).clamp(0.05, 0.9);
        return DraggableScrollableSheet(
          initialChildSize: minSize,
          minChildSize: minSize,
          maxChildSize: 0.7,
          snap: true,
          snapSizes: const [0.7],
          builder: (context, controller) => Container(
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
              border: Border(top: BorderSide(color: tokens.border, width: tokens.borderWidth)),
            ),
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              children: [
                SizedBox(
                  height: peekHeight,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 6),
                        decoration: BoxDecoration(
                          color: tokens.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      if (timeline.isEmpty)
                        Text(
                          'Nenhum evento ainda',
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 12,
                          ),
                        )
                      else
                        _buildRow(timeline.last, compact: true),
                    ],
                  ),
                ),
                if (timeline.length > 1)
                  for (final item in timeline.reversed.skip(1))
                    _buildRow(item),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRow(_TimelineItem item, {bool compact = false}) {
    if (item.sub != null) {
      return _SubstitutionRow(sub: item.sub!, compact: compact);
    }
    return _EventRow(
      event: item.event!,
      compact: compact,
      onTap: onEventTap,
    );
  }
}

class _TimelineItem {
  final Map<String, dynamic>? event;
  final TrocaRecord? sub;
  final int sortSeconds;
  final int order;

  const _TimelineItem.event({
    required this.event,
    required this.sortSeconds,
    required this.order,
  }) : sub = null;

  const _TimelineItem.substitution({
    required this.sub,
    required this.sortSeconds,
    required this.order,
  }) : event = null;
}

class _SubstitutionRow extends StatelessWidget {
  final TrocaRecord sub;
  final bool compact;

  const _SubstitutionRow({required this.sub, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final teamStyle = TeamStyleManager.instance.styleOf(sub.team);
    final isDarkTeam = teamStyle.color.computeLuminance() < 0.12;
    final isLightTeam = teamStyle.color.computeLuminance() > 0.8;
    final badgeTextColor = isDarkTeam
        ? (tokens.isDark ? Colors.white : tokens.textPrimary)
        : (isLightTeam && !tokens.isDark ? tokens.textPrimary : teamStyle.color);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(Icons.swap_horiz, color: tokens.accentText, size: 18),
          const SizedBox(width: 8),
          SizedBox(
            width: 42,
            child: Text(
              sub.minute,
              style: tokens.numberStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${sub.outName} → ${sub.inName}',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  sub.isGoalkeeper ? 'Troca de goleiro' : 'Substituição',
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: teamStyle.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(tokens.chipRadius),
              border: isLightTeam
                  ? Border.all(color: tokens.whiteTeamBorder, width: 1)
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TeamKitIcon(style: teamStyle, size: 13),
                const SizedBox(width: 4),
                Text(
                  teamStyle.abbr,
                  style: TextStyle(
                    color: badgeTextColor,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EventRow extends StatelessWidget {
  final Map<String, dynamic> event;
  final bool compact;
  final ValueChanged<Map<String, dynamic>>? onTap;
  const _EventRow({required this.event, this.compact = false, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final type = event['type']?.toString() ?? '';
    final teamStyle = TeamStyleManager.instance.styleOf(event['team']?.toString());
    final icon = _iconFor(type);
    final color = _colorFor(type, tokens);
    final assist = event['assist']?.toString();
    final subtitle = type == 'goal'
        ? (assist != null && assist.isNotEmpty ? 'Assistência: $assist' : 'Gol')
        : type == 'own_goal'
        ? 'Gol contra'
        : type == 'yellow_card'
        ? 'Cartão amarelo'
        : type == 'red_card'
        ? 'Cartão vermelho'
        : type;

    final isDarkTeam = teamStyle.color.computeLuminance() < 0.12;
    final isLightTeam = teamStyle.color.computeLuminance() > 0.8;
    final badgeTextColor = isDarkTeam
        ? (tokens.isDark ? Colors.white : tokens.textPrimary)
        : (isLightTeam && !tokens.isDark ? tokens.textPrimary : teamStyle.color);

    return InkWell(
      onTap: onTap == null ? null : () => onTap!(event),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            SizedBox(
              width: 42,
              child: Text(
                event['time']?.toString() ?? '',
                style: tokens.numberStyle(
                  color: tokens.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event['player']?.toString() ?? '',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: teamStyle.color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(tokens.chipRadius),
                border: isLightTeam
                    ? Border.all(color: tokens.whiteTeamBorder, width: 1)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TeamKitIcon(style: teamStyle, size: 13),
                  const SizedBox(width: 4),
                  Text(
                    teamStyle.abbr,
                    style: TextStyle(
                      color: badgeTextColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _iconFor(String type) {
    switch (type) {
      case 'goal':
        return Icons.sports_soccer;
      case 'own_goal':
        return Icons.error_outline;
      case 'yellow_card':
      case 'red_card':
        return Icons.style;
      default:
        return Icons.circle;
    }
  }

  Color _colorFor(String type, AppThemeTokens tokens) {
    switch (type) {
      case 'goal':
        return tokens.success;
      case 'own_goal':
        return const Color(0xFFDC2626);
      case 'yellow_card':
        return const Color(0xFFEAB308);
      case 'red_card':
        return tokens.error;
      default:
        return tokens.textMuted;
    }
  }
}
