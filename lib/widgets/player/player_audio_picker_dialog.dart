import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';

/// Modal para escolher a sequência de sons de gol do jogador.
void showGoalAudioPickerModal({
  required BuildContext context,
  required String? currentGoalSoundUrl,
  required ValueChanged<String?> onSaveGoalSound,
  AudioPlayer? audioPlayer,
}) {
  String? playingFile;
  final localPlayer = audioPlayer ?? AudioPlayer();
  final ownsPlayer = audioPlayer == null;
  StreamSubscription? completeSub;
  final List<String> selectedFiles =
      List<String>.from(parseGoalSounds(currentGoalSoundUrl));

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final tokens = ctx.appTokens;
        return Material(
          color: tokens.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(tokens.cardRadius),
          ),
          clipBehavior: Clip.antiAlias,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: tokens.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                "Escolher Som de Gol",
                style: TextStyle(
                  fontFamily: tokens.bodyFontFamily,
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                "Toque nos sons na ordem desejada para criar um loop de gols (1º gol, 2º gol...).",
                style: TextStyle(color: tokens.textMuted, fontSize: 12),
              ),
              if (selectedFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.surfaceAlt,
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                    border: Border.all(
                      color: tokens.warning.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Sequência do Loop (${selectedFiles.length} ${selectedFiles.length == 1 ? 'som' : 'sons'}):",
                        style: TextStyle(
                          color: tokens.warning,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (int i = 0; i < selectedFiles.length; i++)
                            Chip(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              materialTapTargetSize:
                                  MaterialTapTargetSize.shrinkWrap,
                              backgroundColor:
                                  tokens.warning.withValues(alpha: 0.16),
                              side: BorderSide(
                                color: tokens.warning,
                                width: 0.8,
                              ),
                              label: Text(
                                "${i + 1}º ${getGoalAudioLabel(selectedFiles[i])}",
                                style: TextStyle(
                                  color: tokens.textPrimary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              deleteIcon: Icon(
                                Icons.close,
                                size: 14,
                                color: tokens.warning,
                              ),
                              onDeleted: () {
                                setModalState(() {
                                  selectedFiles.removeAt(i);
                                });
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 12),
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.4,
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: availableGoalAudios.length,
                  separatorBuilder: (_, _) =>
                      Divider(color: tokens.border, height: 1),
                  itemBuilder: (c, idx) {
                    final item = availableGoalAudios[idx];
                    final file = item['file']!;
                    final label = item['label']!;
                    final orderIndex = selectedFiles.indexOf(file);
                    final isSelected = orderIndex != -1;
                    final isPlayingThis = playingFile == file;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: IconButton(
                        icon: Icon(
                          isPlayingThis
                              ? Icons.stop_circle
                              : Icons.play_circle_fill,
                          color: tokens.accent,
                          size: 28,
                        ),
                        onPressed: () async {
                          if (isPlayingThis) {
                            await localPlayer.stop();
                            setModalState(() => playingFile = null);
                          } else {
                            await localPlayer.stop();
                            setModalState(() => playingFile = file);
                            completeSub?.cancel();
                            completeSub =
                                localPlayer.onPlayerComplete.listen((_) {
                              if (ctx.mounted) {
                                setModalState(() => playingFile = null);
                              }
                            });
                            await localPlayer.play(AssetSource('audio/$file'));
                          }
                        },
                      ),
                      title: Text(
                        label,
                        style: TextStyle(
                          color: isSelected
                              ? tokens.accentText
                              : tokens.textPrimary,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        file,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 11,
                        ),
                      ),
                      trailing: IconButton(
                        icon: isSelected
                            ? Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: tokens.accent,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  "${orderIndex + 1}º",
                                  style: TextStyle(
                                    color: tokens.onAccent,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : Icon(
                                Icons.add_circle,
                                color: tokens.accent,
                                size: 28,
                              ),
                        tooltip: isSelected
                            ? "Remover do loop"
                            : "Adicionar ao loop",
                        onPressed: () {
                          setModalState(() {
                            if (isSelected) {
                              selectedFiles.remove(file);
                            } else {
                              selectedFiles.add(file);
                            }
                          });
                        },
                      ),
                      onTap: () {
                        setModalState(() {
                          if (isSelected) {
                            selectedFiles.remove(file);
                          } else {
                            selectedFiles.add(file);
                          }
                        });
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.accent,
                    foregroundColor: tokens.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                  icon: const Icon(Icons.check, size: 20),
                  label: Text(
                    selectedFiles.isEmpty
                        ? "Usar Som Padrão"
                        : selectedFiles.length == 1
                            ? "Salvar Som Selecionado"
                            : "Salvar Loop (${selectedFiles.length} Sons)",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onSaveGoalSound(formatGoalSounds(selectedFiles));
                  },
                ),
              ),
              if (currentGoalSoundUrl != null &&
                  currentGoalSoundUrl.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: TextButton.icon(
                    style: TextButton.styleFrom(
                      foregroundColor: tokens.error,
                    ),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text("Redefinir para Padrão"),
                    onPressed: () {
                      Navigator.pop(ctx);
                      onSaveGoalSound(null);
                    },
                  ),
                ),
              ],
              ],
            ),
          ),
        );
      },
    ),
  ).whenComplete(() async {
    await completeSub?.cancel();
    if (ownsPlayer) {
      try {
        await localPlayer.stop();
        await localPlayer.dispose();
      } catch (_) {}
    }
  });
}
