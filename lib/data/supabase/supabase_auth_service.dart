import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import '../../domain/services/auth_service.dart';
import '../../services/pending_join_store.dart';

class SupabaseAuthService implements AuthService {
  final SupabaseClient? _providedClient;
  final Stream<AuthState>? _authStateStreamOverride;
  final StreamController<void> _updatesController =
      StreamController<void>.broadcast();
  StreamSubscription<AuthState>? _authStateSub;
  Object? _lastForwardedError;

  SupabaseAuthService({
    SupabaseClient? client,
    Stream<AuthState>? authStateStreamOverride,
  })  : _providedClient = client,
        _authStateStreamOverride = authStateStreamOverride;

  SupabaseClient get _client => _providedClient ?? SupabaseConfig.client;

  Stream<AuthState> get _rawAuthStream =>
      _authStateStreamOverride ?? _client.auth.onAuthStateChange;

  void _ensureUpdatesSubscription() {
    if (_authStateSub != null) return;
    _authStateSub = _rawAuthStream.listen(
      (_) {
        if (!_updatesController.isClosed) {
          _updatesController.add(null);
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        // Falha de rede ao renovar a sessão enviada pelo gotrue no stream:
        // ignorar para não mostrar SnackBar indevido.
        if (error is AuthRetryableFetchException) return;
        // Só repassar erros de autenticação (ex.: retorno OAuth do Google).
        if (error is! AuthException) return;
        if (identical(error, _lastForwardedError)) return;
        _lastForwardedError = error;
        if (!_updatesController.isClosed) {
          _updatesController.addError(
            AppAuthException(
              translateAuthError(error.message, isLinking: true),
            ),
            stackTrace,
          );
        }
      },
    );
  }

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  String? get currentUserEmail => _client.auth.currentUser?.email;

  @override
  bool get isSignedIn => _client.auth.currentSession != null;

  @override
  bool get hasGoogleIdentity {
    final user = _client.auth.currentUser;
    if (user == null) return false;
    final identities = user.identities;
    if (identities != null &&
        identities.any((i) => i.provider.toLowerCase() == 'google')) {
      return true;
    }
    final appMeta = user.appMetadata;
    final provider = appMeta['provider']?.toString().toLowerCase();
    if (provider == 'google') return true;
    final providers = appMeta['providers'];
    if (providers is List &&
        providers.any((p) => p.toString().toLowerCase() == 'google')) {
      return true;
    }
    return false;
  }

  @override
  Stream<bool> get signedInChanges => _client.auth.onAuthStateChange
      .handleError((_) {})
      .map((data) => data.session != null)
      .distinct();

  @override
  Stream<void> get authStateUpdates {
    _ensureUpdatesSubscription();
    return _updatesController.stream;
  }

  static String translateAuthError(String raw, {bool isLinking = false}) {
    final lower = raw.toLowerCase();
    if (lower.contains('identity_already_exists') ||
        lower.contains('identity is already linked') ||
        lower.contains('already linked') ||
        (isLinking &&
            (lower.contains('already exists') ||
                lower.contains('already registered') ||
                lower.contains('already associated')))) {
      return 'Essa conta Google já está em outro cadastro. Fale com o organizador.';
    }
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'E-mail ou senha incorretos.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Confirme seu e-mail antes de entrar.';
    }
    if (lower.contains('user already registered') ||
        lower.contains('already been registered')) {
      return 'Este e-mail já está cadastrado. Tente entrar na aba Entrar.';
    }
    if (lower.contains('password should be at least') ||
        lower.contains('weak password')) {
      return 'A senha deve ter pelo menos 6 caracteres.';
    }
    if (lower.contains('invalid email') ||
        lower.contains('unable to validate email')) {
      return 'Digite um e-mail válido.';
    }
    if (lower.contains('rate limit') || lower.contains('too many requests')) {
      return 'Muitas tentativas. Aguarde um momento e tente novamente.';
    }
    if (lower.contains('network') ||
        lower.contains('socket') ||
        lower.contains('failed host lookup')) {
      return 'Sem conexão com a internet. Tente novamente.';
    }
    return raw;
  }

  @override
  Future<void> signIn(String email, String password) async {
    try {
      await _client.auth.signInWithPassword(
        email: email.trim(),
        password: password.trim(),
      );
    } on AuthException catch (e) {
      throw AppAuthException(translateAuthError(e.message));
    }
  }

  @override
  Future<void> signUp(String email, String password) async {
    try {
      await _client.auth.signUp(
        email: email.trim(),
        password: password.trim(),
      );
    } on AuthException catch (e) {
      throw AppAuthException(translateAuthError(e.message));
    }
  }

  @override
  Future<void> signInWithGoogle({String? redirectTo}) async {
    try {
      final targetRedirect =
          redirectTo ?? (kIsWeb ? null : AuthService.androidRedirectUrl);
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: targetRedirect,
        authScreenLaunchMode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
    } on AuthException catch (e) {
      throw AppAuthException(translateAuthError(e.message));
    }
  }

  @override
  Future<void> linkGoogleIdentity({String? redirectTo}) async {
    try {
      final targetRedirect =
          redirectTo ?? (kIsWeb ? null : AuthService.androidRedirectUrl);
      await _client.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: targetRedirect,
        authScreenLaunchMode: kIsWeb
            ? LaunchMode.platformDefault
            : LaunchMode.externalApplication,
      );
    } on AuthException catch (e) {
      throw AppAuthException(
        translateAuthError(e.message, isLinking: true),
      );
    }
  }

  @override
  Future<void> refreshSession() async {
    try {
      await _client.auth.refreshSession();
    } catch (_) {
      // Falha silenciosa ao atualizar sessão (ex.: offline ou sem sessão)
    }
  }

  @override
  Future<void> signOut() async {
    try {
      final userId = currentUserId;
      await PendingJoinStore.clear(userId);
      await _client.auth.signOut();
    } on AuthException catch (e) {
      throw AppAuthException(translateAuthError(e.message));
    }
  }
}
