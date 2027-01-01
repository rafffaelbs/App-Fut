import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart' show Uint8List;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:screenshot/screenshot.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app_services.dart';
import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/session_model.dart';
import '../services/web_token_return_store.dart';
import '../theme/app_theme_tokens.dart';
import '../utils/retrospective_share_helper.dart';
import '../utils/year_retrospective_builder.dart';
import '../widgets/shared/app_sheet_drag_handle.dart';
import '../widgets/shared/app_state_views.dart';
import '../widgets/shared/player_image.dart';
import 'login_screen.dart';

enum RetrospectiveScope { group, player }

const String kRetrospectiveTutorialSeenKey = 'retrospective_tutorial_seen_v1';
const Size kRetrospectiveExportSize = Size(360, 640);
const double kRetrospectiveExportPixelRatio = 3.0;

/// Normaliza texto para busca sem diferenciar acentos nem maiúsculas.
String _normalizeForSearch(String input) {
  const withAccents = 'àáâãäåèéêëìíîïòóôõöùúûüçñýÿ';
  const withoutAccents = 'aaaaaaeeeeiiiiooooouuuucnyy';
  final lower = input.toLowerCase().trim();
  final buffer = StringBuffer();
  for (final rune in lower.runes) {
    final ch = String.fromCharCode(rune);
    final idx = withAccents.indexOf(ch);
    buffer.write(idx >= 0 ? withoutAccents[idx] : ch);
  }
  return buffer.toString();
}

typedef RetrospectiveShareCallback = Future<void> Function(
  List<Uint8List> images, {
  required String filePrefix,
  required String text,
});

typedef RetrospectiveCaptureCallback = Future<Uint8List> Function(
  Widget exportWidget,
  BuildContext context,
);

class YearRetrospectiveScreen extends StatefulWidget {
  final String groupId;
  final String? initialGroupName;
  final String? initialPlayerId;
  final String? initialPlayerName;
  final int? initialYear;
  final List<MatchModel>? initialMatches;
  final List<PlayerModel>? initialPlayers;
  final List<SessionModel>? initialSessions;

  /// Relógio opcional para testar a regra de janeiro vs outros meses.
  final DateTime Function()? clock;

  /// Callbacks opcionais para testes de compartilhamento (sem canal nativo).
  final RetrospectiveShareCallback? onShareImages;
  final RetrospectiveCaptureCallback? onCaptureSlide;

  /// Controla se o tutorial "Como funciona" abre automaticamente na 1ª visita.
  final bool showTutorialOnFirstOpen;

  const YearRetrospectiveScreen({
    super.key,
    required this.groupId,
    this.initialGroupName,
    this.initialPlayerId,
    this.initialPlayerName,
    this.initialYear,
    this.initialMatches,
    this.initialPlayers,
    this.initialSessions,
    this.clock,
    this.onShareImages,
    this.onCaptureSlide,
    this.showTutorialOnFirstOpen = true,
  });

  @override
  State<YearRetrospectiveScreen> createState() =>
      _YearRetrospectiveScreenState();
}

class _YearRetrospectiveScreenState extends State<YearRetrospectiveScreen> {
  final PageController _pageController = PageController();
  final ScreenshotController _screenshotController = ScreenshotController();
  final TextEditingController _playerSearchController = TextEditingController();

  bool _isLoading = true;
  bool _isSharing = false;
  int _currentPage = 0;

  bool _isReadOnlyMode = false;
  bool _canViewPlayerTab = false;
  bool _canChooseAnyPlayer = false;
  Set<String> _allowedPlayerIds = const {};
  String _playerSearchQuery = '';
  bool _tutorialScheduled = false;

  List<MatchModel> _matches = const [];
  List<PlayerModel> _players = const [];
  List<SessionModel> _sessions = const [];
  List<int> _availableYears = const [];
  String? _groupName;

  late int _selectedYear;
  late RetrospectiveScope _scope;
  String? _selectedPlayerId;
  YearRetrospective? _retrospective;

  DateTime get _now => widget.clock?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _selectedYear = widget.initialYear ??
        resolveDefaultRetrospectiveYear(const [], now: _now);
    _scope = RetrospectiveScope.group;
    _selectedPlayerId = widget.initialPlayerId;
    _groupName = widget.initialGroupName?.trim().isNotEmpty == true
        ? widget.initialGroupName!.trim()
        : null;
    _initData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _playerSearchController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final services = AppServices.instance;
    final features = services.features;

    final matchesFuture = widget.initialMatches != null
        ? Future.value(widget.initialMatches!)
        : _loadMatches(services);
    final playersFuture = widget.initialPlayers != null
        ? Future.value(widget.initialPlayers!)
        : _loadPlayers(services);
    final sessionsFuture = widget.initialSessions != null
        ? Future.value(widget.initialSessions!)
        : _loadSessions(services);

    final isAdminFuture = () async {
      if (features.isReadOnly) {
        if (!services.auth.isSignedIn) return false;
        try {
          return await services.permissions.isAdmin(widget.groupId);
        } catch (_) {
          return false;
        }
      }
      if (!features.hasAuth) return true; // Peladex
      try {
        return await services.permissions.isAdmin(widget.groupId);
      } catch (_) {
        return false;
      }
    }();

    final groupNameFuture = () async {
      if (_groupName != null && _groupName!.isNotEmpty) return _groupName;
      try {
        final groups = await services.groups.getMyGroups();
        final match = groups.where((g) => g.id == widget.groupId).firstOrNull;
        final name = match?.name.trim();
        return (name != null && name.isNotEmpty) ? name : null;
      } catch (_) {
        return null;
      }
    }();

    final results = await Future.wait([
      matchesFuture,
      playersFuture,
      sessionsFuture,
      isAdminFuture,
      groupNameFuture,
    ]);

    _matches = results[0] as List<MatchModel>;
    _players = results[1] as List<PlayerModel>;
    _sessions = results[2] as List<SessionModel>;
    final isAdmin = results[3] as bool;
    _groupName = results[4] as String?;

