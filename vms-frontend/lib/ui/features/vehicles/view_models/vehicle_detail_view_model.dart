import 'package:flutter/foundation.dart';

import '../../../../data/models/maintenance_record.dart';
import '../../../../data/models/vehicle.dart';
import '../../../../data/models/vehicle_document.dart';
import '../../../../data/repositories/maintenance_repository.dart';
import '../../../../data/repositories/vehicle_document_repository.dart';
import '../../../../data/repositories/vehicle_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing a single vehicle's details, maintenance history, and documents.
class VehicleDetailViewModel extends ChangeNotifier {
  VehicleDetailViewModel({
    required this._vehicleRepository,
    required this._maintenanceRepository,
    VehicleDocumentRepository? documentRepository,
  }) : _documentRepository = documentRepository ?? VehicleDocumentRepository();

  final VehicleRepository _vehicleRepository;
  final MaintenanceRepository _maintenanceRepository;
  final VehicleDocumentRepository _documentRepository;

  Vehicle? _vehicle;
  List<MaintenanceRecord> _records = [];
  List<VehicleDocument> _documents = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _isSavingRecord = false;
  String? _recordFormError;
  Map<String, String> _recordServerErrors = {};
  bool _isUploadingDocument = false;
  String? _documentFormError;
  bool _disposed = false;

  Vehicle? get vehicle => _vehicle;
  List<MaintenanceRecord> get records => List.unmodifiable(_records);
  List<VehicleDocument> get documents => List.unmodifiable(_documents);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isSavingRecord => _isSavingRecord;
  String? get recordFormError => _recordFormError;
  Map<String, String> get recordServerErrors =>
      Map.unmodifiable(_recordServerErrors);
  bool get isUploadingDocument => _isUploadingDocument;
  String? get documentFormError => _documentFormError;

  double get totalMaintenanceCost =>
      _records.fold(0.0, (sum, r) => sum + r.cost);

  /// Loads the vehicle and its maintenance records for [rawVehicleId].
  Future<void> loadDetails(String? rawVehicleId) async {
    final id = rawVehicleId == null ? null : int.tryParse(rawVehicleId);
    if (id == null) {
      _errorMessage = 'Invalid vehicle id.';
      _notify();
      return;
    }

    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final vehicle = await _vehicleRepository.getVehicle(id);
      final records = await _maintenanceRepository.getByVehicle(id);
      final documents = await _documentRepository.getByVehicle(id);
      _vehicle = vehicle;
      _records = records;
      _documents = documents;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  void clearRecordErrors() {
    if (_recordServerErrors.isEmpty && _recordFormError == null) return;
    _recordServerErrors = {};
    _recordFormError = null;
    _notify();
  }

  /// Creates or updates a maintenance [record] for the loaded vehicle.
  Future<MaintenanceRecord?> saveRecord({
    required bool isEditing,
    required MaintenanceRecord record,
  }) async {
    if (_isSavingRecord || _vehicle == null) return null;

    _recordServerErrors = {};
    _recordFormError = null;
    _isSavingRecord = true;
    _notify();

    try {
      final saved = isEditing
          ? await _maintenanceRepository.updateRecord(record)
          : await _maintenanceRepository.createForVehicle(_vehicle!.id, record);
      if (isEditing) {
        _records = _records.map((r) => r.id == saved.id ? saved : r).toList();
      } else {
        _records = [saved, ..._records];
      }
      _records.sort((a, b) {
        final dateCmp = b.serviceDate.compareTo(a.serviceDate);
        return dateCmp != 0 ? dateCmp : b.id.compareTo(a.id);
      });
      _isSavingRecord = false;
      _notify();
      return saved;
    } on ApiException catch (e) {
      _isSavingRecord = false;
      _recordServerErrors = e.fieldErrorStrings;
      _recordFormError = _recordServerErrors.isEmpty ? e.message : null;
      _notify();
      return null;
    } catch (e) {
      _isSavingRecord = false;
      _recordFormError = e.toString();
      _notify();
      return null;
    }
  }

  /// Deletes the maintenance record with [id]. Returns null on success or error message.
  Future<String?> deleteRecord(int id) async {
    try {
      await _maintenanceRepository.deleteRecord(id);
      _records = _records.where((r) => r.id != id).toList();
      _notify();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete maintenance record. Please try again.';
    }
  }

  void clearDocumentErrors() {
    if (_documentFormError == null) return;
    _documentFormError = null;
    _notify();
  }

  /// Uploads a document for the loaded vehicle.
  Future<VehicleDocument?> uploadDocument({
    required DocumentType documentType,
    required DateTime expiryDate,
    String? title,
    required List<int> fileBytes,
    required String fileName,
  }) async {
    if (_isUploadingDocument || _vehicle == null) return null;

    _documentFormError = null;
    _isUploadingDocument = true;
    _notify();

    try {
      final uploaded = await _documentRepository.uploadDocument(
        vehicleId: _vehicle!.id,
        documentType: documentType,
        expiryDate: expiryDate,
        title: title,
        fileBytes: fileBytes,
        fileName: fileName,
      );
      _documents = [uploaded, ..._documents];
      _documents.sort((a, b) {
        final dateCmp = a.expiryDate.compareTo(b.expiryDate);
        return dateCmp != 0 ? dateCmp : b.id.compareTo(a.id);
      });
      _isUploadingDocument = false;
      _notify();
      return uploaded;
    } on ApiException catch (e) {
      _isUploadingDocument = false;
      _documentFormError = e.message;
      _notify();
      return null;
    } catch (e) {
      _isUploadingDocument = false;
      _documentFormError = e.toString();
      _notify();
      return null;
    }
  }

  /// Downloads raw bytes for document [id].
  Future<Uint8List> downloadDocumentBytes(int id) {
    return _documentRepository.downloadDocumentBytes(id);
  }

  /// Deletes the document with [id]. Returns null on success or error message.
  Future<String?> deleteDocument(int id) async {
    try {
      await _documentRepository.deleteDocument(id);
      _documents = _documents.where((d) => d.id != id).toList();
      _notify();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete document. Please try again.';
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

