import 'package:flutter/foundation.dart';

import '../../../../data/models/user_account.dart';
import '../../../../data/repositories/account_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing the signed-in user's account profile state.
class AccountViewModel extends ChangeNotifier {
  AccountViewModel({required this._accountRepository});

  final AccountRepository _accountRepository;

  UserAccount? _account;
  bool _isLoading = false;
  String? _errorMessage;

  UserAccount? get account => _account;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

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
}