    // Resolve permissões de visualização de jogador.
    // Site (Opção A): sem login só aba Grupo; logado membro vê a própria e a do
    // grupo; logado admin vê todas; logado não-membro vê o mesmo que sem login.
    _isReadOnlyMode = features.isReadOnly;
    if (features.isReadOnly) {
      if (!services.auth.isSignedIn) {
        _canChooseAnyPlayer = false;
        _canViewPlayerTab = false;
        _allowedPlayerIds = const {};
      } else if (isAdmin) {
        _canChooseAnyPlayer = true;
        _canViewPlayerTab = true;
        _allowedPlayerIds = const {};
      } else {
        _canChooseAnyPlayer = false;
        Set<String> myIds = const {};
        try {
          final mine = await services.playerAccounts.getMyPlayers();
          myIds = {for (final p in mine) p.id};
        } catch (_) {
          myIds = const {};
        }
        final groupPlayerIds = {for (final p in _players) p.id};
        _allowedPlayerIds = groupPlayerIds.isNotEmpty
            ? myIds.intersection(groupPlayerIds)
            : myIds;
        _canViewPlayerTab = _allowedPlayerIds.isNotEmpty;
      }
    } else if (!features.hasAuth) {
      // Peladex: dono vê tudo.
      _canChooseAnyPlayer = true;
      _canViewPlayerTab = true;
      _allowedPlayerIds = const {};
    } else if (features.canAdminister(isAdmin)) {
      // Admin do app pessoal: vê grupo e qualquer jogador.
      _canChooseAnyPlayer = true;
      _canViewPlayerTab = true;
      _allowedPlayerIds = const {};
    } else {
      // Membro comum do app pessoal: só o(s) próprio(s) jogador(es) vinculado(s).
      _canChooseAnyPlayer = false;
      Set<String> myIds = const {};
      try {
        final mine = await services.playerAccounts.getMyPlayers();
        myIds = {for (final p in mine) p.id};
      } catch (_) {
        myIds = const {};
      }
      final groupPlayerIds = {for (final p in _players) p.id};
      _allowedPlayerIds = groupPlayerIds.isNotEmpty
          ? myIds.intersection(groupPlayerIds)
          : myIds;
      _canViewPlayerTab = _allowedPlayerIds.isNotEmpty;
    }

