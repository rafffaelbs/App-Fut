import 'package:flutter/material.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/player_image.dart';
import '../utils/overall_calculator.dart';
import '../utils/player_identity.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';

/// ============================================================
/// draft_screen.dart
/// ============================================================
/// Tela de Draft com Capitães.
///
/// Fluxo:
///  1. The [numTeams] players with the highest historical rating become captains.
///  2. Os capitães escolhem em ordem CRESCENTE de nota (pior capitão escolhe
///     primeiro), alternando em snake draft até que todos os times estejam
///     completos.
///  3. When finished, returns List<List<Map<String,dynamic>>> (the teams).
/// ============================================================

class DraftScreen extends StatefulWidget {
  /// All present players (already ordered by arrival, but will be
  /// reordenados internamente).
  final List<Map<String, dynamic>> presentPlayers;

  /// How many players per team.
  final int playersPerTeam;

  const DraftScreen({
    super.key,
    required this.presentPlayers,
    required this.playersPerTeam,
  });

  @override
  State<DraftScreen> createState() => _DraftScreenState();
}

class _DraftScreenState extends State<DraftScreen> {
  // ─── Estado central ───────────────────────────────────────
  late int numTeams;
  late List<Map<String, dynamic>> captains;
  late List<List<Map<String, dynamic>>> teams;
  late List<Map<String, dynamic>> available;

  // índice do capitão que está escolhendo agora
  int _currentPickIndex = 0;

  // snake draft: direção atual (true = crescente, false = decrescente)
  bool _pickDirectionForward = true;

  // fase: 'picking' ou 'done'
  String _phase = 'picking';

  String _pid(Map<String, dynamic> p) => playerIdFromObject(p);

  @override
  void initState() {
    super.initState();
    _setupDraft();
  }

  void _setupDraft() {
    final int totalPlayers = widget.presentPlayers.length;
    numTeams = totalPlayers ~/ widget.playersPerTeam;
    if (numTeams < 2) numTeams = 2;

    // Ordena por nota decrescente para pegar os top numTeams como capitães
    final sorted = List<Map<String, dynamic>>.from(widget.presentPlayers)
      ..sort((a, b) {
        final double ra = playerOverallOf(a);
        final double rb = playerOverallOf(b);
        return rb.compareTo(ra);
      });

    // Os numTeams melhores são capitães; ordena capitães por nota ASCENDENTE
    // (pior capitão escolhe primeiro)
    captains = sorted.take(numTeams).toList()
      ..sort((a, b) {
        final double ra = playerOverallOf(a);
        final double rb = playerOverallOf(b);
        return ra.compareTo(rb); // ascendente
      });

    // Creates the teams with the captains already included
    teams = List.generate(numTeams, (i) => [captains[i]]);

    // Available players = everyone except the captains
    final captainIds = captains.map(_pid).toSet();
    available = sorted.where((p) => !captainIds.contains(_pid(p))).toList();

    // A ordem de picking começa pelo 1º capitão (pior nota)
    _currentPickIndex = 0;
    _pickDirectionForward = true;
    _phase = available.isEmpty ? 'done' : 'picking';
  }

  void _pick(Map<String, dynamic> player) {
    if (_phase != 'picking') return;

    setState(() {
      teams[_currentPickIndex].add(player);
      available.removeWhere((p) => _pid(p) == _pid(player));

      if (available.isEmpty) {
        _phase = 'done';
        return;
      }

      // Snake draft: avança ou inverte direção
      if (_pickDirectionForward) {
        if (_currentPickIndex < numTeams - 1) {
          _currentPickIndex++;
        } else {
          // chegou ao último — inverte
          _pickDirectionForward = false;
          // não muda o índice, o último escolhe de volta
        }
      } else {
        if (_currentPickIndex > 0) {
          _currentPickIndex--;
        } else {
          // chegou ao primeiro — inverte
          _pickDirectionForward = true;
        }
      }

      // Se o time atual já está cheio, avança para o próximo que ainda precisa
      int safety = 0;
      while (teams[_currentPickIndex].length >= widget.playersPerTeam && available.isNotEmpty) {
        if (_pickDirectionForward) {
          _currentPickIndex = (_currentPickIndex + 1) % numTeams;
        } else {
          _currentPickIndex = (_currentPickIndex - 1 + numTeams) % numTeams;
        }
        safety++;
        if (safety > numTeams * 2) break;
      }

      if (available.isEmpty) _phase = 'done';
    });
  }

  void _confirmDraft() {
    // Returns the list of teams: [team0, team1, ...]
    Navigator.pop(context, teams);
  }

  // ─── Helpers visuais ──────────────────────────────────────

  Color _teamColor(int index, AppThemeTokens tokens) {
    final colors = [
      const Color(0xFFDC2626),
      tokens.isDark ? Colors.white : const Color(0xFF475569),
      const Color(0xFF2563EB),
      const Color(0xFF16A34A),
      const Color(0xFFEA580C),
    ];
    return colors[index % colors.length];
  }

  String _teamName(int index) {
    const names = ['Vermelho', 'Branco', 'Azul', 'Verde', 'Laranja'];
    return names[index % names.length];
  }

