import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/user_account.dart';
import 'package:vms_frontend/data/repositories/account_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/account/view_models/account_view_model.dart';

class _FakeAccountRepository implements AccountRepository {
  UserAccount? accountToReturn;
  Object? errorToThrow;

  @override
  Future<UserAccount> getAccount() async {
    if (errorToThrow != null) throw errorToThrow!;
    return accountToReturn ??
        const UserAccount(id: 1, username: 'jdoe', email: 'jdoe@example.com');
  }
}

void main() {
  test('AccountViewModel loadAccount populates account on success', () async {
    final repo = _FakeAccountRepository();
    final vm = AccountViewModel(accountRepository: repo);

    await vm.loadAccount();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.account?.username, 'jdoe');
    expect(vm.account?.email, 'jdoe@example.com');
  });

  test('AccountViewModel loadAccount captures ApiException message on failure', () async {
    final repo = _FakeAccountRepository()
      ..errorToThrow = const ApiException(message: 'Unauthorized', statusCode: 401);
    final vm = AccountViewModel(accountRepository: repo);

    await vm.loadAccount();

    expect(vm.isLoading, isFalse);
    expect(vm.account, isNull);
    expect(vm.errorMessage, 'Unauthorized');
  });
}

