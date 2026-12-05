import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/data/services/auth_service.dart';
import 'package:vms_frontend/ui/features/auth/view_models/login_view_model.dart';

class _FakeAuthService implements AuthService {
  bool shouldSucceed = true;
  Object? errorToThrow;
  String? lastUsername;
  String? lastPassword;

  @override
  Future<void> login(String username, String password) async {
    lastUsername = username;
    lastPassword = password;
    if (!shouldSucceed) {
      throw errorToThrow ?? const ApiException(message: 'Invalid credentials', statusCode: 401);
    }
  }

  @override
  Future<void> signup({
    required String username,
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> forgotPassword(String email) async {}

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {}

  @override
  Future<void> logout() async {}
}

void main() {
  test('LoginViewModel login succeeds and clears submitting state', () async {
    final fakeAuth = _FakeAuthService();
    final vm = LoginViewModel(authService: fakeAuth);

    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, isNull);

    final result = await vm.login('admin', 'secret');

    expect(result, isTrue);
    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, isNull);
    expect(fakeAuth.lastUsername, 'admin');
    expect(fakeAuth.lastPassword, 'secret');
  });

  test('LoginViewModel sets errorMessage on ApiException', () async {
    final fakeAuth = _FakeAuthService()
      ..shouldSucceed = false
      ..errorToThrow = const ApiException(message: 'Bad credentials', statusCode: 401);
    final vm = LoginViewModel(authService: fakeAuth);

    final result = await vm.login('admin', 'wrong');

    expect(result, isFalse);
    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, 'Bad credentials');
  });

  test('LoginViewModel sets generic errorMessage on unexpected error', () async {
    final fakeAuth = _FakeAuthService()
      ..shouldSucceed = false
      ..errorToThrow = StateError('unexpected');
    final vm = LoginViewModel(authService: fakeAuth);

    final result = await vm.login('admin', 'wrong');

    expect(result, isFalse);
    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, 'Something went wrong. Please try again.');
  });

  test('LoginViewModel clearError resets errorMessage', () async {
    final fakeAuth = _FakeAuthService()..shouldSucceed = false;
    final vm = LoginViewModel(authService: fakeAuth);

    await vm.login('admin', 'wrong');
    expect(vm.errorMessage, isNotNull);

    vm.clearError();
    expect(vm.errorMessage, isNull);
  });
}

