import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/driver.dart';
import 'package:vms_frontend/data/repositories/driver_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/drivers/view_models/driver_form_view_model.dart';

class _StubDriverRepository extends DriverRepository {
  Driver? driverToReturn;
  Object? getError;
  Object? saveError;
  Driver? lastSaved;
  bool? lastWasUpdate;

  @override
  Future<Driver> getDriver(int id) async {
    if (getError != null) throw getError!;
    return driverToReturn!;
  }

  @override
  Future<Driver> createDriver(Driver driver) async {
    lastWasUpdate = false;
    lastSaved = driver;
    if (saveError != null) throw saveError!;
    return driver.copyWith(id: 99);
  }

  @override
  Future<Driver> updateDriver(Driver driver) async {
    lastWasUpdate = true;
    lastSaved = driver;
    if (saveError != null) throw saveError!;
    return driver;
  }
}

Driver _sampleDriver([int id = 1]) => Driver(
  id: id,
  name: 'Jane Doe',
  phone: '+1-555-0101',
  licenseNumber: 'DL-101',
  licenseExpiry: DateTime(2028, 6, 15),
  notes: 'Experienced',
);

void main() {
  late _StubDriverRepository repo;
  late DriverFormViewModel vm;

  setUp(() {
    repo = _StubDriverRepository();
    vm = DriverFormViewModel(driverRepository: repo);
  });

  tearDown(() => vm.dispose());

  group('DriverFormViewModel', () {
    test('loadDriver rejects invalid id', () async {
      final result = await vm.loadDriver('abc');

      expect(result, isNull);
      expect(vm.loadError, 'Invalid driver id.');
    });

    test('loadDriver populates loadedDriver on success', () async {
      repo.driverToReturn = _sampleDriver(5);

      final result = await vm.loadDriver('5');

      expect(result?.id, 5);
      expect(vm.loadedDriver?.name, 'Jane Doe');
      expect(vm.loadError, isNull);
      expect(vm.isLoadingExisting, isFalse);
    });

    test('saveDriver creates driver when isEditing is false', () async {
      final saved = await vm.saveDriver(
        isEditing: false,
        driver: _sampleDriver(0),
      );

      expect(repo.lastWasUpdate, isFalse);
      expect(saved?.id, 99);
      expect(vm.isSaving, isFalse);
      expect(vm.formError, isNull);
    });

    test('saveDriver updates driver when isEditing is true', () async {
      final saved = await vm.saveDriver(
        isEditing: true,
        driver: _sampleDriver(7),
      );

      expect(repo.lastWasUpdate, isTrue);
      expect(saved?.id, 7);
    });

    test('saveDriver binds fieldErrors to serverErrors on 400', () async {
      repo.saveError = const ApiException(
        message: 'Validation failed',
        statusCode: 400,
        fieldErrors: {'licenseNumber': 'License number is required'},
      );

      final saved = await vm.saveDriver(
        isEditing: false,
        driver: _sampleDriver(0),
      );

      expect(saved, isNull);
      expect(vm.serverErrors['licenseNumber'], 'License number is required');
      expect(vm.formError, isNull);
    });

    test('saveDriver sets formError when ApiException has no fieldErrors', () async {
      repo.saveError = const ApiException(
        message: 'License number already exists',
        statusCode: 409,
      );

      final saved = await vm.saveDriver(
        isEditing: false,
        driver: _sampleDriver(0),
      );

      expect(saved, isNull);
      expect(vm.serverErrors, isEmpty);
      expect(vm.formError, 'License number already exists');
    });
  });
}

