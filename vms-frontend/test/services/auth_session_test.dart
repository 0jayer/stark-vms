import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vms_frontend/app/config.dart';
import 'package:vms_frontend/data/services/api_client.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/data/services/auth_service.dart';
import 'package:vms_frontend/data/services/auth_session.dart';
import 'package:vms_frontend/data/services/session_storage_io.dart';

class _FakeTokenProvider implements TokenProvider {
  String? _token;
  int clearCalls = 0;

  _FakeTokenProvider([this._token]);

  @override
  String? get token => _token;

  @override
  Future<void> clear() async {
    clearCalls++;
    _token = null;
  }
}

class _FakeSessionStore implements SessionStore {
  String? savedToken;
  int? savedExpiry;
  int clearCalls = 0;

  @override
  Future<void> save(String token, int expiresInSeconds) async {
    savedToken = token;
    savedExpiry = expiresInSeconds;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    savedToken = null;
    savedExpiry = null;
  }
}

void main() {
  group('AuthSession', () {
    test('save persists token and notifies listeners, clear removes it', () async {
      final storage = InMemoryKeyValueStorage();
      final session = AuthSession(storage: storage);
      var notifications = 0;
      session.addListener(() => notifications++);

      expect(session.isAuthenticated, isFalse);
      expect(session.token, isNull);

      await session.save('jwt-123', 3600);
      expect(session.isAuthenticated, isTrue);
      expect(session.token, 'jwt-123');
      expect(notifications, 1);

      // Verify persisted via load() on a fresh instance sharing the tab storage.
      final reloaded = AuthSession(storage: storage);
      await reloaded.load();
      expect(reloaded.isAuthenticated, isTrue);
      expect(reloaded.token, 'jwt-123');

      await session.clear();
      expect(session.isAuthenticated, isFalse);
      expect(session.token, isNull);
      expect(notifications, 2);

      // Verify a fresh storage (e.g., new tab after closing) starts logged out.
      final newTab = AuthSession(storage: InMemoryKeyValueStorage());
      await newTab.load();
      expect(newTab.isAuthenticated, isFalse);
      expect(newTab.token, isNull);
    });
  });

  group('ApiClient with TokenProvider', () {
    const config = AppConfig(apiBaseUrl: 'http://localhost:8080');

    test('attaches Bearer token from TokenProvider', () async {
      String? authHeader;
      final mockHttp = MockClient((request) async {
        authHeader = request.headers['Authorization'];
        return http.Response(jsonEncode([]), 200);
      });

      final client = ApiClient(
        config: config,
        httpClient: mockHttp,
        tokenProvider: _FakeTokenProvider('secret-jwt'),
      );
      addTearDown(client.close);

      await client.get('/api/vehicles');
      expect(authHeader, 'Bearer secret-jwt');
    });

    test('clears TokenProvider on 401 for protected endpoints', () async {
      final tokenProvider = _FakeTokenProvider('expired-jwt');
      final mockHttp = MockClient(
        (_) async => http.Response('{"message":"Unauthorized"}', 401),
      );

      final client = ApiClient(
        config: config,
        httpClient: mockHttp,
        tokenProvider: tokenProvider,
      );
      addTearDown(client.close);

      await expectLater(
        client.get('/api/vehicles'),
        throwsA(isA<ApiException>()),
      );
      expect(tokenProvider.clearCalls, 1);
      expect(tokenProvider.token, isNull);
    });

    test('does not clear TokenProvider on 401 for /api/auth/login', () async {
      final tokenProvider = _FakeTokenProvider('existing-jwt');
      final mockHttp = MockClient(
        (_) async => http.Response('{"message":"Bad credentials"}', 401),
      );

      final client = ApiClient(
        config: config,
        httpClient: mockHttp,
        tokenProvider: tokenProvider,
      );
      addTearDown(client.close);

      await expectLater(
        client.post('/api/auth/login', {'username': 'u', 'password': 'p'}),
        throwsA(isA<ApiException>()),
      );
      expect(tokenProvider.clearCalls, 0);
    });
  });

  group('AuthService with SessionStore', () {
    test('login saves token to SessionStore and logout clears it', () async {
      final store = _FakeSessionStore();
      final mockHttp = MockClient(
        (_) async => http.Response(
          jsonEncode({'token': 'abc.def.ghi', 'expiresIn': 7200}),
          200,
        ),
      );
      final client = ApiClient(
        config: const AppConfig(apiBaseUrl: 'http://localhost:8080'),
        httpClient: mockHttp,
        tokenProvider: _FakeTokenProvider(),
      );
      addTearDown(client.close);

      final service = AuthService(client: client, session: store);
      await service.login(' admin ', 'secret');

      expect(store.savedToken, 'abc.def.ghi');
      expect(store.savedExpiry, 7200);

      await service.logout();
      expect(store.clearCalls, 1);
      expect(store.savedToken, isNull);
    });
  });
}

