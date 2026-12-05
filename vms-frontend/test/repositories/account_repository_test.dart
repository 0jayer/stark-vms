import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/repositories/account_repository.dart';
import 'package:vms_frontend/data/services/api_client.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic getResponse;
  String? lastPath;

  @override
  Future<dynamic> get(String path) async {
    lastPath = path;
    return getResponse;
  }
}

void main() {
  test('AccountRepository getAccount parses JSON object', () async {
    final client = _FakeApiClient()
      ..getResponse = {'id': 7, 'username': 'jdoe', 'email': 'jdoe@example.com'};
    final repo = AccountRepository(apiClient: client);

    final account = await repo.getAccount();

    expect(client.lastPath, '/api/account');
    expect(account.id, 7);
    expect(account.username, 'jdoe');
    expect(account.email, 'jdoe@example.com');
  });

  test('AccountRepository getAccount throws FormatException on non-map response', () async {
    final client = _FakeApiClient()..getResponse = [];
    final repo = AccountRepository(apiClient: client);

    await expectLater(repo.getAccount(), throwsA(isA<FormatException>()));
  });
}

