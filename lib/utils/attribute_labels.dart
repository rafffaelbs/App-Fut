import '../app/app_services.dart';
import 'overall_calculator.dart';

/// Rótulos localizados em português para os 6 atributos do card no app público
/// ("Pelada Raiz"). Personal e web continuam usando `kAttributeLabels`.
const Map<String, String> kLocalizedAttributeLabels = {
  'pac': 'RIT',
  'sho': 'FIN',
  'pas': 'PAS',
  'dri': 'DRI',
  'def': 'DEF',
  'phy': 'FIS',
};

/// Retorna o rótulo do atributo [key] respeitando
/// `AppServices.instance.features.useLocalizedCardLabels`.
///
/// Quando [localized] não é informado e `AppServices` ainda não foi inicializado
/// (ex.: testes unitários isolados), faz fallback seguro para `kAttributeLabels`.
String attributeLabel(String key, {bool? localized}) {
  final bool useLocalized = localized ??
      (AppServices.isInitialized &&
          AppServices.instance.features.useLocalizedCardLabels);
  if (useLocalized) {
    return kLocalizedAttributeLabels[key] ??
        kAttributeLabels[key] ??
        key.toUpperCase();
  }
  return kAttributeLabels[key] ?? key.toUpperCase();
}
