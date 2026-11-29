import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Observable authentication state for routing and UI guards.
abstract interface class AuthStateListenable implements Listenable {
  bool get isAuthenticated;
}

/// Narrow contract for HTTP clients that attach bearer tokens and clear
/// expired sessions on 401 responses.
abstract interface class TokenProvider {
  String? get token;
  Future<void> clear();
}

/// Write contract for persisting or clearing session credentials.
abstract interface class SessionStore {
  Future<void> save(String token, int expiresInSeconds);
  Future<void> clear();
}

/// Holds the JWT for the current session. Persisted so a page refresh keeps you
/// signed in. The password is never stored; only the token and its expiry.
class AuthSession extends ChangeNotifier
    implements AuthStateListenable, TokenProvider, SessionStore {
  static final AuthSession instance = AuthSession();

  AuthSession({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  final Future<SharedPreferences> Function() _prefsProvider;

  static const _tokenKey = 'auth_token';
  static const _expiryKey = 'auth_expiry_ms';

  String? _token;
  int? _expiryMs;

  @override
  String? get token => isAuthenticated ? _token : null;

  @override
  bool get isAuthenticated =>
      _token != null &&
      _expiryMs != null &&
      DateTime.now().millisecondsSinceEpoch < _expiryMs!;

  /// Call once at startup, before the router is used.
  Future<void> load() async {
    final prefs = await _prefsProvider();
    _token = prefs.getString(_tokenKey);
    _expiryMs = prefs.getInt(_expiryKey);
    if (!isAuthenticated) {
      await clear();
    }
  }

  @override
  Future<void> save(String token, int expiresInSeconds) async {
    _token = token;
    _expiryMs = DateTime.now()
        .add(Duration(seconds: expiresInSeconds))
        .millisecondsSinceEpoch;
    final prefs = await _prefsProvider();
    await prefs.setString(_tokenKey, _token!);
    await prefs.setInt(_expiryKey, _expiryMs!);
    notifyListeners();
  }

  @override
  Future<void> clear() async {
    final had = _token != null;
    _token = null;
    _expiryMs = null;
    final prefs = await _prefsProvider();
    await prefs.remove(_tokenKey);
    await prefs.remove(_expiryKey);
    if (had) notifyListeners();
  }
}