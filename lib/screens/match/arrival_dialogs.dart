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

/// Bottom sheet de substituição em 1 passo (estilo Sofascore — SH8).
/// Tocar em um nome da fila troca imediatamente; também mantém a opção de
/// apenas tirar o jogador sem ninguém entrar.
void showSubstitutePlayerSheet({
  required BuildContext context,
  required Map<String, dynamic> outgoing,
  required List<Map<String, dynamic>> candidates,
  required void Function(Map<String, dynamic> incoming) onSelectIncoming,
  required VoidCallback onRemoveOnly,
  bool isCoringa = false,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surfaceElevated,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.7,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Row(
                children: [
                  const Icon(
                    Icons.arrow_downward,
                    color: Colors.redAccent,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Substituir ${outgoing['name']}",
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: Colors.white12, height: 1),
            if (candidates.isEmpty)
              Padding(
                padding: const EdgeInsets.all(20),
                child: Text(
                  isCoringa
                      ? "Nenhum outro coringa disponível na fila."
                      : "Nenhum jogador disponível na fila.",
                  style: const TextStyle(color: Colors.white54, fontSize: 13),
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: candidates.length,
                  separatorBuilder: (_, _) =>
                      const Divider(color: Colors.white12, height: 1),
                  itemBuilder: (_, index) {
                    final candidate = candidates[index];
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: Colors.green.withValues(alpha: 0.2),
                        child: Text(
                          '${index + 1}',
                          style: const TextStyle(
                            color: Colors.greenAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        candidate['name']?.toString() ?? '',
                        style: const TextStyle(
                          color: AppColors.textWhite,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.arrow_upward,
                        color: Colors.greenAccent,
                        size: 18,
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        onSelectIncoming(candidate);
                      },
                    );
                  },
                ),
              ),
            const Divider(color: Colors.white12, height: 1),
            ListTile(
              leading: const Icon(
                Icons.person_remove_outlined,
                color: Colors.redAccent,
              ),
              title: const Text(
                "Apenas tirar de campo",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () {
                Navigator.pop(ctx);
                onRemoveOnly();
              },
            ),
          ],
        ),
      ),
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
