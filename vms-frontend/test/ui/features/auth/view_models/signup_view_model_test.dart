import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/data/services/auth_service.dart';
import 'package:vms_frontend/ui/features/auth/view_models/signup_view_model.dart';

class _FakeAuthService implements AuthService {
  bool shouldSucceed = true;
  Object? errorToThrow;
  String? lastUsername;
  String? lastEmail;
  String? lastPassword;

  @override
  Future<void> signup({
    required String username,
    required String email,
    required String password,
  }) async {
    lastUsername = username;
    lastEmail = email;
    lastPassword = password;
    if (!shouldSucceed) {
      throw errorToThrow ??
          const ApiException(
            message: 'Validation failed',
            statusCode: 400,
            fieldErrors: {'email': 'Email is already registered'},
          );
    }
  }

  @override
  Future<void> login(String username, String password) async {}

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
  test('SignupViewModel signup succeeds and clears submitting state', () async {
    final fakeAuth = _FakeAuthService();
    final vm = SignupViewModel(authService: fakeAuth);

    final ok = await vm.signup(
      username: 'jdoe',
      email: 'jdoe@example.com',
      password: 'secret123',
    );

    expect(ok, isTrue);
    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.serverErrors, isEmpty);
    expect(fakeAuth.lastUsername, 'jdoe');
    expect(fakeAuth.lastEmail, 'jdoe@example.com');
  });

  test('SignupViewModel captures ApiException message and fieldErrors', () async {
    final fakeAuth = _FakeAuthService()..shouldSucceed = false;
    final vm = SignupViewModel(authService: fakeAuth);

    final ok = await vm.signup(
      username: 'jdoe',
      email: 'jdoe@example.com',
      password: 'secret123',
    );

    expect(ok, isFalse);
    expect(vm.isSubmitting, isFalse);
    expect(vm.errorMessage, 'Validation failed');
    expect(vm.serverErrors['email'], 'Email is already registered');

    vm.clearErrors();
    expect(vm.errorMessage, isNull);
    expect(vm.serverErrors, isEmpty);
  });

  test('SignupViewModel handles unexpected errors gracefully', () async {
    final fakeAuth = _FakeAuthService()
      ..shouldSucceed = false
      ..errorToThrow = StateError('boom');
    final vm = SignupViewModel(authService: fakeAuth);

    final ok = await vm.signup(
      username: 'jdoe',
      email: 'jdoe@example.com',
      password: 'secret123',
    );

    expect(ok, isFalse);
    expect(vm.errorMessage, 'Something went wrong. Please try again.');
  });
}

