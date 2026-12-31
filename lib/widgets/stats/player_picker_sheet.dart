import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/ranking_player_bits.dart';

/// Bottom sheet com busca e lista de jogadores (avatar + nome cosmético).
/// [players] são mapas no formato de `GroupBootstrap.playerSnapshotMap`.
/// Retorna o id escolhido.
Future<String?> showPlayerPickerSheet(
  BuildContext context, {
  required List<Map<String, dynamic>> players,
  String? excludeId,
  String title = 'Selecione o jogador',
}) {
  final tokens = context.appTokens;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
    ),
    builder: (ctx) => _PlayerPickerBody(
      players: players.where((p) => p['id'] != excludeId).toList(),
      title: title,
    ),
  );
}

class _PlayerPickerBody extends StatefulWidget {
  final List<Map<String, dynamic>> players;
  final String title;
  const _PlayerPickerBody({required this.players, required this.title});

  @override
  State<_PlayerPickerBody> createState() => _PlayerPickerBodyState();
}

class _PlayerPickerBodyState extends State<_PlayerPickerBody> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final q = _query.trim().toLowerCase();
    final list = widget.players
        .where((p) =>
            q.isEmpty || (p['name'] ?? '').toString().toLowerCase().contains(q))
        .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (ctx, controller) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Column(
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.title,
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                autofocus: false,
                onChanged: (v) => setState(() => _query = v),
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textPrimary,
                  fontSize: 14,
                ),
                decoration: InputDecoration(
                  hintText: 'Buscar jogador',
                  hintStyle: TextStyle(color: tokens.textMuted),
                  prefixIcon: Icon(Icons.search, color: tokens.textMuted),
                  filled: true,
                  fillColor: tokens.surfaceAlt,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                    borderSide: BorderSide(
                      color: tokens.border,
                      width: tokens.borderWidth,
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                    borderSide: BorderSide(
                      color: tokens.border,
                      width: tokens.borderWidth,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        'Nenhum jogador encontrado',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: controller,
                      itemCount: list.length,
                      itemExtent: 56,
                      itemBuilder: (_, i) {
                        final p = list[i];
                        return InkWell(
                          onTap: () => Navigator.pop(context, p['id'] as String),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Row(
                              children: [
                                RankAvatar(player: p, size: 36),
                                const SizedBox(width: 12),
                                Expanded(child: RankName(player: p)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
