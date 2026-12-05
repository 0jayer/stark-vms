import '../models/paged_response.dart';
import '../models/vehicle.dart';
import '../services/api_client.dart';

/// Repository handling vehicle data operations from the Spring Boot backend.
///
/// Encapsulates all API interaction so ViewModels and views never perform raw HTTP calls.
class VehicleRepository {
  final ApiClient _apiClient;

  VehicleRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetches a paginated, filtered, and sorted page of vehicles from `GET /api/vehicles`.
  Future<PagedResponse<Vehicle>> getVehiclesPage({
    String? search,
    VehicleStatus? status,
    String? type,
    int page = 0,
    int size = 10,
    String sortBy = 'id',
    String sortDir = 'desc',
  }) async {
    final queryParams = <String, String>{
      'page': page.toString(),
      'size': size.toString(),
      'sortBy': sortBy,
      'sortDir': sortDir,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (status != null) 'status': status.toBackendString(),
      if (type != null && type.trim().isNotEmpty) 'type': type.trim(),
    };

    final uri = Uri(path: '/api/vehicles', queryParameters: queryParams);
    final response = await _apiClient.get(uri.toString());

    if (response is Map<String, dynamic>) {
      return PagedResponse.fromJson(response, Vehicle.fromJson);
    }

    throw const FormatException(
      'Unexpected response format: Expected a paged JSON object of vehicles.',
    );
  }

  /// Fetches the vehicle list from `GET /api/vehicles` (supports paged or array responses).
  Future<List<Vehicle>> getVehicles() async {
    final response = await _apiClient.get('/api/vehicles?size=100');

    if (response is Map<String, dynamic> && response['content'] is List) {
      return (response['content'] as List)
          .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    if (response is List) {
      return response
          .map((item) => Vehicle.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw const FormatException(
      'Unexpected response format: Expected a JSON array or paged response of vehicles.',
    );
  }

  /// `GET /api/vehicles/{id}`. Throws ApiException on failure.
  Future<Vehicle> getVehicle(int id) async {
    final response = await _apiClient.get('/api/vehicles/$id');
    return Vehicle.fromJson(response as Map<String, dynamic>);
  }

  /// `POST /api/vehicles`. Throws ApiException on 400/409/network errors.
  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    final response = await _apiClient.post('/api/vehicles', _body(vehicle));
    return Vehicle.fromJson(response as Map<String, dynamic>);
  }

  /// `PUT /api/vehicles/{id}`. Throws ApiException on 400/404/409/network errors.
  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    final response = await _apiClient.put(
      '/api/vehicles/${vehicle.id}',
      _body(vehicle),
    );
    return Vehicle.fromJson(response as Map<String, dynamic>);
  }

  /// `PATCH /api/vehicles/{vehicleId}/driver`. Passing `null` unassigns the driver.
  Future<Vehicle> assignDriver(int vehicleId, int? driverId) async {
    final response = await _apiClient.patch(
      '/api/vehicles/$vehicleId/driver',
      {'driverId': driverId},
    );
    return Vehicle.fromJson(response as Map<String, dynamic>);
  }

  /// `DELETE /api/vehicles/{id}`.
  Future<void> deleteVehicle(int id) async {
    await _apiClient.delete('/api/vehicles/$id');
  }

  /// Request body per the backend contract: the model's JSON without read-only fields.
  Map<String, dynamic> _body(Vehicle vehicle) {
    final json = vehicle.toJson();
    json.remove('id');
    json.remove('driverName');
    return json;
  }
}
