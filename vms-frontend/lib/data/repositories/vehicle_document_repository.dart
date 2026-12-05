import 'dart:typed_data';

import '../models/vehicle_document.dart';
import '../services/api_client.dart';

/// Repository handling vehicle document upload, listing, download, and deletion.
class VehicleDocumentRepository {
  final ApiClient _apiClient;

  VehicleDocumentRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// `GET /api/vehicles/{vehicleId}/documents`.
  Future<List<VehicleDocument>> getByVehicle(int vehicleId) async {
    final response = await _apiClient.get('/api/vehicles/$vehicleId/documents');

    if (response is List) {
      return response
          .map((item) => VehicleDocument.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw const FormatException(
      'Unexpected response format: Expected a JSON array of documents.',
    );
  }

  /// `POST /api/vehicles/{vehicleId}/documents` (multipart/form-data).
  Future<VehicleDocument> uploadDocument({
    required int vehicleId,
    required DocumentType documentType,
    required DateTime expiryDate,
    String? title,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    final fields = <String, String>{
      'documentType': documentType.backendValue,
      'expiryDate': VehicleDocument.formatDate(expiryDate),
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
    };

    final response = await _apiClient.postMultipart(
      '/api/vehicles/$vehicleId/documents',
      fields: fields,
      fileField: 'file',
      fileBytes: fileBytes,
      fileName: fileName,
    );
    return VehicleDocument.fromJson(response as Map<String, dynamic>);
  }

  /// `GET /api/documents/{id}/download`.
  Future<Uint8List> downloadDocumentBytes(int id) {
    return _apiClient.getBytes('/api/documents/$id/download');
  }

  /// `DELETE /api/documents/{id}`.
  Future<void> deleteDocument(int id) async {
    await _apiClient.delete('/api/documents/$id');
  }
}

