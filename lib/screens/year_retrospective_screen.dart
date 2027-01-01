import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';

import '../app/app_services.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/session_model.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/share_helper.dart';
import '../utils/year_retrospective_builder.dart';
import '../widgets/shared/app_state_views.dart';

enum RetrospectiveScope { group, player }

class YearRetrospectiveScreen extends StatefulWidget {
  final String groupId;
  final String? initialPlayerId;
  final String? initialPlayerName;
  final int? initialYear;
  final List<MatchModel>? initialMatches;
  final List<PlayerModel>? initialPlayers;
  final List<SessionModel>? initialSessions;

  const YearRetrospectiveScreen({
    super.key,
    required this.groupId,
    this.initialPlayerId,
    this.initialPlayerName,
    this.initialYear,
    this.initialMatches,
    this.initialPlayers,
    this.initialSessions,
  });

  @override
  State<YearRetrospectiveScreen> createState() =>
      _YearRetrospectiveScreenState();
}

class _YearRetrospectiveScreenState extends State<YearRetrospectiveScreen> {
  final PageController _pageController = PageController();
  final ScreenshotController _screenshotController = ScreenshotController();

  bool _isLoading = true;
  bool _isSharing = false;
  int _currentPage = 0;

  List<MatchModel> _matches = const [];
  List<PlayerModel> _players = const [];
  List<SessionModel> _sessions = const [];
  List<int> _availableYears = const [];

  late int _selectedYear;
  late RetrospectiveScope _scope;
  String? _selectedPlayerId;
  YearRetrospective? _retrospective;

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear ?? DateTime.now().year;
    _scope = widget.initialPlayerId != null
        ? RetrospectiveScope.player
        : RetrospectiveScope.group;
    _selectedPlayerId = widget.initialPlayerId;
    _initData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    if (widget.initialMatches != null && widget.initialPlayers != null) {
      _matches = widget.initialMatches!;
      _players = widget.initialPlayers!;
      _sessions = widget.initialSessions ?? const [];
      _rebuildRetrospective(useInitialYear: widget.initialYear != null);
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    try {
      final services = AppServices.instance;
      final results = await Future.wait([
        services.matches.getMatchesByGroup(widget.groupId),
        services.players.getPlayersByGroup(widget.groupId),
        services.sessions.getSessionsByGroup(widget.groupId),
      ]);
      _matches = results[0] as List<MatchModel>;
      _players = results[1] as List<PlayerModel>;
      _sessions = results[2] as List<SessionModel>;
    } catch (_) {
      try {
        final services = AppServices.instance;
        _matches =
            await services.matches.getCachedMatchesByGroup(widget.groupId) ??
                const [];
        _players =
            await services.players.getCachedPlayersByGroup(widget.groupId) ??
                const [];
        _sessions =
            await services.sessions.getCachedSessionsByGroup(widget.groupId) ??
                const [];
      } catch (_) {
        // Mantém listas vazias caso não haja cache.
      }
    }

    if (!mounted) return;
    _rebuildRetrospective(useInitialYear: widget.initialYear != null);
    setState(() => _isLoading = false);
  }

  void _rebuildRetrospective({bool useInitialYear = false}) {
    _availableYears = extractAvailableYears(_matches, sessions: _sessions);
    if (_availableYears.isNotEmpty) {
      if (useInitialYear &&
          widget.initialYear != null &&
          _availableYears.contains(widget.initialYear)) {
        _selectedYear = widget.initialYear!;
      } else if (!_availableYears.contains(_selectedYear)) {
        _selectedYear = _availableYears.first;
      }
    }

    _retrospective = buildYearRetrospective(
      matches: _matches,
      players: _players,
      sessions: _sessions,
      year: _selectedYear,
    );

    if (_selectedPlayerId == null && _retrospective!.players.isNotEmpty) {
      _selectedPlayerId = _retrospective!.players.first.playerId;
    } else if (_selectedPlayerId != null &&
        _retrospective!.playerById(_selectedPlayerId!) == null &&
        _players.isNotEmpty &&
        !_players.any((p) => p.id == _selectedPlayerId)) {
      _selectedPlayerId = _retrospective!.players.isNotEmpty
          ? _retrospective!.players.first.playerId
          : null;
    }

    _currentPage = 0;
    if (_pageController.hasClients) {
      _pageController.jumpToPage(0);
    }
  }

