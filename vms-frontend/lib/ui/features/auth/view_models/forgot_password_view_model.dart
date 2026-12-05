import 'package:flutter/foundation.dart';

import '../../../../data/services/api_exception.dart';
import '../../../../data/services/auth_service.dart';

/// ViewModel managing the 2-step forgot-password and 6-digit code reset flow.
class ForgotPasswordViewModel extends ChangeNotifier {
  ForgotPasswordViewModel({required this._authService});

  final AuthService _authService;

  bool _isSubmitting = false;
  bool _codeSent = false;
  String _email = '';
  String? _errorMessage;
  String? _infoMessage;
  Map<String, String> _serverErrors = const {};

  /// True while a request is in flight.
  bool get isSubmitting => _isSubmitting;

  /// True once the reset code has been requested and the user is on Step 2.
  bool get codeSent => _codeSent;

  /// The normalized email address used in Step 1.
  String get email => _email;

  /// Human-readable error from the last failed request, or null.
  String? get errorMessage => _errorMessage;

  /// Informational banner (e.g. confirmation after requesting code), or null.
  String? get infoMessage => _infoMessage;

  /// Field-level validation errors returned by the backend, keyed by field name.
  Map<String, String> get serverErrors => _serverErrors;

  /// Clears error and info banners and server field errors.
  void clearErrors() {
    if (_errorMessage == null && _serverErrors.isEmpty) return;
    _errorMessage = null;
    _serverErrors = const {};
    notifyListeners();
  }

  /// Returns to Step 1 so the user can enter a different email address.
  void editEmail() {
    _codeSent = false;
    _errorMessage = null;
    _infoMessage = null;
    _serverErrors = const {};
    notifyListeners();
  }

  /// Step 1: Requests a 6-digit password reset code for [email].
  Future<bool> requestReset(String email) async {
    if (_isSubmitting) return false;

    final normalizedEmail = email.trim().toLowerCase();
    _isSubmitting = true;
    _errorMessage = null;
    _infoMessage = null;
    _serverErrors = const {};
    notifyListeners();

    try {
      await _authService.forgotPassword(normalizedEmail);
      _isSubmitting = false;
      _codeSent = true;
      _email = normalizedEmail;
      _infoMessage =
          'If an account exists for $normalizedEmail, a 6-digit reset code has been sent.';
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

  /// Step 2: Resets the password using [code] and [newPassword].
  Future<bool> resetPassword({
    required String code,
    required String newPassword,
  }) async {
    if (_isSubmitting) return false;

    _isSubmitting = true;
    _errorMessage = null;
    _serverErrors = const {};
    notifyListeners();

    try {
      await _authService.resetPassword(
        email: _email,
        code: code,
        newPassword: newPassword,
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
