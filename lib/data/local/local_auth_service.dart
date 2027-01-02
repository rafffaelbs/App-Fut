import '../../domain/services/auth_service.dart';

/// Implementação local de [AuthService] para o app público offline.
///
/// Não há login nem múltiplas contas: o dono do aparelho é sempre considerado
/// autenticado com o identificador fixo [localOwnerId].
class LocalAuthService implements AuthService {
  static const String localOwnerId = 'local-owner';

  const LocalAuthService();

  @override
  String? get currentUserId => localOwnerId;

  @override
  String? get currentUserEmail => null;

  @override
  bool get isSignedIn => true;

  @override
  bool get hasGoogleIdentity => false;

  @override
  Stream<bool> get signedInChanges => const Stream<bool>.empty();

  @override
  Stream<void> get authStateUpdates => const Stream<void>.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signUp(String email, String password) async {}

  @override
  Future<void> signInWithGoogle({String? redirectTo}) async {}

  @override
  Future<void> linkGoogleIdentity({String? redirectTo}) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> signOut() async {}
}
