import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/repositories/vehicle_repository.dart';
import 'package:vms_frontend/data/services/api_client.dart';

class _FakeApiClient extends ApiClient {
  _FakeApiClient() : super(baseUrl: 'http://localhost:8080');

  dynamic getResponse;
  dynamic postResponse;
  dynamic putResponse;
  dynamic patchResponse;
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
  Future<dynamic> patch(String path, Map<String, dynamic> body) async {
    lastMethod = 'PATCH';
    lastPath = path;
    lastBody = body;
    return patchResponse;
  }

  @override
  Future<dynamic> delete(String path) async {
    lastMethod = 'DELETE';
    lastPath = path;
    return null;
  }
}

Map<String, dynamic> _vehicleJson(int id) => {
      'id': id,
      'vehicleNumber': 'STK-V-$id',
      'company': 'Stark Logistics',
      'type': 'Truck',
      'brand': 'Volvo',
      'model': 'FH16',
      'status': 'ACTIVE',
    };

void main() {
  test('VehicleRepository getVehicles parses JSON list', () async {
    final api = _FakeApiClient()..getResponse = [_vehicleJson(1), _vehicleJson(2)];
    final repo = VehicleRepository(apiClient: api);

    final vehicles = await repo.getVehicles();

    expect(api.lastMethod, 'GET');
    expect(api.lastPath, '/api/vehicles?size=100');
    expect(vehicles.length, 2);
    expect(vehicles.first.vehicleNumber, 'STK-V-1');
  });

  test('VehicleRepository getVehiclesPage sends query params and parses PagedResponse', () async {
    final api = _FakeApiClient()
      ..getResponse = {
        'content': [_vehicleJson(1)],
        'page': 1,
        'size': 5,
        'totalElements': 11,
        'totalPages': 3,
        'first': false,
        'last': false,
      };
    final repo = VehicleRepository(apiClient: api);

    final paged = await repo.getVehiclesPage(
      search: 'Volvo',
      status: VehicleStatus.active,
      type: 'Truck',
      page: 1,
      size: 5,
      sortBy: 'vehicleNumber',
      sortDir: 'asc',
    );

    expect(api.lastMethod, 'GET');
    final uri = Uri.parse(api.lastPath!);
    expect(uri.path, '/api/vehicles');
    expect(uri.queryParameters['search'], 'Volvo');
    expect(uri.queryParameters['status'], 'ACTIVE');
    expect(uri.queryParameters['type'], 'Truck');
    expect(uri.queryParameters['page'], '1');
    expect(uri.queryParameters['size'], '5');
    expect(uri.queryParameters['sortBy'], 'vehicleNumber');
    expect(uri.queryParameters['sortDir'], 'asc');
    expect(paged.content, hasLength(1));
    expect(paged.page, 1);
    expect(paged.totalElements, 11);
    expect(paged.totalPages, 3);
    expect(paged.first, isFalse);
    expect(paged.last, isFalse);
  });

  test('VehicleRepository getVehicles throws FormatException on non-list response', () async {
    final api = _FakeApiClient()..getResponse = {'unexpected': true};
    final repo = VehicleRepository(apiClient: api);

    expect(repo.getVehicles(), throwsA(isA<FormatException>()));
  });

  test('VehicleRepository getVehicle fetches single vehicle by id', () async {
    final api = _FakeApiClient()..getResponse = _vehicleJson(5);
    final repo = VehicleRepository(apiClient: api);

    final vehicle = await repo.getVehicle(5);

    expect(api.lastPath, '/api/vehicles/5');
    expect(vehicle.id, 5);
  });

  test('VehicleRepository createVehicle strips id from request body', () async {
    final api = _FakeApiClient()..postResponse = _vehicleJson(10);
    final repo = VehicleRepository(apiClient: api);

    final created = await repo.createVehicle(
      const Vehicle(
        id: 0,
        vehicleNumber: 'STK-V-10',
        company: 'Stark Logistics',
        type: 'Truck',
        brand: 'Volvo',
        model: 'FH16',
      ),
    );

    expect(api.lastMethod, 'POST');
    expect(api.lastPath, '/api/vehicles');
    expect(api.lastBody?.containsKey('id'), isFalse);
    expect(created.id, 10);
  });

  test('VehicleRepository updateVehicle sends PUT without id in body', () async {
    final api = _FakeApiClient()..putResponse = _vehicleJson(7);
    final repo = VehicleRepository(apiClient: api);

    final updated = await repo.updateVehicle(
      const Vehicle(
        id: 7,
        vehicleNumber: 'STK-V-7',
        company: 'Stark Logistics',
        type: 'Truck',
        brand: 'Volvo',
        model: 'FH16',
      ),
    );

    expect(api.lastMethod, 'PUT');
    expect(api.lastPath, '/api/vehicles/7');
    expect(api.lastBody?.containsKey('id'), isFalse);
    expect(updated.id, 7);
  });

  test('VehicleRepository deleteVehicle sends DELETE to /api/vehicles/{id}', () async {
    final api = _FakeApiClient();
    final repo = VehicleRepository(apiClient: api);

    await repo.deleteVehicle(3);

    expect(api.lastMethod, 'DELETE');
    expect(api.lastPath, '/api/vehicles/3');
  });

  test('VehicleRepository createVehicle preserves driverId and strips driverName', () async {
    final api = _FakeApiClient()
      ..postResponse = {
        ..._vehicleJson(12),
        'driverId': 4,
        'driverName': 'Jane Doe',
      };
    final repo = VehicleRepository(apiClient: api);

    final created = await repo.createVehicle(
      const Vehicle(
        id: 0,
        vehicleNumber: 'STK-V-12',
        company: 'Stark Logistics',
        type: 'Truck',
        brand: 'Volvo',
        model: 'FH16',
        driverId: 4,
        driverName: 'Jane Doe',
      ),
    );

    expect(api.lastBody?['driverId'], 4);
    expect(api.lastBody?.containsKey('driverName'), isFalse);
    expect(created.driverId, 4);
    expect(created.driverName, 'Jane Doe');
  });

  test('VehicleRepository assignDriver sends PATCH to /api/vehicles/{id}/driver', () async {
    final api = _FakeApiClient()
      ..patchResponse = {
        ..._vehicleJson(9),
        'driverId': 5,
        'driverName': 'John Smith',
      };
    final repo = VehicleRepository(apiClient: api);

    final updated = await repo.assignDriver(9, 5);

    expect(api.lastMethod, 'PATCH');
    expect(api.lastPath, '/api/vehicles/9/driver');
    expect(api.lastBody, {'driverId': 5});
    expect(updated.driverId, 5);
    expect(updated.driverName, 'John Smith');

    api.patchResponse = {
      ..._vehicleJson(9),
      'driverId': null,
      'driverName': null,
    };

    final unassigned = await repo.assignDriver(9, null);

    expect(api.lastBody, {'driverId': null});
    expect(unassigned.driverId, isNull);
    expect(unassigned.driverName, isNull);
  });
}

