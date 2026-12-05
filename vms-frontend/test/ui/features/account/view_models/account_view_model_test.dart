import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/user_account.dart';
import 'package:vms_frontend/data/repositories/account_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/account/view_models/account_view_model.dart';

class _FakeAccountRepository implements AccountRepository {
  UserAccount? accountToReturn;
  Object? errorToThrow;
  String? lastCurrentPassword;
  String? lastNewPassword;

  @override
  Future<UserAccount> getAccount() async {
    if (errorToThrow != null) throw errorToThrow!;
    return accountToReturn ??
        const UserAccount(id: 1, username: 'jdoe', email: 'jdoe@example.com');
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    lastCurrentPassword = currentPassword;
    lastNewPassword = newPassword;
    if (errorToThrow != null) throw errorToThrow!;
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

  test('AccountViewModel changePassword succeeds and delegates to repository', () async {
    final repo = _FakeAccountRepository();
    final vm = AccountViewModel(accountRepository: repo);

    final ok = await vm.changePassword(
      currentPassword: 'oldPassword',
      newPassword: 'newPassword1',
    );

    expect(ok, isTrue);
    expect(vm.isChangingPassword, isFalse);
    expect(vm.passwordError, isNull);
    expect(repo.lastCurrentPassword, 'oldPassword');
    expect(repo.lastNewPassword, 'newPassword1');
  });

  test('AccountViewModel changePassword captures ApiException errors', () async {
    final repo = _FakeAccountRepository()
      ..errorToThrow = const ApiException(
        message: 'Current password is incorrect',
        statusCode: 400,
      );
    final vm = AccountViewModel(accountRepository: repo);

    final ok = await vm.changePassword(
      currentPassword: 'wrongPassword',
      newPassword: 'newPassword1',
    );

    expect(ok, isFalse);
    expect(vm.isChangingPassword, isFalse);
    expect(vm.passwordError, 'Current password is incorrect');
  });
}

