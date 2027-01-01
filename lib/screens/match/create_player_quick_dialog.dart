import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../services/group_bootstrap.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';
import '../../utils/friendly_error.dart';
import '../../utils/rating_calculator.dart';
import '../../utils/whatsapp_list_parser.dart';
import '../../widgets/player/player_audio_picker_dialog.dart';
import '../../widgets/shared/icon_picker_modal.dart';
import '../../widgets/shared/player_image.dart';

/// Diálogo para criar jogador na hora (nome obrigatório e único no grupo,
/// ícone opcional e som de gol opcional apenas quando `features.hasGoalSounds`).
///
/// Funciona offline via `AppServices.instance.players.createGhostPlayer`.
/// Retorna o mapa do jogador criado no formato usado pela `MatchScreen`,
/// ou `null` se cancelado.
Future<Map<String, dynamic>?> showCreatePlayerQuickDialog({
  required BuildContext context,
  required String groupId,
  required List<Map<String, dynamic>> existingPlayers,
  String? initialName,
  bool isAdmin = false,
}) {
  return showDialog<Map<String, dynamic>>(
    context: context,
    builder: (ctx) => _CreatePlayerQuickDialog(
      groupId: groupId,
      existingPlayers: existingPlayers,
      initialName: initialName,
      isAdmin: isAdmin,
    ),
  );
}

class _CreatePlayerQuickDialog extends StatefulWidget {
  final String groupId;
  final List<Map<String, dynamic>> existingPlayers;
  final String? initialName;
  final bool isAdmin;

  const _CreatePlayerQuickDialog({
    required this.groupId,
    required this.existingPlayers,
    this.initialName,
    this.isAdmin = false,
  });

  @override
  State<_CreatePlayerQuickDialog> createState() =>
      _CreatePlayerQuickDialogState();
}

class _CreatePlayerQuickDialogState extends State<_CreatePlayerQuickDialog> {
  late final TextEditingController _nameController;
  String? _selectedIcon;
  String? _selectedGoalSound;
  String? _errorText;
  bool _saving = false;

  bool get _hasGoalSounds => AppServices.instance.features.hasGoalSounds;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.initialName != null
          ? cleanWhatsappDisplayName(widget.initialName!)
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  bool _isNameAlreadyUsed(String name) {
    final norm = normalizeWhatsappName(name);
    if (norm.isEmpty) return false;
    return widget.existingPlayers.any(
      (p) => normalizeWhatsappName((p['name'] ?? '').toString()) == norm,
    );
  }