    if (!mounted) return;
    _rebuildRetrospective(useInitialYear: true, applyInitialScope: true);
    setState(() => _isLoading = false);
    if (widget.showTutorialOnFirstOpen) {
      _maybeShowTutorialOnFirstOpen();
    }
  }

  Future<List<MatchModel>> _loadMatches(AppServices services) async {
    try {
      return await services.matches.getMatchesByGroup(widget.groupId);
    } catch (_) {
      try {
        return await services.matches.getCachedMatchesByGroup(widget.groupId) ??
            const [];
      } catch (_) {
        return const [];
      }
    }
  }

  Future<List<PlayerModel>> _loadPlayers(AppServices services) async {
    try {
      return await services.players.getPlayersByGroup(widget.groupId);
    } catch (_) {
      try {
        return await services.players.getCachedPlayersByGroup(widget.groupId) ??
            const [];
      } catch (_) {
        return const [];
      }
    }
  }

  Future<List<SessionModel>> _loadSessions(AppServices services) async {
    try {
      return await services.sessions.getSessionsByGroup(widget.groupId);
    } catch (_) {
      try {
        return await services.sessions
                .getCachedSessionsByGroup(widget.groupId) ??
            const [];
      } catch (_) {
        return const [];
      }
    }
  }

  void _rebuildRetrospective({
    bool useInitialYear = false,
    bool applyInitialScope = false,
  }) {
    _availableYears = extractAvailableYears(_matches, sessions: _sessions);
    if (_availableYears.isNotEmpty) {
      if (useInitialYear && widget.initialYear != null) {
        _selectedYear = _availableYears.contains(widget.initialYear)
            ? widget.initialYear!
            : _availableYears.first;
      } else if (useInitialYear && widget.initialYear == null) {
        _selectedYear =
            resolveDefaultRetrospectiveYear(_availableYears, now: _now);
      } else if (!_availableYears.contains(_selectedYear)) {
        _selectedYear = _availableYears.first;
      }
    } else if (useInitialYear && widget.initialYear == null) {
      _selectedYear = resolveDefaultRetrospectiveYear(const [], now: _now);
    }

    _retrospective = buildYearRetrospective(
      matches: _matches,
      players: _players,
      sessions: _sessions,
      year: _selectedYear,
      now: _now,
    );

    if (!_canViewPlayerTab) {
      _scope = RetrospectiveScope.group;
      _selectedPlayerId = null;
    } else if (!_canChooseAnyPlayer) {
      // Membro comum: fixa no próprio jogador vinculado.
      if (widget.initialPlayerId != null &&
          _allowedPlayerIds.contains(widget.initialPlayerId)) {
        _selectedPlayerId = widget.initialPlayerId;
        if (applyInitialScope) _scope = RetrospectiveScope.player;
      } else {
        _selectedPlayerId =
            _allowedPlayerIds.isNotEmpty ? _allowedPlayerIds.first : null;
        if (applyInitialScope) _scope = RetrospectiveScope.group;
      }
      if (_selectedPlayerId == null) {
        _scope = RetrospectiveScope.group;
      }
    } else if (_isReadOnlyMode) {
      // Site: se não vier jogador inicial, mantém null para abrir "Escolha seu nome".
      if (applyInitialScope && widget.initialPlayerId != null) {
        _scope = RetrospectiveScope.player;
        _selectedPlayerId = widget.initialPlayerId;
      }
    } else {
      // Admin pessoal ou Peladex.
      if (applyInitialScope && widget.initialPlayerId != null) {
        _scope = RetrospectiveScope.player;
        _selectedPlayerId = widget.initialPlayerId;
      }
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
    if (!_canViewPlayerTab && scope == RetrospectiveScope.player) return;
    if (scope == _scope) return;
    setState(() {
      _scope = scope;
      _currentPage = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    });
  }

  Future<void> _maybeShowTutorialOnFirstOpen() async {
    if (_tutorialScheduled) return;
    _tutorialScheduled = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final seen = prefs.getBool(kRetrospectiveTutorialSeenKey) ?? false;
      if (seen || !mounted) return;
      await prefs.setBool(kRetrospectiveTutorialSeenKey, true);
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showTutorialSheet();
      });
    } catch (_) {
      // Se falhar o acesso às preferências, não bloqueia a tela.
    }
  }

  Future<void> _openWebLoginFromRetrospective() async {
    await WebTokenReturnStore.saveForOAuthReturn(
      WebTokenReturnStore.activeToken,
    );
    if (!mounted) return;
    final loggedIn = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          showCloseButton: true,
          googleRedirectTo: WebTokenReturnStore.buildOAuthRedirectUrl(),
        ),
      ),
    );
    if (loggedIn == true && mounted) {
      try {
        await AppServices.instance.playerAccounts.claimGhostProfiles();
      } catch (_) {}
      setState(() => _isLoading = true);
      await _initData();
    }
  }

  Future<void> _showTutorialSheet() async {
    final tokens = context.appTokens;
    final isSite = _isReadOnlyMode;
    final subtitle = isSite
        ? 'Veja a retrospectiva do grupo pelo link ou entre para ver a sua.'
        : 'Um resumo do ano em formato story para acompanhar e compartilhar.';

    final items = isSite
        ? <({IconData icon, String title, String description})>[
            (
              icon: Icons.link_rounded,
              title: 'Pelo link do grupo',
              description:
                  'A retrospectiva do grupo fica aberta pelo link público na tela inicial.',
            ),
            (
              icon: Icons.login_rounded,
              title: 'Entre para ver a sua',
              description:
                  'Faça login com sua conta para ver seus números individuais de $_selectedYear. Administradores podem ver todos os jogadores.',
            ),
            (
              icon: Icons.share_outlined,
              title: 'Compartilhar ou baixar',
              description:
                  'No celular, envie pelo menu de compartilhar do navegador. No computador, a imagem é baixada automaticamente.',
            ),
          ]
        : const <({IconData icon, String title, String description})>[
            (
              icon: Icons.explore_outlined,
              title: 'Onde abrir',
              description:
                  'Pelo Início, pela tela de Estatísticas ou direto no perfil do jogador.',
            ),
            (
              icon: Icons.groups_outlined,
              title: 'Grupo e jogador',
              description:
                  'Alterne entre os destaques do grupo e os números individuais do ano.',
            ),
            (
              icon: Icons.lock_open_outlined,
              title: 'Quem pode ver',
              description:
                  'No app pessoal, membros veem a própria retrospectiva e admins veem todas. No Peladex, o dono vê todas.',
            ),
            (
              icon: Icons.share_outlined,
              title: 'Como compartilhar',
              description:
                  'Toque em Compartilhar para enviar apenas Este slide ou a Retrospectiva completa em imagem.',
            ),
          ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppSheetDragHandle()),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: tokens.accent.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Icon(
                        Icons.auto_awesome_rounded,
                        color: tokens.accentText,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Como funciona',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: tokens.textPrimary,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            style: TextStyle(
                              color: tokens.textMuted,
                              fontSize: 13,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0)
                    Divider(
                      height: 20,
                      color: tokens.border.withValues(alpha: 0.45),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        items[i].icon,
                        size: 20,
                        color: tokens.accentText,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items[i].title,
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              items[i].description,
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 13,
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 22),
                ElevatedButton(
                  key: const Key('retro_tutorial_close_button'),
                  onPressed: () => Navigator.pop(sheetContext),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                  child: const Text(
                    'Entendi',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openShareOptions(
    List<_StorySlideData> slides,
    int currentIndex,
  ) async {
    if (_isSharing || slides.isEmpty) return;

    final tokens = context.appTokens;
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: tokens.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppSheetDragHandle()),
                const SizedBox(height: 12),
                Text(
                  'Compartilhar retrospectiva',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'As imagens são geradas em formato story (9:16), sem botões da tela.',
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 14),
                ListTile(
                  key: const Key('retro_share_current_option'),
                  leading: Icon(Icons.image_outlined, color: tokens.accent),
                  title: const Text('Este slide'),
                  subtitle: Text('Slide ${currentIndex + 1} de ${slides.length}'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: tokens.border),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'current'),
                ),
                const SizedBox(height: 10),
                ListTile(
                  key: const Key('retro_share_all_option'),
                  leading: Icon(Icons.collections_outlined, color: tokens.accent),
                  title: const Text('Retrospectiva completa'),
                  subtitle: Text(
                    'Compartilha os ${slides.length} slides de uma vez',
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: tokens.border),
                  ),
                  onTap: () => Navigator.pop(sheetContext, 'all'),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (choice == null || !mounted) return;
    if (choice == 'current') {
      await _shareSlides(slides, [currentIndex]);
    } else if (choice == 'all') {
      await _shareSlides(
        slides,
        List<int>.generate(slides.length, (i) => i),
      );
    }
  }

  Future<void> _shareSlides(
    List<_StorySlideData> slides,
    List<int> indices,
  ) async {
    if (_isSharing || indices.isEmpty) return;
    setState(() => _isSharing = true);
    try {
      final tokens = context.appTokens;
      final theme = Theme.of(context);
      final images = <Uint8List>[];

      for (final idx in indices) {
        final exportWidget = RetrospectiveExportCard(
          data: slides[idx],
          pageNumber: idx + 1,
          totalPages: slides.length,
          year: _selectedYear,
          tokens: tokens,
          theme: theme,
        );
        final bytes = widget.onCaptureSlide != null
            ? await widget.onCaptureSlide!(exportWidget, context)
            : await _screenshotController.captureFromWidget(
                exportWidget,
                context: context,
                pixelRatio: kRetrospectiveExportPixelRatio,
                delay: const Duration(milliseconds: 40),
                targetSize: kRetrospectiveExportSize,
              );
        images.add(bytes);
      }

      final scopeSlug = _scope == RetrospectiveScope.player ? 'jogador' : 'grupo';
      final filePrefix = 'retrospectiva_${_selectedYear}_$scopeSlug';
      final shareText = _scope == RetrospectiveScope.player
          ? 'Minha retrospectiva $_selectedYear no App do Fut'
          : 'Retrospectiva $_selectedYear do grupo no App do Fut';

      if (widget.onShareImages != null) {
        await widget.onShareImages!(
          images,
          filePrefix: filePrefix,
          text: shareText,
        );
      } else {
        await shareRetrospectiveImages(
          images,
          filePrefix: filePrefix,
          text: shareText,
        );
      }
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
    if (retro == null || !_canViewPlayerTab) return null;
    if (_selectedPlayerId != null) {
      final found = retro.playerById(_selectedPlayerId!);
      if (found != null) return found;
      final player = _players
          .where((p) => p.id == _selectedPlayerId)
          .firstOrNull;
      return PlayerYearRetrospective(
        year: _selectedYear,
        playerId: _selectedPlayerId!,
        playerName: player?.name ?? widget.initialPlayerName ?? 'Jogador',
        avatarUrl: player?.avatarUrl,
        matches: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        goals: 0,
        assists: 0,
      );
    }
    return _canChooseAnyPlayer && retro.players.isNotEmpty
        ? retro.players.first
        : null;
  }

  List<_StorySlideData> _buildSlides(AppThemeTokens tokens) {
    final retro = _retrospective;
    if (retro == null) return const [];

    if (_scope == RetrospectiveScope.group || !_canViewPlayerTab) {
      final g = retro.group;
      if (g.isEmpty) {
        return [
          _StorySlideData(
            title: 'Sem partidas em $_selectedYear',
            subtitle: 'Escolha outro ano para ver os destaques do grupo.',
            accentColor: tokens.accent,
            icon: Icons.calendar_today_outlined,
          ),
        ];
      }

      final slides = <_StorySlideData>[
        _StorySlideData(
          title: 'Temporada ${g.year}',
          subtitle:
              '${g.totalSessions} pelada${g.totalSessions == 1 ? '' : 's'} e ${g.totalMatches} partida${g.totalMatches == 1 ? '' : 's'} disputadas.',
          heroValue: g.totalGoals > 0 ? '${g.totalGoals}' : '${g.totalMatches}',
          heroLabel: g.totalGoals > 0
              ? 'GOLS MARCADOS NO ANO'
              : 'PARTIDAS DISPUTADAS',
          metrics: [
            _MetricChip('Partidas', '${g.totalMatches}'),
            _MetricChip('Peladas', '${g.totalSessions}'),
            if (g.totalGoals > 0)
              _MetricChip('Média/jogo', g.avgGoalsPerMatch.toStringAsFixed(1)),
          ],
          accentColor: tokens.accent,
          icon: Icons.stadium_outlined,
        ),
      ];

      final rankings = <_RankingSection>[
        if (g.topScorers.isNotEmpty)
          _RankingSection(
            title: 'Artilharia (gols)',
            items: g.topScorers
                .map(
                  (p) => _RankingRowData(
                    name: p.playerName,
                    avatarUrl: p.avatarUrl,
                    value: '${p.value} ${p.value == 1 ? 'gol' : 'gols'}',
                  ),
                )
                .toList(),
          ),
        if (g.topAssists.isNotEmpty)
          _RankingSection(
            title: 'Assistências',
            items: g.topAssists
                .map(
                  (p) => _RankingRowData(
                    name: p.playerName,
                    avatarUrl: p.avatarUrl,
                    value: '${p.value} assist.',
                  ),
                )
                .toList(),
          ),
        if (g.topGA.isNotEmpty)
          _RankingSection(
            title: 'Participações (G+A)',
            items: g.topGA
                .map(
                  (p) => _RankingRowData(
                    name: p.playerName,
                    avatarUrl: p.avatarUrl,
                    value: '${p.value} G+A',
                  ),
                )
                .toList(),
          ),
      ];

      if (rankings.isNotEmpty || g.longestWinStreak != null) {
        slides.add(
          _StorySlideData(
            title: 'Top 3 do Ano',
            subtitle: 'Os maiores destaques individuais em ${g.year}.',
            rankingSections: rankings,
            metrics: [
              if (g.longestWinStreak != null)
                _MetricChip(
                  'Maior sequência',
                  '${g.longestWinStreak!.playerName} (${g.longestWinStreak!.streak}V)',
                  avatarUrls: [g.longestWinStreak!.avatarUrl],
                ),
            ],
            accentColor: tokens.warning,
            icon: Icons.emoji_events_outlined,
          ),
        );
      }

      if (g.bestDuo != null || g.biggestRivalry != null) {
        slides.add(
          _StorySlideData(
            title: 'Dupla & Rivalidade',
            subtitle: 'As parcerias vencedoras e os duelos mais frequentes.',
            metrics: [
              if (g.bestDuo != null)
                _MetricChip(
                  'Melhor dupla',
                  '${g.bestDuo!.playerAName} & ${g.bestDuo!.playerBName}\n${g.bestDuo!.wins} vitória${g.bestDuo!.wins == 1 ? '' : 's'} em ${g.bestDuo!.games} jogos',
                  avatarUrls: [
                    g.bestDuo!.playerAAvatarUrl,
                    g.bestDuo!.playerBAvatarUrl,
                  ],
                ),
              if (g.biggestRivalry != null)
                _MetricChip(
                  'Maior rivalidade',
                  '${g.biggestRivalry!.playerAName} x ${g.biggestRivalry!.playerBName}\n${g.biggestRivalry!.games} confronto${g.biggestRivalry!.games == 1 ? '' : 's'}',
                  avatarUrls: [
                    g.biggestRivalry!.playerAAvatarUrl,
                    g.biggestRivalry!.playerBAvatarUrl,
                  ],
                ),
            ],
            accentColor: tokens.success,
            icon: Icons.handshake_outlined,
          ),
        );
      }

      if (g.bestSession != null || g.biggestWin != null) {
        slides.add(
          _StorySlideData(
            title: g.bestSession?.title ?? 'Maior Goleada',
            subtitle: g.bestSession != null
                ? DateFormat('dd/MM/yyyy').format(g.bestSession!.date)
                : DateFormat('dd/MM/yyyy').format(g.biggestWin!.date),
            heroValue: g.bestSession != null && g.bestSession!.goals > 0
                ? '${g.bestSession!.goals}'
                : null,
            heroLabel: g.bestSession != null && g.bestSession!.goals > 0
                ? 'GOLS NA MELHOR PELADA'
                : null,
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
            icon: Icons.local_fire_department_outlined,
          ),
        );
      }

      if (g.milestones.isNotEmpty) {
        slides.add(
          _StorySlideData(
            title: 'Conquistas de ${g.year}',
            subtitle: 'Marcas registradas pelo grupo ao longo da temporada.',
            bulletItems: g.milestones,
            accentColor: tokens.warning,
            icon: Icons.military_tech_outlined,
          ),
        );
      }

      // Último slide: "Resumo de <ano>" pronto para compartilhar sozinho.
      final avgFormatted = g.totalMatches > 0 && g.totalGoals > 0
          ? '${g.avgGoalsPerMatch.toStringAsFixed(1).replaceAll('.', ',')}/jogo'
          : null;
      final topGA = g.topGA.isNotEmpty ? g.topGA.first : null;
      slides.add(
        _StorySlideData(
          title: 'Resumo de ${g.year}',
          subtitle: _groupName ?? '',
          accentColor: tokens.accent,
          icon: Icons.auto_awesome_rounded,
          summary: _SummarySlideData(
            stats: [
              if (g.totalSessions > 0)
                _SummaryStat('Peladas', '${g.totalSessions}'),
              if (g.totalMatches > 0)
                _SummaryStat('Partidas', '${g.totalMatches}'),
              if (g.totalGoals > 0)
                _SummaryStat('Gols', '${g.totalGoals}'),
              if (avgFormatted != null)
                _SummaryStat('Média/jogo', avgFormatted),
            ],
            highlights: [
              if (g.topScorer != null)
                _SummaryHighlight(
                  label: 'Artilheiro',
                  name: g.topScorer!.playerName,
                  value:
                      '${g.topScorer!.value} ${g.topScorer!.value == 1 ? 'gol' : 'gols'}',
                  avatarUrls: [g.topScorer!.avatarUrl],
                  icon: Icons.sports_soccer,
                ),
              if (g.topAssist != null)
                _SummaryHighlight(
                  label: 'Líder de assistências',
                  name: g.topAssist!.playerName,
                  value: '${g.topAssist!.value} assist.',
                  avatarUrls: [g.topAssist!.avatarUrl],
                  icon: Icons.assistant_direction,
                ),
              if (topGA != null)
                _SummaryHighlight(
                  label: 'Líder de G+A',
                  name: topGA.playerName,
                  value: '${topGA.value} G+A',
                  avatarUrls: [topGA.avatarUrl],
                  icon: Icons.bolt_rounded,
                ),
              if (g.bestDuo != null)
                _SummaryHighlight(
                  label: 'Melhor dupla',
                  name: '${g.bestDuo!.playerAName} & ${g.bestDuo!.playerBName}',
                  value: '${g.bestDuo!.wins}V / ${g.bestDuo!.games}J',
                  avatarUrls: [
                    g.bestDuo!.playerAAvatarUrl,
                    g.bestDuo!.playerBAvatarUrl,
                  ],
                  icon: Icons.handshake_outlined,
                ),
              if (g.longestWinStreak != null)
                _SummaryHighlight(
                  label: 'Maior sequência',
                  name: g.longestWinStreak!.playerName,
                  value: '${g.longestWinStreak!.streak}V seguidas',
                  avatarUrls: [g.longestWinStreak!.avatarUrl],
                  icon: Icons.local_fire_department_outlined,
                ),
            ],
          ),
        ),
      );

      return slides;
    }

    // Visão do jogador
    final p = _activePlayerRetro();
    if (p == null || p.isEmpty) {
      final name = p?.playerName ?? widget.initialPlayerName ?? 'Jogador';
      return [
        _StorySlideData(
          title: name,
          subtitle:
              'Sem partidas registradas para este jogador em $_selectedYear.',
          heroAvatarUrl: p?.avatarUrl,
          accentColor: tokens.accent,
          icon: Icons.person_outline,
        ),
      ];
    }

    final rankBadges = <_RankBadge>[
      if (p.goalsRank != null) _RankBadge('#${p.goalsRank}', 'Gols'),
      if (p.assistsRank != null) _RankBadge('#${p.assistsRank}', 'Assist.'),
      if (p.gaRank != null) _RankBadge('#${p.gaRank}', 'G+A'),
    ];

    final playerMetrics = <_MetricChip>[
      if (p.goals > 0) _MetricChip('Gols', '${p.goals}'),
      if (p.assists > 0) _MetricChip('Assistências', '${p.assists}'),
      if (p.matches > 0)
        _MetricChip('V / E / D', '${p.wins}/${p.draws}/${p.losses}'),
      if (p.averageRating != null)
        _MetricChip('Nota média', p.averageRating!.toStringAsFixed(1)),
      if (p.gkGames > 0) _MetricChip('Jogos no gol', '${p.gkGames}'),
      if (p.gkGames > 0) _MetricChip('Sem sofrer gol', '${p.gkCleanSheets}'),
    ];

    final slides = <_StorySlideData>[
      _StorySlideData(
        title: p.playerName,
        subtitle:
            '${p.matches} jogo${p.matches == 1 ? '' : 's'} em ${p.year} • ${p.wins} vitória${p.wins == 1 ? '' : 's'} (${p.winRate.toStringAsFixed(0)}%)',
        heroAvatarUrl: p.avatarUrl,
        heroValue: p.ga > 0 ? '${p.ga}' : '${p.matches}',
        heroLabel: p.ga > 0 ? 'GOLS + ASSISTÊNCIAS' : 'PARTIDAS NO ANO',
        rankBadges: rankBadges,
        metrics: playerMetrics,
        accentColor: tokens.accent,
        icon: Icons.person,
      ),
    ];

    if (p.bestDuo != null || p.biggestRival != null) {
      slides.add(
        _StorySlideData(
          title: 'Em Quadra em ${p.year}',
          subtitle: 'Parceiro de destaque e rival mais frequente.',
          metrics: [
            if (p.bestDuo != null)
              _MetricChip(
                'Melhor dupla',
                '${p.bestDuo!.playerBName}\n${p.bestDuo!.wins} vitória${p.bestDuo!.wins == 1 ? '' : 's'} em ${p.bestDuo!.games} jogos juntos',
                avatarUrls: [p.bestDuo!.playerBAvatarUrl],
              ),
            if (p.biggestRival != null)
              _MetricChip(
                'Maior rival',
                '${p.biggestRival!.playerBName}\n${p.biggestRival!.losses} derrota${p.biggestRival!.losses == 1 ? '' : 's'} em ${p.biggestRival!.games} duelos',
                avatarUrls: [p.biggestRival!.playerBAvatarUrl],
              ),
          ],
          accentColor: tokens.success,
          icon: Icons.groups_outlined,
        ),
      );
    }

    if (p.bestSession != null) {
      final bs = p.bestSession!;
      slides.add(
        _StorySlideData(
          title: bs.title,
          subtitle: 'Melhor pelada em ${DateFormat('dd/MM/yyyy').format(bs.date)}',
          heroAvatarUrl: p.avatarUrl,
          heroValue: bs.playerGA > 0 ? '${bs.playerGA}' : null,
          heroLabel: bs.playerGA > 0 ? 'G+A NESSA PELADA' : null,
          metrics: [
            if (bs.playerGoals > 0) _MetricChip('Gols', '${bs.playerGoals}'),
            if (bs.playerAssists > 0)
              _MetricChip('Assistências', '${bs.playerAssists}'),
            if (bs.wins > 0) _MetricChip('Vitórias', '${bs.wins}'),
            _MetricChip('Partidas', '${bs.matches}'),
          ],
          accentColor: tokens.warning,
          icon: Icons.local_fire_department_outlined,
        ),
      );
    }

    if (p.milestones.isNotEmpty) {
      slides.add(
        _StorySlideData(
          title: 'Suas Conquistas',
          subtitle: 'Marcas alcançadas por ${p.playerName} em ${p.year}.',
          heroAvatarUrl: p.avatarUrl,
          bulletItems: p.milestones,
          accentColor: tokens.accent,
          icon: Icons.workspace_premium_outlined,
        ),
      );
    }

    // Último slide: "Resumo de <ano>" do jogador, pronto para compartilhar sozinho.
    slides.add(
      _StorySlideData(
        title: 'Resumo de ${p.year}',
        subtitle: p.playerName,
        heroAvatarUrl: p.avatarUrl,
        rankBadges: rankBadges,
        accentColor: tokens.accent,
        icon: Icons.person,
        summary: _SummarySlideData(
          isPlayer: true,
          stats: [
            if (p.matches > 0) _SummaryStat('Jogos', '${p.matches}'),
            if (p.matches > 0)
              _SummaryStat('V / E / D', '${p.wins}/${p.draws}/${p.losses}'),
            if (p.goals > 0) _SummaryStat('Gols', '${p.goals}'),
            if (p.assists > 0) _SummaryStat('Assistências', '${p.assists}'),
            if (p.ga > 0) _SummaryStat('G+A', '${p.ga}'),
            if (p.averageRating != null)
              _SummaryStat(
                'Nota média',
                p.averageRating!.toStringAsFixed(1).replaceAll('.', ','),
              ),
          ],
          goalkeeperStats: [
            if (p.gkGames > 0) _SummaryStat('Jogos no gol', '${p.gkGames}'),
            if (p.gkGames > 0)
              _SummaryStat('Sem sofrer gol', '${p.gkCleanSheets}'),
          ],
          highlights: [
            if (p.bestDuo != null)
              _SummaryHighlight(
                label: 'Melhor dupla',
                name: p.bestDuo!.playerBName,
                value:
                    '${p.bestDuo!.wins}V / ${p.bestDuo!.games}J juntos',
                avatarUrls: [p.bestDuo!.playerBAvatarUrl],
                icon: Icons.handshake_outlined,
              ),
          ],
        ),
      ),
    );

    return slides;
  }

  void _goToPage(int index, int count) {
    final target = index.clamp(0, count - 1);
    _pageController.animateToPage(
      target,
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
    );
  }

  Widget _buildWebPlayerPicker(AppThemeTokens tokens) {
    final retro = _retrospective;
    final retroById = {
      if (retro != null)
        for (final p in retro.players) p.playerId: p,
    };

    // Junta jogadores do grupo (com foto/nome) e eventuais jogadores presentes nas partidas do ano.
    final entriesMap = <String, ({String id, String name, String? avatarUrl, PlayerYearRetrospective? stats})>{};
    for (final p in _players) {
      entriesMap[p.id] = (
        id: p.id,
        name: p.name,
        avatarUrl: p.avatarUrl,
        stats: retroById[p.id],
      );
    }
    if (retro != null) {
      for (final r in retro.players) {
        entriesMap.putIfAbsent(
          r.playerId,
          () => (
            id: r.playerId,
            name: r.playerName,
            avatarUrl: r.avatarUrl,
            stats: r,
          ),
        );
      }
    }

    final allEntries = entriesMap.values.toList()
      ..sort((a, b) => _normalizeForSearch(a.name).compareTo(_normalizeForSearch(b.name)));
    final normalizedQuery = _normalizeForSearch(_playerSearchQuery);
    final filtered = normalizedQuery.isEmpty
        ? allEntries
        : allEntries
            .where((e) => _normalizeForSearch(e.name).contains(normalizedQuery))
            .toList();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Escolha seu nome',
            style: tokens.displayStyle(
              fontSize: 26,
              color: tokens.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Toque no seu nome para ver seus números de $_selectedYear.',
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('retro_player_search_field'),
            controller: _playerSearchController,
            onChanged: (value) => setState(() => _playerSearchQuery = value),
            style: TextStyle(color: tokens.textPrimary, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Buscar jogador...',
              hintStyle: TextStyle(color: tokens.textMuted),
              prefixIcon: Icon(Icons.search_rounded, color: tokens.textMuted),
              suffixIcon: _playerSearchQuery.isNotEmpty
                  ? IconButton(
                      tooltip: 'Limpar busca',
                      icon: Icon(Icons.close_rounded, color: tokens.textMuted),
                      onPressed: () {
                        _playerSearchController.clear();
                        setState(() => _playerSearchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: tokens.surface,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
                borderSide: BorderSide(color: tokens.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
                borderSide: BorderSide(color: tokens.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(tokens.controlRadius),
                borderSide: BorderSide(color: tokens.accent, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      allEntries.isEmpty
                          ? 'Nenhum jogador encontrado neste grupo.'
                          : 'Nenhum jogador corresponde a "$_playerSearchQuery".',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: tokens.textMuted, fontSize: 14),
                    ),
                  )
                : ListView.separated(
                    key: const Key('retro_player_picker_list'),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = filtered[index];
                      final s = entry.stats;
                      final summaryText = s != null && s.matches > 0
                          ? '${s.matches} ${s.matches == 1 ? 'jogo' : 'jogos'}'
                              '${s.goals > 0 ? ' • ${s.goals} ${s.goals == 1 ? 'gol' : 'gols'}' : ''}'
                              '${s.assists > 0 ? ' • ${s.assists}A' : ''}'
                          : 'Sem jogos em $_selectedYear';

                      return InkWell(
                        key: Key('retro_pick_player_${entry.id}'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          setState(() {
                            _selectedPlayerId = entry.id;
                            _currentPage = 0;
                            if (_pageController.hasClients) {
                              _pageController.jumpToPage(0);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: tokens.border.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: tokens.accent.withValues(alpha: 0.4),
                                    width: 1.5,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: PlayerImage(
                                  icon: entry.avatarUrl,
                                  width: 42,
                                  height: 42,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: tokens.textPrimary,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      summaryText,
                                      style: TextStyle(
                                        color: tokens.textMuted,
                                        fontSize: 12,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: tokens.textMuted,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final needsWebPlayerPick = _isReadOnlyMode &&
        _scope == RetrospectiveScope.player &&
        _selectedPlayerId == null;
    final slides = needsWebPlayerPick ? const <_StorySlideData>[] : _buildSlides(tokens);
    final safePage =
        slides.isEmpty ? 0 : _currentPage.clamp(0, slides.length - 1);
    final showShareAction = !_isLoading && slides.isNotEmpty;
    final activePlayer = needsWebPlayerPick ? null : _activePlayerRetro();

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
          IconButton(
            key: const Key('retro_help_button'),
            icon: const Icon(Icons.help_outline_rounded),
            tooltip: 'Como funciona',
            onPressed: _showTutorialSheet,
          ),
          if (showShareAction)
            IconButton(
              key: const Key('retro_appbar_share_button'),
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
              onPressed: _isSharing
                  ? null
                  : () => _openShareOptions(slides, safePage),
            ),
        ],
      ),
      body: _isLoading
          ? const AppLoadingState()
          : SafeArea(
              child: Column(
                children: [
                  // Controles: seletor de ano + alternância Grupo/Jogador (conforme permissão)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                    child: Column(
                      children: [
                        Row(
                          children: [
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
                            if (_canViewPlayerTab) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: SegmentedButton<RetrospectiveScope>(
                                  key: const Key('retro_scope_segmented'),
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
                            ] else if (_isReadOnlyMode &&
                                !AppServices.instance.auth.isSignedIn) ...[
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  key: const Key('retrospective_web_login_cta'),
                                  onPressed: _openWebLoginFromRetrospective,
                                  icon: Icon(
                                    Icons.login_rounded,
                                    size: 16,
                                    color: tokens.accentText,
                                  ),
                                  label: Text(
                                    'Entre para ver a sua',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: tokens.accentText,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: tokens.border),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        tokens.controlRadius,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (_scope == RetrospectiveScope.player &&
                            _canChooseAnyPlayer &&
                            !_isReadOnlyMode &&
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
                        if (_scope == RetrospectiveScope.player &&
                            _isReadOnlyMode &&
                            _selectedPlayerId != null &&
                            activePlayer != null) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surface,
                              borderRadius: BorderRadius.circular(
                                tokens.controlRadius,
                              ),
                              border: Border.all(color: tokens.border),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color:
                                          tokens.accent.withValues(alpha: 0.4),
                                    ),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: PlayerImage(
                                    icon: activePlayer.avatarUrl,
                                    width: 28,
                                    height: 28,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    activePlayer.playerName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: tokens.textPrimary,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  key: const Key('retro_change_player_button'),
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    foregroundColor: tokens.accentText,
                                  ),
                                  onPressed: () {
                                    setState(() {
                                      _selectedPlayerId = null;
                                      _currentPage = 0;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.swap_horiz_rounded,
                                    size: 16,
                                  ),
                                  label: const Text('Trocar'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  if (needsWebPlayerPick)
                    Expanded(child: _buildWebPlayerPicker(tokens))
                  else ...[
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
                                height: 3.5,
                                margin: EdgeInsets.only(
                                  right: i < slides.length - 1 ? 6 : 0,
                                ),
                                decoration: BoxDecoration(
                                  color: active
                                      ? tokens.accent
                                      : tokens.border.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),

                    // Área dos stories
                    Expanded(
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

                    // Controles inferiores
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
                            key: const Key('retro_share_button'),
                            onPressed: _isSharing
                                ? null
                                : () => _openShareOptions(slides, safePage),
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
                ],
              ),
            ),
    );
  }
}

/// Widget dedicado de exportação 9:16 (sem botões, sem controles de navegação).
class RetrospectiveExportCard extends StatelessWidget {
  final _StorySlideData data;
  final int pageNumber;
  final int totalPages;
  final int year;
  final AppThemeTokens tokens;
  final ThemeData theme;

  const RetrospectiveExportCard({
    super.key,
    required this.data,
    required this.pageNumber,
    required this.totalPages,
    required this.year,
    required this.tokens,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQueryData(size: kRetrospectiveExportSize),
      child: Theme(
        data: theme,
        child: Material(
          color: tokens.bg,
          child: SizedBox(
            width: kRetrospectiveExportSize.width,
            height: kRetrospectiveExportSize.height,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _StoryCard(
                data: data,
                pageNumber: pageNumber,
                totalPages: totalPages,
                year: year,
                forExport: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryStat {
  final String label;
  final String value;
  const _SummaryStat(this.label, this.value);
}

class _SummaryHighlight {
  final String label;
  final String name;
  final String value;
  final List<String?> avatarUrls;
  final IconData icon;

  const _SummaryHighlight({
    required this.label,
    required this.name,
    required this.value,
    this.avatarUrls = const [],
    required this.icon,
  });
}

class _SummarySlideData {
  final bool isPlayer;
  final List<_SummaryStat> stats;
  final List<_SummaryStat> goalkeeperStats;
  final List<_SummaryHighlight> highlights;

  const _SummarySlideData({
    this.isPlayer = false,
    this.stats = const [],
    this.goalkeeperStats = const [],
    this.highlights = const [],
  });
}

class _RankBadge {
  final String rank;
  final String label;
  const _RankBadge(this.rank, this.label);
}

class _MetricChip {
  final String label;
  final String value;
  final List<String?> avatarUrls;
  const _MetricChip(this.label, this.value, {this.avatarUrls = const []});
}

class _RankingRowData {
  final String name;
  final String? avatarUrl;
  final String value;
  const _RankingRowData({
    required this.name,
    this.avatarUrl,
    required this.value,
  });
}

class _RankingSection {
  final String title;
  final List<_RankingRowData> items;
  const _RankingSection({required this.title, required this.items});
}

class _StorySlideData {
  final String title;
  final String subtitle;
  final String? heroAvatarUrl;
  final String? heroValue;
  final String? heroLabel;
  final List<_RankBadge> rankBadges;
  final List<_MetricChip> metrics;
  final List<_RankingSection> rankingSections;
  final List<String> bulletItems;
  final _SummarySlideData? summary;
  final Color accentColor;
  final IconData icon;

  const _StorySlideData({
    required this.title,
    required this.subtitle,
    this.heroAvatarUrl,
    this.heroValue,
    this.heroLabel,
    this.rankBadges = const [],
    this.metrics = const [],
    this.rankingSections = const [],
    this.bulletItems = const [],
    this.summary,
    required this.accentColor,
    required this.icon,
  });
}

class _StoryCard extends StatelessWidget {
  final _StorySlideData data;
  final int pageNumber;
  final int totalPages;
  final int year;
  final bool forExport;

  const _StoryCard({
    required this.data,
    required this.pageNumber,
    required this.totalPages,
    required this.year,
    this.forExport = false,
  });

  Color _medalColor(AppThemeTokens tokens, int position) {
    if (position == 1) {
      return tokens.isDark ? const Color(0xFFFFD700) : const Color(0xFFB45309);
    }
    if (position == 2) {
      return tokens.isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569);
    }
    return tokens.isDark ? const Color(0xFFD97706) : const Color(0xFF9A3412);
  }

  Widget _buildAvatar(String? url, double size, Color borderColor) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: borderColor, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: PlayerImage(
        icon: url,
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }

  Widget _buildStatTile(
    AppThemeTokens tokens,
    _SummaryStat stat, {
    Color? accent,
    bool compact = false,
  }) {
    final valueColor = accent ?? tokens.textPrimary;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 10 : 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: tokens.bg.withValues(alpha: 0.58),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (accent ?? tokens.border).withValues(alpha: accent != null ? 0.35 : 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            stat.label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              stat.value,
              maxLines: 1,
              style: tokens.displayStyle(
                fontSize: compact ? 20 : 22,
                color: valueColor,
              ).copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatGrid(
    AppThemeTokens tokens,
    List<_SummaryStat> stats, {
    Color? accent,
    bool compact = false,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < stats.length; i += 2) {
      if (i > 0) rows.add(const SizedBox(height: 8));
      final first = stats[i];
      final second = (i + 1 < stats.length) ? stats[i + 1] : null;
      rows.add(
        Row(
          children: [
            Expanded(
              child: _buildStatTile(tokens, first, accent: accent, compact: compact),
            ),
            if (second != null) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _buildStatTile(tokens, second, accent: accent, compact: compact),
              ),
            ],
          ],
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: rows,
    );
  }

  Widget _buildSummaryHighlightRow(
    AppThemeTokens tokens,
    _SummaryHighlight item,
    bool compact,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: compact ? 7 : 8,
      ),
      decoration: BoxDecoration(
        color: tokens.bg.withValues(alpha: 0.56),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: tokens.border.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        children: [
          if (item.avatarUrls.isNotEmpty)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < item.avatarUrls.length; i++)
                  Padding(
                    padding: EdgeInsets.only(left: i == 0 ? 0 : 3),
                    child: _buildAvatar(
                      item.avatarUrls[i],
                      item.avatarUrls.length > 1 ? 26 : 30,
                      data.accentColor.withValues(alpha: 0.55),
                    ),
                  ),
              ],
            )
          else
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: data.accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(item.icon, size: 16, color: data.accentColor),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.label.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: compact ? 12.5 : 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                item.value,
                maxLines: 1,
                style: TextStyle(
                  color: data.accentColor,
                  fontSize: compact ? 11.5 : 12.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryContent(AppThemeTokens tokens, _SummarySlideData summary) {
    final hasSubtitle = data.subtitle.trim().isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header do pôster de resumo
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (summary.isPlayer)
              _buildAvatar(data.heroAvatarUrl, forExport ? 46 : 52, data.accentColor)
            else
              Container(
                width: forExport ? 40 : 44,
                height: forExport ? 40 : 44,
                decoration: BoxDecoration(
                  color: data.accentColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: data.accentColor.withValues(alpha: 0.42),
                  ),
                ),
                child: Icon(data.icon, size: 22, color: data.accentColor),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      data.title,
                      maxLines: 1,
                      style: tokens.displayStyle(
                        fontSize: forExport ? 24 : 27,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                  if (hasSubtitle) ...[
                    const SizedBox(height: 1),
                    Text(
                      data.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: summary.isPlayer ? tokens.textPrimary : tokens.textMuted,
                        fontSize: summary.isPlayer ? 15 : 13.5,
                        fontWeight: summary.isPlayer ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$pageNumber / $totalPages',
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        if (data.rankBadges.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: data.rankBadges
                .map(
                  (b) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: data.accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: data.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${b.rank} ',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: data.accentColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          TextSpan(
                            text: b.label,
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        if (summary.stats.isNotEmpty) ...[
          const SizedBox(height: 14),
          _buildStatGrid(
            tokens,
            summary.stats,
            accent: summary.isPlayer ? null : data.accentColor,
            compact: forExport,
          ),
        ],
        if (summary.goalkeeperStats.isNotEmpty) ...[
          const SizedBox(height: 10),
          _buildStatGrid(
            tokens,
            summary.goalkeeperStats,
            accent: tokens.success,
            compact: true,
          ),
        ],
        if (summary.highlights.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final h in summary.highlights)
            _buildSummaryHighlightRow(tokens, h, forExport),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final content = data.summary != null
        ? _buildSummaryContent(tokens, data.summary!)
        : Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: forExport ? MainAxisSize.min : MainAxisSize.max,
      children: [
        // Header editorial: avatar/ícone + paginação
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (data.heroAvatarUrl != null && data.heroAvatarUrl!.isNotEmpty)
              _buildAvatar(data.heroAvatarUrl, 48, data.accentColor)
            else
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: data.accentColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: data.accentColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(data.icon, size: 22, color: data.accentColor),
              ),
            const Spacer(),
            Text(
              '$pageNumber / $totalPages',
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            data.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tokens.displayStyle(
              fontSize: forExport ? 26 : 30,
              color: tokens.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          data.subtitle,
          style: TextStyle(
            fontFamily: tokens.bodyFontFamily,
            color: tokens.textMuted,
            fontSize: 14,
            height: 1.35,
          ),
        ),
        if (data.heroValue != null) ...[
          const SizedBox(height: 20),
          Text(
            data.heroValue!,
            style: tokens.displayStyle(
              fontSize: 54,
              color: data.accentColor,
            ),
          ),
          if (data.heroLabel != null)
            Text(
              data.heroLabel!,
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.1,
              ),
            ),
        ],
        if (data.rankBadges.isNotEmpty) ...[
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: data.rankBadges
                .map(
                  (b) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: data.accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: data.accentColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: RichText(
                      text: TextSpan(
                        children: [
                          TextSpan(
                            text: '${b.rank} ',
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: data.accentColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          TextSpan(
                            text: b.label,
                            style: TextStyle(
                              fontFamily: tokens.bodyFontFamily,
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
        if (data.rankingSections.isNotEmpty) ...[
          const SizedBox(height: 18),
          for (final section in data.rankingSections) ...[
            Text(
              section.title.toUpperCase(),
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
            const SizedBox(height: 6),
            for (var i = 0; i < section.items.length; i++) ...[
              Builder(
                builder: (context) {
                  final row = section.items[i];
                  final medal = _medalColor(tokens, i + 1);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bg.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: i == 0
                            ? medal.withValues(alpha: 0.55)
                            : tokens.border.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '#${i + 1}',
                            style: TextStyle(
                              color: medal,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        _buildAvatar(row.avatarUrl, 28, medal.withValues(alpha: 0.6)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            row.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          row.value,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
            const SizedBox(height: 8),
          ],
        ],
        if (data.metrics.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final m in data.metrics)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: tokens.bg.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: tokens.border.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  if (m.avatarUrls.isNotEmpty) ...[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (var i = 0; i < m.avatarUrls.length; i++)
                          Padding(
                            padding: EdgeInsets.only(left: i == 0 ? 0 : 4),
                            child: _buildAvatar(
                              m.avatarUrls[i],
                              32,
                              data.accentColor.withValues(alpha: 0.5),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.label.toUpperCase(),
                          style: TextStyle(
                            color: tokens.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          m.value,
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
        if (data.bulletItems.isNotEmpty) ...[
          const SizedBox(height: 16),
          for (final item in data.bulletItems)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.workspace_premium_outlined,
                    size: 18,
                    color: data.accentColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            tokens.surface,
            Color.lerp(tokens.bg, data.accentColor, 0.16) ?? tokens.bg,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: data.accentColor.withValues(alpha: 0.42),
          width: 1.5,
        ),
      ),
      padding: EdgeInsets.all(forExport ? 18 : 22),
      child: forExport
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.topCenter,
                        child: SizedBox(
                          width: constraints.maxWidth,
                          child: content,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                _buildFooter(tokens),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: SingleChildScrollView(child: content)),
                const SizedBox(height: 10),
                _buildFooter(tokens),
              ],
            ),
    );
  }

  Widget _buildFooter(AppThemeTokens tokens) {
    return Row(
      children: [
        Icon(Icons.sports_soccer, size: 14, color: tokens.textMuted),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            'App do Fut • Retrospectiva $year',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
