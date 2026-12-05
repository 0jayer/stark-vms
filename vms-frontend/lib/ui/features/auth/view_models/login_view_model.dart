import 'package:flutter/foundation.dart';

import '../../../../data/services/api_exception.dart';
import '../../../../data/services/auth_service.dart';

/// ViewModel managing authentication state and login submission for the login view.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel({required this._authService});

  final AuthService _authService;

  bool _isSubmitting = false;
  String? _errorMessage;

  /// True while a login request is in flight.
  bool get isSubmitting => _isSubmitting;

  /// Human-readable error from the last failed login attempt, or null.
  String? get errorMessage => _errorMessage;

  /// Clears any previously displayed error message.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  /// Attempts to sign in with [username] and [password].
  /// Returns true on success; sets [errorMessage] and returns false on failure.
  Future<bool> login(String username, String password) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _authService.login(username, password);
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      notifyListeners();
      return false;
    } catch (_) {
      _isSubmitting = false;
      _errorMessage = 'Something went wrong. Please try again.';
      notifyListeners();
      return false;
    }
  }
}

