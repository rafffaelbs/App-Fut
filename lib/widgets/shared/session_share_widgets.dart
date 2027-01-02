import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/session_summary_formatter.dart';
import 'player_image.dart';

String _brandDisplayName() {
  if (!AppServices.isInitialized) return 'App do Fut';
  final features = AppServices.instance.features;
  if (features.isReadOnly) return 'App do Fut';
  return features.hasAuth ? 'Peladex PRO' : 'Peladex';
}

/// Opções de compartilhamento da pelada exibidas no bottom sheet.
enum SessionShareOption {
  complete,
  whatsappText,
  copyText,
  fullImage,
  storiesCard,
}

/// Bottom sheet temado com as opções de compartilhamento da pelada:
/// 1. Completo (duas imagens + texto de resumo na legenda)
/// 2. Texto para o WhatsApp (com atalho para copiar)
/// 3. Imagem completa (todos os jogadores, sem corte, com legenda)
/// 4. Cartão para stories (formato vertical 9:16)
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
              icon: Icons.collections_rounded,
              title: 'Completo',
              subtitle: 'Ranking completo + cartão stories + texto na legenda',
              emphasized: true,
              onTap: () {
                Navigator.pop(context);
                onSelected(SessionShareOption.complete);
              },
            ),
            const SizedBox(height: 10),
            _ShareOptionTile(
              icon: Icons.chat_bubble_outline_rounded,
              title: 'Texto para o WhatsApp',
              subtitle: 'G+A, gols, assistências, notas e goleiros',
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
              subtitle: 'Todos os jogadores com o resumo na legenda',
              onTap: () {
                Navigator.pop(context);
                onSelected(SessionShareOption.fullImage);
              },
            ),
            const SizedBox(height: 10),
            _ShareOptionTile(
              icon: Icons.crop_portrait_rounded,
              title: 'Cartão para stories',
              subtitle: 'Vertical 9:16 com pódio, fotos, destaques e gols',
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
  final bool emphasized;
  final VoidCallback onTap;

  const _ShareOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.emphasized = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = context.appTokens;
    return Material(
      color: emphasized ? t.accentSoft : t.surfaceAlt,
      borderRadius: BorderRadius.circular(t.cardRadius),
      child: InkWell(
        borderRadius: BorderRadius.circular(t.cardRadius),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(t.cardRadius),
            border: Border.all(
              color: emphasized ? t.accent.withValues(alpha: 0.55) : t.border,
              width: t.borderWidth,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: emphasized ? t.accent : t.accentSoft,
                  borderRadius: BorderRadius.circular(t.controlRadius),
                ),
                child: Icon(
                  icon,
                  color: emphasized ? t.onAccent : t.accentText,
                  size: 22,
                ),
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
            _brandDisplayName(),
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

/// Cartão vertical 9:16 para Stories (pódio top 3 com fotos, KPIs de partidas
/// e gols, artilheiro e líder de assistências com fotos).
class SessionStoriesShareCard extends StatelessWidget {
  final String sessionName;
  final DateTime? sessionDate;
  final int matchCount;
  final int? totalGoals;
  final List<Map<String, dynamic>> leaderboard;
  final AppThemeTokens tokens;
  final double width;
  final double height;

  const SessionStoriesShareCard({
    super.key,
    required this.sessionName,
    this.sessionDate,
    required this.matchCount,
    this.totalGoals,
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
    final resolvedTotalGoals = totalGoals ??
        leaderboard.fold<int>(
          0,
          (sum, p) => sum + ((p['goals'] as num?)?.toInt() ?? 0),
        );

    final top3 = leaderboard.take(3).toList();
    final scorers = topScorersFromLeaderboard(leaderboard, limit: 1);
    final assisters = topAssistersFromLeaderboard(leaderboard, limit: 1);
    final topScorer = scorers.isNotEmpty ? scorers.first : null;
    final topAssister = assisters.isNotEmpty ? assisters.first : null;

    final gold = t.isDark ? const Color(0xFFF5C84B) : const Color(0xFFA16207);
    final silver = t.isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    final bronze = t.isDark ? const Color(0xFFE09F67) : const Color(0xFF9A3412);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: t.bg,
        gradient: t.bgGradient,
      ),
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Cabeçalho editorial limpo (sem kicker/eyebrow acima do título)
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textPrimary,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.15,
            ),
          ),
          if (dateText != null) ...[
            const SizedBox(height: 6),
            Text(
              dateText,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.4,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Divider(color: t.border.withValues(alpha: 0.7), height: 1),

          const Spacer(flex: 2),

          // Pódio Top 3 com fotos dos jogadores
          Text(
            'PÓDIO',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.6,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _podiumCol(
                  top3.length > 1 ? top3[1] : null,
                  2,
                  72,
                  48,
                  silver,
                  t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _podiumCol(
                  top3.isNotEmpty ? top3[0] : null,
                  1,
                  96,
                  60,
                  gold,
                  t,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _podiumCol(
                  top3.length > 2 ? top3[2] : null,
                  3,
                  56,
                  44,
                  bronze,
                  t,
                ),
              ),
            ],
          ),

          const Spacer(flex: 2),

          // KPIs lado a lado: partidas e total de gols
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: t.surface,
              borderRadius: BorderRadius.circular(t.cardRadius),
              border: Border.all(color: t.border, width: t.borderWidth),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: t.isDark ? 0.22 : 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: _kpiStat(
                    value: '$matchCount',
                    label: matchCount == 1 ? 'PARTIDA' : 'PARTIDAS',
                    color: t.accentText,
                    t: t,
                  ),
                ),
                Container(
                  width: 1,
                  height: 32,
                  color: t.border,
                ),
                Expanded(
                  child: _kpiStat(
                    value: '$resolvedTotalGoals',
                    label: resolvedTotalGoals == 1 ? 'GOL' : 'GOLS',
                    color: t.textPrimary,
                    t: t,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Destaques com foto do jogador
          _highlightRow(
            player: topScorer,
            fallbackIcon: Icons.sports_soccer_rounded,
            label: 'Artilheiro',
            name: topScorer != null
                ? (topScorer['name'] ?? 'Jogador').toString()
                : '—',
            statValue: topScorer != null ? '${topScorer['goals']}' : null,
            statUnit: topScorer != null
                ? (((topScorer['goals'] as num?)?.toInt() ?? 0) == 1
                    ? 'gol'
                    : 'gols')
                : null,
            color: t.success,
            t: t,
          ),
          const SizedBox(height: 8),
          _highlightRow(
            player: topAssister,
            fallbackIcon: Icons.assistant_direction_rounded,
            label: 'Líder de assistências',
            name: topAssister != null
                ? (topAssister['name'] ?? 'Jogador').toString()
                : '—',
            statValue: topAssister != null ? '${topAssister['assists']}' : null,
            statUnit: topAssister != null
                ? (((topAssister['assists'] as num?)?.toInt() ?? 0) == 1
                    ? 'assist.'
                    : 'assists.')
                : null,
            color: t.info,
            t: t,
          ),

          const Spacer(flex: 1),

          const SizedBox(height: 10),
          Divider(color: t.border.withValues(alpha: 0.55), height: 1),
          const SizedBox(height: 10),
          Text(
            _brandDisplayName().toUpperCase(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: t.bodyFontFamily,
              color: t.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.8,
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpiStat({
    required String value,
    required String label,
    required Color color,
    required AppThemeTokens t,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: t.numberStyle(fontSize: 22, color: color).copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
            height: 1.05,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: TextStyle(
            fontFamily: t.bodyFontFamily,
            color: t.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
      ],
    );
  }

  Widget _playerAvatar({
    required String? icon,
    required double size,
    required Color borderColor,
    required double borderWidth,
    required AppThemeTokens t,
    IconData fallbackIcon = Icons.person_rounded,
    bool elevated = false,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: t.surfaceAlt,
        border: Border.all(color: borderColor, width: borderWidth),
        boxShadow: elevated
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: t.isDark ? 0.35 : 0.14),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: ClipOval(
        child: PlayerImage(
          icon: icon,
          width: size,
          height: size,
          fit: BoxFit.cover,
          fallback: Center(
            child: Icon(
              fallbackIcon,
              size: size * 0.52,
              color: t.textMuted,
            ),
          ),
        ),
      ),
    );
  }

  Widget _podiumCol(
    Map<String, dynamic>? player,
    int position,
    double barHeight,
    double avatarSize,
    Color medal,
    AppThemeTokens t,
  ) {
    if (player == null) return const SizedBox.shrink();
    final name = (player['name'] ?? '').toString();
    final icon = player['icon']?.toString();
    final nota = ((player['nota'] as num?)?.toDouble() ?? 0).toStringAsFixed(1);
    final ga = ((player['goals'] as num?)?.toInt() ?? 0) +
        ((player['assists'] as num?)?.toInt() ?? 0);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _playerAvatar(
          icon: icon,
          size: avatarSize,
          borderColor: medal,
          borderWidth: position == 1 ? 2.5 : 2,
          t: t,
          elevated: position == 1,
        ),
        const SizedBox(height: 6),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: t.bodyFontFamily,
            color: t.textPrimary,
            fontSize: position == 1 ? 13 : 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$ga G+A · $nota',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: t.bodyFontFamily,
            color: t.textMuted,
            fontSize: 10,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 7),
        Container(
          height: barHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                medal.withValues(alpha: t.isDark ? 0.26 : 0.20),
                medal.withValues(alpha: t.isDark ? 0.08 : 0.05),
              ],
            ),
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(t.controlRadius),
            ),
            border: Border.all(
              color: medal.withValues(alpha: 0.45),
              width: 1,
            ),
          ),
          alignment: Alignment.topCenter,
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            '$positionº',
            style: t.numberStyle(fontSize: 21, color: medal).copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }

  Widget _highlightRow({
    required Map<String, dynamic>? player,
    required IconData fallbackIcon,
    required String label,
    required String name,
    required String? statValue,
    required String? statUnit,
    required Color color,
    required AppThemeTokens t,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(t.cardRadius),
        border: Border.all(color: t.border, width: t.borderWidth),
      ),
      child: Row(
        children: [
          _playerAvatar(
            icon: player?['icon']?.toString(),
            size: 38,
            borderColor: color.withValues(alpha: 0.7),
            borderWidth: 1.5,
            t: t,
            fallbackIcon: fallbackIcon,
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textMuted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  name,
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
          if (statValue != null && statUnit != null) ...[
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  statValue,
                  style: t.numberStyle(fontSize: 18, color: color).copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.0,
                  ),
                ),
                Text(
                  statUnit,
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textMuted,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
