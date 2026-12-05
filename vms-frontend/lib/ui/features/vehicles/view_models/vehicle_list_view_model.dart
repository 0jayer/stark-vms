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

  String _searchQuery = '';
  VehicleStatus? _statusFilter;
  String _sortBy = 'id';
  String _sortDir = 'desc';
  int _page = 0;
  int _size = 10;
  int _totalElements = 0;
  int _totalPages = 0;
  bool _isFirst = true;
  bool _isLast = true;

  /// Unmodifiable view of currently loaded vehicles.
  List<Vehicle> get vehicles => List.unmodifiable(_vehicles);

  /// Unmodifiable view of available drivers for quick assignment.
  List<Driver> get drivers => List.unmodifiable(_drivers);

  /// True while the vehicle list is being fetched.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  String get searchQuery => _searchQuery;
  VehicleStatus? get statusFilter => _statusFilter;
  String get sortBy => _sortBy;
  String get sortDir => _sortDir;
  int get page => _page;
  int get size => _size;
  int get totalElements => _totalElements;
  int get totalPages => _totalPages;
  bool get isFirst => _isFirst;
  bool get isLast => _isLast;

  /// Loads the current page of vehicles (and available drivers) from the repositories.
  Future<void> loadVehicles() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      final paged = await _vehicleRepository.getVehiclesPage(
        search: _searchQuery,
        status: _statusFilter,
        page: _page,
        size: _size,
        sortBy: _sortBy,
        sortDir: _sortDir,
      );
      _vehicles = paged.content;
      _page = paged.page;
      _size = paged.size;
      _totalElements = paged.totalElements;
      _totalPages = paged.totalPages;
      _isFirst = paged.first;
      _isLast = paged.last;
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

  /// Updates search query, resets to page 0, and reloads.
  Future<void> setSearchQuery(String query) async {
    final trimmed = query.trim();
    if (_searchQuery == trimmed) return;
    _searchQuery = trimmed;
    _page = 0;
    await loadVehicles();
  }

  /// Updates status filter, resets to page 0, and reloads.
  Future<void> setStatusFilter(VehicleStatus? status) async {
    if (_statusFilter == status) return;
    _statusFilter = status;
    _page = 0;
    await loadVehicles();
  }

  /// Updates sort field and direction, resets to page 0, and reloads.
  Future<void> setSort(String sortBy, String sortDir) async {
    if (_sortBy == sortBy && _sortDir == sortDir) return;
    _sortBy = sortBy;
    _sortDir = sortDir;
    _page = 0;
    await loadVehicles();
  }

  /// Advances to the next page if available.
  Future<void> nextPage() async {
    if (_isLast || _isLoading) return;
    _page += 1;
    await loadVehicles();
  }

  /// Goes back to the previous page if available.
  Future<void> previousPage() async {
    if (_isFirst || _page <= 0 || _isLoading) return;
    _page -= 1;
    await loadVehicles();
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
      if (_totalElements > 0) _totalElements -= 1;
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

