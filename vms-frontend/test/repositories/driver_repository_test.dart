import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/driver.dart';
import 'package:vms_frontend/data/repositories/driver_repository.dart';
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

Map<String, dynamic> _driverJson(int id) => {
  'id': id,
  'name': 'Jane Doe $id',
  'phone': '+1-555-010$id',
  'licenseNumber': 'DL-00$id',
  'licenseExpiry': '2028-06-15',
  'notes': 'CDL Class A',
};

void main() {
  late _FakeApiClient api;
  late DriverRepository repo;

  setUp(() {
    api = _FakeApiClient();
    repo = DriverRepository(apiClient: api);
  });

  group('DriverRepository', () {
    test('getDrivers parses JSON list', () async {
      api.getResponse = [_driverJson(1), _driverJson(2)];

      final drivers = await repo.getDrivers();

      expect(api.lastMethod, 'GET');
      expect(api.lastPath, '/api/drivers');
      expect(drivers, hasLength(2));
      expect(drivers.first.name, 'Jane Doe 1');
      expect(drivers.first.licenseExpiry, DateTime(2028, 6, 15));
    });

    test('getDrivers throws FormatException on non-list response', () async {
      api.getResponse = {'unexpected': true};

      expect(() => repo.getDrivers(), throwsFormatException);
    });

    test('getDriver fetches single driver by id', () async {
      api.getResponse = _driverJson(5);

      final driver = await repo.getDriver(5);

      expect(api.lastPath, '/api/drivers/5');
      expect(driver.id, 5);
      expect(driver.licenseNumber, 'DL-005');
    });

    test('createDriver posts body without id and returns created driver', () async {
      api.postResponse = _driverJson(10);
      final input = Driver(
        id: 0,
        name: 'Jane Doe 10',
        phone: '+1-555-0110',
        licenseNumber: 'DL-0010',
        licenseExpiry: DateTime(2028, 6, 15),
        notes: 'CDL Class A',
      );

      final created = await repo.createDriver(input);

      expect(api.lastMethod, 'POST');
      expect(api.lastPath, '/api/drivers');
      expect(api.lastBody, isNotNull);
      expect(api.lastBody!.containsKey('id'), isFalse);
      expect(api.lastBody!['licenseExpiry'], '2028-06-15');
      expect(created.id, 10);
    });

    test('updateDriver puts body without id to /api/drivers/{id}', () async {
      api.putResponse = _driverJson(7);
      final input = Driver(
        id: 7,
        name: 'Updated Name',
        phone: '+1-555-0107',
        licenseNumber: 'DL-007',
        licenseExpiry: DateTime(2029, 1, 5),
      );

      final updated = await repo.updateDriver(input);

      expect(api.lastMethod, 'PUT');
      expect(api.lastPath, '/api/drivers/7');
      expect(api.lastBody!.containsKey('id'), isFalse);
      expect(api.lastBody!['licenseExpiry'], '2029-01-05');
      expect(updated.id, 7);
    });

    test('deleteDriver sends DELETE to /api/drivers/{id}', () async {
      await repo.deleteDriver(3);

      expect(api.lastMethod, 'DELETE');
      expect(api.lastPath, '/api/drivers/3');
    });
  });
}

