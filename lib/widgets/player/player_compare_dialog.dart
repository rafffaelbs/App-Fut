import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../screens/player_comparison_screen.dart';

/// Modal para selecionar outro jogador do grupo e iniciar a comparação (X1).
void showPlayerCompareModal({
  required BuildContext context,
  required String groupId,
  required String playerId,
  required List<Map<String, dynamic>> allPlayers,
}) {
  // Filter out the current player
  final List<Map<String, dynamic>> rivals = allPlayers
      .where((p) => (p['id'] ?? '').toString() != playerId)
      .toList();

  String searchQuery = '';

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.deepBlue,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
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
                const Text(
                  'Comparar com...',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Selecione um jogador do grupo para iniciar o X1.',
                  style: TextStyle(color: Colors.white54, fontSize: 14),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (val) {
                    setModalState(() {
                      searchQuery = val;
                    });
                  },
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: 'Pesquisar nome...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.white54,
                    ),
                    filled: true,
                    fillColor: AppColors.headerBlue,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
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
                          backgroundColor: AppColors.headerBlue,
                          radius: 18,
                          child: rivalIcon != null
                              ? ClipOval(
                                  child: Padding(
                                    padding: const EdgeInsets.all(2),
                                    child: Image.asset(
                                      rivalIcon,
                                      fit: BoxFit.contain,
                                    ),
                                  ),
                                )
                              : Text(
                                  initial,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                        ),
                        title: Text(
                          rivalName,
                          style: const TextStyle(color: Colors.white),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.white38,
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
