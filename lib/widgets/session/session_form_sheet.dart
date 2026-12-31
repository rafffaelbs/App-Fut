import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../../models/session_model.dart';
import '../../services/coringa_config_store.dart';
import '../../theme/app_theme_tokens.dart';

/// Opens the create/edit bottom sheet for a [SessionModel].
///
/// Doesn't touch SharedPreferences -- it only builds/updates the [SessionModel] and hands it
/// over via [onSubmit]. When [existing] is provided, it edits the session; otherwise,
/// cria uma nova (mantendo `id`, `status` e demais chaves legadas).
///
/// A configuração local de coringa (SH11) é informada por [initialCoringaConfig] e
/// devolvida por [onCoringaConfigSubmit] antes de [onSubmit] ser chamado.
Future<void> showSessionFormSheet(
  BuildContext context, {
  SessionModel? existing,
  required ValueChanged<SessionModel> onSubmit,
  CoringaConfig? initialCoringaConfig,
  ValueChanged<CoringaConfig>? onCoringaConfigSubmit,
}) async {
  final bool isEditing = existing != null;

  final TextEditingController nameController = TextEditingController(
    text: existing?.title ?? '',
  );
  final TextEditingController playersController = TextEditingController(
    text: isEditing ? '${existing.playerCount}' : '4',
  );
  final TextEditingController timeController = TextEditingController(
    text: isEditing ? '${existing.duration}' : '8',
  );

  bool isInfiniteLimit = isEditing ? existing.hasInfiniteWinLimit : false;
  final TextEditingController winLimitController = TextEditingController(
    text: isEditing && !existing.hasInfiniteWinLimit
        ? '${existing.winLimit}'
        : '3',
  );
  bool isDraftMode = isEditing ? existing.draftMode : false;
  String streakAction = isEditing ? existing.streakAction : 'split';
  bool coringaEnabled = initialCoringaConfig?.enabled ?? false;
  int coringaMaxPerTeam = (initialCoringaConfig?.maxPerTeam ?? 1) < 1
      ? 1
      : (initialCoringaConfig?.maxPerTeam ?? 1);

  DateTime selectedDate = existing?.dateTime ?? DateTime.now();
  final TextEditingController dateController = TextEditingController(
    text: _formatDate(selectedDate),
  );

  final tokens = context.appTokens;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: tokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(tokens.cardRadius),
      ),
    ),
    builder: (BuildContext ctx) {
      return StatefulBuilder(
        builder: (BuildContext context, StateSetter setModalState) {
          final tokens = context.appTokens;
          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom,
              left: 24,
              right: 24,
              top: 24,
            ),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? "Editar Pelada" : "Nova Pelada / Sessão",
                  style: TextStyle(
                    fontFamily: tokens.bodyFontFamily,
                    color: tokens.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                _formSectionTitle(tokens, 'Básico'),
                const SizedBox(height: 8),
                _formField(
                  tokens: tokens,
                  controller: nameController,
                  label: "Nome (ex: Pelada 12/03)",
                ),
                const SizedBox(height: 16),
                _dateField(
                  tokens: tokens,
                  controller: dateController,
                  onTap: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2100),
                      builder: (BuildContext context, Widget? child) {
                        final t = context.appTokens;
                        final scheme = t.isDark
                            ? ColorScheme.dark(
                                primary: t.accent,
                                onPrimary: t.onAccent,
                                surface: t.surface,
                                onSurface: t.textPrimary,
                              )
                            : ColorScheme.light(
                                primary: t.accent,
                                onPrimary: t.onAccent,
                                surface: t.surface,
                                onSurface: t.textPrimary,
                              );
                        return Theme(
                          data: Theme.of(context).copyWith(colorScheme: scheme),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setModalState(() {
                        selectedDate = picked;
                        dateController.text = _formatDate(picked);
                      });
                    }
                  },
                ),
                const SizedBox(height: 24),
                _formSectionTitle(tokens, 'Partida'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _formField(
                        tokens: tokens,
                        controller: playersController,
                        label: "Jogadores por Time",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _formField(
                        tokens: tokens,
                        controller: timeController,
                        label: "Tempo (minutos)",
                        keyboardType: TextInputType.number,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _formField(
                        tokens: tokens,
                        controller: winLimitController,
                        label: "Limite de Vitórias Seguidas",
                        keyboardType: TextInputType.number,
                        enabled: !isInfiniteLimit,
                        dimmed: isInfiniteLimit,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Checkbox(
                          value: isInfiniteLimit,
                          activeColor: tokens.accent,
                          onChanged: (bool? val) {
                            setModalState(() {
                              isInfiniteLimit = val ?? false;
                            });
                          },
                        ),
                        Text(
                          "Sem limite",
                          style: TextStyle(color: tokens.textMuted, fontSize: 12),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!isInfiniteLimit) ...[
                  Text(
                    "Ação ao Atingir Limite",
                    style: TextStyle(color: tokens.textMuted, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  _segmentedButton(
                    tokens: tokens,
                    options: const [
                      SegmentedOption('split', 'Dividir Vencedor'),
                      SegmentedOption('dual_exit', 'Ambos Saem'),
                    ],
                    selectedValue: streakAction,
                    onChanged: (String value) {
                      setModalState(() => streakAction = value);
                    },
                  ),
                ],
                const SizedBox(height: 24),
                _formSectionTitle(tokens, 'Coringa'),
                const SizedBox(height: 4),
                // SH11: modo draft fica desativado/escondido na UI sem apagar
                // o código (_segmentedSelector permanece abaixo para uso futuro).
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: tokens.accent,
                  title: Text(
                    "Coringa",
                    style: TextStyle(color: tokens.textPrimary, fontSize: 15),
                  ),
                  subtitle: Text(
                    "Fila própria e jogador extra por time",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: coringaEnabled,
                  onChanged: (bool value) {
                    setModalState(() => coringaEnabled = value);
                  },
                ),
                if (coringaEnabled) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Coringas entram em fila separada para completar os times sem atrapalhar a fila normal.',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 12,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Máximo de coringas por time',
                          style: TextStyle(
                            color: tokens.textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        decoration: BoxDecoration(
                          color: tokens.surfaceAlt,
                          borderRadius:
                              BorderRadius.circular(tokens.controlRadius),
                          border: Border.all(
                            color: tokens.border,
                            width: tokens.borderWidth,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              key: const Key('coringa_max_decrement'),
                              tooltip: 'Diminuir',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.remove,
                                size: 18,
                                color: coringaMaxPerTeam > 1
                                    ? tokens.textPrimary
                                    : tokens.textMuted.withValues(alpha: 0.4),
                              ),
                              onPressed: coringaMaxPerTeam > 1
                                  ? () => setModalState(
                                        () => coringaMaxPerTeam--,
                                      )
                                  : null,
                            ),
                            SizedBox(
                              width: 32,
                              child: Text(
                                '$coringaMaxPerTeam',
                                key: const Key('coringa_max_value'),
                                textAlign: TextAlign.center,
                                style: tokens.numberStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: tokens.textPrimary,
                                ),
                              ),
                            ),
                            IconButton(
                              key: const Key('coringa_max_increment'),
                              tooltip: 'Aumentar',
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                Icons.add,
                                size: 18,
                                color: tokens.textPrimary,
                              ),
                              onPressed: () => setModalState(
                                () => coringaMaxPerTeam++,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: tokens.accent,
                      foregroundColor: tokens.onAccent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(tokens.controlRadius),
                      ),
                    ),
                    onPressed: () {
                      if (nameController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Preencha o nome!")),
                        );
                        return;
                      }

                      final coringaConfig = CoringaConfig(
                        enabled: coringaEnabled,
                        maxPerTeam: coringaMaxPerTeam < 1 ? 1 : coringaMaxPerTeam,
                      );
                      onCoringaConfigSubmit?.call(coringaConfig);

                      onSubmit(_buildSession(
                        existing: existing,
                        title: nameController.text.trim(),
                        date: dateController.text.trim(),
                        selectedDate: selectedDate,
                        playerCount: int.tryParse(playersController.text) ?? 5,
                        duration: int.tryParse(timeController.text) ?? 8,
                        winLimit: isInfiniteLimit
                            ? 0
                            : (int.tryParse(winLimitController.text) ?? 3),
                        streakAction: streakAction,
                        draftMode: isDraftMode,
                      ));
                      Navigator.pop(context);
                    },
                    child: Text(
                      isEditing ? "SALVAR ALTERAÇÕES" : "CRIAR",
                      style: TextStyle(
                        color: tokens.onAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
              ),
            ),
          );
        },
      );
    },
  );
}

