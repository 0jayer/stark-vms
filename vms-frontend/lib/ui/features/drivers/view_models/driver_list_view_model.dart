import 'package:flutter/foundation.dart';

import '../../../../data/models/driver.dart';
import '../../../../data/repositories/driver_repository.dart';
import '../../../../data/services/api_exception.dart';

/// ViewModel managing the driver list state and delete actions.
class DriverListViewModel extends ChangeNotifier {
  DriverListViewModel({required this._driverRepository});

  final DriverRepository _driverRepository;

  List<Driver> _drivers = [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _disposed = false;

  /// Unmodifiable view of currently loaded drivers.
  List<Driver> get drivers => List.unmodifiable(_drivers);

  /// True while the driver list is being fetched.
  bool get isLoading => _isLoading;

  /// Human-readable error message from the last failed fetch, or null.
  String? get errorMessage => _errorMessage;

  /// Loads all drivers from the repository.
  Future<void> loadDrivers() async {
    _isLoading = true;
    _errorMessage = null;
    _notify();

    try {
      _drivers = await _driverRepository.getDrivers();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      _notify();
    }
  }

  /// Deletes the driver with [id]. Returns null on success or an error message on failure.
  Future<String?> deleteDriver(int id) async {
    try {
      await _driverRepository.deleteDriver(id);
      _drivers = _drivers.where((d) => d.id != id).toList();
      _notify();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Failed to delete driver. Please try again.';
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

