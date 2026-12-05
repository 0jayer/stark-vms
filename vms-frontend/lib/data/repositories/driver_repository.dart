import '../models/driver.dart';
import '../services/api_client.dart';

/// Repository handling driver data operations from the Spring Boot backend.
///
/// Encapsulates all API interaction so ViewModels and views never perform raw HTTP calls.
class DriverRepository {
  final ApiClient _apiClient;

  DriverRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetches the driver list from `GET /api/drivers`.
  Future<List<Driver>> getDrivers() async {
    final response = await _apiClient.get('/api/drivers');

    if (response is List) {
      return response
          .map((item) => Driver.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw const FormatException(
      'Unexpected response format: Expected a JSON array of drivers.',
    );
  }

  /// `GET /api/drivers/{id}`. Throws ApiException on failure.
  Future<Driver> getDriver(int id) async {
    final response = await _apiClient.get('/api/drivers/$id');
    return Driver.fromJson(response as Map<String, dynamic>);
  }

  /// `POST /api/drivers`. Throws ApiException on 400/409/network errors.
  Future<Driver> createDriver(Driver driver) async {
    final response = await _apiClient.post('/api/drivers', _body(driver));
    return Driver.fromJson(response as Map<String, dynamic>);
  }

  /// `PUT /api/drivers/{id}`. Throws ApiException on 400/404/409/network errors.
  Future<Driver> updateDriver(Driver driver) async {
    final response = await _apiClient.put(
      '/api/drivers/${driver.id}',
      _body(driver),
    );
    return Driver.fromJson(response as Map<String, dynamic>);
  }

  /// `DELETE /api/drivers/{id}`.
  Future<void> deleteDriver(int id) async {
    await _apiClient.delete('/api/drivers/$id');
  }

  /// Request body per the backend contract: the model's JSON without the id.
  Map<String, dynamic> _body(Driver driver) {
    final json = driver.toJson();
    json.remove('id');
    return json;
  }
}

