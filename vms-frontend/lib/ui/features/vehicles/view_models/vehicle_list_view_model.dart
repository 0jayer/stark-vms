import 'package:flutter/foundation.dart';

import '../../../../data/models/vehicle.dart';
import '../../../../data/repositories/vehicle_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing the vehicle list state and delete actions.
class VehicleListViewModel extends ChangeNotifier {
  VehicleListViewModel({required this._vehicleRepository});

  final VehicleRepository _vehicleRepository;

  List<Vehicle> _vehicles = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Unmodifiable view of currently loaded vehicles.
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// True while the vehicle list is being fetched.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  /// Loads all vehicles from the repository.
  Future<void> loadVehicles() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      _vehicles = await _vehicleRepository.getVehicles();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _notify();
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

