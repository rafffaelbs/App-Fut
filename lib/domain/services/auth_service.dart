class AppAuthException implements Exception {
  final String message;

  const AppAuthException(this.message);

  @override
  String toString() => message;
}

abstract class AuthService {
  static const String androidRedirectUrl =
      'io.github.enzzodani.appdofut://login-callback';

  String? get currentUserId;
  String? get currentUserEmail;
  bool get isSignedIn;
  bool get hasGoogleIdentity;
  Stream<bool> get signedInChanges;

  /// Emite um evento sempre que o estado de autenticação ou as identidades
  /// da conta mudam (inclusive após retorno de OAuth / linkIdentity).
  /// Erros de retorno OAuth chegam traduzidos em português como [AppAuthException].
  Stream<void> get authStateUpdates;
  Future<void> signIn(String email, String password);
  Future<void> signUp(String email, String password);
  Future<void> signInWithGoogle({String? redirectTo});
  Future<void> linkGoogleIdentity({String? redirectTo});
  Future<void> refreshSession();
  Future<void> signOut();
}
