import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/data/services/auth_service.dart';
import 'package:vms_frontend/ui/features/auth/view_models/forgot_password_view_model.dart';

class _FakeAuthService implements AuthService {
  bool shouldSucceed = true;
  Object? errorToThrow;
  String? lastEmail;
  String? lastCode;
  String? lastNewPassword;

  @override
  Future<void> forgotPassword(String email) async {
    lastEmail = email;
    if (!shouldSucceed) {
      throw errorToThrow ??
          const ApiException(
            message: 'Invalid email',
            statusCode: 400,
            fieldErrors: {'email': 'Email must be valid'},
          );
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    lastEmail = email;
    lastCode = code;
    lastNewPassword = newPassword;
    if (!shouldSucceed) {
      throw errorToThrow ??
          const ApiException(
            message: 'Invalid or expired password reset code',
            statusCode: 400,
          );
    }
  }

  @override
  Future<void> login(String username, String password) async {}

  @override
  Future<void> signup({
    required String username,
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> logout() async {}
}

void main() {
  test('ForgotPasswordViewModel transitions to Step 2 and resets password', () async {
    final fakeAuth = _FakeAuthService();
    final vm = ForgotPasswordViewModel(authService: fakeAuth);

    expect(vm.codeSent, isFalse);

    final sent = await vm.requestReset(' User@Example.com ');
    expect(sent, isTrue);
    expect(vm.codeSent, isTrue);
    expect(vm.email, 'user@example.com');
    expect(vm.infoMessage, contains('user@example.com'));

    final resetOk = await vm.resetPassword(
      code: '123456',
      newPassword: 'newPassword1',
    );
    expect(resetOk, isTrue);
    expect(fakeAuth.lastEmail, 'user@example.com');
    expect(fakeAuth.lastCode, '123456');
    expect(fakeAuth.lastNewPassword, 'newPassword1');
  });

  test('ForgotPasswordViewModel editEmail returns to Step 1', () async {
    final fakeAuth = _FakeAuthService();
    final vm = ForgotPasswordViewModel(authService: fakeAuth);

    await vm.requestReset('user@example.com');
    expect(vm.codeSent, isTrue);

    vm.editEmail();
    expect(vm.codeSent, isFalse);
    expect(vm.infoMessage, isNull);
  });

  test('ForgotPasswordViewModel exposes ApiException errors on failure', () async {
    final fakeAuth = _FakeAuthService()..shouldSucceed = false;
    final vm = ForgotPasswordViewModel(authService: fakeAuth);

    final sent = await vm.requestReset('bad-email');
    expect(sent, isFalse);
    expect(vm.codeSent, isFalse);
    expect(vm.errorMessage, 'Invalid email');
    expect(vm.serverErrors['email'], 'Email must be valid');
  });
}

