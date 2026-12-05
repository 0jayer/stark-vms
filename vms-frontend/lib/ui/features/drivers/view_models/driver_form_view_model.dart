import 'package:flutter/foundation.dart';

import '../../../../data/models/driver.dart';
import '../../../../data/repositories/driver_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing loading and saving state for the driver create/edit form.
class DriverFormViewModel extends ChangeNotifier {
  DriverFormViewModel({required this._driverRepository});

  final DriverRepository _driverRepository;

  bool _isLoadingExisting = false;
  String? _loadError;
  bool _isSaving = false;
  String? _formError;
  Map<String, String> _serverErrors = {};
  Driver? _loadedDriver;
  bool _disposed = false;

  bool get isLoadingExisting => _isLoadingExisting;
  String? get loadError => _loadError;
  bool get isSaving => _isSaving;
  String? get formError => _formError;
  Map<String, String> get serverErrors => Map.unmodifiable(_serverErrors);
  Driver? get loadedDriver => _loadedDriver;

  /// Loads an existing driver by [rawDriverId]. Returns the loaded [Driver]
  /// on success, or null if the id is invalid or the request fails.
  Future<Driver?> loadDriver(String? rawDriverId) async {
    final id = rawDriverId == null ? null : int.tryParse(rawDriverId);
    if (id == null) {
      _loadError = 'Invalid driver id.';
      _notify();
      return null;
    }

    _isLoadingExisting = true;
    _loadError = null;
    _notify();

    try {
      final driver = await _driverRepository.getDriver(id);
      _loadedDriver = driver;
      _isLoadingExisting = false;
      _notify();
      return driver;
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

  /// Creates or updates [driver]. Returns the saved [Driver] on success, or
  /// null on failure (populating [serverErrors] or [formError]).
  Future<Driver?> saveDriver({
    required bool isEditing,
    required Driver driver,
  }) async {
    if (_isSaving) return null;

    _serverErrors = {};
    _formError = null;
    _isSaving = true;
    _notify();

    try {
      final saved = isEditing
          ? await _driverRepository.updateDriver(driver)
          : await _driverRepository.createDriver(driver);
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

