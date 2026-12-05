import 'dart:convert';
import 'dart:typed_data';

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

    test('postMultipart sends multipart POST with fields and file bytes', () async {
      late http.BaseRequest capturedRequest;
      final mockHttp = MockClient.streaming((request, _) async {
        capturedRequest = request;
        final bodyBytes = utf8.encode(jsonEncode({'id': 10, 'fileName': 'doc.pdf'}));
        return http.StreamedResponse(
          Stream.value(bodyBytes),
          201,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: mockHttp,
      );

      final result = await client.postMultipart(
        '/api/vehicles/1/documents',
        fields: {'documentType': 'INSURANCE', 'expiryDate': '2027-05-01'},
        fileField: 'file',
        fileBytes: [1, 2, 3],
        fileName: 'doc.pdf',
      );

      expect(capturedRequest.method, 'POST');
      expect(
        capturedRequest.url.toString(),
        'http://localhost:8080/api/vehicles/1/documents',
      );
      expect(result, {'id': 10, 'fileName': 'doc.pdf'});
    });

    test('getBytes returns raw response bytes on 200', () async {
      final mockHttp = MockClient((request) async {
        return http.Response.bytes(Uint8List.fromList([10, 20, 30]), 200);
      });

      final client = ApiClient(
        baseUrl: 'http://localhost:8080',
        httpClient: mockHttp,
      );

      final bytes = await client.getBytes('/api/documents/10/download');

      expect(bytes, Uint8List.fromList([10, 20, 30]));
    });
  });
}

