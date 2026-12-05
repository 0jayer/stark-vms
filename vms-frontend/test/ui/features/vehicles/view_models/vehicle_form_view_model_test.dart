import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/driver.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/repositories/driver_repository.dart';
import 'package:vms_frontend/data/repositories/vehicle_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/vehicles/view_models/vehicle_form_view_model.dart';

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
  Vehicle? vehicleToReturn;
  Object? getError;
  Object? saveError;
  bool createCalled = false;
  bool updateCalled = false;

  @override
  Future<Vehicle> getVehicle(int id) async {
    if (getError != null) throw getError!;
    return vehicleToReturn!;
  }

  @override
  Future<Vehicle> createVehicle(Vehicle vehicle) async {
    createCalled = true;
    if (saveError != null) throw saveError!;
    return vehicle.copyWith(id: 99);
  }

  @override
  Future<Vehicle> updateVehicle(Vehicle vehicle) async {
    updateCalled = true;
    if (saveError != null) throw saveError!;
    return vehicle;
  }
}

Vehicle _sampleVehicle({int id = 1}) => Vehicle(
      id: id,
      vehicleNumber: 'STK-V-101',
      company: 'Stark Logistics',
      type: 'Truck',
      brand: 'Volvo',
      model: 'FH16',
    );

void main() {
  test('VehicleFormViewModel loadVehicle rejects invalid id', () async {
    final repo = _FakeVehicleRepository();
    final vm = VehicleFormViewModel(vehicleRepository: repo);

    final result = await vm.loadVehicle('abc');

    expect(result, isNull);
    expect(vm.loadError, 'Invalid vehicle id.');
  });

  test('VehicleFormViewModel loadVehicle returns vehicle on success', () async {
    final repo = _FakeVehicleRepository()..vehicleToReturn = _sampleVehicle();
    final vm = VehicleFormViewModel(vehicleRepository: repo);

    final result = await vm.loadVehicle('1');

    expect(result?.vehicleNumber, 'STK-V-101');
    expect(vm.isLoadingExisting, isFalse);
    expect(vm.loadError, isNull);
  });

  test('VehicleFormViewModel saveVehicle creates and updates via repository', () async {
    final repo = _FakeVehicleRepository();
    final vm = VehicleFormViewModel(vehicleRepository: repo);

    final created = await vm.saveVehicle(
      isEditing: false,
      vehicle: _sampleVehicle(id: 0),
    );
    expect(repo.createCalled, isTrue);
    expect(created?.id, 99);

    final updated = await vm.saveVehicle(
      isEditing: true,
      vehicle: _sampleVehicle(id: 1),
    );
    expect(repo.updateCalled, isTrue);
    expect(updated?.id, 1);
  });

  test('VehicleFormViewModel maps ApiException fieldErrors to serverErrors', () async {
    final repo = _FakeVehicleRepository()
      ..saveError = const ApiException(
        message: 'Validation failed',
        statusCode: 400,
        fieldErrors: {'vehicleNumber': 'Already exists'},
      );
    final vm = VehicleFormViewModel(vehicleRepository: repo);

    final result = await vm.saveVehicle(
      isEditing: false,
      vehicle: _sampleVehicle(id: 0),
    );

    expect(result, isNull);
    expect(vm.serverErrors['vehicleNumber'], 'Already exists');
    expect(vm.formError, isNull);
  });

  test('VehicleFormViewModel sets formError when ApiException has no fieldErrors', () async {
    final repo = _FakeVehicleRepository()
      ..saveError = const ApiException(
        message: 'Duplicate vehicle number',
        statusCode: 409,
      );
    final vm = VehicleFormViewModel(vehicleRepository: repo);

    final result = await vm.saveVehicle(
      isEditing: false,
      vehicle: _sampleVehicle(id: 0),
    );

    expect(result, isNull);
    expect(vm.serverErrors, isEmpty);
    expect(vm.formError, 'Duplicate vehicle number');
  });

  test('VehicleFormViewModel loadDrivers populates drivers list', () async {
    final repo = _FakeVehicleRepository();
    final driverRepo = _FakeDriverRepository()
      ..driversToReturn = [
        Driver(
          id: 1,
          name: 'Jane Doe',
          phone: '+1-555-0101',
          licenseNumber: 'DL-101',
          licenseExpiry: DateTime(2028, 1, 1),
        ),
      ];
    final vm = VehicleFormViewModel(
      vehicleRepository: repo,
      driverRepository: driverRepo,
    );

    await vm.loadDrivers();

    expect(vm.isLoadingDrivers, isFalse);
    expect(vm.drivers, hasLength(1));
    expect(vm.drivers.first.name, 'Jane Doe');
  });

  test('VehicleFormViewModel loadDrivers clears list on error', () async {
    final repo = _FakeVehicleRepository();
    final driverRepo = _FakeDriverRepository()..error = Exception('fail');
    final vm = VehicleFormViewModel(
      vehicleRepository: repo,
      driverRepository: driverRepo,
    );

    await vm.loadDrivers();

    expect(vm.isLoadingDrivers, isFalse);
    expect(vm.drivers, isEmpty);
  });
}