  void _onSelectYear(int year) {
    if (year == _selectedYear) return;
    setState(() {
      _selectedYear = year;
      _rebuildRetrospective();
    });
  }

  void _onSelectScope(RetrospectiveScope scope) {
    if (scope == _scope) return;
    setState(() {
      _scope = scope;
      _currentPage = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    });
  }

  Future<void> _shareCurrentSlide() async {
    if (_isSharing) return;
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Compartilhar imagem está disponível no app para celular.',
          ),
        ),
      );
      return;
    }

    setState(() => _isSharing = true);
    try {
      final bytes = await _screenshotController.capture(pixelRatio: 2.5);
      if (bytes == null) {
        throw Exception('Não foi possível gerar a imagem do card.');
      }
      await shareRankingImage(bytes);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível compartilhar: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  PlayerYearRetrospective? _activePlayerRetro() {
    final retro = _retrospective;
    if (retro == null) return null;
    if (_selectedPlayerId != null) {
      final found = retro.playerById(_selectedPlayerId!);
      if (found != null) return found;
      final pName = _players
              .where((p) => p.id == _selectedPlayerId)
              .map((p) => p.name)
              .firstOrNull ??
          widget.initialPlayerName ??
          'Jogador';
      return PlayerYearRetrospective(
        year: _selectedYear,
        playerId: _selectedPlayerId!,
        playerName: pName,
        matches: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        goals: 0,
        assists: 0,
      );
    }
    return retro.players.isNotEmpty ? retro.players.first : null;
  }

  List<_StorySlideData> _buildSlides(AppThemeTokens tokens) {
    final retro = _retrospective;
    if (retro == null) return const [];

    if (_scope == RetrospectiveScope.group) {
      final g = retro.group;
      if (g.isEmpty) {
        return [
          _StorySlideData(
            tag: 'RETROSPECTIVA $_selectedYear',
            title: 'Sem partidas em $_selectedYear',
            subtitle: 'Escolha outro ano para ver os destaques do grupo.',
            metrics: const [],
            accentColor: tokens.accent,
            icon: Icons.calendar_today_outlined,
          ),
        ];
      }

      return [
        _StorySlideData(
          tag: 'RETROSPECTIVA DO GRUPO',
          title: 'Temporada ${g.year}',
          subtitle:
              '${g.totalSessions} pelada${g.totalSessions == 1 ? '' : 's'} e ${g.totalMatches} partida${g.totalMatches == 1 ? '' : 's'} disputadas.',
          heroValue: '${g.totalGoals}',
          heroLabel: 'GOLS MARCADOS NO ANO',
          metrics: [
            _MetricChip('Partidas', '${g.totalMatches}'),
            _MetricChip('Peladas', '${g.totalSessions}'),
            _MetricChip(
              'Média/jogo',
              g.avgGoalsPerMatch.toStringAsFixed(1),
            ),
          ],
          accentColor: tokens.accent,
          icon: Icons.auto_awesome,
        ),
        _StorySlideData(
          tag: 'ATAQUE E CRIAÇÃO',
          title: 'Os Donos do Ano',
          subtitle: 'Quem mais balançou as redes e serviu os companheiros.',
          metrics: [
            if (g.topScorer != null)
              _MetricChip(
                'Artilheiro',
                '${g.topScorer!.playerName} (${g.topScorer!.value} gols)',
              ),
            if (g.topAssist != null)
              _MetricChip(
                'Garçom',
                '${g.topAssist!.playerName} (${g.topAssist!.value} assist.)',
              ),
            if (g.longestWinStreak != null)
              _MetricChip(
                'Maior sequência',
                '${g.longestWinStreak!.playerName} (${g.longestWinStreak!.streak}V)',
              ),
          ],
          accentColor: tokens.warning,
          icon: Icons.sports_soccer,
        ),
        _StorySlideData(
          tag: 'CONEXÕES EM QUADRA',
          title: 'Dupla & Rivalidade',
          subtitle: 'As parcerias vencedoras e os duelos mais quentes.',
          metrics: [
            if (g.bestDuo != null)
              _MetricChip(
                'Melhor dupla',
                '${g.bestDuo!.playerAName} & ${g.bestDuo!.playerBName}\n${g.bestDuo!.wins} vitórias em ${g.bestDuo!.games} jogos',
              ),
            if (g.biggestRivalry != null)
              _MetricChip(
                'Maior rivalidade',
                '${g.biggestRivalry!.playerAName} x ${g.biggestRivalry!.playerBName}\n${g.biggestRivalry!.games} confrontos',
              ),
          ],
          accentColor: tokens.success,
          icon: Icons.handshake_outlined,
        ),
        _StorySlideData(
          tag: 'MOMENTOS MARCANTES',
          title: 'Melhor Pelada',
          subtitle: g.bestSession != null
              ? '${g.bestSession!.title} (${DateFormat('dd/MM/yyyy').format(g.bestSession!.date)})'
              : 'Sem destaque de pelada registrado.',
          heroValue: g.bestSession != null ? '${g.bestSession!.goals}' : '-',
          heroLabel: 'GOLS NESSA PELADA',
          metrics: [
            if (g.bestSession != null)
              _MetricChip('Partidas na pelada', '${g.bestSession!.matches}'),
            if (g.biggestWin != null)
              _MetricChip(
                'Maior goleada',
                '${g.biggestWin!.scoreRed} x ${g.biggestWin!.scoreWhite} (${DateFormat('dd/MM').format(g.biggestWin!.date)})',
              ),
          ],
          accentColor: tokens.accent,
          icon: Icons.emoji_events_outlined,
        ),
        _StorySlideData(
          tag: 'MARCAS DE ${g.year}',
          title: 'Conquistas do Grupo',
          subtitle: 'Destaques históricos registrados ao longo do ano.',
          bulletItems: g.milestones.isNotEmpty
              ? g.milestones
              : ['Nenhuma marca especial registrada ainda em ${g.year}.'],
          accentColor: tokens.warning,
          icon: Icons.military_tech_outlined,
        ),
      ];
    }

    // Visão do jogador
    final p = _activePlayerRetro();
    if (p == null || p.isEmpty) {
      final name = p?.playerName ?? widget.initialPlayerName ?? 'Jogador';
      return [
        _StorySlideData(
          tag: 'RETROSPECTIVA $_selectedYear',
          title: name,
          subtitle: 'Sem partidas registradas para este jogador em $_selectedYear.',
          metrics: const [],
          accentColor: tokens.accent,
          icon: Icons.person_outline,
        ),
      ];
    }

    return [
      _StorySlideData(
        tag: 'SEU ANO EM ${p.year}',
        title: p.playerName,
        subtitle:
            '${p.matches} jogo${p.matches == 1 ? '' : 's'} e ${p.wins} vitória${p.wins == 1 ? '' : 's'} (${p.winRate.toStringAsFixed(0)}%)',
        heroValue: '${p.ga}',
        heroLabel: 'GOLS + ASSISTÊNCIAS',
        metrics: [
          _MetricChip('Gols', '${p.goals}'),
          _MetricChip('Assistências', '${p.assists}'),
          _MetricChip('V / E / D', '${p.wins}/${p.draws}/${p.losses}'),
        ],
        accentColor: tokens.accent,
        icon: Icons.person,
      ),
      _StorySlideData(
        tag: 'PARCEIRO & RIVAL',
        title: 'Em Quadra em ${p.year}',
        subtitle: 'Com quem você mais venceu e quem mais te desafiou.',
        metrics: [
          if (p.bestDuo != null)
            _MetricChip(
              'Melhor dupla',
              '${p.bestDuo!.playerBName}\n${p.bestDuo!.wins} vitórias em ${p.bestDuo!.games} jogos juntos',
            ),
          if (p.biggestRival != null)
            _MetricChip(
              'Maior rival',
              '${p.biggestRival!.playerBName}\n${p.biggestRival!.losses} derrotas em ${p.biggestRival!.games} duelos',
            ),
        ],
        accentColor: tokens.success,
        icon: Icons.groups_outlined,
      ),
      _StorySlideData(
        tag: 'MELHOR PELADA',
        title: p.bestSession?.title ?? 'Sem destaque',
        subtitle: p.bestSession != null
            ? DateFormat('dd/MM/yyyy').format(p.bestSession!.date)
            : 'Nenhuma pelada encontrada em ${p.year}.',
        heroValue: p.bestSession != null ? '${p.bestSession!.playerGA}' : '-',
        heroLabel: 'G+A NESSA PELADA',
        metrics: [
          if (p.bestSession != null) ...[
            _MetricChip('Gols', '${p.bestSession!.playerGoals}'),
            _MetricChip('Assistências', '${p.bestSession!.playerAssists}'),
            _MetricChip('Vitórias', '${p.bestSession!.wins}'),
          ],
        ],
        accentColor: tokens.warning,
        icon: Icons.local_fire_department_outlined,
      ),
      _StorySlideData(
        tag: 'MARCAS DE ${p.year}',
        title: 'Suas Conquistas',
        subtitle: 'Resumo das marcas alcançadas por ${p.playerName}.',
        bulletItems: p.milestones.isNotEmpty
            ? p.milestones
            : ['${p.matches} jogos disputados em ${p.year}.'],
        accentColor: tokens.accent,
        icon: Icons.workspace_premium_outlined,
      ),
    ];
  }

  void _goToPage(int index, int count) {
    final target = index.clamp(0, count - 1);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final slides = _buildSlides(tokens);
    final safePage =
        slides.isEmpty ? 0 : _currentPage.clamp(0, slides.length - 1);

    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg,
        foregroundColor: tokens.headerText,
        title: Text(
          'Retrospectiva $_selectedYear',
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          if (!kIsWeb && !_isLoading && slides.isNotEmpty)
            IconButton(
              icon: _isSharing
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: tokens.headerText,
                      ),
                    )
                  : const Icon(Icons.share_outlined),
              tooltip: 'Compartilhar story',
              onPressed: _isSharing ? null : _shareCurrentSlide,
            ),
        ],
      ),
      body: _isLoading
          ? const AppLoadingState()
          : SafeArea(
              child: Column(
                children: [
                  // Controles: seletor de ano + alternância Grupo/Jogador
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            // Seletor de ano
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.surface,
                                borderRadius: BorderRadius.circular(
                                  tokens.controlRadius,
                                ),
                                border: Border.all(color: tokens.border),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<int>(
                                  key: const Key('retro_year_dropdown'),
                                  value: (_availableYears.contains(_selectedYear))
                                      ? _selectedYear
                                      : (_availableYears.isNotEmpty
                                          ? _availableYears.first
                                          : _selectedYear),
                                  isDense: true,
                                  dropdownColor: tokens.surface,
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                  items: (_availableYears.isNotEmpty
                                          ? _availableYears
                                          : [_selectedYear])
                                      .map(
                                        (y) => DropdownMenuItem<int>(
                                          value: y,
                                          child: Text('$y'),
                                        ),
                                      )
                                      .toList(),
                                  onChanged: (val) {
                                    if (val != null) _onSelectYear(val);
                                  },
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: SegmentedButton<RetrospectiveScope>(
                                segments: const [
                                  ButtonSegment(
                                    value: RetrospectiveScope.group,
                                    label: Text('Grupo'),
                                    icon: Icon(Icons.groups, size: 16),
                                  ),
                                  ButtonSegment(
                                    value: RetrospectiveScope.player,
                                    label: Text('Jogador'),
                                    icon: Icon(Icons.person, size: 16),
                                  ),
                                ],
                                selected: {_scope},
                                onSelectionChanged: (sel) {
                                  if (sel.isNotEmpty) {
                                    _onSelectScope(sel.first);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        if (_scope == RetrospectiveScope.player &&
                            (_retrospective?.players.isNotEmpty ?? false)) ...[
                          const SizedBox(height: 8),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DropdownButton<String>(
                              key: const Key('retro_player_dropdown'),
                              value: _retrospective!.players.any(
                                      (p) => p.playerId == _selectedPlayerId)
                                  ? _selectedPlayerId
                                  : _retrospective!.players.first.playerId,
                              isExpanded: true,
                              dropdownColor: tokens.surface,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 13,
                              ),
                              items: _retrospective!.players
                                  .map(
                                    (p) => DropdownMenuItem<String>(
                                      value: p.playerId,
                                      child: Text(
                                        '${p.playerName} (${p.goals}G • ${p.assists}A)',
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() {
                                    _selectedPlayerId = val;
                                    _currentPage = 0;
                                    if (_pageController.hasClients) {
                                      _pageController.jumpToPage(0);
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Indicadores de stories
                  if (slides.length > 1)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      child: Row(
                        children: List.generate(slides.length, (i) {
                          final active = i == safePage;
                          return Expanded(
                            child: Container(
                              height: 4,
                              margin: EdgeInsets.only(
                                right: i < slides.length - 1 ? 6 : 0,
                              ),
                              decoration: BoxDecoration(
                                color: active
                                    ? tokens.accent
                                    : tokens.border.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                  // Área dos stories (PageView + captura de screenshot)
                  Expanded(
                    child: Screenshot(
                      controller: _screenshotController,
                      child: PageView.builder(
                        key: const Key('retro_story_pageview'),
                        controller: _pageController,
                        itemCount: slides.length,
                        onPageChanged: (i) => setState(() => _currentPage = i),
                        itemBuilder: (context, index) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            child: _StoryCard(
                              data: slides[index],
                              pageNumber: index + 1,
                              totalPages: slides.length,
                              year: _selectedYear,
                            ),
                          );
                        },
                      ),
                    ),
                  ),

                  // Controles inferiores: Anterior / Compartilhar / Próximo
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          tooltip: 'Slide anterior',
                          onPressed: safePage > 0
                              ? () => _goToPage(safePage - 1, slides.length)
                              : null,
                          icon: const Icon(Icons.chevron_left),
                        ),
                        ElevatedButton.icon(
                          onPressed: _isSharing ? null : _shareCurrentSlide,
                          icon: const Icon(Icons.share, size: 18),
                          label: Text(
                            _isSharing ? 'Gerando...' : 'Compartilhar',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: tokens.accent,
                            foregroundColor: tokens.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.controlRadius),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Próximo slide',
                          onPressed: safePage < slides.length - 1
                              ? () => _goToPage(safePage + 1, slides.length)
                              : null,
                          icon: const Icon(Icons.chevron_right),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _MetricChip {
  final String label;
  final String value;
  const _MetricChip(this.label, this.value);
}

class _StorySlideData {
  final String tag;
  final String title;
  final String subtitle;
  final String? heroValue;
  final String? heroLabel;
  final List<_MetricChip> metrics;
  final List<String> bulletItems;
  final Color accentColor;
  final IconData icon;

  const _StorySlideData({
    required this.tag,
    required this.title,
    required this.subtitle,
    this.heroValue,
    this.heroLabel,
    this.metrics = const [],
    this.bulletItems = const [],
    required this.accentColor,
    required this.icon,
  });
}

class _StoryCard extends StatelessWidget {
  final _StorySlideData data;
  final int pageNumber;
  final int totalPages;
  final int year;

  const _StoryCard({
    required this.data,
    required this.pageNumber,
    required this.totalPages,
    required this.year,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.surface,
            Color.lerp(tokens.bg, data.accentColor, 0.22) ?? tokens.bg,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: data.accentColor.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: data.accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  data.tag,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '$pageNumber/$totalPages',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(data.icon, size: 40, color: data.accentColor),
                  const SizedBox(height: 12),
                  Text(
                    data.title,
                    style: tokens.displayStyle(
                      fontSize: 30,
                      color: tokens.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data.subtitle,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textMuted,
                      fontSize: 15,
                    ),
                  ),
                  if (data.heroValue != null) ...[
                    const SizedBox(height: 24),
                    Text(
                      data.heroValue!,
                      style: tokens.displayStyle(
                        fontSize: 56,
                        color: data.accentColor,
                      ),
                    ),
                    if (data.heroLabel != null)
                      Text(
                        data.heroLabel!,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.0,
                        ),
                      ),
                  ],
                  if (data.metrics.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    for (final m in data.metrics)
                      Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bg.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: tokens.border.withValues(alpha: 0.5),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              m.label.toUpperCase(),
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              m.value,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (data.bulletItems.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    for (final item in data.bulletItems)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: data.accentColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                item,
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Icon(Icons.sports_soccer, size: 14, color: tokens.textMuted),
              const SizedBox(width: 6),
              Text(
                'App do Fut • Retrospectiva $year',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
