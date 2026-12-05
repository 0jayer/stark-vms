import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/services/api_client.dart';
import 'package:vms_frontend/data/services/auth_service.dart';
import 'package:vms_frontend/data/services/auth_session.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic postResponse;
  String? lastPath;
  Map<String, dynamic>? lastBody;

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    lastPath = path;
    lastBody = body;
    return postResponse;
  }
}

class _FakeSessionStore implements SessionStore {
  String? savedToken;
  int? savedExpiresIn;
  bool cleared = false;

  @override
  Future<void> save(String token, int expiresInSeconds) async {
    savedToken = token;
    savedExpiresIn = expiresInSeconds;
  }

  @override
  Future<void> clear() async {
    cleared = true;
    savedToken = null;
    savedExpiresIn = null;
  }
}

void main() {
  test('signup posts trimmed/lowercased payload without saving token', () async {
    final client = _FakeApiClient()
      ..postResponse = {
        'token': 'jwt-signup',
        'tokenType': 'Bearer',
        'expiresIn': 3600,
      };
    final session = _FakeSessionStore();
    final service = AuthService(client: client, session: session);

    await service.signup(
      username: ' jdoe ',
      email: ' JDoe@Example.COM ',
      password: 'secret123',
    );

    expect(client.lastPath, '/api/auth/signup');
    expect(client.lastBody, {
      'username': 'jdoe',
      'email': 'jdoe@example.com',
      'password': 'secret123',
    });
    expect(session.savedToken, isNull);
    expect(session.savedExpiresIn, isNull);
  });

  test('forgotPassword posts trimmed/lowercased email', () async {
    final client = _FakeApiClient();
    final session = _FakeSessionStore();
    final service = AuthService(client: client, session: session);

    await service.forgotPassword(' User@Example.com ');

    expect(client.lastPath, '/api/auth/forgot-password');
    expect(client.lastBody, {'email': 'user@example.com'});
  });

  test('resetPassword posts email, trimmed code, and newPassword', () async {
    final client = _FakeApiClient();
    final session = _FakeSessionStore();
    final service = AuthService(client: client, session: session);

    await service.resetPassword(
      email: ' User@Example.com ',
      code: ' 123456 ',
      newPassword: 'new-password',
    );

    expect(client.lastPath, '/api/auth/reset-password');
    expect(client.lastBody, {
      'email': 'user@example.com',
      'code': '123456',
      'newPassword': 'new-password',
    });
  });
}

