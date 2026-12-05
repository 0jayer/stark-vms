import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/repositories/vehicle_repository.dart';
import 'package:vms_frontend/ui/features/dashboard/view_models/dashboard_view_model.dart';

class _FakeVehicleRepository extends VehicleRepository {
  List<Vehicle> vehiclesToReturn = [];
  Object? errorToThrow;

  @override
  Future<List<Vehicle>> getVehicles() async {
    if (errorToThrow != null) throw errorToThrow!;
    return vehiclesToReturn;
  }
}

Vehicle _vehicle(int id, VehicleStatus status) => Vehicle(
      id: id,
      vehicleNumber: 'V-$id',
      company: 'Stark',
      type: 'Truck',
      brand: 'Volvo',
      model: 'FH16',
      status: status,
    );

void main() {
  test('DashboardViewModel loads vehicles and computes status counts', () async {
    final repo = _FakeVehicleRepository()
      ..vehiclesToReturn = [
        _vehicle(1, VehicleStatus.active),
        _vehicle(2, VehicleStatus.active),
        _vehicle(3, VehicleStatus.maintenance),
        _vehicle(4, VehicleStatus.inactive),
        _vehicle(5, VehicleStatus.active),
        _vehicle(6, VehicleStatus.maintenance),
      ];
    final vm = DashboardViewModel(vehicleRepository: repo);

    await vm.loadVehicles();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.totalCount, 6);
    expect(vm.activeCount, 3);
    expect(vm.maintenanceCount, 2);
    expect(vm.inactiveCount, 1);
    expect(vm.recentVehicles.map((v) => v.id).toList(), [6, 5, 4, 3, 2]);
  });

  test('DashboardViewModel captures errorMessage when load fails', () async {
    final repo = _FakeVehicleRepository()
      ..errorToThrow = Exception('network error');
    final vm = DashboardViewModel(vehicleRepository: repo);

    await vm.loadVehicles();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, contains('network error'));
    expect(vm.vehicles, isEmpty);
  });
}