  Widget _playerAvatar(
    Map<String, dynamic> p,
    AppThemeTokens tokens, {
    double radius = 18,
  }) {
    final fallbackText = Text(
      (p['name'] as String).isNotEmpty
          ? (p['name'] as String)[0].toUpperCase()
          : '?',
      style: TextStyle(
        color: tokens.textPrimary,
        fontWeight: FontWeight.bold,
        fontSize: radius * 0.8,
      ),
    );
    return CircleAvatar(
      radius: radius,
      backgroundColor: tokens.surfaceAlt,
      child: p['icon'] != null && p['icon'].toString().isNotEmpty
          ? ClipOval(
              child: PlayerImage(
                icon: p['icon'].toString(),
                width: radius * 2,
                height: radius * 2,
                fit: BoxFit.cover,
                fallback: fallbackText,
              ),
            )
          : fallbackText,
    );
  }

  // ─── Build ────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor: tokens.headerBg,
        iconTheme: IconThemeData(color: tokens.headerText),
        title: Text(
          'Draft — Escolha dos Times',
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        children: [
          // ── Cabeçalho: quem está escolhendo ──────────────
          if (_phase == 'picking') _buildPickingHeader(tokens),
          // ── Times formados ───────────────────────────────
          _buildTeamsSummary(tokens),
          Divider(color: tokens.border, height: 1),
          // ── Available players ────────────────────────
          Expanded(
            child: _phase == 'picking'
                ? _buildAvailablePlayers(tokens)
                : _buildDoneView(tokens),
          ),
        ],
      ),
      bottomNavigationBar: _phase == 'done'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.success,
                    foregroundColor: Colors.white,
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                  icon: const Icon(Icons.sports_soccer),
                  label: const Text(
                    'Sortear Confronto e Iniciar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  onPressed: _confirmDraft,
                ),
              ),
            )
          : null,
    );
  }

  Widget _buildPickingHeader(AppThemeTokens tokens) {
    final cap = captains[_currentPickIndex];
    final color = _teamColor(_currentPickIndex, tokens);
    final teamName = _teamName(_currentPickIndex);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      color: color.withValues(alpha: 0.12),
      child: Row(
        children: [
          _playerAvatar(cap, tokens, radius: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'VEZ DE ${cap['name'].toUpperCase()}',
                  style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  'Capitão do time $teamName — toque em um jogador para escolher',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(tokens.chipRadius),
            ),
            child: Text(
              '${teams[_currentPickIndex].length}/${widget.playersPerTeam}',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamsSummary(AppThemeTokens tokens) {
    return Container(
      color: tokens.surface,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(numTeams, (i) {
          final color = _teamColor(i, tokens);
          final isActive = _phase == 'picking' && _currentPickIndex == i;
          return Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isActive ? color.withValues(alpha: 0.14) : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.cardRadius),
                border: Border.all(
                  color: isActive ? color : tokens.border,
                  width: isActive ? 1.5 : tokens.borderWidth,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _teamName(i),
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  ...teams[i].map((p) {
                    final bool isCap = _pid(p) == _pid(captains[i]);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          _playerAvatar(p, tokens, radius: 10),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              p['name'],
                              style: TextStyle(
                                color: isCap ? color : tokens.textPrimary,
                                fontSize: 11,
                                fontWeight: isCap ? FontWeight.bold : FontWeight.normal,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (isCap) ...[
                            const SizedBox(width: 2),
                            Icon(Icons.star, color: color, size: 10),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildAvailablePlayers(AppThemeTokens tokens) {
    if (available.isEmpty) {
      return const AppEmptyState(
        icon: Icons.check_circle_outline,
        title: 'Todos escolhidos!',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: available.length,
      itemBuilder: (context, index) {
        final player = available[index];
        final double rating = playerOverallOf(player);
        final color = _teamColor(_currentPickIndex, tokens);
        return AppCard(
          margin: const EdgeInsets.only(bottom: 8),
          padding: EdgeInsets.zero,
          child: Material(
            color: Colors.transparent,
            child: ListTile(
            leading: _playerAvatar(player, tokens, radius: 20),
            title: Text(
              player['name'],
              style: TextStyle(
                color: tokens.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  rating.round().toString(),
                  style: TextStyle(
                    color: overallColor(rating),
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.add_circle, color: color, size: 28),
              ],
            ),
            onTap: () => _pick(player),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDoneView(AppThemeTokens tokens) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Text(
              '✅ Draft Concluído!',
              style: TextStyle(
                color: tokens.success,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 16),
          ...List.generate(numTeams, (i) {
            final color = _teamColor(i, tokens);
            return AppCard(
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(12),
              color: color.withValues(alpha: 0.08),
              borderColor: color.withValues(alpha: 0.4),
              boxShadow: const [],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Time ${_teamName(i)}',
                    style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  ...teams[i].map((p) {
                    final bool isCap = _pid(p) == _pid(captains[i]);
                    final double rating = playerOverallOf(p);
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: _playerAvatar(p, tokens, radius: 16),
                        title: Text(
                          p['name'] + (isCap ? ' ★' : ''),
                          style: TextStyle(
                            color: isCap ? color : tokens.textPrimary,
                            fontWeight: isCap ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        trailing: Text(
                          rating.round().toString(),
                          style: TextStyle(color: overallColor(rating), fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

