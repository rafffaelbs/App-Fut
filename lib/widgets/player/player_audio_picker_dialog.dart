import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';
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
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.headerBlue,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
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
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const Text(
                "Escolher Som de Gol",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                "Toque nos sons na ordem desejada para criar um loop de gols (1º gol, 2º gol...).",
                style: TextStyle(color: Colors.white54, fontSize: 12),
              ),
              if (selectedFiles.isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.deepBlue.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(10),
                    border:
                        Border.all(color: Colors.amber.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Sequência do Loop (${selectedFiles.length} ${selectedFiles.length == 1 ? 'som' : 'sons'}):",
                        style: const TextStyle(
                          color: Colors.amber,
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
                                  Colors.amber.withValues(alpha: 0.2),
                              side: const BorderSide(
                                color: Colors.amber,
                                width: 0.8,
                              ),
                              label: Text(
                                "${i + 1}º ${getGoalAudioLabel(selectedFiles[i])}",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              deleteIcon: const Icon(
                                Icons.close,
                                size: 14,
                                color: Colors.amber,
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
                  separatorBuilder: (_, __) =>
                      const Divider(color: Colors.white10, height: 1),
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
                          color: Colors.amber,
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
                          color: isSelected ? Colors.amber : Colors.white,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      subtitle: Text(
                        file,
                        style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 11,
                        ),
                      ),
                      trailing: IconButton(
                        icon: isSelected
                            ? Container(
                                width: 28,
                                height: 28,
                                alignment: Alignment.center,
                                decoration: const BoxDecoration(
                                  color: Colors.amber,
                                  shape: BoxShape.circle,
                                ),
                                child: Text(
                                  "${orderIndex + 1}º",
                                  style: const TextStyle(
                                    color: Colors.black,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.add_circle,
                                color: Colors.amber,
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
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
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
                      foregroundColor: Colors.redAccent,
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
