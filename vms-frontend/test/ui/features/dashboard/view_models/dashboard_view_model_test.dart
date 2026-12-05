import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/dashboard_summary.dart';
import 'package:vms_frontend/data/models/maintenance_record.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/models/vehicle_document.dart';
import 'package:vms_frontend/data/repositories/dashboard_repository.dart';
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

class _FakeDashboardRepository extends DashboardRepository {
  DashboardSummary? summaryToReturn;
  Object? errorToThrow;

  @override
  Future<DashboardSummary> getSummary() async {
    if (errorToThrow != null) throw errorToThrow!;
    return summaryToReturn!;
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

DashboardSummary _summary() => DashboardSummary(
  totalVehicles: 6,
  activeVehicles: 3,
  maintenanceVehicles: 2,
  inactiveVehicles: 1,
  totalDrivers: 4,
  expiredDocuments: 1,
  expiringSoonDocuments: 2,
  totalMaintenanceRecords: 5,
  totalMaintenanceCost: 980.50,
  urgentDocuments: [
    VehicleDocument(
      id: 10,
      vehicleId: 1,
      vehicleNumber: 'V-1',
      documentType: DocumentType.insurance,
      title: 'Policy',
      fileName: 'policy.pdf',
      contentType: 'application/pdf',
      fileSize: 1024,
      expiryDate: DateTime(2026, 12, 1),
      expiryStatus: DocumentExpiryStatus.expired,
    ),
  ],
  recentMaintenance: [
    MaintenanceRecord(
      id: 20,
      vehicleId: 2,
      vehicleNumber: 'V-2',
      serviceDate: DateTime(2026, 11, 25),
      maintenanceType: 'Brake Check',
      cost: 220.0,
      workshop: 'AutoCare',
    ),
  ],
);

void main() {
  test('DashboardViewModel loads summary and recent vehicles', () async {
    final vehicleRepo = _FakeVehicleRepository()
      ..vehiclesToReturn = [
        _vehicle(1, VehicleStatus.active),
        _vehicle(2, VehicleStatus.active),
        _vehicle(3, VehicleStatus.maintenance),
        _vehicle(4, VehicleStatus.inactive),
        _vehicle(5, VehicleStatus.active),
        _vehicle(6, VehicleStatus.maintenance),
      ];
    final dashboardRepo = _FakeDashboardRepository()
      ..summaryToReturn = _summary();

    final vm = DashboardViewModel(
      vehicleRepository: vehicleRepo,
      dashboardRepository: dashboardRepo,
    );

    await vm.loadDashboard();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, isNull);
    expect(vm.summary, isNotNull);
    expect(vm.totalCount, 6);
    expect(vm.activeCount, 3);
    expect(vm.maintenanceCount, 2);
    expect(vm.inactiveCount, 1);
    expect(vm.totalDrivers, 4);
    expect(vm.expiredDocuments, 1);
    expect(vm.expiringSoonDocuments, 2);
    expect(vm.totalMaintenanceRecords, 5);
    expect(vm.totalMaintenanceCost, 980.50);
    expect(vm.urgentDocuments, hasLength(1));
    expect(vm.recentMaintenance, hasLength(1));
    expect(vm.recentVehicles.map((v) => v.id).toList(), [6, 5, 4, 3, 2]);
  });

  test('DashboardViewModel captures errorMessage when load fails', () async {
    final vehicleRepo = _FakeVehicleRepository()
      ..errorToThrow = Exception('network error');
    final dashboardRepo = _FakeDashboardRepository()
      ..summaryToReturn = _summary();

    final vm = DashboardViewModel(
      vehicleRepository: vehicleRepo,
      dashboardRepository: dashboardRepo,
    );

    await vm.loadDashboard();

    expect(vm.isLoading, isFalse);
    expect(vm.errorMessage, contains('network error'));
    expect(vm.vehicles, isEmpty);
  });
}
