import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_services.dart';
import '../../models/player_badge_model.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/badge_utils.dart';
import '../shared/app_confirm_dialog.dart';

/// Modal para escolher e entregar um prêmio manual (insígnia personalizada).
Future<void> showAddManualBadgeModal({
  required BuildContext context,
  required String groupId,
  required String playerId,
  required List<Map<String, dynamic>> allPlayers,
  required List<Map<String, dynamic>> manualBadges,
  required bool Function() isOwnerMounted,
  required void Function(String? id, String icon, String title) onSelectBadge,
}) async {
  List<Map<String, dynamic>> availableCustomBadges = [];

  if (await AppServices.instance.customBadges.hasCustomBadges(groupId)) {
    availableCustomBadges =
        await AppServices.instance.customBadges.getCustomBadges(groupId);
  }

  if (availableCustomBadges.isEmpty) {
    if (!isOwnerMounted() || !context.mounted) return;
    showDialog(
      context: context,
      builder: (c) {
        final t = c.appTokens;
        return AlertDialog(
          backgroundColor: t.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(t.cardRadius),
            side: BorderSide(color: t.border, width: t.borderWidth),
          ),
          title: Text(
            'Nenhum Troféu Disponível',
            style: TextStyle(color: t.warning),
          ),
          content: Text(
            "Você precisa criar troféus na 'Fábrica de Troféus' antes de entregá-los.",
            style: TextStyle(color: t.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text('OK', style: TextStyle(color: t.accentText)),
            ),
          ],
        );
      },
    );
    return;
  }

  if (!context.mounted) return;
  final tokens = context.appTokens;
  await showModalBottomSheet(
    context: context,
    backgroundColor: tokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
    ),
    isScrollControlled: true,
    builder: (ctx) {
      final t = ctx.appTokens;
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Entregar Prêmio',
              style: TextStyle(
                fontFamily: t.bodyFontFamily,
                color: t.warning,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Selecione o troféu que este jogador conquistou:',
              style: TextStyle(color: t.textMuted, fontSize: 14),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 300,
              child: ListView.builder(
                itemCount: availableCustomBadges.length,
                itemBuilder: (context, i) {
                  final badge = availableCustomBadges[i];
                  String? claimedByName;
                  for (final p in allPlayers) {
                    final pBadges = p['manual_badges'] as List<dynamic>? ?? [];
                    for (final b in pBadges) {
                      if (b is Map &&
                          b['id'] == badge['id'] &&
                          p['id'] != playerId) {
                        claimedByName = p['name']?.toString();
                        break;
                      }
                    }
                    if (claimedByName != null) break;
                  }

                  final bool isOwned =
                      hasManualBadge(manualBadges, badge['id']?.toString());
                  final bool isClaimed = isOwned || claimedByName != null;

                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: t.surfaceAlt,
                        borderRadius: BorderRadius.circular(t.controlRadius),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: ColorFiltered(
                          colorFilter: isClaimed
                              ? const ColorFilter.matrix([
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0, 0, 0, 1, 0,
                                ])
                              : const ColorFilter.mode(
                                  Colors.transparent,
                                  BlendMode.multiply,
                                ),
                          child: Image.asset(
                            badge['icon'],
                            errorBuilder: (c, e, s) => Icon(
                              Icons.emoji_events,
                              color: t.warning,
                            ),
                          ),
                        ),
                      ),
                    ),
                    title: Text(
                      badge['title'],
                      style: TextStyle(
                        color: isClaimed ? t.textMuted : t.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    subtitle: Text(
                      isOwned
                          ? 'Este jogador já tem este prêmio'
                          : isClaimed
                              ? 'Resgatado por $claimedByName'
                              : badge['desc'],
                      style: TextStyle(
                        color: isClaimed
                            ? t.error.withValues(alpha: 0.8)
                            : t.textMuted,
                        fontSize: 12,
                        fontStyle:
                            isClaimed ? FontStyle.italic : FontStyle.normal,
                      ),
                    ),
                    onTap: isClaimed
                        ? null
                        : () {
                            onSelectBadge(
                              badge['id'],
                              badge['icon'],
                              badge['title'],
                            );
                            Navigator.pop(ctx);
                          },
                  );
                },
              ),
            ),
          ],
        ),
      );
    },
  );
}

/// Diálogo de confirmação para remover um prêmio manual do jogador.
Future<void> showRemoveManualBadgeDialog({
  required BuildContext context,
  required String groupId,
  required String playerId,
  required int index,
  required String? badgeId,
  required VoidCallback onLocalRemove,
}) async {
  final confirmed = await showAppConfirmDialog(
    context,
    title: 'Remover Prêmio?',
    message: 'Deseja tirar este prêmio do jogador?',
    confirmLabel: 'Remover',
    cancelLabel: 'Cancelar',
    destructive: true,
  );
  if (!confirmed) return;

  // 1. Atualiza estado local imediatamente
  onLocalRemove();

  // 2. Persiste no repositório — remove por ID se disponível
  try {
    final player =
        await AppServices.instance.players.getPlayerById(playerId);
    if (player != null) {
      List<PlayerBadgeModel> updatedBadges;
      if (badgeId != null) {
        updatedBadges = player.manualBadges
            .where((b) => b.id != badgeId)
            .toList();
      } else {
        // Fallback por índice se não houver ID
        updatedBadges = List.of(player.manualBadges);
        if (index >= 0 && index < updatedBadges.length) {
          updatedBadges.removeAt(index);
        }
      }
      final updatedPlayer = player.copyWith(manualBadges: updatedBadges);
      await AppServices.instance.players.updatePlayer(updatedPlayer);
    }
  } catch (e) {
    debugPrint("Error removing badge from Supabase: $e");
  }

  // 3. Atualiza cache local SharedPreferences
  try {
    final prefs = await SharedPreferences.getInstance();
    final String playersKey = 'players_$groupId';
    if (prefs.containsKey(playersKey)) {
      final List<Map<String, dynamic>> loadedPlayers =
          List<Map<String, dynamic>>.from(
        jsonDecode(prefs.getString(playersKey)!),
      );
      final int pIndex = loadedPlayers.indexWhere(
        (p) => (p['id'] ?? '').toString() == playerId,
      );
      if (pIndex != -1) {
        final List badges =
            List.from(loadedPlayers[pIndex]['manual_badges'] ?? []);
        if (badgeId != null) {
          badges.removeWhere((b) => b is Map && b['id'] == badgeId);
        } else if (index >= 0 && index < badges.length) {
          badges.removeAt(index);
        }
        loadedPlayers[pIndex]['manual_badges'] = badges;
        await prefs.setString(playersKey, jsonEncode(loadedPlayers));
      }
    }
  } catch (e) {
    debugPrint("Error updating local cache: $e");
  }
}