SessionModel _buildSession({
  required SessionModel? existing,
  required String title,
  required String date,
  required DateTime selectedDate,
  required int playerCount,
  required int duration,
  required int winLimit,
  required String streakAction,
  required bool draftMode,
}) {
  final bool isEditing = existing != null;
  return SessionModel(
    id: isEditing
        ? existing.id
        : 'session_${title.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '_')}_${const Uuid().v4().substring(0, 4)}',
    groupId: existing?.groupId ?? '', // actually filled in sessions_screen.dart before saving
    title: title,
    sessionDate: selectedDate,
    status: isEditing ? existing.status : SessionModel.statusInProgress,
    playerCount: playerCount,
    durationMinutes: duration,
    winLimit: winLimit,
    streakAction: streakAction,
    draftMode: draftMode,
  );
}

String _formatDate(DateTime date) {
  return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
}

Widget _formSectionTitle(AppThemeTokens tokens, String title) {
  return Text(
    title.toUpperCase(),
    style: TextStyle(
      color: tokens.accentText,
      fontSize: 12,
      fontWeight: FontWeight.bold,
      letterSpacing: 1.0,
    ),
  );
}

Widget _formField({
  required AppThemeTokens tokens,
  required TextEditingController controller,
  required String label,
  TextInputType? keyboardType,
  bool enabled = true,
  bool dimmed = false,
}) {
  return TextField(
    controller: controller,
    enabled: enabled,
    keyboardType: keyboardType,
    style: TextStyle(color: dimmed ? tokens.textMuted : tokens.textPrimary),
    decoration: InputDecoration(
      labelText: label,
      labelStyle: TextStyle(color: tokens.textMuted),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: tokens.accent, width: 2),
      ),
    ),
  );
}

