import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/driver.dart';
import 'package:vms_frontend/data/repositories/driver_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/drivers/view_models/driver_list_view_model.dart';

class _StubDriverRepository extends DriverRepository {
  List<Driver> driversToReturn = [];
  Object? loadError;
  Object? deleteError;
  int? lastDeletedId;

  @override
  Future<List<Driver>> getDrivers() async {
    if (loadError != null) throw loadError!;
    return driversToReturn;
  }

  @override
  Future<void> deleteDriver(int id) async {
    lastDeletedId = id;
    if (deleteError != null) throw deleteError!;
  }
}

Driver _sampleDriver(int id) => Driver(
  id: id,
  name: 'Driver $id',
  phone: '+1-555-010$id',
  licenseNumber: 'DL-00$id',
  licenseExpiry: DateTime(2028, 5, 1),
);

void main() {
  late _StubDriverRepository repo;
  late DriverListViewModel vm;

  setUp(() {
    repo = _StubDriverRepository();
    vm = DriverListViewModel(driverRepository: repo);
  });

  tearDown(() => vm.dispose());

  group('DriverListViewModel', () {
    test('loadDrivers populates drivers on success', () async {
      repo.driversToReturn = [_sampleDriver(1), _sampleDriver(2)];

      await vm.loadDrivers();

      expect(vm.isLoading, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.drivers, hasLength(2));
      expect(vm.drivers.first.name, 'Driver 1');
    });

    test('loadDrivers sets errorMessage on failure', () async {
      repo.loadError = const ApiException(message: 'Network error');

      await vm.loadDrivers();

      expect(vm.isLoading, isFalse);
      expect(vm.drivers, isEmpty);
      expect(vm.errorMessage, contains('Network error'));
    });

    test('deleteDriver removes driver from list and returns null on success', () async {
      repo.driversToReturn = [_sampleDriver(1), _sampleDriver(2)];
      await vm.loadDrivers();

      final error = await vm.deleteDriver(1);

      expect(error, isNull);
      expect(repo.lastDeletedId, 1);
      expect(vm.drivers.map((d) => d.id), [2]);
    });

    test('deleteDriver returns ApiException message on failure', () async {
      repo.driversToReturn = [_sampleDriver(1)];
      await vm.loadDrivers();
      repo.deleteError = const ApiException(message: 'Driver not found', statusCode: 404);

      final error = await vm.deleteDriver(1);

      expect(error, 'Driver not found');
      expect(vm.drivers, hasLength(1));
    });
  });
}

