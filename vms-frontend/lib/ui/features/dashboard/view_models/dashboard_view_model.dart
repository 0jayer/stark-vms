import 'package:flutter/foundation.dart';

import '../../../../data/models/vehicle.dart';
import '../../../../data/repositories/vehicle_repository.dart';

/// ViewModel managing fleet summary metrics and recent vehicles for the dashboard.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({required this._vehicleRepository});

  final VehicleRepository _vehicleRepository;

  List<Vehicle> _vehicles = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Unmodifiable view of loaded vehicles.
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// True while a fleet fetch request is in flight.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  int get totalCount => _vehicles.length;

  int get activeCount =>
      _vehicles.where((v) => v.status == VehicleStatus.active).length;

  int get maintenanceCount =>
      _vehicles.where((v) => v.status == VehicleStatus.maintenance).length;

  int get inactiveCount =>
      _vehicles.where((v) => v.status == VehicleStatus.inactive).length;

  /// Up to the 5 most recently added vehicles.
  List<Vehicle> get recentVehicles => _vehicles.reversed.take(5).toList();

  /// Loads fleet vehicles from the repository.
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

