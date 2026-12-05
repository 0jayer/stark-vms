import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vms_frontend/data/models/maintenance_record.dart';
import 'package:vms_frontend/data/models/vehicle.dart';
import 'package:vms_frontend/data/models/vehicle_document.dart';
import 'package:vms_frontend/data/repositories/maintenance_repository.dart';
import 'package:vms_frontend/data/repositories/vehicle_document_repository.dart';
import 'package:vms_frontend/data/repositories/vehicle_repository.dart';
import 'package:vms_frontend/data/services/api_exception.dart';
import 'package:vms_frontend/ui/features/vehicles/view_models/vehicle_detail_view_model.dart';

class _FakeVehicleRepository extends VehicleRepository {
  Vehicle? vehicleToReturn;
  Object? error;

  @override
  Future<Vehicle> getVehicle(int id) async {
    if (error != null) throw error!;
    return vehicleToReturn!;
  }
}

class _FakeMaintenanceRepository extends MaintenanceRepository {
  List<MaintenanceRecord> recordsToReturn = [];
  Object? saveError;
  Object? deleteError;

  @override
  Future<List<MaintenanceRecord>> getByVehicle(int vehicleId) async {
    return recordsToReturn;
  }

  @override
  Future<MaintenanceRecord> createForVehicle(
    int vehicleId,
    MaintenanceRecord record,
  ) async {
    if (saveError != null) throw saveError!;
    return record.copyWith(id: 99, vehicleId: vehicleId);
  }

  @override
  Future<MaintenanceRecord> updateRecord(MaintenanceRecord record) async {
    if (saveError != null) throw saveError!;
    return record;
  }

  @override
  Future<void> deleteRecord(int id) async {
    if (deleteError != null) throw deleteError!;
  }
}

class _FakeDocumentRepository extends VehicleDocumentRepository {
  List<VehicleDocument> docsToReturn = [];
  Object? uploadError;
  Uint8List bytesToReturn = Uint8List.fromList([1, 2, 3]);

  @override
  Future<List<VehicleDocument>> getByVehicle(int vehicleId) async =>
      docsToReturn;

  @override
  Future<VehicleDocument> uploadDocument({
    required int vehicleId,
    required DocumentType documentType,
    required DateTime expiryDate,
    String? title,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    if (uploadError != null) throw uploadError!;
    return VehicleDocument(
      id: 77,
      vehicleId: vehicleId,
      vehicleNumber: 'STK-V-1',
      documentType: documentType,
      title: title,
      fileName: fileName,
      contentType: 'application/pdf',
      fileSize: fileBytes.length,
      expiryDate: expiryDate,
      expiryStatus: DocumentExpiryStatus.valid,
    );
  }

  @override
  Future<Uint8List> downloadDocumentBytes(int id) async => bytesToReturn;

  @override
  Future<void> deleteDocument(int id) async {}
}

Vehicle _sampleVehicle() => const Vehicle(
  id: 1,
  vehicleNumber: 'STK-V-1',
  company: 'Stark',
  type: 'Truck',
  brand: 'Volvo',
  model: 'FH16',
);

MaintenanceRecord _sampleRecord(int id, {double cost = 100.0}) =>
    MaintenanceRecord(
      id: id,
      vehicleId: 1,
      vehicleNumber: 'STK-V-1',
      serviceDate: DateTime(2026, 5, 10),
      maintenanceType: 'Oil Change',
      cost: cost,
      workshop: 'Apex Auto',
    );

void main() {
  late _FakeVehicleRepository vehicleRepo;
  late _FakeMaintenanceRepository maintenanceRepo;
  late _FakeDocumentRepository documentRepo;
  late VehicleDetailViewModel vm;

  setUp(() {
    vehicleRepo = _FakeVehicleRepository()..vehicleToReturn = _sampleVehicle();
    maintenanceRepo = _FakeMaintenanceRepository();
    documentRepo = _FakeDocumentRepository();
    vm = VehicleDetailViewModel(
      vehicleRepository: vehicleRepo,
      maintenanceRepository: maintenanceRepo,
      documentRepository: documentRepo,
    );
  });

  tearDown(() => vm.dispose());

  group('VehicleDetailViewModel', () {
    test('loadDetails rejects invalid vehicle id', () async {
      await vm.loadDetails('bad');

      expect(vm.errorMessage, 'Invalid vehicle id.');
      expect(vm.vehicle, isNull);
    });

    test('loadDetails loads vehicle, records, and computes totalMaintenanceCost', () async {
      maintenanceRepo.recordsToReturn = [
        _sampleRecord(1, cost: 120.5),
        _sampleRecord(2, cost: 79.5),
      ];

      await vm.loadDetails('1');

      expect(vm.isLoading, isFalse);
      expect(vm.errorMessage, isNull);
      expect(vm.vehicle?.vehicleNumber, 'STK-V-1');
      expect(vm.records, hasLength(2));
      expect(vm.totalMaintenanceCost, 200.0);
    });

    test('saveRecord creates and updates records in list', () async {
      await vm.loadDetails('1');

      final created = await vm.saveRecord(
        isEditing: false,
        record: _sampleRecord(0, cost: 150.0),
      );
      expect(created?.id, 99);
      expect(vm.records, hasLength(1));

      final updated = await vm.saveRecord(
        isEditing: true,
        record: created!.copyWith(cost: 250.0),
      );
      expect(updated?.cost, 250.0);
      expect(vm.totalMaintenanceCost, 250.0);
    });

    test('saveRecord binds fieldErrors to recordServerErrors on 400', () async {
      await vm.loadDetails('1');
      maintenanceRepo.saveError = const ApiException(
        message: 'Validation failed',
        statusCode: 400,
        fieldErrors: {'cost': 'Cost must be 0 or greater'},
      );

      final result = await vm.saveRecord(
        isEditing: false,
        record: _sampleRecord(0),
      );

      expect(result, isNull);
      expect(vm.recordServerErrors['cost'], 'Cost must be 0 or greater');
    });

    test('deleteRecord removes record and returns null on success', () async {
      maintenanceRepo.recordsToReturn = [_sampleRecord(1), _sampleRecord(2)];
      await vm.loadDetails('1');

      final err = await vm.deleteRecord(1);

      expect(err, isNull);
      expect(vm.records.map((r) => r.id), [2]);
    });

    test('uploadDocument, downloadDocumentBytes, and deleteDocument manage documents', () async {
      await vm.loadDetails('1');

      final uploaded = await vm.uploadDocument(
        documentType: DocumentType.insurance,
        expiryDate: DateTime(2027, 5, 1),
        title: 'Policy',
        fileBytes: [1, 2, 3],
        fileName: 'policy.pdf',
      );
      expect(uploaded?.id, 77);
      expect(vm.documents, hasLength(1));

      final bytes = await vm.downloadDocumentBytes(77);
      expect(bytes, Uint8List.fromList([1, 2, 3]));

      final err = await vm.deleteDocument(77);
      expect(err, isNull);
      expect(vm.documents, isEmpty);
    });

    test('uploadDocument sets documentFormError on ApiException', () async {
      await vm.loadDetails('1');
      documentRepo.uploadError = const ApiException(
        message: 'Only PDF, PNG, JPG, and WEBP files are allowed',
        statusCode: 400,
      );

      final uploaded = await vm.uploadDocument(
        documentType: DocumentType.other,
        expiryDate: DateTime(2027, 5, 1),
        fileBytes: [1],
        fileName: 'bad.exe',
      );

      expect(uploaded, isNull);
      expect(vm.documentFormError, 'Only PDF, PNG, JPG, and WEBP files are allowed');
    });
  });
}

