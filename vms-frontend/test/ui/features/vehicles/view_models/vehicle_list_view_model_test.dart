import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/driver.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/repositories/driver_repository.dart';
import 'package:vms_frontend/data/repositories/vehicle_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/vehicles/view_models/vehicle_list_view_model.dart';

class _FakeDriverRepository extends DriverRepository {
  List<Driver> driversToReturn = [];
  Object? error;

  @override
  Future<List<Driver>> getDrivers() async {
    if (error != null) throw error!;
    return driversToReturn;
  }
}

class _FakeVehicleRepository extends VehicleRepository {
  List<Vehicle> vehiclesToReturn = [];
  Object? loadError;
  Object? deleteError;
  Object? assignError;
  int? lastDeletedId;
  int? lastAssignedVehicleId;
  int? lastAssignedDriverId;

  @override
  Future<List<Vehicle>> getVehicles() async {
    if (loadError != null) throw loadError!;
    return vehiclesToReturn;
  }

  @override
  Future<void> deleteVehicle(int id) async {
    lastDeletedId = id;
    if (deleteError != null) throw deleteError!;
  }

  @override
  Future<Vehicle> assignDriver(int vehicleId, int? driverId) async {
    lastAssignedVehicleId = vehicleId;
    lastAssignedDriverId = driverId;
    if (assignError != null) throw assignError!;
    final existing = vehiclesToReturn.firstWhere((v) => v.id == vehicleId);
    return driverId == null
        ? existing.copyWith(clearDriver: true)
        : existing.copyWith(driverId: driverId, driverName: 'Driver $driverId');
  }
}

Vehicle _vehicle(int id) => Vehicle(
      id: id,
      vehicleNumber: 'V-$id',
      company: 'Stark',
      type: 'Truck',
      brand: 'Volvo',
      model: 'FH16',
    );

void main() {
  test('VehicleListViewModel loads vehicles successfully', () async {
    final repo = _FakeVehicleRepository()
      ..vehiclesToReturn = [_vehicle(1), _vehicle(2)];
    final vm = VehicleListViewModel(vehicleRepository: repo);

    await vm.loadVehicles();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.vehicles.length, 2);
  });

  test('VehicleListViewModel captures errorMessage when load fails', () async {
    final repo = _FakeVehicleRepository()
      ..loadError = Exception('load failed');
    final vm = VehicleListViewModel(vehicleRepository: repo);

    await vm.loadVehicles();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, contains('load failed'));
    expect(vm.vehicles, isEmpty);
  });

  test('VehicleListViewModel deleteVehicle removes item on success', () async {
    final repo = _FakeVehicleRepository()
      ..vehiclesToReturn = [_vehicle(1), _vehicle(2)];
    final vm = VehicleListViewModel(vehicleRepository: repo);
    await vm.loadVehicles();

    final error = await vm.deleteVehicle(1);

    expect(error, isNull);
    expect(repo.lastDeletedId, 1);
    expect(vm.vehicles.map((v) => v.id).toList(), [2]);
  });

  test('VehicleListViewModel deleteVehicle returns ApiException message on failure', () async {
    final repo = _FakeVehicleRepository()
      ..vehiclesToReturn = [_vehicle(1)]
      ..deleteError = const ApiException(message: 'Not found', statusCode: 404);
    final vm = VehicleListViewModel(vehicleRepository: repo);
    await vm.loadVehicles();

    final error = await vm.deleteVehicle(1);

    expect(error, 'Not found');
    expect(vm.vehicles.length, 1);
  });

  test('VehicleListViewModel assignDriver updates vehicle in list', () async {
    final repo = _FakeVehicleRepository()..vehiclesToReturn = [_vehicle(1)];
    final driverRepo = _FakeDriverRepository();
    final vm = VehicleListViewModel(
      vehicleRepository: repo,
      driverRepository: driverRepo,
    );
    await vm.loadVehicles();

    final assignErr = await vm.assignDriver(1, 5);
    expect(assignErr, isNull);
    expect(repo.lastAssignedVehicleId, 1);
    expect(repo.lastAssignedDriverId, 5);
    expect(vm.vehicles.first.driverId, 5);
    expect(vm.vehicles.first.driverName, 'Driver 5');

    final unassignErr = await vm.assignDriver(1, null);
    expect(unassignErr, isNull);
    expect(vm.vehicles.first.driverId, isNull);
    expect(vm.vehicles.first.driverName, isNull);
  });

  test('VehicleListViewModel assignDriver returns ApiException message on failure', () async {
    final repo = _FakeVehicleRepository()
      ..vehiclesToReturn = [_vehicle(1)]
      ..assignError = const ApiException(message: 'Driver not found', statusCode: 404);
    final driverRepo = _FakeDriverRepository();
    final vm = VehicleListViewModel(
      vehicleRepository: repo,
      driverRepository: driverRepo,
    );
    await vm.loadVehicles();

    final err = await vm.assignDriver(1, 999);

    expect(err, 'Driver not found');
  });
}

