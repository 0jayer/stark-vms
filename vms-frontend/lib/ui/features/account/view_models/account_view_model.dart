import 'package:flutter/foundation.dart';

import '../../../../data/models/user_account.dart';
import '../../../../data/repositories/account_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing the signed-in user's account profile and password changes.
class AccountViewModel extends ChangeNotifier {
  AccountViewModel({required this._accountRepository});

  final AccountRepository _accountRepository;

  UserAccount? _account;
  bool _isLoading = false;
  String? _errorMessage;

  bool _isChangingPassword = false;
  String? _passwordError;
  Map<String, String> _passwordServerErrors = const {};

  UserAccount? get account => _account;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  bool get isChangingPassword => _isChangingPassword;
  String? get passwordError => _passwordError;
  Map<String, String> get passwordServerErrors => _passwordServerErrors;

  void clearPasswordErrors() {
    if (_passwordError == null && _passwordServerErrors.isEmpty) return;
    _passwordError = null;
    _passwordServerErrors = const {};
    notifyListeners();
  }

  Future<void> loadAccount() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _account = await _accountRepository.getAccount();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Failed to load account details.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    if (_isChangingPassword) return false;

    _isChangingPassword = true;
    _passwordError = null;
    _passwordServerErrors = const {};
    notifyListeners();

    try {
      await _accountRepository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      );
      _isChangingPassword = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _isChangingPassword = false;
      _passwordError = e.message;
      _passwordServerErrors = e.fieldErrorStrings;
      notifyListeners();
      return false;
    } catch (_) {
      _isChangingPassword = false;
      _passwordError = 'Failed to update password. Please try again.';
      notifyListeners();
      return false;
    }
  }
}
