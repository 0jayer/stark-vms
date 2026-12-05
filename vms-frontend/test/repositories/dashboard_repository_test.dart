import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/vehicle_document.dart';
import 'package:vms_frontend/data/repositories/dashboard_repository.dart';
import 'package:vms_frontend/data/services/api_client.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic getResponse;
  String? lastMethod;
  String? lastPath;

  @override
  Future<dynamic> get(String path) async {
    lastMethod = 'GET';
    lastPath = path;
    return getResponse;
  }
}

void main() {
  late _FakeApiClient api;
  late DashboardRepository repo;

  setUp(() {
    api = _FakeApiClient();
    repo = DashboardRepository(apiClient: api);
  });

  group('DashboardRepository', () {
    test('getSummary parses full JSON payload', () async {
      api.getResponse = {
        'totalVehicles': 10,
        'activeVehicles': 6,
        'maintenanceVehicles': 3,
        'inactiveVehicles': 1,
        'totalDrivers': 5,
        'expiredDocuments': 1,
        'expiringSoonDocuments': 2,
        'totalMaintenanceRecords': 4,
        'totalMaintenanceCost': 1250.75,
        'urgentDocuments': [
          {
            'id': 10,
            'vehicleId': 1,
            'vehicleNumber': 'ABC-123',
            'documentType': 'INSURANCE',
            'title': 'Policy',
            'fileName': 'policy.pdf',
            'contentType': 'application/pdf',
            'fileSize': 2048,
            'expiryDate': '2026-12-01',
            'expiryStatus': 'EXPIRED',
            'uploadedAt': '2026-01-01T00:00:00Z',
          },
        ],
        'recentMaintenance': [
          {
            'id': 20,
            'vehicleId': 1,
            'vehicleNumber': 'ABC-123',
            'serviceDate': '2026-11-20',
            'maintenanceType': 'Oil Change',
            'cost': 150.5,
            'workshop': 'AutoCare',
            'notes': 'Synthetic',
          },
        ],
      };

      final summary = await repo.getSummary();

      expect(api.lastMethod, 'GET');
      expect(api.lastPath, '/api/dashboard/summary');
      expect(summary.totalVehicles, 10);
      expect(summary.activeVehicles, 6);
      expect(summary.maintenanceVehicles, 3);
      expect(summary.inactiveVehicles, 1);
      expect(summary.totalDrivers, 5);
      expect(summary.expiredDocuments, 1);
      expect(summary.expiringSoonDocuments, 2);
      expect(summary.totalMaintenanceRecords, 4);
      expect(summary.totalMaintenanceCost, 1250.75);
      expect(summary.urgentDocuments, hasLength(1));
      expect(summary.urgentDocuments.first.expiryStatus, DocumentExpiryStatus.expired);
      expect(summary.recentMaintenance, hasLength(1));
      expect(summary.recentMaintenance.first.maintenanceType, 'Oil Change');
    });

    test('getSummary throws FormatException on non-map response', () async {
      api.getResponse = ['unexpected'];

      expect(() => repo.getSummary(), throwsFormatException);
    });
  });
}