  Future<void> _submit() async {
    if (_saving) return;
    final rawName = cleanWhatsappDisplayName(_nameController.text);
    if (rawName.isEmpty) {
      setState(() => _errorText = 'Digite o nome do jogador.');
      return;
    }
    if (_isNameAlreadyUsed(rawName)) {
      setState(() => _errorText = 'Já existe um jogador com esse nome no grupo.');
      return;
    }

    setState(() {
      _errorText = null;
      _saving = true;
    });

    try {
      final created = await AppServices.instance.players.createGhostPlayer(
        groupId: widget.groupId,
        name: rawName,
        avatarUrl: _selectedIcon,
      );

      if (_hasGoalSounds &&
          _selectedGoalSound != null &&
          _selectedGoalSound!.isNotEmpty) {
        try {
          await AppServices.instance.players.setGoalSound(
            playerId: created.id,
            audioFileName: _selectedGoalSound,
          );
        } catch (_) {
          // Criação offline continua válida mesmo se o som não subir agora.
        }
      }

      unawaited(
        GroupBootstrap.refreshLocalSnapshot(widget.groupId)
            .catchError((_) => false),
      );

      final playerMap = <String, dynamic>{
        'id': created.id,
        'player_id': created.id,
        'name': created.name,
        'icon': created.avatarUrl ?? _selectedIcon,
        'avatar_url': created.avatarUrl ?? _selectedIcon,
        'goal_sound_url': _hasGoalSounds ? _selectedGoalSound : null,
        'rating': kRatingBase,
        'overall': 50,
        'totalGames': 0,
      };

      if (mounted) {
        Navigator.of(context).pop(playerMap);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _errorText = friendlyError(e, acao: 'criar o jogador');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final takenIcons = widget.existingPlayers
        .map((p) => (p['icon'] ?? p['avatar_url'])?.toString())
        .where((i) => i != null && i.isNotEmpty && i != _selectedIcon)
        .cast<String>()
        .toList();

    final selectedSoundLabels = _selectedGoalSound == null
        ? const <String>[]
        : parseGoalSounds(_selectedGoalSound).map(getGoalAudioLabel).toList();

    return AlertDialog(
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        side: BorderSide(color: tokens.border, width: tokens.borderWidth),
      ),
      title: Text(
        'Criar jogador',
        style: TextStyle(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: GestureDetector(
                onTap: _saving
                    ? null
                    : () {
                        showIconPickerModal(
                          context: context,
                          takenIcons: takenIcons,
                          currentIcon: _selectedIcon,
                          groupId: widget.groupId,
                          isAdmin: widget.isAdmin,
                          onSelected: (path) {
                            setState(() => _selectedIcon = path);
                          },
                        );
                      },
                child: Column(
                  children: [
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tokens.surfaceAlt,
                            border: Border.all(
                              color: tokens.border,
                              width: 1.5,
                            ),
                          ),
                          child: _selectedIcon != null &&
                                  _selectedIcon!.isNotEmpty
                              ? ClipOval(
                                  child: Padding(
                                    padding: const EdgeInsets.all(6),
                                    child: PlayerImage(
                                      icon: _selectedIcon,
                                      fit: BoxFit.contain,
                                      fallback: Icon(
                                        Icons.person_outline,
                                        color: tokens.textMuted,
                                        size: 28,
                                      ),
                                    ),
                                  ),
                                )
                              : Icon(
                                  Icons.person_outline,
                                  color: tokens.textMuted,
                                  size: 28,
                                ),
                        ),
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: tokens.accent,
                          ),
                          child: Icon(
                            Icons.add,
                            size: 14,
                            color: tokens.onAccent,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ícone (opcional)',
                      style: TextStyle(color: tokens.textMuted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('quick_create_player_name_field'),
              controller: _nameController,
              autofocus: true,
              enabled: !_saving,
              textCapitalization: TextCapitalization.words,
              style: TextStyle(color: tokens.textPrimary),
              decoration: InputDecoration(
                labelText: 'Nome do jogador',
                labelStyle: TextStyle(color: tokens.textMuted),
                errorText: _errorText,
                filled: true,
                fillColor: tokens.surfaceAlt,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(color: tokens.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                  borderSide: BorderSide(color: tokens.accent, width: 1.5),
                ),
              ),
              onChanged: (_) {
                if (_errorText != null) {
                  setState(() => _errorText = null);
                }
              },
              onSubmitted: (_) => _submit(),
            ),
            if (_hasGoalSounds) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('quick_create_goal_sound_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textPrimary,
                  side: BorderSide(color: tokens.border),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                  ),
                ),
                icon: Icon(
                  Icons.music_note_rounded,
                  size: 18,
                  color: tokens.accentText,
                ),
                label: Text(
                  selectedSoundLabels.isEmpty
                      ? 'Som de gol (opcional)'
                      : 'Som: ${selectedSoundLabels.join(', ')}',
                  overflow: TextOverflow.ellipsis,
                ),
                onPressed: _saving
                    ? null
                    : () {
                        showGoalAudioPickerModal(
                          context: context,
                          currentGoalSoundUrl: _selectedGoalSound,
                          onSaveGoalSound: (sound) {
                            if (mounted) {
                              setState(() => _selectedGoalSound = sound);
                            }
                          },
                        );
                      },
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(null),
          child: Text('Cancelar', style: TextStyle(color: tokens.textMuted)),
        ),
        ElevatedButton(
          key: const Key('quick_create_player_save_button'),
          style: ElevatedButton.styleFrom(
            backgroundColor: tokens.accent,
            foregroundColor: tokens.onAccent,
          ),
          onPressed: _saving ? null : _submit,
          child: _saving
              ? SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.onAccent,
                  ),
                )
              : const Text(
                  'Criar e adicionar',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}
