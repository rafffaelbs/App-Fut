import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_theme_tokens.dart';
import '../../utils/overall_calculator.dart';
import '../../utils/bench_time_calculator.dart';
import '../player/fifa_card.dart';
import '../shared/player_avatar_frame.dart';
import '../shared/player_name_text.dart';

/// Card horizontal do "banco de reservas" (aba Próximos): posição na fila em
/// destaque, carta em densidade M, nome, tempo no banco e alça de arraste.
/// Quem é o próximo (#1) ganha moldura `accent`.
class WaitingPlayerCard extends StatelessWidget {
  /// Limite acima do qual o tempo no banco é ocultado (T1-17), evitando
  /// exibições como "No banco há 257h16" em peladas retomadas em outro dia.
  static const Duration maxDisplayBenchDuration = Duration(hours: 12);

  /// Formata o texto de espera no banco respeitando o teto de 12h (T1-17),
  /// delegando ao [BenchTimeCalculator] durante a pelada normal.
  static String formatBenchText(
    WaitingBenchStats stats, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final duration = stats.durationOnBench(current);
    if (duration != null && duration > maxDisplayBenchDuration) {
      final games = stats.completedMatchesSinceLastPlayed;
      final gamesText = games == 1 ? '1 jogo' : '$games jogos';
      if (!stats.hasPlayed) {
        return games == 0 ? 'Ainda não jogou' : 'Ainda não jogou · $gamesText';
      }
      return games == 0 ? 'Aguardando' : gamesText;
    }
    return BenchTimeCalculator.formatDisplay(stats, now: current);
  }

  final Map<String, dynamic> player;

  /// Posição na fila, a partir de 1.
  final int position;

  /// Índice na lista reordenável (alça de arraste).
  final int dragIndex;

  /// Estatísticas de tempo e jogos no banco derivadas do histórico.
  final WaitingBenchStats? benchStats;

  /// Legado: data desde quando está esperando (usado se [benchStats] for nulo).
  final DateTime? waitingSince;

  /// Cor do grupo quando já forma um time completo; null = sobra.
  final Color? batchColor;
  final bool isFirstInBatch;
  final bool isLastInBatch;
  final PlayerFrameInfo? frame;
  final VoidCallback onTap;

  /// Preenchido quando o jogador está no gol agora: o card fica esmaecido e
  /// mostra este texto no lugar do tempo de banco.
  final String? goalkeeperNote;

  /// Selo opcional exibido abaixo do nome (ex.: "CORINGA", "DESCANSANDO").
  final String? badgeText;
  final Color? badgeColor;

  const WaitingPlayerCard({
    super.key,
    required this.player,
    required this.position,
    required this.dragIndex,
    this.benchStats,
    this.waitingSince,
    required this.frame,
    required this.onTap,
    this.batchColor,
    this.isFirstInBatch = true,
    this.isLastInBatch = true,
    this.goalkeeperNote,
    this.badgeText,
    this.badgeColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final bool isNext = position == 1;
    final Color borderColor = isNext
        ? tokens.accent
        : (batchColor?.withValues(alpha: 0.6) ?? tokens.border);
    final community = player['community'] is CommunityAttributes
        ? player['community'] as CommunityAttributes
        : CommunityAttributes.fromMap(player);

    final double topRadius = isFirstInBatch ? tokens.cardRadius : (tokens.cardRadius > 4 ? 4 : 0);
    final double bottomRadius = isLastInBatch ? tokens.cardRadius : (tokens.cardRadius > 4 ? 4 : 0);

    final card = Container(
      margin: EdgeInsets.only(bottom: isLastInBatch ? 12 : 2),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(topRadius),
          bottom: Radius.circular(bottomRadius),
        ),
        border: Border.all(
          color: borderColor,
          width: isNext ? 2 : tokens.borderWidth,
        ),
        boxShadow: isLastInBatch ? tokens.cardShadow : const [],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
            child: Row(
              children: [
                SizedBox(
                  width: 40,
                  child: Text(
                    '#$position',
                    style: tokens.numberStyle(
                      fontSize: isNext ? 22 : 18,
                      color: isNext ? tokens.accentText : tokens.textMuted,
                    ),
                  ),
                ),
                SizedBox(
                  width: 60,
                  height: 84,
                  child: FittedBox(
                    fit: BoxFit.contain,
                    child: FifaCard(
                      name: player['name']?.toString() ?? '',
                      iconPath: player['icon']?.toString(),
                      overall: playerOverallOf(player).round(),
                      attributes: community,
                      frame: frame,
                      density: CardDensity.medium,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PlayerNameText(
                        name: player['name'].toString(),
                        nameEffect: player['name_effect']?.toString(),
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (badgeText != null) ...[
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? tokens.warning)
                                .withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(tokens.chipRadius),
                            border: Border.all(
                              color: badgeColor ?? tokens.warning,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            badgeText!,
                            style: TextStyle(
                              color: badgeColor ?? tokens.warning,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 4),
                      if (goalkeeperNote != null)
                        Text(
                          goalkeeperNote!,
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 12,
                            fontStyle: FontStyle.italic,
                          ),
                        )
                      else
                        _WaitingClock(
                          stats: benchStats ??
                              WaitingBenchStats(
                                hasPlayed: true,
                                waitingSince: waitingSince,
                                completedMatchesSinceLastPlayed: 0,
                              ),
                        ),
                    ],
                  ),
                ),
                ReorderableDragStartListener(
                  index: dragIndex,
                  child: GestureDetector(
                    onLongPressStart: (_) => HapticFeedback.selectionClick(),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(Icons.drag_handle, color: tokens.textMuted),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    return goalkeeperNote == null ? card : Opacity(opacity: 0.6, child: card);
  }
}

/// Exibe tempo e jogos no banco, atualizado periodicamente sem reconstruir a lista.
class _WaitingClock extends StatefulWidget {
  final WaitingBenchStats stats;
  const _WaitingClock({required this.stats});

  @override
  State<_WaitingClock> createState() => _WaitingClockState();
}

class _WaitingClockState extends State<_WaitingClock> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Text(
      WaitingPlayerCard.formatBenchText(widget.stats, now: DateTime.now()),
      style: TextStyle(color: tokens.textMuted, fontSize: 12),
    );
  }
}
