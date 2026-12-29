import 'package:flutter/material.dart';

import '../../app/app_services.dart';
import '../../constants/app_colors.dart';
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

  InputDecoration deco(String label, {String? hint}) => InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white54, fontSize: 12),
        hintStyle: const TextStyle(color: Colors.white24),
        filled: true,
        fillColor: AppColors.deepBlue.withValues(alpha: 0.6),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(
            color: AppColors.accentBlue.withValues(alpha: 0.7),
          ),
        ),
      );

  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.headerBlue,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) {
      return StatefulBuilder(
        builder: (ctx, setModal) {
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
                  style: const TextStyle(color: Colors.white),
                  decoration: deco(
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
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Valores de 0 a 100. A Nota da Comunidade é a média dos 6 atributos.',
                    style: TextStyle(color: Colors.white54, fontSize: 12),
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
                    style: const TextStyle(color: Colors.white),
                    decoration: deco(
                      'Nota da Comunidade (override, opcional)',
                      hint: 'Se preenchida, substitui a média',
                    ),
                    onChanged: (_) => setModal(() {}),
                  ),
                  const SizedBox(height: 12),
                  if (preview.isNotEmpty)
                    Text(
                      preview,
                      style: const TextStyle(
                        color: AppColors.highlightGreen,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  if (errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        errorText!,
                        style: const TextStyle(
                          color: Colors.redAccent,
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
                        child: const Text(
                          'Limpar',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: saving ? null : () => Navigator.pop(ctx),
                        child: const Text(
                          'Cancelar',
                          style: TextStyle(color: Colors.white54),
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
                          backgroundColor: AppColors.accentBlue,
                          foregroundColor: Colors.white,
                        ),
                        child: saving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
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

  // O Future do sheet completa ao dar pop, mas os TextFields seguem na árvore
  // durante a animação de saída: descartar já causa "controller used after
  // being disposed". Espera a animação terminar.
  Future.delayed(const Duration(milliseconds: 500), () {
    for (final c in ctrls.values) {
      c.dispose();
    }
    overrideCtrl.dispose();
  });
}
