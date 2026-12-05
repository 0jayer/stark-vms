import 'package:flutter/foundation.dart';

import '../../../../data/models/dashboard_summary.dart';
import '../../../../data/models/maintenance_record.dart';
import '../../../../data/models/vehicle.dart';
import '../../../../data/models/vehicle_document.dart';
import '../../../../data/repositories/dashboard_repository.dart';
import '../../../../data/repositories/vehicle_repository.dart';

/// ViewModel managing fleet summary metrics, alerts, and recent vehicles for the dashboard.
class DashboardViewModel extends ChangeNotifier {
  DashboardViewModel({
    required this._vehicleRepository,
    required this._dashboardRepository,
  });

  final VehicleRepository _vehicleRepository;
  final DashboardRepository _dashboardRepository;

  List<Vehicle> _vehicles = [];
  DashboardSummary? _summary;
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Unmodifiable view of loaded vehicles.
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Aggregated summary from `GET /api/dashboard/summary`, or null if not yet loaded.
  DashboardSummary? get summary => _summary;

  /// True while a dashboard fetch request is in flight.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  int get totalCount => _summary?.totalVehicles ?? _vehicles.length;

  int get activeCount =>
      _summary?.activeVehicles ??
      _vehicles.where((v) => v.status == VehicleStatus.active).length;

  int get maintenanceCount =>
      _summary?.maintenanceVehicles ??
      _vehicles.where((v) => v.status == VehicleStatus.maintenance).length;

  int get inactiveCount =>
      _summary?.inactiveVehicles ??
      _vehicles.where((v) => v.status == VehicleStatus.inactive).length;

  int get totalDrivers => _summary?.totalDrivers ?? 0;

  int get expiredDocuments => _summary?.expiredDocuments ?? 0;

  int get expiringSoonDocuments => _summary?.expiringSoonDocuments ?? 0;

  int get totalMaintenanceRecords => _summary?.totalMaintenanceRecords ?? 0;

  double get totalMaintenanceCost => _summary?.totalMaintenanceCost ?? 0.0;

  List<VehicleDocument> get urgentDocuments =>
      List.unmodifiable(_summary?.urgentDocuments ?? const []);

  List<MaintenanceRecord> get recentMaintenance =>
      List.unmodifiable(_summary?.recentMaintenance ?? const []);

  /// Up to the 5 most recently added vehicles.
  List<Vehicle> get recentVehicles => _vehicles.reversed.take(5).toList();

  /// Loads aggregated summary metrics and recent vehicles from the backend.
  Future<void> loadDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final results = await Future.wait([
        _dashboardRepository.getSummary(),
        _vehicleRepository.getVehicles(),
      ]);
      _summary = results[0] as DashboardSummary;
      _vehicles = results[1] as List<Vehicle>;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Alias for [loadDashboard] kept for backwards compatibility.
  Future<void> loadVehicles() => loadDashboard();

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
