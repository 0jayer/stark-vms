import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vms_frontend/data/services/api_client.dart';

void main() {
  group('ApiClient.patch', () {
    test('sends PATCH request with JSON body and returns decoded response', () async {
      late http.Request capturedRequest;
      final mockHttp = MockClient((request) async {
        capturedRequest = request;
        return http.Response(
          jsonEncode({'id': 1, 'driverId': 42}),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: mockHttp,
      );

      final result = await client.patch('/api/vehicles/1/driver', {'driverId': 42});

      expect(capturedRequest.method, 'PATCH');
      expect(capturedRequest.url.toString(), 'http://localhost:8080/api/vehicles/1/driver');
      expect(jsonDecode(capturedRequest.body), {'driverId': 42});
      expect(result, {'id': 1, 'driverId': 42});
    });
  });
}

