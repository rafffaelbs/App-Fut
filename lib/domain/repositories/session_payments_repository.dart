import '../../models/session_payment_model.dart';

/// Interface de persistência do controle de pagamento por pelada (Item 5).
///
/// - **App pessoal:** `PrefsSessionPaymentsRepository` (só no celular, sem Supabase).
/// - **Peladex:** `LocalSessionPaymentsRepository` (SQLite/Drift, entra no `.db`).
/// - **Site (`web_readonly`):** `null` em `AppServices` (nada de pagamento aparece).
abstract class SessionPaymentsRepository {
  Future<SessionPaymentData?> load(String sessionId);
  Future<void> save(SessionPaymentData data);
  Future<void> delete(String sessionId);
}
