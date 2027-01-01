import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/repositories/session_payments_repository.dart';
import '../../models/session_payment_model.dart';

/// Implementação de [SessionPaymentsRepository] em [SharedPreferences]
/// para o app pessoal (fica só no celular de quem organiza, sem tocar no Supabase).
///
/// Chave nova: `session_payments_v1_<sessionId>`.
class PrefsSessionPaymentsRepository implements SessionPaymentsRepository {
  PrefsSessionPaymentsRepository({SharedPreferences? preferences})
      : _prefsInstance = preferences;

  final SharedPreferences? _prefsInstance;

  Future<SharedPreferences> get _prefs async =>
      _prefsInstance ?? await SharedPreferences.getInstance();

  static const String keyPrefix = 'session_payments_v1_';
  static String keyFor(String sessionId) => '$keyPrefix$sessionId';

  @override
  Future<SessionPaymentData?> load(String sessionId) async {
    if (sessionId.isEmpty) return null;
    try {
      final prefs = await _prefs;
      final raw = prefs.getString(keyFor(sessionId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return SessionPaymentData.fromJson(Map<String, dynamic>.from(decoded));
      }
      return null;
    } catch (e) {
      debugPrint('Error loading session payments: $e');
      return null;
    }
  }

  @override
  Future<void> save(SessionPaymentData data) async {
    if (data.sessionId.isEmpty) return;
    try {
      final prefs = await _prefs;
      final stamped = data.copyWith(
        updatedAt: DateTime.now().toUtc().toIso8601String(),
      );
      await prefs.setString(keyFor(data.sessionId), jsonEncode(stamped.toJson()));
    } catch (e) {
      debugPrint('Error saving session payments: $e');
    }
  }

  @override
  Future<void> delete(String sessionId) async {
    if (sessionId.isEmpty) return;
    try {
      final prefs = await _prefs;
      await prefs.remove(keyFor(sessionId));
    } catch (e) {
      debugPrint('Error deleting session payments: $e');
    }
  }
}
