import '../models/dashboard_summary.dart';
import '../services/api_client.dart';

/// Repository handling fleet dashboard summary data from the Spring Boot backend.
class DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepository({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient();

  /// Fetches the aggregated dashboard summary from `GET /api/dashboard/summary`.
  Future<DashboardSummary> getSummary() async {
    final response = await _apiClient.get('/api/dashboard/summary');

    if (response is Map<String, dynamic>) {
      return DashboardSummary.fromJson(response);
    }

    throw const FormatException(
      'Unexpected response format: Expected a JSON object for dashboard summary.',
    );
  }
}

