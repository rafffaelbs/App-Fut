import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../../utils/session_summary_formatter.dart';

/// Opções de compartilhamento da pelada exibidas no bottom sheet.
enum SessionShareOption {
  whatsappText,
  copyText,
  fullImage,
  storiesCard,
}

/// Bottom sheet temado com as três opções de compartilhamento da pelada:
/// 1. Texto para o WhatsApp (com atalho para copiar)
/// 2. Imagem completa (todos os jogadores, sem corte)
/// 3. Cartão para stories (formato vertical 9:16)
class SessionShareOptionsSheet extends StatelessWidget {
  final ValueChanged<SessionShareOption> onSelected;

  const SessionShareOptionsSheet({
    super.key,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: t.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Compartilhar resumo da pelada',
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            _ShareOptionTile(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Texto para o WhatsApp',
              subtitle: 'Placares, artilheiros, assistências, goleiros e notas',
              trailing: IconButton(
                tooltip: 'Copiar texto',
                icon: Icon(Icons.copy_rounded, color: t.textMuted, size: 20),
                onPressed: () {
                  Navigator.pop(context);
                  onSelected(SessionShareOption.copyText);
                },
              ),
              onTap: () {
                Navigator.pop(context);
                onSelected(SessionShareOption.whatsappText);
              },
            ),
            const SizedBox(height: 10),
            _ShareOptionTile(
              icon: Icons.table_rows_rounded,
              title: 'Imagem completa',
              subtitle: 'Todos os jogadores, sem corte pelo tamanho da tela',
              onTap: () {
                Navigator.pop(context);
                onSelected(SessionShareOption.fullImage);
              },
            ),
            const SizedBox(height: 10),
            _ShareOptionTile(
              icon: Icons.crop_portrait_rounded,
              title: 'Cartão para stories',
              subtitle: 'Vertical 9:16 com pódio, destaques e partidas',
              onTap: () {
                Navigator.pop(context);
                onSelected(SessionShareOption.storiesCard);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareOptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const _ShareOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    return Material(
      color: t.surfaceAlt,
      borderRadius: BorderRadius.circular(t.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(t.cardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(t.cardRadius),
            border: Border.all(color: t.border, width: t.borderWidth),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: t.accentSoft,
                  borderRadius: BorderRadius.circular(t.controlRadius),
                ),
                child: Icon(icon, color: t.accentText, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontFamily: t.bodyFontFamily,
                        color: t.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontFamily: t.bodyFontFamily,
                        color: t.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else
                Icon(Icons.chevron_right_rounded, color: t.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Imagem completa da pelada montada para compartilhamento via
/// `ScreenshotController.captureFromLongWidget`.
///
/// Exibe TODOS os jogadores (sem `ListView` nem corte pela altura da tela),
/// com jogos, vitórias, empates, derrotas, gols, assistências e nota.
class SessionFullRankingShareImage extends StatelessWidget {
  final String sessionName;
  final DateTime? sessionDate;
  final int matchCount;
  final List<Map<String, dynamic>> leaderboard;
  final List<Map<String, dynamic>> gkLeaderboard;
  final AppThemeTokens tokens;
  final double width;

  const SessionFullRankingShareImage({
    super.key,
    required this.sessionName,
    this.sessionDate,
    required this.matchCount,
    required this.leaderboard,
    this.gkLeaderboard = const [],
    required this.tokens,
    this.width = 480,
  });

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final title = sessionName.trim().isNotEmpty ? sessionName.trim() : 'Pelada';
    final dateText = sessionDate != null
        ? formatSessionDatePtBr(sessionDate!)
        : null;

    return Container(
      width: width,
      color: t.bg,
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.cardRadius),
              border: Border.all(color: t.border, width: t.borderWidth),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RANKING COMPLETO',
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.accentText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    ?dateText,
                    '$matchCount ${matchCount == 1 ? 'partida' : 'partidas'}',
                    '${leaderboard.length} ${leaderboard.length == 1 ? 'jogador' : 'jogadores'}',
                  ].join(' · '),
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textMuted,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Tabela completa de linha
          Container(
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.cardRadius),
              border: Border.all(color: t.border, width: t.borderWidth),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  color: t.surfaceAlt,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      _hdr('#', 24, t, align: TextAlign.left),
                      Expanded(
                        child: Text(
                          'Jogador',
                          style: TextStyle(
                            color: t.textMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      _hdr('J', 26, t),
                      _hdr('V', 26, t),
                      _hdr('E', 26, t),
                      _hdr('D', 26, t),
                      _hdr('G', 26, t),
                      _hdr('A', 26, t),
                      _hdr('Nota', 44, t),
                    ],
                  ),
                ),
                Divider(color: t.border, height: 1),
                for (var i = 0; i < leaderboard.length; i++)
                  _buildPlayerRow(i, leaderboard[i], t),
              ],
            ),
          ),

          if (gkLeaderboard.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: t.surface,
                borderRadius: BorderRadius.circular(t.cardRadius),
                border: Border.all(color: t.border, width: t.borderWidth),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    color: t.surfaceAlt,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        _hdr('#', 24, t, align: TextAlign.left),
                        Expanded(
                          child: Text(
                            'Goleiros',
                            style: TextStyle(
                              color: t.textMuted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        _hdr('J', 26, t),
                        _hdr('CS', 28, t),
                        _hdr('GS', 28, t),
                        _hdr('Nota', 44, t),
                      ],
                    ),
                  ),
                  Divider(color: t.border, height: 1),
                  for (var i = 0; i < gkLeaderboard.length; i++)
                    _buildGkRow(i, gkLeaderboard[i], t),
                ],
              ),
            ),
          ],

          const SizedBox(height: 12),
          Text(
            'App do Fut',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _hdr(
    String text,
    double width,
    AppThemeTokens t, {
    TextAlign align = TextAlign.center,
  }) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: align,
        style: TextStyle(
          color: t.textMuted,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _cell(
    String text,
    double width,
    Color color, {
    FontWeight weight = FontWeight.w600,
  }) {
    return SizedBox(
      width: width,
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: weight,
        ),
      ),
    );
  }

  Widget _buildPlayerRow(int index, Map<String, dynamic> p, AppThemeTokens t) {
    final name = (p['name'] ?? 'Jogador').toString();
    final games = (p['games'] as num?)?.toInt() ?? 0;
    final wins = (p['wins'] as num?)?.toInt() ?? 0;
    final draws = (p['draws'] as num?)?.toInt() ?? 0;
    final losses = (p['losses'] as num?)?.toInt() ?? 0;
    final goals = (p['goals'] as num?)?.toInt() ?? 0;
    final assists = (p['assists'] as num?)?.toInt() ?? 0;
    final nota = ((p['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: index.isOdd ? t.surfaceAlt.withValues(alpha: 0.45) : t.surface,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: index < 3 ? t.accentText : t.textMuted,
                fontSize: 12,
                fontWeight: index < 3 ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _cell('$games', 26, t.textMuted),
          _cell('$wins', 26, t.success),
          _cell('$draws', 26, t.warning),
          _cell('$losses', 26, t.error),
          _cell('$goals', 26, t.textPrimary, weight: FontWeight.w700),
          _cell('$assists', 26, t.info, weight: FontWeight.w700),
          SizedBox(
            width: 44,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(t.chipRadius),
              ),
              child: Text(
                nota,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: t.accentText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGkRow(int index, Map<String, dynamic> g, AppThemeTokens t) {
    final name = (g['name'] ?? 'Goleiro').toString();
    final games = (g['games'] as num?)?.toInt() ?? 0;
    final cs = (g['clean_sheets'] as num?)?.toInt() ?? 0;
    final conceded = (g['conceded'] as num?)?.toInt() ?? 0;
    final nota = ((g['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: index.isOdd ? t.surfaceAlt.withValues(alpha: 0.45) : t.surface,
      child: Row(
        children: [
          SizedBox(
            width: 24,
            child: Text(
              '${index + 1}',
              style: TextStyle(
                color: index < 3 ? t.accentText : t.textMuted,
                fontSize: 12,
                fontWeight: index < 3 ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.textPrimary,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _cell('$games', 26, t.textMuted),
          _cell('$cs', 28, t.info),
          _cell('$conceded', 28, t.error),
          SizedBox(
            width: 44,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(t.chipRadius),
              ),
              child: Text(
                nota,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: t.accentText,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cartão vertical 9:16 para Stories (pódio top 3, artilheiro,
/// líder de assistências e número de partidas).
class SessionStoriesShareCard extends StatelessWidget {
  final String sessionName;
  final DateTime? sessionDate;
  final int matchCount;
  final List<Map<String, dynamic>> leaderboard;
  final AppThemeTokens tokens;
  final double width;
  final double height;

  const SessionStoriesShareCard({
    super.key,
    required this.sessionName,
    this.sessionDate,
    required this.matchCount,
    required this.leaderboard,
    required this.tokens,
    this.width = 360,
    this.height = 640,
  });

  @override
  Widget build(BuildContext context) {
    final t = tokens;
    final title = sessionName.trim().isNotEmpty ? sessionName.trim() : 'Pelada';
    final dateText = sessionDate != null
        ? formatSessionDatePtBr(sessionDate!)
        : null;

    final top3 = leaderboard.take(3).toList();
    final scorers = topScorersFromLeaderboard(leaderboard, limit: 1);
    final assisters = topAssistersFromLeaderboard(leaderboard, limit: 1);
    final topScorer = scorers.isNotEmpty ? scorers.first : null;
    final topAssister = assisters.isNotEmpty ? assisters.first : null;

    final gold = t.isDark ? const Color(0xFFFFD700) : const Color(0xFFA16207);
    final silver = t.isDark ? const Color(0xFFC0C0C0) : const Color(0xFF475569);
    final bronze = t.isDark ? const Color(0xFFCD7F32) : const Color(0xFF9A3412);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t.bg,
        gradient: t.bgGradient,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: t.accentSoft,
                borderRadius: BorderRadius.circular(t.chipRadius),
                border: Border.all(color: t.accent.withValues(alpha: 0.4)),
              ),
              child: Text(
                'RESUMO DA PELADA',
                style: TextStyle(
                  fontFamily: t.bodyFontFamily,
                  color: t.accentText,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (dateText != null) ...[
            const SizedBox(height: 4),
            Text(
              dateText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.textMuted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const Spacer(),

          // Pódio Top 3
          Text(
            'PÓDIO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _podiumCol(
                  top3.length > 1 ? top3[1] : null,
                  2,
                  76,
                  silver,
                  t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _podiumCol(
                  top3.isNotEmpty ? top3[0] : null,
                  1,
                  106,
                  gold,
                  t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _podiumCol(
                  top3.length > 2 ? top3[2] : null,
                  3,
                  58,
                  bronze,
                  t,
                ),
              ),
            ],
          ),

          const Spacer(),

          // Destaques: Artilheiro, Líder de assistências, Partidas
          _highlightRow(
            icon: Icons.sports_soccer_rounded,
            label: 'Artilheiro',
            value: topScorer != null
                ? '${topScorer['name']} (${topScorer['goals']})'
                : '—',
            color: t.success,
            t: t,
          ),
          const SizedBox(height: 10),
          _highlightRow(
            icon: Icons.assistant_direction_rounded,
            label: 'Líder de assistências',
            value: topAssister != null
                ? '${topAssister['name']} (${topAssister['assists']})'
                : '—',
            color: t.info,
            t: t,
          ),
          const SizedBox(height: 10),
          _highlightRow(
            icon: Icons.scoreboard_outlined,
            label: 'Partidas',
            value: '$matchCount ${matchCount == 1 ? 'partida' : 'partidas'}',
            color: t.accentText,
            t: t,
          ),

          const SizedBox(height: 22),
          Text(
            'App do Fut',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _podiumCol(
    Map<String, dynamic>? player,
    int position,
    double barHeight,
    Color medal,
    AppThemeTokens t,
  ) {
    if (player == null) return const SizedBox.shrink();
    final name = (player['name'] ?? '').toString();
    final nota = ((player['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);
    final ga = ((player['goals'] as num?)?.toInt() ?? 0) +
        ((player['assists'] as num?)?.toInt() ?? 0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: t.bodyFontFamily,
            color: t.textPrimary,
            fontSize: position == 1 ? 14 : 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '$ga G+A · $nota',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: t.bodyFontFamily,
            color: t.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: barHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: medal.withValues(alpha: 0.18),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(t.controlRadius),
            ),
            border: Border(top: BorderSide(color: medal, width: 3)),
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            '$positionº',
            style: t.numberStyle(fontSize: 22, color: medal),
          ),
        ),
      ],
    );
  }

  Widget _highlightRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
    required AppThemeTokens t,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.cardRadius),
        border: Border.all(color: t.border, width: t.borderWidth),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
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
