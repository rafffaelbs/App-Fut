import 'package:flutter/material.dart';
import '../models/group_member_model.dart';
import '../theme/app_theme_tokens.dart';
import '../widgets/shared/app_card.dart';
import '../widgets/shared/app_state_views.dart';
import 'package:app_do_fut/app/app_services.dart';

/// Tela para o admin ver todos os membros do grupo e promover/rebaixar
/// entre "admin" e "member". A validação de permissão real é feita pelo
/// RLS no Supabase (ver GroupMembersRepository.promoteToAdmin/demoteToMember);
/// esta tela só evita mostrar os controles pra quem não é admin.
class ManageMembersScreen extends StatefulWidget {
  final String groupId;

  const ManageMembersScreen({super.key, required this.groupId});

  @override
  State<ManageMembersScreen> createState() => _ManageMembersScreenState();
}

class _ManageMembersScreenState extends State<ManageMembersScreen> {
  List<GroupMemberModel> _members = [];
  bool _isLoading = true;
  String? _currentUserPlayerId;
  final Set<String> _updating = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final members = await AppServices.instance.members.getMembers(widget.groupId);
      final myMembership = await AppServices.instance.members.getMyMembership(widget.groupId);
      if (mounted) {
        setState(() {
          _members = members;
          _currentUserPlayerId = myMembership?.playerId;
        });
      }
    } catch (e) {
      debugPrint('Error loading members: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro ao carregar membros: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _toggleAdmin(GroupMemberModel member) async {
    if (!AppServices.instance.features.canAdminister(true)) return;
    setState(() => _updating.add(member.playerId));
    try {
      if (member.isAdmin) {
        await AppServices.instance.members.demoteToMember(
          groupId: widget.groupId,
          playerId: member.playerId,
        );
      } else {
        await AppServices.instance.members.promoteToAdmin(
          groupId: widget.groupId,
          playerId: member.playerId,
        );
      }
      await _load();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erro: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _updating.remove(member.playerId));
    }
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
          'Gerenciar Membros',
          style: tokens.displayStyle(fontSize: 20, color: tokens.headerText),
        ),
        iconTheme: IconThemeData(color: tokens.headerText),
      ),
      body: _isLoading
          ? const AppLoadingState()
          : _members.isEmpty
              ? const AppEmptyState(
                  icon: Icons.groups_outlined,
                  title: 'Nenhum membro encontrado.',
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _members.length,
                  itemBuilder: (context, index) {
                    final member = _members[index];
                    final isSelf = member.playerId == _currentUserPlayerId;
                    final isUpdating = _updating.contains(member.playerId);

                    return AppCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: member.isAdmin ? tokens.success : tokens.accent,
                            child: Icon(
                              member.isAdmin ? Icons.shield : Icons.person,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  member.player?.name ?? 'Jogador',
                                  style: TextStyle(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  member.isAdmin ? 'Admin' : 'Membro',
                                  style: TextStyle(
                                    color: member.isAdmin ? tokens.success : tokens.textMuted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (isSelf)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(
                                '(você)',
                                style: TextStyle(color: tokens.textMuted, fontSize: 12),
                              ),
                            ),
                          if (isUpdating)
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: tokens.accent,
                              ),
                            )
                          else
                            Switch(
                              value: member.isAdmin,
                              activeThumbColor: tokens.success,
                              onChanged: (isSelf || !AppServices.instance.features.canAdminister(true))
                                  ? null
                                  : (_) => _toggleAdmin(member),
                            ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}
