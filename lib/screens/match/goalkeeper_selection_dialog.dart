import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

void showGoalkeeperSelectionDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> waitingPlayers,
  required void Function(Map<String, dynamic> selected) onSelected,
}) {
  if (waitingPlayers.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Não há outros jogadores disponíveis para selecionar como goleiro!",
        ),
      ),
    );
    return;
  }
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Selecione o Goleiro",
        style: TextStyle(
          color: Colors.orangeAccent,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: waitingPlayers.length,
          itemBuilder: (c, i) => ListTile(
            leading: const Icon(Icons.sports_handball, color: Colors.white54),
            title: Text(
              waitingPlayers[i]['name'],
              style: const TextStyle(color: AppColors.textWhite),
            ),
            onTap: () {
              Navigator.pop(ctx);
              onSelected(waitingPlayers[i]);
            },
          ),
        ),
      ),
    ),
  );
}
