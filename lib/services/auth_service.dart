import 'package:shared_preferences/shared_preferences.dart';

/// Exception thrown when session token storage operations fail.
///
/// Error messages intentionally omit token values to avoid leaking credentials
/// into logs or crash reports.
class AuthStorageException implements Exception {
  const AuthStorageException(this.message);

  final String message;

  @override
  String toString() => 'AuthStorageException: $message';
}

/// Provider-agnostic, web-compatible session token storage for FOGGO.
///
/// IMPORTANT: No OIDC provider has been selected or configured for FOGGO yet.
/// This service intentionally does NOT implement Google sign-in, OAuth
/// redirects, PKCE flows, or any provider-specific authentication logic.
///
/// Before calling protected FOGGO API routes (such as `/api/me`, `/api/files`,
/// `/api/folders`, `/api/uploads`, `/api/files/:id/download`, `/api/files/:id`,
/// or `/api/ai`), a dedicated OIDC provider adapter must authenticate the user
/// and supply a valid Bearer JWT to [saveAccessToken].
///
/// Uses `shared_preferences` for Flutter Web compatibility (no `dart:io`).
/// Never hardcode secrets, tokens, client IDs, or issuer URLs in this service.
class AuthService {
  AuthService({
    Future<SharedPreferences> Function()? preferencesProvider,
  }) : _preferencesProvider =
            preferencesProvider ?? SharedPreferences.getInstance;

  static const String _accessTokenKey = 'foggo_oidc_access_token';

  final Future<SharedPreferences> Function() _preferencesProvider;

  /// Persists a Bearer JWT supplied by an external OIDC provider adapter.
  ///
  /// Throws [ArgumentError] if [token] is empty or whitespace-only.
  /// Throws [AuthStorageException] if the underlying storage write fails.
  Future<void> saveAccessToken(String token) async {
    final normalized = token.trim();
    if (normalized.isEmpty) {
      throw ArgumentError('Access token must not be empty.');
    }

    try {
      final prefs = await _preferencesProvider();
      final saved = await prefs.setString(_accessTokenKey, normalized);
      if (!saved) {
        throw const AuthStorageException(
          'Unable to persist session token to local storage.',
        );
      }
    } on AuthStorageException {
      rethrow;
    } catch (_) {
      throw const AuthStorageException(
        'Failed to access local storage while saving session token.',
      );
    }
  }

  /// Retrieves the stored Bearer JWT, or `null` if no session token is stored
  /// or if local storage cannot be read.
  Future<String?> getAccessToken() async {
    try {
      final prefs = await _preferencesProvider();
      final token = prefs.getString(_accessTokenKey)?.trim();
      if (token == null || token.isEmpty) {
        return null;
      }
      return token;
    } catch (_) {
      return null;
    }
  }

  /// Clears any locally stored session token.
  ///
  /// Handles storage errors safely so sign-out does not crash the application.
  Future<void> signOut() async {
    try {
      final prefs = await _preferencesProvider();
      await prefs.remove(_accessTokenKey);
    } catch (_) {
      // Safely ignore storage errors during sign-out.
    }
  }

  /// Returns `true` if a non-empty session token is currently stored.
  ///
  /// Note: This only checks local token presence; it does not validate JWT
  /// signature, expiration, or server-side session acceptance.
  Future<bool> get hasSession async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}