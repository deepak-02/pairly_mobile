import '../../core/api/api_client.dart';
import '../../core/api/secure_token_store.dart';
import '../../core/cache/authenticated_image_cache.dart';
import '../../core/cache/session_cache.dart';
import '../../core/errors/app_failure.dart';
import '../../utils/input_validators.dart';
import 'models/auth_user.dart';

typedef FirebaseSignInHook =
    Future<void> Function(String email, String password);
typedef FirebaseSignOutHook = Future<void> Function();

class AuthRepository {
  AuthRepository({
    required this._apiClient,
    required this._tokenStore,
    required this._sessionCache,
    required this._imageCache,
    this._onFirebaseSignIn,
    this._onFirebaseSignOut,
  });

  final ApiClient _apiClient;
  final SecureTokenStore _tokenStore;
  final SessionCache _sessionCache;
  final AuthenticatedImageCache _imageCache;
  final FirebaseSignInHook? _onFirebaseSignIn;
  final FirebaseSignOutHook? _onFirebaseSignOut;

  AuthUser? _currentUser;

  /// Restores a stored session from the backend, or falls back to cached display state offline.
  Future<AuthUser?> restoreSession() async {
    final stored = await _tokenStore.read();
    if (stored == null) return null;

    await _imageCache.setActiveUid(stored.uid);
    try {
      final data = await _apiClient.request('GET', '/profiles/me');
      final user = AuthUser.fromBackend(data, fallbackEmail: stored.email);
      _currentUser = user;
      if (user.profileComplete) {
        await _sessionCache.saveProfile(user.uid, data);
      }
      return user;
    } on AppFailure catch (failure) {
      if (failure.type == FailureType.unauthorized) {
        await _clearLocalSession();
        return null;
      }
      if (failure.type == FailureType.network) {
        final cached = _sessionCache.readProfile(stored.uid);
        if (cached != null && cached['profileComplete'] == true) {
          _currentUser = AuthUser(
            uid: stored.uid,
            email: stored.email,
            profileComplete: true,
          );
          return _currentUser;
        }
      }
      rethrow;
    }
  }

  /// Signs in via `POST /auth/login`, persists encrypted tokens, and syncs Firebase Client Auth.
  Future<AuthUser> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final data = await _apiClient.request(
      'POST',
      '/auth/login',
      data: {'email': normalizedEmail, 'password': password},
      authenticated: false,
    );

    final idToken = data['idToken'] as String?;
    final refreshToken = data['refreshToken'] as String?;
    final userJson = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : <String, dynamic>{};
    final uid = (userJson['uid'] as String?) ?? '';
    if (idToken == null || idToken.isEmpty || uid.isEmpty) {
      throw AppFailure.server();
    }

    // Clear any prior account's caches before binding the new UID.
    await _sessionCache.clearAll();
    await _imageCache.setActiveUid(uid);
    await _tokenStore.save(
      StoredSessionTokens(
        idToken: idToken,
        refreshToken: refreshToken,
        uid: uid,
        email: (userJson['email'] as String?) ?? normalizedEmail,
      ),
    );

    // Sync Firebase Client Auth so Firestore real-time match rules authorize `onSnapshot`.
    await _syncFirebaseClientSignIn(normalizedEmail, password);

    final user = AuthUser.fromBackend(userJson, fallbackEmail: normalizedEmail);
    if (user.profileComplete) {
      await _sessionCache.saveProfile(user.uid, userJson);
    }
    _currentUser = user;
    return user;
  }

  /// Creates an 18+ account via `POST /auth/signup`, then signs in so onboarding has a token.
  Future<AuthUser> signUp({
    required String email,
    required String password,
    required DateTime dateOfBirth,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final dobIso = InputValidators.formatIsoDate(dateOfBirth);

    await _apiClient.request(
      'POST',
      '/auth/signup',
      data: {'email': normalizedEmail, 'password': password, 'dob': dobIso},
      authenticated: false,
    );

    // `/auth/signup` intentionally returns no tokens; log in to start onboarding with Bearer auth.
    final signedIn = await signIn(email: normalizedEmail, password: password);
    _currentUser = signedIn.copyWith(
      dateOfBirth: DateTime.utc(
        dateOfBirth.year,
        dateOfBirth.month,
        dateOfBirth.day,
      ),
    );
    return _currentUser!;
  }

  /// Marks onboarding complete in session state after `POST /profiles/me` succeeds.
  Future<AuthUser> markProfileComplete() async {
    final user = _currentUser;
    if (user == null) {
      final stored = await _tokenStore.read();
      if (stored == null) throw AppFailure.unauthorized();
      _currentUser = AuthUser(
        uid: stored.uid,
        email: stored.email,
        profileComplete: true,
      );
      return _currentUser!;
    }
    _currentUser = user.copyWith(profileComplete: true);
    return _currentUser!;
  }

  /// Revokes backend refresh tokens (best-effort offline) and purges all local session state.
  Future<void> signOut() async {
    try {
      await _apiClient.request('POST', '/auth/logout');
    } catch (_) {
      // Logout must always finish locally even if offline or token already expired.
    }
    await _clearLocalSession();
  }

  Future<void> _syncFirebaseClientSignIn(String email, String password) async {
    final hook = _onFirebaseSignIn;
    if (hook == null) return;
    try {
      await hook(email, password);
    } catch (_) {
      // REST APIs continue working even if Firebase client SDK sync fails transiently.
    }
  }

  Future<void> _clearLocalSession() async {
    _currentUser = null;
    try {
      await _onFirebaseSignOut?.call();
    } catch (_) {
      // Ignore client SDK sign-out errors during cleanup.
    }
    await _tokenStore.clear();
    await _sessionCache.clearAll();
    await _imageCache.clear();
  }
}
