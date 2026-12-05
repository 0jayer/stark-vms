import 'package:flutter/foundation.dart';

import '../../../../data/models/vehicle.dart';
import '../../../../data/repositories/vehicle_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing loading and saving state for the vehicle create/edit form.
class VehicleFormViewModel extends ChangeNotifier {
  VehicleFormViewModel({required this._vehicleRepository});

  final VehicleRepository _vehicleRepository;

  bool _isLoadingExisting = false;
  String? _loadError;
  bool _isSaving = false;
  String? _formError;
  Map<String, String> _serverErrors = {};
  Vehicle? _loadedVehicle;
  bool _disposed = false;

  bool get isLoadingExisting => _isLoadingExisting;
  String? get loadError => _loadError;
  bool get isSaving => _isSaving;
  String? get formError => _formError;
  Map<String, String> get serverErrors => Map.unmodifiable(_serverErrors);
  Vehicle? get loadedVehicle => _loadedVehicle;

  /// Loads an existing vehicle by [rawVehicleId]. Returns the loaded [Vehicle]
  /// on success, or null if the id is invalid or the request fails.
  Future<Vehicle?> loadVehicle(String? rawVehicleId) async {
    final id = rawVehicleId == null ? null : int.tryParse(rawVehicleId);
    if (id == null) {
      _loadError = 'Invalid vehicle id.';
      _notify();
      return null;
    }

    _isLoadingExisting = true;
    _loadError = null;
    _notify();

    try {
      final vehicle = await _vehicleRepository.getVehicle(id);
      _loadedVehicle = vehicle;
      _isLoadingExisting = false;
      _notify();
      return vehicle;
    } catch (e) {
      _isLoadingExisting = false;
      _loadError = e.toString();
      _notify();
      return null;
    }
  }

  /// Clears previous validation and banner errors before a new submit attempt.
  void clearErrors() {
    if (_serverErrors.isEmpty && _formError == null) return;
    _serverErrors = {};
    _formError = null;
    _notify();
  }

  /// Creates or updates [vehicle]. Returns the saved [Vehicle] on success, or
  /// null on failure (populating [serverErrors] or [formError]).
  Future<Vehicle?> saveVehicle({
    required bool isEditing,
    required Vehicle vehicle,
  }) async {
    if (_isSaving) return null;

    _serverErrors = {};
    _formError = null;
    _isSaving = true;
    _notify();

    try {
      final saved = isEditing
          ? await _vehicleRepository.updateVehicle(vehicle)
          : await _vehicleRepository.createVehicle(vehicle);
      _isSaving = false;
      _notify();
      return saved;
    } on ApiException catch (e) {
      _isSaving = false;
      _serverErrors = e.fieldErrorStrings;
      _formError = _serverErrors.isEmpty ? e.message : null;
      _notify();
      return null;
    } catch (e) {
      _isSaving = false;
      _formError = e.toString();
      _notify();
      return null;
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

