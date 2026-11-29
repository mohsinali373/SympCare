import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Saved sign-in: the session token and when the server will expire it.
typedef StoredSession = ({String token, DateTime expiresAt});

/// Keeps the session across reloads in platform secure storage (Keychain,
/// Android Keystore-backed prefs, or encrypted browser storage). Storage
/// failures never block the app: it simply asks the user to sign in.
class SessionStore {
  SessionStore([FlutterSecureStorage? storage]) : _storage = storage ?? const FlutterSecureStorage();

  static const _tokenKey = 'sympcare.session.token';
  static const _expiryKey = 'sympcare.session.expiresAt';

  final FlutterSecureStorage _storage;

  Future<void> save(String token, DateTime expiresAt) async {
    try {
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _expiryKey, value: expiresAt.millisecondsSinceEpoch.toString());
    } on Exception {
      // Not persisted; the session still works until the page closes.
    }
  }

  /// The saved session, or null when none is stored or it has expired.
  Future<StoredSession?> load() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      final expiry = int.tryParse(await _storage.read(key: _expiryKey) ?? '');
      if (token == null || expiry == null) return null;
      final expiresAt = DateTime.fromMillisecondsSinceEpoch(expiry);
      if (!expiresAt.isAfter(DateTime.now())) {
        await clear();
        return null;
      }
      return (token: token, expiresAt: expiresAt);
    } on Exception {
      return null;
    }
  }

  Future<void> clear() async {
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _expiryKey);
    } on Exception {
      // Nothing stored or storage unavailable.
    }
  }
}
