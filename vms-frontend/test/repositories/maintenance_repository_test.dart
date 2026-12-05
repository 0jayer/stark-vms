import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/maintenance_record.dart';
import 'package:vms_frontend/data/repositories/maintenance_repository.dart';
import 'package:vms_frontend/data/services/api_client.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic getResponse;
  dynamic postResponse;
  dynamic putResponse;
  String? lastMethod;
  String? lastPath;
  Map<String, dynamic>? lastBody;

  @override
  Future<dynamic> get(String path) async {
    lastMethod = 'GET';
    lastPath = path;
    return getResponse;
  }

  @override
  Future<dynamic> post(String path, Map<String, dynamic> body) async {
    lastMethod = 'POST';
    lastPath = path;
    lastBody = body;
    return postResponse;
  }

  @override
  Future<dynamic> put(String path, Map<String, dynamic> body) async {
    lastMethod = 'PUT';
    lastPath = path;
    lastBody = body;
    return putResponse;
  }

  @override
  Future<dynamic> delete(String path) async {
    lastMethod = 'DELETE';
    lastPath = path;
    return null;
  }
}

Map<String, dynamic> _recordJson(int id) => {
  'id': id,
  'vehicleId': 1,
  'vehicleNumber': 'STK-V-1',
  'serviceDate': '2026-05-10',
  'maintenanceType': 'Oil Change',
  'cost': 150.5,
  'workshop': 'Apex Auto',
  'notes': 'Synthetic 5W-30',
};

void main() {
  late _FakeApiClient api;
  late MaintenanceRepository repo;

  setUp(() {
    api = _FakeApiClient();
    repo = MaintenanceRepository(apiClient: api);
  });

  group('MaintenanceRepository', () {
    test('getByVehicle parses JSON list', () async {
      api.getResponse = [_recordJson(1), _recordJson(2)];

      final records = await repo.getByVehicle(1);

      expect(api.lastMethod, 'GET');
      expect(api.lastPath, '/api/vehicles/1/maintenance');
      expect(records, hasLength(2));
      expect(records.first.cost, 150.5);
      expect(records.first.serviceDate, DateTime(2026, 5, 10));
    });

    test('getByVehicle throws FormatException on non-list response', () async {
      api.getResponse = {'unexpected': true};

      expect(() => repo.getByVehicle(1), throwsFormatException);
    });

    test('createForVehicle posts body without read-only fields', () async {
      api.postResponse = _recordJson(10);
      final input = MaintenanceRecord(
        id: 0,
        vehicleId: 1,
        vehicleNumber: 'STK-V-1',
        serviceDate: DateTime(2026, 5, 10),
        maintenanceType: 'Oil Change',
        cost: 150.5,
        workshop: 'Apex Auto',
        notes: 'Synthetic 5W-30',
      );

      final created = await repo.createForVehicle(1, input);

      expect(api.lastMethod, 'POST');
      expect(api.lastPath, '/api/vehicles/1/maintenance');
      expect(api.lastBody!.containsKey('id'), isFalse);
      expect(api.lastBody!.containsKey('vehicleId'), isFalse);
      expect(api.lastBody!.containsKey('vehicleNumber'), isFalse);
      expect(api.lastBody!['serviceDate'], '2026-05-10');
      expect(created.id, 10);
    });

    test('updateRecord sends PUT to /api/maintenance/{id}', () async {
      api.putResponse = _recordJson(7);
      final input = MaintenanceRecord(
        id: 7,
        vehicleId: 1,
        vehicleNumber: 'STK-V-1',
        serviceDate: DateTime(2026, 6, 1),
        maintenanceType: 'Brake Service',
        cost: 300.0,
        workshop: 'Apex Auto',
      );

      final updated = await repo.updateRecord(input);

      expect(api.lastMethod, 'PUT');
      expect(api.lastPath, '/api/maintenance/7');
      expect(updated.id, 7);
    });

    test('deleteRecord sends DELETE to /api/maintenance/{id}', () async {
      await repo.deleteRecord(3);

      expect(api.lastMethod, 'DELETE');
      expect(api.lastPath, '/api/maintenance/3');
    });
  });
}

