import '../models/maintenance_record.dart';
import '../services/api_client.dart';

/// Repository handling vehicle maintenance record operations with the backend.
class MaintenanceRepository {
  final ApiClient _apiClient;

  MaintenanceRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetches maintenance history for [vehicleId] from `GET /api/vehicles/{id}/maintenance`.
  Future<List<MaintenanceRecord>> getByVehicle(int vehicleId) async {
    final response = await _apiClient.get('/api/vehicles/$vehicleId/maintenance');

    if (response is List) {
      return response
          .map((item) => MaintenanceRecord.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw const FormatException(
      'Unexpected response format: Expected a JSON array of maintenance records.',
    );
  }

  /// `POST /api/vehicles/{vehicleId}/maintenance`.
  Future<MaintenanceRecord> createForVehicle(
    int vehicleId,
    MaintenanceRecord record,
  ) async {
    final response = await _apiClient.post(
      '/api/vehicles/$vehicleId/maintenance',
      _body(record),
    );
    return MaintenanceRecord.fromJson(response as Map<String, dynamic>);
  }

  /// `PUT /api/maintenance/{id}`.
  Future<MaintenanceRecord> updateRecord(MaintenanceRecord record) async {
    final response = await _apiClient.put(
      '/api/maintenance/${record.id}',
      _body(record),
    );
    return MaintenanceRecord.fromJson(response as Map<String, dynamic>);
  }

  /// `DELETE /api/maintenance/{id}`.
  Future<void> deleteRecord(int id) async {
    await _apiClient.delete('/api/maintenance/$id');
  }

  Map<String, dynamic> _body(MaintenanceRecord record) {
    final json = record.toJson();
    json.remove('id');
    json.remove('vehicleId');
    json.remove('vehicleNumber');
    return json;
  }
}

