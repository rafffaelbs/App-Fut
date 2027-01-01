import 'package:flutter/material.dart';

import '../../screens/player_comparison_screen.dart';
import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';

/// Modal para selecionar outro jogador do grupo e iniciar a comparação (X1).
void showPlayerCompareModal({
  required BuildContext context,
  required String groupId,
  required String playerId,
  required List<Map<String, dynamic>> allPlayers,
}) {
  final tokens = context.appTokens;
  // Filter out the current player
  final List<Map<String, dynamic>> rivals = allPlayers
      .where((p) => (p['id'] ?? '').toString() != playerId)
      .toList();

  String searchQuery = '';

  showModalBottomSheet(
    context: context,
    backgroundColor: tokens.surface,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
        final t = context.appTokens;
        final filteredRivals = rivals.where((r) {
          final name = (r['name'] ?? '').toString().toLowerCase();
          return name.contains(searchQuery.toLowerCase());
        }).toList();

        return FractionallySizedBox(
          heightFactor: 0.8,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Comparar com...',
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selecione um jogador do grupo para iniciar o X1.',
                  style: TextStyle(
                    fontFamily: t.bodyFontFamily,
                    color: t.textMuted,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (val) {
                    setModalState(() {
                      searchQuery = val;
                    });
                  },
                  style: TextStyle(color: t.textPrimary),
                  decoration: InputDecoration(
                    hintText: 'Pesquisar nome...',
                    hintStyle: TextStyle(color: t.textMuted),
                    prefixIcon: Icon(
                      Icons.search,
                      color: t.textMuted,
                    ),
                    filled: true,
                    fillColor: t.surfaceAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(t.controlRadius),
                      borderSide: BorderSide(
                        color: t.border,
                        width: t.borderWidth,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(t.controlRadius),
                      borderSide: BorderSide(
                        color: t.border,
                        width: t.borderWidth,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ListView.builder(
                    itemCount: filteredRivals.length,
                    itemBuilder: (context, index) {
                      final rival = filteredRivals[index];
                      final String rivalId = (rival['id'] ?? '').toString();
                      final String rivalName =
                          (rival['name'] ?? 'Desconhecido').toString();
                      final String? rivalIcon = rival['icon'];
                      final String initial = rivalName.isNotEmpty
                          ? rivalName[0].toUpperCase()
                          : '?';

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: t.accentSoft,
                          radius: 18,
                          child: rivalIcon != null
                              ? ClipOval(
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: PlayerImage(
                                      icon: rivalIcon,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                )
                              : Text(
                                  initial,
                                  style: TextStyle(
                                    color: t.accentText,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                        title: Text(
                          rivalName,
                          style: TextStyle(color: t.textPrimary),
                        ),
                        trailing: Icon(
                          Icons.chevron_right,
                          color: t.textMuted,
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PlayerComparisonScreen(
                                groupId: groupId,
                                player1Id: playerId,
                                player2Id: rivalId,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
