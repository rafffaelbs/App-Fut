import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';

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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Selecione o Goleiro",
          style: TextStyle(
            color: tokens.warning,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: waitingPlayers.length,
            itemBuilder: (c, i) => ListTile(
              leading: Icon(Icons.sports_handball, color: tokens.textMuted),
              title: Text(
                waitingPlayers[i]['name'],
                style: TextStyle(color: tokens.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onSelected(waitingPlayers[i]);
              },
            ),
          ),
        ),
      );
    },
  );
}