Widget _dateField({
  required AppThemeTokens tokens,
  required TextEditingController controller,
  required VoidCallback onTap,
}) {
  return TextField(
    controller: controller,
    readOnly: true,
    style: TextStyle(color: tokens.textPrimary),
    decoration: InputDecoration(
      labelText: "Data",
      labelStyle: TextStyle(color: tokens.textMuted),
      enabledBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: tokens.border),
      ),
      focusedBorder: UnderlineInputBorder(
        borderSide: BorderSide(color: tokens.accent, width: 2),
      ),
      suffixIcon: Icon(
        Icons.calendar_month,
        color: tokens.accent,
      ),
    ),
    onTap: onTap,
  );
}

class SegmentedOption {
  final String value;
  final String label;
  const SegmentedOption(this.value, this.label);
}

Widget _segmentedButton({
  required AppThemeTokens tokens,
  required List<SegmentedOption> options,
  required String selectedValue,
  required ValueChanged<String> onChanged,
}) {
  return Container(
    width: double.infinity,
    height: 40,
    decoration: BoxDecoration(
      color: tokens.surfaceAlt,
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      border: Border.all(color: tokens.border, width: tokens.borderWidth),
    ),
    child: Row(
      children: options.map((option) {
        final bool selected = option.value == selectedValue;
        return Expanded(
          child: GestureDetector(
            onTap: () => onChanged(option.value),
            child: Container(
              decoration: BoxDecoration(
                color: selected ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                option.label,
                style: TextStyle(
                  color: selected ? tokens.onAccent : tokens.textMuted,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        );
      }).toList(),
    ),
  );
}

// ignore: unused_element
Widget _segmentedSelector({
  required AppThemeTokens tokens,
  required bool selectedValue,
  required ValueChanged<bool> onChanged,
}) {
  return Container(
    width: double.infinity,
    height: 40,
    decoration: BoxDecoration(
      color: tokens.surfaceAlt,
      borderRadius: BorderRadius.circular(tokens.controlRadius),
      border: Border.all(color: tokens.border, width: tokens.borderWidth),
    ),
    child: Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(false),
            child: Container(
              decoration: BoxDecoration(
                color: !selectedValue ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                "Sorteio",
                style: TextStyle(
                  color: !selectedValue ? tokens.onAccent : tokens.textMuted,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        Expanded(
          child: GestureDetector(
            onTap: () => onChanged(true),
            child: Container(
              decoration: BoxDecoration(
                color: selectedValue ? tokens.accent : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
              alignment: Alignment.center,
              child: Text(
                "Draft (Capitães) - Beta",
                style: TextStyle(
                  color: selectedValue ? tokens.onAccent : tokens.textMuted,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}