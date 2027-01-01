import 'dart:convert';

import '../../domain/repositories/session_payments_repository.dart';
import '../../models/session_payment_model.dart';
import 'app_database.dart';

/// Implementação SQLite (drift) de [SessionPaymentsRepository] para o Peladex.
/// Entra automaticamente no backup `.db`.
class LocalSessionPaymentsRepository implements SessionPaymentsRepository {
  LocalSessionPaymentsRepository(this._db);

  final AppDatabase _db;

  @override
  Future<SessionPaymentData?> load(String sessionId) async {
    if (sessionId.isEmpty) return null;
    final row = await (_db.select(_db.sessionPayments)
          ..where((t) => t.sessionId.equals(sessionId)))
        .getSingleOrNull();
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.dataJson);
      if (decoded is Map) {
        return SessionPaymentData.fromJson(Map<String, dynamic>.from(decoded));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> save(SessionPaymentData data) async {
    if (data.sessionId.isEmpty) return;
    final now = DateTime.now().toUtc().toIso8601String();
    final stamped = data.copyWith(updatedAt: now);
    await _db.into(_db.sessionPayments).insertOnConflictUpdate(
          SessionPaymentsCompanion.insert(
            sessionId: data.sessionId,
            dataJson: jsonEncode(stamped.toJson()),
            updatedAt: now,
          ),
        );
  }

  @override
  Future<void> delete(String sessionId) async {
    if (sessionId.isEmpty) return;
    await (_db.delete(_db.sessionPayments)
          ..where((t) => t.sessionId.equals(sessionId)))
        .go();
  }
}
