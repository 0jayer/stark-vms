import 'package:flutter/foundation.dart';

import '../../../../data/models/driver.dart';
import '../../../../data/models/vehicle.dart';
import '../../../../data/repositories/driver_repository.dart';
import '../../../../data/repositories/vehicle_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing the vehicle list state, driver assignment, and delete actions.
class VehicleListViewModel extends ChangeNotifier {
  VehicleListViewModel({
    required this._vehicleRepository,
    DriverRepository? driverRepository,
  }) : _driverRepository = driverRepository ?? DriverRepository();

  final VehicleRepository _vehicleRepository;
  final DriverRepository _driverRepository;

  List<Vehicle> _vehicles = [];
  List<Driver> _drivers = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Unmodifiable view of currently loaded vehicles.
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Unmodifiable view of available drivers for quick assignment.
  List<Driver> get drivers => List.unmodifiable(_drivers);

  /// True while the vehicle list is being fetched.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  /// Loads all vehicles (and available drivers) from the repositories.
  Future<void> loadVehicles() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      _vehicles = await _vehicleRepository.getVehicles();
      _errorMessage = null;
      try {
        _drivers = await _driverRepository.getDrivers();
      } catch (_) {
        _drivers = [];
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Assigns [driverId] (or unassigns when null) to [vehicleId].
  /// Returns null on success or an error message on failure.
  Future<String?> assignDriver(int vehicleId, int? driverId) async {
    try {
      final updated = await _vehicleRepository.assignDriver(vehicleId, driverId);
      _vehicles = _vehicles
          .map((v) => v.id == vehicleId ? updated : v)
          .toList();
      _notify();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to update driver assignment. Please try again.';
    }
  }

  /// Deletes the vehicle with [id]. Returns null on success or an error message on failure.
  Future<String?> deleteVehicle(int id) async {
    try {
      await _vehicleRepository.deleteVehicle(id);
      _vehicles = _vehicles.where((v) => v.id != id).toList();
      _notify();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete vehicle. Please try again.';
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

