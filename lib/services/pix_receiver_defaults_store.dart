import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/session_payment_model.dart';

/// Salva em chave NOVA do [SharedPreferences] os dados reutilizáveis do
/// recebedor Pix (`pix_receiver_defaults_v1`): chave, nome e cidade.
class PixReceiverDefaultsStore {
  PixReceiverDefaultsStore._();

  static const String storageKey = 'pix_receiver_defaults_v1';

  static Future<PixReceiverDefaults> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const PixReceiverDefaults();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return PixReceiverDefaults.fromJson(Map<String, dynamic>.from(decoded));
      }
      return const PixReceiverDefaults();
    } catch (_) {
      return const PixReceiverDefaults();
    }
  }

  static Future<void> save(PixReceiverDefaults defaults) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(defaults.toJson()));
  }
}
