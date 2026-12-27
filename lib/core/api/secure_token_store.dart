import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persisted session credentials stored in platform-encrypted secure storage (never Hive).
class StoredSessionTokens {
  const StoredSessionTokens({
    required this.idToken,
    this.refreshToken,
    required this.uid,
    required this.email,
  });

  final String idToken;
  final String? refreshToken;
  final String uid;
  final String email;
}

/// Encrypted token storage backed by Android Keystore / iOS Keychain.
class SecureTokenStore {
  SecureTokenStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _kIdToken = 'pairly_id_token';
  static const _kRefreshToken = 'pairly_refresh_token';
  static const _kUid = 'pairly_uid';
  static const _kEmail = 'pairly_email';

  final FlutterSecureStorage _storage;

  Future<void> save(StoredSessionTokens tokens) async {
    await Future.wait([
      _storage.write(key: _kIdToken, value: tokens.idToken),
      if (tokens.refreshToken != null && tokens.refreshToken!.isNotEmpty)
        _storage.write(key: _kRefreshToken, value: tokens.refreshToken)
      else
        _storage.delete(key: _kRefreshToken),
      _storage.write(key: _kUid, value: tokens.uid),
      _storage.write(key: _kEmail, value: tokens.email),
    ]);
  }

  Future<StoredSessionTokens?> read() async {
    final values = await Future.wait([
      _storage.read(key: _kIdToken),
      _storage.read(key: _kRefreshToken),
      _storage.read(key: _kUid),
      _storage.read(key: _kEmail),
    ]);
    final idToken = values[0];
    final refreshToken = values[1];
    final uid = values[2];
    final email = values[3];
    if (idToken == null || idToken.isEmpty || uid == null || uid.isEmpty) {
      return null;
    }
    return StoredSessionTokens(
      idToken: idToken,
      refreshToken: refreshToken,
      uid: uid,
      email: email ?? '',
    );
  }

  Future<void> updateTokens({
    required String idToken,
    String? refreshToken,
  }) async {
    await _storage.write(key: _kIdToken, value: idToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _storage.write(key: _kRefreshToken, value: refreshToken);
    }
  }

  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: _kIdToken),
      _storage.delete(key: _kRefreshToken),
      _storage.delete(key: _kUid),
      _storage.delete(key: _kEmail),
    ]);
  }
}
