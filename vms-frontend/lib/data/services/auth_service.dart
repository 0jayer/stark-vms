import 'api_client.dart';
import 'auth_session.dart';

/// Calls auth endpoints on /api/auth/* and manages session token persistence.
class AuthService {
  final ApiClient _client;
  final SessionStore _session;

  AuthService({required this._client, required this._session});

  /// Throws ApiException on 400/401/network errors.
  Future<void> login(String username, String password) async {
    final response = await _client.post('/api/auth/login', {
      'username': username.trim(),
      'password': password,
    });
    await _saveTokenFromResponse(response);
  }

  /// Registers a new user without starting an authenticated session.
  /// Throws ApiException on 400/409/network errors.
  Future<void> signup({
    required String username,
    required String email,
    required String password,
  }) async {
    await _client.post('/api/auth/signup', {
      'username': username.trim(),
      'email': email.trim().toLowerCase(),
      'password': password,
    });
  }

  /// Requests a 6-digit password reset code for [email].
  /// Throws ApiException on 400/network errors.
  Future<void> forgotPassword(String email) async {
    await _client.post('/api/auth/forgot-password', {
      'email': email.trim().toLowerCase(),
    });
  }

  /// Resets the password for [email] using the 6-digit [code].
  /// Throws ApiException on 400/network errors.
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    await _client.post('/api/auth/reset-password', {
      'email': email.trim().toLowerCase(),
      'code': code.trim(),
      'newPassword': newPassword,
    });
  }

  Future<void> _saveTokenFromResponse(dynamic response) async {
    final map = response as Map<String, dynamic>;
    await _session.save(
      map['token'] as String,
      (map['expiresIn'] as num).toInt(),
    );
  }

  Future<void> logout() => _session.clear();
}