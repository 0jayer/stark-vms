import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/app/config.dart';
import 'package:vms_frontend/data/services/api_client.dart';

void main() {
  group('AppConfig', () {
    test('fromEnvironment uses default values when API_BASE_URL is unset', () {
      final config = AppConfig.fromEnvironment();

      expect(config.apiBaseUrl, AppConfig.defaultBaseUrl);
      expect(config.requestTimeout, AppConfig.defaultRequestTimeout);
    });

    test('normalizeBaseUrl strips trailing slashes and whitespace', () {
      expect(
        AppConfig.normalizeBaseUrl('  https://api.example.com///  '),
        'https://api.example.com',
      );
      expect(
        AppConfig.normalizeBaseUrl('http://localhost:8080/'),
        'http://localhost:8080',
      );
    });

    test('normalizeBaseUrl falls back to defaultBaseUrl when blank', () {
      expect(AppConfig.normalizeBaseUrl('   '), AppConfig.defaultBaseUrl);
      expect(AppConfig.normalizeBaseUrl('/'), AppConfig.defaultBaseUrl);
    });

    test('copyWith overrides only provided fields', () {
      const original = AppConfig(
        apiBaseUrl: 'https://api.example.com',
        requestTimeout: Duration(seconds: 5),
      );

      final updatedUrl = original.copyWith(apiBaseUrl: 'https://staging.example.com');
      expect(updatedUrl.apiBaseUrl, 'https://staging.example.com');
      expect(updatedUrl.requestTimeout, const Duration(seconds: 5));

      final updatedTimeout = original.copyWith(requestTimeout: const Duration(seconds: 20));
      expect(updatedTimeout.apiBaseUrl, 'https://api.example.com');
      expect(updatedTimeout.requestTimeout, const Duration(seconds: 20));
    });
  });

  group('ApiClient config injection', () {
    test('uses injected AppConfig values', () {
      const config = AppConfig(
        apiBaseUrl: 'https://custom.example.com',
        requestTimeout: Duration(seconds: 25),
      );

      final client = ApiClient(config: config);
      addTearDown(client.close);

      expect(client.baseUrl, 'https://custom.example.com');
      expect(client.timeout, const Duration(seconds: 25));
    });
  });
}

