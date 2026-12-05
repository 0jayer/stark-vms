import 'package:flutter/foundation.dart';

import '../../../../data/services/api_exception.dart';
import '../../../../data/services/auth_service.dart';

/// ViewModel managing user registration state and server validation errors.
class SignupViewModel extends ChangeNotifier {
  SignupViewModel({required this._authService});

  final AuthService _authService;

  bool _isSubmitting = false;
  String? _errorMessage;
  Map<String, String> _serverErrors = const {};

  /// True while a signup request is in flight.
  bool get isSubmitting => _isSubmitting;

  /// Human-readable error from the last failed signup attempt, or null.
  String? get errorMessage => _errorMessage;

  /// Field-level validation errors returned by the backend, keyed by field name.
  Map<String, String> get serverErrors => _serverErrors;

  /// Clears any previously displayed error banner and server field errors.
  void clearErrors() {
    if (_errorMessage == null && _serverErrors.isEmpty) return;
    _errorMessage = null;
    _serverErrors = const {};
    notifyListeners();
  }

  /// Registers a new account with [username], [email], and [password].
  /// Returns true on success; sets [errorMessage]/[serverErrors] and returns false on failure.
  Future<bool> signup({
    required String username,
    required String email,
    required String password,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    _serverErrors = const {};
    notifyListeners();

    try {
      await _authService.signup(
        username: username,
        email: email,
        password: password,
      );
      _isSubmitting = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isSubmitting = false;
      _errorMessage = e.message;
      _serverErrors = e.fieldErrorStrings;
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
