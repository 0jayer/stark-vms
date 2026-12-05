import 'package:flutter/foundation.dart';

import 'session_storage.dart';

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

/// Holds the JWT for the current tab session. Backed by browser
/// `sessionStorage` on Web so a page refresh keeps you signed in, while
/// closing the tab clears the session.
class AuthSession extends ChangeNotifier
    implements AuthStateListenable, TokenProvider, SessionStore {
  AuthSession({KeyValueStorage? storage})
    : _storage = storage ?? createDefaultSessionStorage();

  final KeyValueStorage _storage;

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
    _token = _storage.read(_tokenKey);
    final rawExpiry = _storage.read(_expiryKey);
    _expiryMs = rawExpiry == null ? null : int.tryParse(rawExpiry);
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
    _storage.write(_tokenKey, _token!);
    _storage.write(_expiryKey, _expiryMs.toString());
    notifyListeners();
  }

  @override
  Future<void> clear() async {
    final had = _token != null;
    _token = null;
    _expiryMs = null;
    _storage.remove(_tokenKey);
    _storage.remove(_expiryKey);
    if (had) notifyListeners();
  }
}