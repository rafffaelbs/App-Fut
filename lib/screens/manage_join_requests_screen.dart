import 'package:flutter/material.dart';
import '../models/player_model.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';
import 'package:app_do_fut/app/app_services.dart';

class ManageJoinRequestsScreen extends StatefulWidget {
  final String groupId;

  const ManageJoinRequestsScreen({super.key, required this.groupId});

  @override
  State<ManageJoinRequestsScreen> createState() => _ManageJoinRequestsScreenState();
}

class _ManageJoinRequestsScreenState extends State<ManageJoinRequestsScreen> {
  List<Map<String, dynamic>> _requests = [];
  bool _isLoading = true;
  final Set<String> _processingIds = {};
  bool get _canAdminister =>
      AppServices.instance.features.canAdminister(true);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final data = await AppServices.instance.members.listPendingRequests(widget.groupId);
      if (mounted) setState(() => _requests = data);
    } catch (e) {
      debugPrint('Error loading join requests: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _requestDisplayName(Map<String, dynamic> req) {
    final raw = (req['requested_name'] ?? '').toString().trim();
    return raw.isEmpty ? 'Jogador sem nome' : raw;
  }

  /// Aprova a solicitação. Se [existingPlayerId] for informado, a conta do
  /// solicitante é vinculada a esse jogador já existente (ex: um jogador
  /// "fantasma" cadastrado manualmente antes de ele ter login) em vez de
  /// criar um jogador novo do zero.
  Future<void> _approve(Map<String, dynamic> request, {String? existingPlayerId}) async {
    if (!_canAdminister) return;
    final requestId = request['id'].toString();
    if (_processingIds.contains(requestId)) return; // já está processando, ignora clique duplicado
    setState(() => _processingIds.add(requestId));
    try {
      await AppServices.instance.members.approveRequest(
        requestId,
        existingPlayerId: existingPlayerId,
      );
      // Remove localmente na hora, sem esperar o _load(), pra não dar
      // brecha de clicar de novo enquanto a lista ainda não recarregou.
      if (mounted) setState(() => _requests.removeWhere((r) => r['id'].toString() == requestId));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${_requestDisplayName(request)} agora faz parte do grupo.')),
        );
      }
      await _load();
    } catch (e) {
      final message = e.toString().contains('duplicate key')
          ? 'Essa solicitação já tinha sido aprovada.'
          : 'Erro: $e';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
        );
      }
      await _load();
    } finally {
      if (mounted) setState(() => _processingIds.remove(requestId));
    }
  }

  Future<void> _reject(Map<String, dynamic> request) async {
    if (!_canAdminister) return;
    final requestId = request['id'].toString();
    if (_processingIds.contains(requestId)) return;
    setState(() => _processingIds.add(requestId));
    try {
      await AppServices.instance.members.rejectRequest(requestId);
      if (mounted) setState(() => _requests.removeWhere((r) => r['id'].toString() == requestId));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _processingIds.remove(requestId));
    }
  }

  /// Pergunta ao admin se quer criar um perfil novo pro solicitante ou
  /// vincular a solicitação a um jogador já existente no grupo (sem login).
  Future<void> _openApproveOptions(Map<String, dynamic> request) async {
    if (!_canAdminister) return;
    List<PlayerModel> ghostPlayers = [];
    try {
      final allPlayers = await AppServices.instance.players.getPlayersByGroup(widget.groupId);
      ghostPlayers = allPlayers.where((p) => p.isGhost).toList();
    } catch (e) {
      debugPrint('Error loading players for linking: $e');
    }

    if (!mounted) return;

    final requestedName = _requestDisplayName(request);

    await showModalBottomSheet(
      context: context,
      backgroundColor: context.appTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.appTokens.cardRadius),
        ),
      ),
      builder: (sheetContext) {
        final tokens = sheetContext.appTokens;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aprovar "$requestedName"',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Crie um perfil novo ou vincule a um jogador que já existe no elenco (sem login), pra não perder o histórico e as estatísticas dele.',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: tokens.accent,
                    child: Icon(Icons.person_add, color: tokens.onAccent),
                  ),
                  title: Text('Criar perfil novo', style: TextStyle(color: tokens.textPrimary)),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    _approve(request);
                  },
                ),
                if (ghostPlayers.isNotEmpty) ...[
                  Divider(color: tokens.border, height: 24),
                  Text(
                    'Ou vincular a um jogador existente:',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 260),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: ghostPlayers.length,
                      itemBuilder: (context, index) {
                        final player = ghostPlayers[index];
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: CircleAvatar(
                            backgroundColor: tokens.success,
                            child: const Icon(Icons.groups, color: Colors.white),
                          ),
                          title: Text(player.displayName, style: TextStyle(color: tokens.textPrimary)),
                          subtitle: Text(
                            'Jogador sem login (fantasma)',
                            style: TextStyle(color: tokens.textMuted, fontSize: 11),
                          ),
                          onTap: () {
                            Navigator.pop(sheetContext);
                            _approve(request, existingPlayerId: player.id);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Scaffold(
      backgroundColor: tokens.bg,
      appBar: AppBar(
        backgroundColor:
            tokens.headerGradient == null ? tokens.headerBg : Colors.transparent,
        flexibleSpace: tokens.headerGradient != null
            ? Container(decoration: BoxDecoration(gradient: tokens.headerGradient))
            : null,
        title: Text(
          tokens.formatTitle('Solicitações de entrada'),
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        iconTheme: IconThemeData(color: tokens.headerText),
      ),
      body: _isLoading
          ? const AppLoadingState()
          : _requests.isEmpty
              ? const AppEmptyState(
                  icon: Icons.person_add_outlined,
                  title: 'Nenhuma solicitação pendente.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _requests.length,
                  itemBuilder: (context, index) {
                    final req = _requests[index];
                    final requestId = req['id'].toString();
                    final isProcessing = _processingIds.contains(requestId);
                    return AppCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: tokens.accent,
                            child: Icon(Icons.person, color: tokens.onAccent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _requestDisplayName(req),
                              style: TextStyle(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          if (isProcessing)
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              child: SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.accent,
                                ),
                              ),
                            )
                          else if (_canAdminister) ...[
                            IconButton(
                              icon: Icon(Icons.check_circle, color: tokens.success),
                              tooltip: 'Aprovar',
                              onPressed: () => _openApproveOptions(req),
                            ),
                            IconButton(
                              icon: Icon(Icons.cancel, color: tokens.error),
                              tooltip: 'Rejeitar',
                              onPressed: () => _reject(req),
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
