import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/attribute_labels.dart';
import '../../utils/overall_calculator.dart';

/// Modal administrativo para editar os 6 atributos da comunidade (e override).
Future<void> showEditCommunityAttributesModal({
  required BuildContext context,
  required String groupId,
  required String playerId,
  required String playerName,
  required CommunityAttributes currentCommunity,
  required double nota,
  required ValueChanged<CommunityAttributes> onSaved,
}) async {
  final Map<String, TextEditingController> ctrls = {
    for (final k in kAttributeKeys)
      k: TextEditingController(
        text: currentCommunity.valueOf(k)?.toString() ?? '',
      ),
  };
  final overrideCtrl = TextEditingController(
    text: currentCommunity.ratingOverride != null
        ? currentCommunity.ratingOverride!.toString()
        : '',
  );
  bool saving = false;
  String? errorText;

  // Lê o formulário. Retorna null (e preenche errorText) se houver valor inválido.
  CommunityAttributes? readForm(void Function(String?) setError) {
    final Map<String, int?> vals = {};
    for (final k in kAttributeKeys) {
      final txt = ctrls[k]!.text.trim();
      if (txt.isEmpty) {
        vals[k] = null;
        continue;
      }
      final v = int.tryParse(txt);
      if (v == null || v < 0 || v > 100) {
        setError('${attributeLabel(k)}: use um número inteiro de 0 a 100.');
        return null;
      }
      vals[k] = v;
    }
    double? ov;
    final ovTxt = overrideCtrl.text.trim().replaceAll(',', '.');
    if (ovTxt.isNotEmpty) {
      ov = double.tryParse(ovTxt);
      if (ov == null || ov < 0 || ov > 100) {
        setError('Nota da comunidade (override): use um valor de 0 a 100.');
        return null;
      }
    }
    setError(null);
    return CommunityAttributes(
      pac: vals['pac'],
      sho: vals['sho'],
      pas: vals['pas'],
      dri: vals['dri'],
      def: vals['def'],
      phy: vals['phy'],
      ratingOverride: ov,
    );
  }

  InputDecoration deco(AppThemeTokens tokens, String label, {String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: TextStyle(color: tokens.textMuted, fontSize: 12),
        hintStyle: TextStyle(color: tokens.textMuted.withValues(alpha: 0.6)),
        filled: true,
        fillColor: tokens.surfaceAlt,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(
            color: tokens.border,
            width: tokens.borderWidth,
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(
            color: tokens.border,
            width: tokens.borderWidth,
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          borderSide: BorderSide(color: tokens.accent),
        ),
      );

  final sheetTokens = context.appTokens;
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: sheetTokens.surface,
    shape: RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(sheetTokens.cardRadius)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModal) {
          final tokens = ctx.appTokens;
          // Prévia ao vivo (sem salvar nada)
          String preview = '';
          final draft = readForm((_) {});
          if (draft != null) {
            final c = draft.communityRating;
            final ov = calculateOverall(appRating10: nota, community: draft);
            preview = c != null
                ? 'Nota da Comunidade: ${c.toStringAsFixed(1)}  →  Overall: $ov'
                : 'Preencha os 6 atributos (ou o override) para calcular a Nota da Comunidade. Overall agora: $ov';
          }

          Widget field(String k) => Expanded(
                child: TextField(
                  controller: ctrls[k],
                  keyboardType: TextInputType.number,
                  style: TextStyle(color: tokens.textPrimary),
                  decoration: deco(
                    tokens,
                    '${attributeLabel(k)} · ${kAttributeDescriptions[k]}',
                  ),
                  onChanged: (_) => setModal(() {}),
                ),
              );

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Atributos da comunidade · $playerName',
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textPrimary,
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Valores de 0 a 100. A Nota da Comunidade é a média dos 6 atributos.',
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    field('pac'),
                    const SizedBox(width: 10),
                    field('dri'),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    field('sho'),
                    const SizedBox(width: 10),
                    field('def'),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    field('pas'),
                    const SizedBox(width: 10),
                    field('phy'),
                  ]),
                  const SizedBox(height: 10),
                  TextField(
                    controller: overrideCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(color: tokens.textPrimary),
                    decoration: deco(
                      tokens,
                      'Nota da Comunidade (override, opcional)',
                      hint: 'Se preenchida, substitui a média',
                    ),
                    onChanged: (_) => setModal(() {}),
                  ),
                  const SizedBox(height: 12),
                  if (preview.isNotEmpty)
                    Text(
                      preview,
                      style: TextStyle(
                        color: tokens.success,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        errorText!,
                        style: TextStyle(
                          color: tokens.error,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      TextButton(
                        onPressed: saving
                            ? null
                            : () {
                                for (final c in ctrls.values) {
                                  c.clear();
                                }
                                overrideCtrl.clear();
                                setModal(() {});
                              },
                        child: Text(
                          'Limpar',
                          style: TextStyle(color: tokens.error),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: Text(
                          'Cancelar',
                          style: TextStyle(color: tokens.textMuted),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: saving
                            ? null
                            : () async {
                                final attrs = readForm((e) => errorText = e);
                                if (attrs == null) {
                                  setModal(() {});
                                  return;
                                }
                                setModal(() => saving = true);
                                try {
                                  final updated = await AppServices
                                      .instance.players
                                      .setCommunityAttributes(
                                    groupId: groupId,
                                    playerId: playerId,
                                    attributes: attrs,
                                  );
                                  onSaved(updated.community);
                                  if (ctx.mounted) Navigator.pop(ctx);
                                } catch (e) {
                                  errorText = 'Erro ao salvar: $e';
                                  setModal(() => saving = false);
                                }
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: tokens.accent,
                          foregroundColor: tokens.onAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                        child: saving
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: tokens.onAccent,
                                ),
                              )
                            : const Text('Salvar'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );

  Future.delayed(const Duration(milliseconds: 500), () {
    for (final c in ctrls.values) {
      c.dispose();
    }
    overrideCtrl.dispose();
  });
}
