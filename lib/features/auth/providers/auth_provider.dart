import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../../../data/models/user_model.dart';
import '../../../data/repositories/auth_repository.dart';

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});

final apiClientProvider = Provider<ApiClient>((ref) {
  final storage = ref.watch(secureStorageProvider);
  return ApiClient(storage: storage);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final storage = ref.watch(secureStorageProvider);
  return AuthRepository(apiClient: apiClient, storage: storage);
});

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final String? errorMessage;
  final String? errorCode;

  const AuthState({
    required this.status,
    this.user,
    this.errorMessage,
    this.errorCode,
  });

  const AuthState.initial() : this(status: AuthStatus.initial);
  const AuthState.loading() : this(status: AuthStatus.loading);
  const AuthState.authenticated(UserModel user) : this(status: AuthStatus.authenticated, user: user);
  const AuthState.unauthenticated() : this(status: AuthStatus.unauthenticated);
  const AuthState.error(String message, [String? code]) : this(status: AuthStatus.error, errorMessage: message, errorCode: code);

  bool get isAuthenticated => status == AuthStatus.authenticated && user != null;
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final ApiClient _apiClient;
  String? lastErrorCode;

  AuthNotifier(this._repository, this._apiClient) : super(const AuthState.initial()) {
    _apiClient.onSessionExpired = handleSessionExpired;
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    state = const AuthState.loading();
    try {
      final hasSession = await _repository.hasSavedSession();
      if (!hasSession) {
        state = const AuthState.unauthenticated();
        return;
      }

      final user = await _repository.getMe();
      state = AuthState.authenticated(user);
    } catch (_) {
      state = const AuthState.unauthenticated();
    }
  }

  Future<void> loadUser() => checkAuthStatus();

  Future<bool> login(String username, String password) async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      final user = await _repository.login(username: username, password: password);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return false;
    }
  }

  Future<Map<String, dynamic>?> signup({
    required String username,
    required String password,
    required String displayName,
    required String email,
    required String dateOfBirth,
    String? referralCode,
  }) async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      final res = await _repository.signup(
        username: username,
        password: password,
        displayName: displayName,
        email: email,
        dateOfBirth: dateOfBirth,
        referralCode: referralCode,
      );
      state = const AuthState.unauthenticated();
      return res;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return null;
    }
  }

  Future<bool> verifyEmail({required String username, required String code}) async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      final user = await _repository.verifyEmail(username: username, code: code);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return false;
    }
  }

  Future<void> resendVerification(String username) async {
    await _repository.resendVerification(username);
  }

  Future<String?> requestEmailLoginOtp(String email) async {
    lastErrorCode = null;
    try {
      return await _repository.requestEmailLoginOtp(email);
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return null;
    }
  }

  Future<bool> verifyEmailLoginOtp({
    required String email,
    required String code,
  }) async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      final user = await _repository.verifyEmailLoginOtp(email: email, code: code);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return false;
    }
  }

  Future<String?> updateIdentity({
    required String username,
    required String displayName,
  }) async {
    try {
      final updated = await _repository.updateIdentity(
        username: username,
        displayName: displayName,
      );
      state = AuthState.authenticated(updated);
      return null;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      return apiErr.message;
    }
  }

  Future<void> forgotPassword(String username) async {
    await _repository.forgotPassword(username);
  }

  Future<void> resetPassword({
    required String username,
    required String code,
    required String newPassword,
  }) async {
    await _repository.resetPassword(
      username: username,
      code: code,
      newPassword: newPassword,
    );
  }

  Future<bool> signInWithGoogle() async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      GoogleSignInAccount? account;
      const serverCid = AppConfig.googleServerClientId;
      if (serverCid.isNotEmpty) {
        try {
          final googleSignIn = GoogleSignIn(
            scopes: const ['email', 'profile'],
            serverClientId: serverCid,
          );
          account = await googleSignIn.signIn();
        } catch (_) {
          // Fallback without serverClientId (uses Android OAuth client + accessToken,
          // avoiding ApiException: 10 when Play Services rejects serverClientId).
          final fallbackSignIn = GoogleSignIn(
            scopes: const ['email', 'profile'],
          );
          account = await fallbackSignIn.signIn();
        }
      } else {
        final googleSignIn = GoogleSignIn(
          scopes: const ['email', 'profile'],
        );
        account = await googleSignIn.signIn();
      }

      if (account == null) {
        state = const AuthState.unauthenticated();
        return false;
      }

      final auth = await account.authentication;
      final idToken = auth.idToken ?? '';
      final accessToken = auth.accessToken ?? '';
      final credential = idToken.isNotEmpty ? idToken : accessToken;
      if (credential.isEmpty) {
        state = const AuthState.error(
          'Google Sign-In did not return a credential. Verify SHA-1 in Google Cloud.',
        );
        return false;
      }
      return await loginWithGoogle(credential);
    } catch (e) {
      state = AuthState.error('Google Sign-In failed: $e');
      return false;
    }
  }

  Future<bool> loginWithGoogle(String credential) async {
    state = const AuthState.loading();
    lastErrorCode = null;
    try {
      final user = await _repository.loginWithGoogle(credential);
      state = AuthState.authenticated(user);
      return true;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      lastErrorCode = apiErr.code;
      state = AuthState.error(apiErr.message, apiErr.code);
      return false;
    }
  }

  Future<String?> deleteAccount({required String password}) async {
    try {
      await _repository.deleteAccount(password: password);
      state = const AuthState.unauthenticated();
      return null;
    } catch (e) {
      final apiErr = e is ApiException ? e : ApiException(e.toString());
      return apiErr.message;
    }
  }

  Future<void> logout() async {
    state = const AuthState.loading();
    await _repository.logout();
    state = const AuthState.unauthenticated();
  }

  void handleSessionExpired() {
    state = const AuthState.unauthenticated();
  }

  void updateUser(UserModel updatedUser) {
    if (state.isAuthenticated) {
      state = AuthState.authenticated(updatedUser);
    }
  }

  void applyXpSnapshot({
    required int xp,
    int? level,
    int? xpIntoLevel,
    int? xpForNextLevel,
  }) {
    final current = state.user;
    if (state.isAuthenticated && current != null) {
      state = AuthState.authenticated(
        current.copyWith(
          xp: xp,
          level: level ?? current.level,
          xpIntoLevel: xpIntoLevel ?? current.xpIntoLevel,
          xpForNextLevel: xpForNextLevel ?? current.xpForNextLevel,
        ),
      );
    }
  }

  Future<bool> updateArenaWaitlist(bool enabled) async {
    final saved = await _repository.updatePreferences(arenaWaitlist: enabled);
    final current = state.user;
    if (state.isAuthenticated && current != null) {
      final json = current.toJson()
        ..['username'] = current.username
        ..['needs_profile_setup'] = current.needsProfileSetup
        ..['arena_waitlist'] = saved;
      state = AuthState.authenticated(UserModel.fromJson(json));
    }
    return saved;
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  final apiClient = ref.watch(apiClientProvider);
  return AuthNotifier(repository, apiClient);
});
