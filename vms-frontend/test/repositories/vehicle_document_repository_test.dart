import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/vehicle_document.dart';
import 'package:vms_frontend/data/repositories/vehicle_document_repository.dart';
import 'package:vms_frontend/data/services/api_client.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic getResponse;
  dynamic multipartResponse;
  Uint8List bytesResponse = Uint8List(0);
  String? lastMethod;
  String? lastPath;
  Map<String, String>? lastFields;
  String? lastFileName;

  @override
  Future<dynamic> get(String path) async {
    lastMethod = 'GET';
    lastPath = path;
    return getResponse;
  }

  @override
  Future<dynamic> postMultipart(
    String path, {
    required Map<String, String> fields,
    required String fileField,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    lastMethod = 'POST_MULTIPART';
    lastPath = path;
    lastFields = fields;
    lastFileName = fileName;
    return multipartResponse;
  }

  @override
  Future<Uint8List> getBytes(String path) async {
    lastMethod = 'GET_BYTES';
    lastPath = path;
    return bytesResponse;
  }

  @override
  Future<dynamic> delete(String path) async {
    lastMethod = 'DELETE';
    lastPath = path;
    return null;
  }
}

Map<String, dynamic> _docJson(int id) => {
  'id': id,
  'vehicleId': 1,
  'vehicleNumber': 'STK-V-1',
  'documentType': 'INSURANCE',
  'title': 'Annual Policy',
  'fileName': 'insurance.pdf',
  'contentType': 'application/pdf',
  'fileSize': 1024,
  'expiryDate': '2027-05-01',
  'expiryStatus': 'VALID',
  'uploadedAt': '2026-05-01T10:00:00Z',
};

void main() {
  late _FakeApiClient api;
  late VehicleDocumentRepository repo;

  setUp(() {
    api = _FakeApiClient();
    repo = VehicleDocumentRepository(apiClient: api);
  });

  group('VehicleDocumentRepository', () {
    test('getByVehicle parses JSON list', () async {
      api.getResponse = [_docJson(1), _docJson(2)];

      final docs = await repo.getByVehicle(1);

      expect(api.lastPath, '/api/vehicles/1/documents');
      expect(docs, hasLength(2));
      expect(docs.first.documentType, DocumentType.insurance);
      expect(docs.first.expiryStatus, DocumentExpiryStatus.valid);
    });

    test('uploadDocument sends multipart fields and file', () async {
      api.multipartResponse = _docJson(10);

      final doc = await repo.uploadDocument(
        vehicleId: 1,
        documentType: DocumentType.insurance,
        expiryDate: DateTime(2027, 5, 1),
        title: 'Annual Policy',
        fileBytes: [1, 2, 3],
        fileName: 'insurance.pdf',
      );

      expect(api.lastMethod, 'POST_MULTIPART');
      expect(api.lastPath, '/api/vehicles/1/documents');
      expect(api.lastFields, {
        'documentType': 'INSURANCE',
        'expiryDate': '2027-05-01',
        'title': 'Annual Policy',
      });
      expect(api.lastFileName, 'insurance.pdf');
      expect(doc.id, 10);
    });

    test('downloadDocumentBytes fetches bytes from /api/documents/{id}/download', () async {
      api.bytesResponse = Uint8List.fromList([7, 8, 9]);

      final bytes = await repo.downloadDocumentBytes(5);

      expect(api.lastMethod, 'GET_BYTES');
      expect(api.lastPath, '/api/documents/5/download');
      expect(bytes, Uint8List.fromList([7, 8, 9]));
    });

    test('deleteDocument sends DELETE to /api/documents/{id}', () async {
      await repo.deleteDocument(4);

      expect(api.lastMethod, 'DELETE');
      expect(api.lastPath, '/api/documents/4');
    });
  });
}

