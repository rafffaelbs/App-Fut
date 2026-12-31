import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
import '../../models/team_style.dart';

void showChegadaOptionsSheet({
  required BuildContext context,
  required Map<String, dynamic> player,
  required TeamStyle leftStyle,
  required TeamStyle rightStyle,
  required VoidCallback onReactivate,
  required VoidCallback onAddLeft,
  required VoidCallback onAddRight,
  required VoidCallback onGiveUp,
  bool coringaEnabled = false,
  bool isCoringa = false,
  bool isCoringaResting = false,
  VoidCallback? onToggleCoringa,
  VoidCallback? onToggleCoringaResting,
}) {
  final bool desistiu = player['desistiu'] == true;
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.deepBlue,
    builder: (ctx) => Wrap(
      children: desistiu
          ? [
              ListTile(
                leading: const Icon(Icons.undo, color: Colors.greenAccent),
                title: const Text(
                  "Reativar (voltou a jogar)",
                  style: TextStyle(color: Colors.greenAccent),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onReactivate();
                },
              ),
            ]
          : [
              ListTile(
                leading: Icon(Icons.shield, color: leftStyle.accent),
                title: Text(
                  "Add ${leftStyle.shortLabel}",
                  style: const TextStyle(color: AppColors.textWhite),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onAddLeft();
                },
              ),
              ListTile(
                leading: Icon(Icons.shield, color: rightStyle.accent),
                title: Text(
                  "Add ${rightStyle.shortLabel}",
                  style: const TextStyle(color: AppColors.textWhite),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  onAddRight();
                },
              ),
              if (coringaEnabled && onToggleCoringa != null) ...[
                const Divider(color: Colors.white24),
                ListTile(
                  leading: Icon(
                    Icons.auto_awesome,
                    color: isCoringa
                        ? AppColors.textMuted
                        : AppColors.goldAccent,
                  ),
                  title: Text(
                    isCoringa ? "Desativar coringa" : "Ativar coringa",
                    style: const TextStyle(color: AppColors.textWhite),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onToggleCoringa();
                  },
                ),
                if (isCoringa && onToggleCoringaResting != null)
                  ListTile(
                    leading: Icon(
                      isCoringaResting ? Icons.play_arrow : Icons.hotel,
                      color: AppColors.orangeStreak,
                    ),
                    title: Text(
                      isCoringaResting
                          ? "Voltar do descanso"
                          : "Descansar na próxima",
                      style: const TextStyle(color: AppColors.textWhite),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onToggleCoringaResting();
                    },
                  ),
              ],
              const Divider(color: Colors.white24),
              ListTile(
                leading: const Icon(Icons.exit_to_app, color: Colors.red),
                title: const Text(
                  "Desistiu (Remover)",
                  style: TextStyle(color: Colors.red),
                ),
                onTap: onGiveUp,
              ),
            ],
    ),
  );
}

void showRemovePlayerDialog({
  required BuildContext context,
  required Map<String, dynamic> player,
  required VoidCallback onConfirmRemove,
}) {
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Remover?",
        style: TextStyle(color: AppColors.textWhite),
      ),
      content: Text(
        "Tirar ${player['name']} do time?",
        style: const TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          child: const Text(
            "Cancelar",
            style: TextStyle(color: Colors.white54),
          ),
          onPressed: () => Navigator.pop(c),
        ),
        TextButton(
          child: const Text(
            "Remover",
            style: TextStyle(color: Colors.redAccent),
          ),
          onPressed: () {
            onConfirmRemove();
            Navigator.pop(c);
          },
        ),
      ],
    ),
  );
}

void showConfirmGiveUpDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Desistência",
        style: TextStyle(color: AppColors.textWhite),
      ),
      content: const Text(
        "Ele sai dos times/fila, mas continua na lista (marcado como inativo). Confirmar?",
        style: TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          child: const Text(
            "Cancelar",
            style: TextStyle(color: Colors.white54),
          ),
          onPressed: () => Navigator.pop(c),
        ),
        TextButton(
          child: const Text(
            "Confirmar",
            style: TextStyle(color: Colors.redAccent),
          ),
          onPressed: () {
            onConfirm();
            Navigator.pop(c);
            Navigator.pop(context);
          },
        ),
      ],
    ),
  );
}

void showNoRegisteredPlayersDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (c) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Nenhum Jogador Cadastrado",
        style: TextStyle(color: Colors.redAccent),
      ),
      content: const Text(
        "Você precisa cadastrar jogadores na tela 'Jogadores'.",
        style: TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c),
          child: const Text("OK", style: TextStyle(color: Colors.white)),
        ),
      ],
    ),
  );
}

void showMultiSelectPlayersDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> allSavedPlayers,
  required List<Map<String, dynamic>> presentPlayers,
  required String Function(Map<String, dynamic>) pidOf,
  required void Function(List<Map<String, dynamic>> selected) onConfirm,
}) {
  final List<Map<String, dynamic>> tempSelected = [];
  String searchQuery = '';

  showDialog(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, st) {
        final available = allSavedPlayers
            .where(
              (p) =>
                  !presentPlayers.any((present) => pidOf(present) == pidOf(p)),
            )
            .where(
              (p) => p['name'].toString().toLowerCase().contains(
                    searchQuery.toLowerCase(),
                  ),
            )
            .toList();
        available.sort(
          (a, b) => (a['name'] as String).toLowerCase().compareTo(
                (b['name'] as String).toLowerCase(),
              ),
        );

        return AlertDialog(
          backgroundColor: AppColors.headerBlue,
          title: const Text(
            "Adicionar Jogadores",
            style: TextStyle(color: AppColors.textWhite),
          ),
          contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              children: [
                TextField(
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "Buscar nome...",
                    hintStyle: const TextStyle(color: Colors.white30),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Colors.white54,
                    ),
                    filled: true,
                    fillColor: AppColors.deepBlue,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (val) {
                    st(() => searchQuery = val);
                  },
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: available.isEmpty
                      ? const Center(
                          child: Text(
                            "Nenhum jogador encontrado.",
                            style: TextStyle(color: Colors.white54),
                          ),
                        )
                      : ListView.builder(
                          itemCount: available.length,
                          itemBuilder: (c, i) => CheckboxListTile(
                            activeColor: AppColors.accentBlue,
                            checkColor: AppColors.textWhite,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              available[i]['name'],
                              style: const TextStyle(
                                color: AppColors.textWhite,
                              ),
                            ),
                            value: tempSelected.contains(available[i]),
                            onChanged: (v) => st(
                              () => v!
                                  ? tempSelected.add(available[i])
                                  : tempSelected.remove(available[i]),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: const Text(
                "Cancelar",
                style: TextStyle(color: Colors.redAccent),
              ),
            ),
            TextButton(
              onPressed: () {
                onConfirm(tempSelected);
                Navigator.pop(c);
              },
              child: const Text(
                "OK",
                style: TextStyle(
                  color: AppColors.accentBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
