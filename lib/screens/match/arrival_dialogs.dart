import 'package:flutter/material.dart';

import '../../models/team_style.dart';
import '../../theme/app_theme_tokens.dart';
import '../../widgets/shared/app_confirm_dialog.dart';
import '../../widgets/shared/app_sheet_drag_handle.dart';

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
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    backgroundColor: parentTokens.surface,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return Wrap(
        children: [
          const AppSheetDragHandle(),
          ...(desistiu
              ? [
                  ListTile(
                    leading: Icon(Icons.undo, color: tokens.success),
                    title: Text(
                      "Reativar (voltou a jogar)",
                      style: TextStyle(color: tokens.success),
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
                      style: TextStyle(color: tokens.textPrimary),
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
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                    onTap: () {
                      Navigator.pop(ctx);
                      onAddRight();
                    },
                  ),
                  if (coringaEnabled && onToggleCoringa != null) ...[
                    Divider(color: tokens.border),
                    ListTile(
                      leading: Icon(
                        Icons.auto_awesome,
                        color: isCoringa
                            ? tokens.textMuted
                            : const Color(0xFFD97706),
                      ),
                      title: Text(
                        isCoringa ? "Desativar coringa" : "Ativar coringa",
                        style: TextStyle(color: tokens.textPrimary),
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
                          color: const Color(0xFFEA580C),
                        ),
                        title: Text(
                          isCoringaResting
                              ? "Voltar do descanso"
                              : "Descansar na próxima",
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          onToggleCoringaResting();
                        },
                      ),
                  ],
                  Divider(color: tokens.border),
                  ListTile(
                    leading: Icon(Icons.exit_to_app, color: tokens.error),
                    title: Text(
                      "Desistiu (Remover)",
                      style: TextStyle(color: tokens.error),
                    ),
                    onTap: onGiveUp,
                  ),
                ]),
        ],
      );
    },
  );
}

void showRemovePlayerDialog({
  required BuildContext context,
  required Map<String, dynamic> player,
  required VoidCallback onConfirmRemove,
}) {
  showAppConfirmDialog(
    context,
    title: "Remover?",
    message: "Tirar ${player['name']} do time?",
    confirmLabel: "Remover",
    cancelLabel: "Cancelar",
    destructive: true,
  ).then((confirmed) {
    if (confirmed) onConfirmRemove();
  });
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
  VoidCallback? onSwapWithOtherTeam,
  bool isCoringa = false,
}) {
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: parentTokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(parentTokens.cardRadius > 0 ? 16 : 0),
      ),
    ),
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSheetDragHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                child: Row(
                  children: [
                    Icon(
                      Icons.arrow_downward,
                      color: tokens.error,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Substituir ${outgoing['name']}",
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(color: tokens.border, height: 1),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    isCoringa
                        ? "Nenhum outro coringa disponível na fila."
                        : "Nenhum jogador disponível na fila.",
                    style: TextStyle(color: tokens.textMuted, fontSize: 13),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: tokens.border, height: 1),
                    itemBuilder: (_, index) {
                      final candidate = candidates[index];
                      return ListTile(
                        leading: CircleAvatar(
                          radius: 14,
                          backgroundColor: tokens.success.withValues(alpha: 0.18),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: tokens.success,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        title: Text(
                          candidate['name']?.toString() ?? '',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        trailing: Icon(
                          Icons.arrow_upward,
                          color: tokens.success,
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
              Divider(color: tokens.border, height: 1),
              if (onSwapWithOtherTeam != null) ...[
                ListTile(
                  leading: Icon(Icons.swap_horiz, color: tokens.accentText),
                  title: Text(
                    "Trocar com o outro time",
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onSwapWithOtherTeam();
                  },
                ),
                Divider(color: tokens.border, height: 1),
              ],
              ListTile(
                leading: Icon(
                  Icons.person_remove_outlined,
                  color: tokens.error,
                ),
                title: Text(
                  "Apenas tirar de campo",
                  style: TextStyle(
                    color: tokens.error,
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
      );
    },
  );
}

void showConfirmGiveUpDialog({
  required BuildContext context,
  required VoidCallback onConfirm,
}) {
  showDialog(
    context: context,
    builder: (c) {
      final tokens = c.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Desistência",
          style: TextStyle(color: tokens.textPrimary),
        ),
        content: Text(
          "Ele sai dos times/fila, mas continua na lista (marcado como inativo). Confirmar?",
          style: TextStyle(color: tokens.textMuted),
        ),
        actions: [
          TextButton(
            child: Text(
              "Cancelar",
              style: TextStyle(color: tokens.textMuted),
            ),
            onPressed: () => Navigator.pop(c),
          ),
          TextButton(
            child: Text(
              "Confirmar",
              style: TextStyle(color: tokens.error),
            ),
            onPressed: () {
              onConfirm();
              Navigator.pop(c);
              Navigator.pop(context);
            },
          ),
        ],
      );
    },
  );
}

void showNoRegisteredPlayersDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (c) {
      final tokens = c.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Nenhum Jogador Cadastrado",
          style: TextStyle(color: tokens.error),
        ),
        content: Text(
          "Você precisa cadastrar jogadores na tela 'Jogadores'.",
          style: TextStyle(color: tokens.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text("OK", style: TextStyle(color: tokens.accentText)),
          ),
        ],
      );
    },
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

        final tokens = c.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Adicionar Jogadores",
            style: TextStyle(color: tokens.textPrimary),
          ),
          contentPadding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          content: SizedBox(
            width: double.maxFinite,
            height: MediaQuery.of(context).size.height * 0.65,
            child: Column(
              children: [
                TextField(
                  style: TextStyle(color: tokens.textPrimary),
                  decoration: InputDecoration(
                    hintText: "Buscar nome...",
                    hintStyle: TextStyle(color: tokens.textMuted),
                    prefixIcon: Icon(
                      Icons.search,
                      color: tokens.textMuted,
                    ),
                    filled: true,
                    fillColor: tokens.surfaceAlt,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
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
                      ? Center(
                          child: Text(
                            "Nenhum jogador encontrado.",
                            style: TextStyle(color: tokens.textMuted),
                          ),
                        )
                      : ListView.builder(
                          itemCount: available.length,
                          itemBuilder: (c, i) => CheckboxListTile(
                            activeColor: tokens.accent,
                            checkColor: tokens.onAccent,
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              available[i]['name'],
                              style: TextStyle(
                                color: tokens.textPrimary,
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
              child: Text(
                "Cancelar",
                style: TextStyle(color: tokens.error),
              ),
            ),
            TextButton(
              onPressed: () {
                onConfirm(tempSelected);
                Navigator.pop(c);
              },
              child: Text(
                "OK",
                style: TextStyle(
                  color: tokens.accentText,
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
