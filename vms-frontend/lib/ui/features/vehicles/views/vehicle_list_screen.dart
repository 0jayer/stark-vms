import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../data/models/vehicle.dart';
import '../view_models/vehicle_list_view_model.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_badge.dart';

/// Screen displaying the list of all company fleet vehicles loaded from the backend.
class VehicleListScreen extends StatefulWidget {
  const VehicleListScreen({super.key, required this.viewModel});

  final VehicleListViewModel viewModel;

  @override
  State<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends State<VehicleListScreen> {
  final _searchController = TextEditingController();
  Timer? _searchDebounce;

  VehicleListViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.loadVehicles();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _viewModel.setSearchQuery(value);
    });
  }

  void _clearSearch() {
    _searchDebounce?.cancel();
    _searchController.clear();
    _viewModel.setSearchQuery('');
    setState(() {});
  }

  Future<void> _handleDelete(BuildContext context, Vehicle vehicle) async {
    final confirmed = await showConfirmDeleteDialog(
      context: context,
      vehicleNumber: vehicle.vehicleNumber,
    );

    if (confirmed != true || !context.mounted) return;

    final errorMessage = await _viewModel.deleteVehicle(vehicle.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage ??
              'Vehicle "${vehicle.vehicleNumber}" removed successfully',
        ),
        backgroundColor:
            errorMessage != null ? AppTheme.errorRed : AppTheme.deepBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleAssignDriver(
    BuildContext context,
    Vehicle vehicle,
    int? driverId,
  ) async {
    if (driverId == vehicle.driverId) return;

    final errorMessage = await _viewModel.assignDriver(vehicle.id, driverId);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage ??
              (driverId == null
                  ? 'Driver unassigned from "${vehicle.vehicleNumber}"'
                  : 'Driver assigned to "${vehicle.vehicleNumber}"'),
        ),
        backgroundColor:
            errorMessage != null ? AppTheme.errorRed : AppTheme.deepBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildToolbar() {
    final currentSortKey = '${_viewModel.sortBy}:${_viewModel.sortDir}';
    const sortOptions = <String, String>{
      'id:desc': 'Newest First',
      'vehicleNumber:asc': 'Vehicle # (A–Z)',
      'vehicleNumber:desc': 'Vehicle # (Z–A)',
      'company:asc': 'Company (A–Z)',
      'status:asc': 'Status',
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 320,
            child: TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {});
                _onSearchChanged(val);
              },
              onSubmitted: (val) {
                _searchDebounce?.cancel();
                _viewModel.setSearchQuery(val);
              },
              decoration: InputDecoration(
                hintText: 'Search vehicle #, company, brand, driver...',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, size: 18),
                        tooltip: 'Clear search',
                        onPressed: _clearSearch,
                      )
                    : null,
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            width: 190,
            child: DropdownButtonFormField<VehicleStatus?>(
              initialValue: _viewModel.statusFilter,
              decoration: const InputDecoration(
                labelText: 'Status',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<VehicleStatus?>(
                  value: null,
                  child: Text('All Statuses'),
                ),
                ...VehicleStatus.values.map(
                  (s) => DropdownMenuItem<VehicleStatus?>(
                    value: s,
                    child: Text(s.label),
                  ),
                ),
              ],
              onChanged: _viewModel.isLoading
                  ? null
                  : (status) => _viewModel.setStatusFilter(status),
            ),
          ),
          SizedBox(
            width: 200,
            child: DropdownButtonFormField<String>(
              initialValue: sortOptions.containsKey(currentSortKey)
                  ? currentSortKey
                  : 'id:desc',
              decoration: const InputDecoration(
                labelText: 'Sort By',
                isDense: true,
              ),
              items: sortOptions.entries
                  .map(
                    (e) => DropdownMenuItem<String>(
                      value: e.key,
                      child: Text(e.value),
                    ),
                  )
                  .toList(),
              onChanged: _viewModel.isLoading
                  ? null
                  : (value) {
                      if (value == null) return;
                      final parts = value.split(':');
                      _viewModel.setSort(parts[0], parts[1]);
                    },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationFooter() {
    final total = _viewModel.totalElements;
    final totalPages = _viewModel.totalPages == 0 ? 1 : _viewModel.totalPages;
    final start = total == 0 ? 0 : (_viewModel.page * _viewModel.size) + 1;
    final end = (_viewModel.page * _viewModel.size) + _viewModel.vehicles.length;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.subtleBorder)),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          Text(
            'Showing $start–$end of $total vehicles',
            style: const TextStyle(fontSize: 13, color: AppTheme.textSecondary),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Page ${_viewModel.page + 1} of $totalPages',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.deepBlue,
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: _viewModel.isFirst || _viewModel.isLoading
                    ? null
                    : _viewModel.previousPage,
                icon: const Icon(Icons.chevron_left, size: 18),
                label: const Text('Previous'),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _viewModel.isLast || _viewModel.isLoading
                    ? null
                    : _viewModel.nextPage,
                icon: const Icon(Icons.chevron_right, size: 18),
                label: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    bool isLoading,
    String? errorMessage,
    List<Vehicle> vehicles,
  ) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline,
                size: 48,
                color: AppTheme.errorRed,
              ),
              const SizedBox(height: 16),
              const Text(
                'Failed to load vehicles',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.deepBlue,
                ),
              ),
              const SizedBox(height: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: _viewModel.loadVehicles,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (vehicles.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.directions_car_outlined,
                size: 48,
                color: AppTheme.textMuted,
              ),
              SizedBox(height: 12),
              Text(
                'No vehicles currently registered',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepBlue,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Click "Register Vehicle" above to add your first fleet vehicle.',
                style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: constraints.maxWidth),
            child: DataTable(
              columns: const [
                DataColumn(label: Text('Vehicle Number')),
                DataColumn(label: Text('Company')),
                DataColumn(label: Text('Type')),
                DataColumn(label: Text('Brand')),
                DataColumn(label: Text('Model')),
                DataColumn(label: Text('Status')),
                DataColumn(label: Text('Assigned Driver')),
                DataColumn(label: Text('Actions')),
              ],
              rows: vehicles.map((v) {
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        v.vehicleNumber,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepBlue,
                        ),
                      ),
                    ),
                    DataCell(Text(v.company)),
                    DataCell(Text(v.type)),
                    DataCell(Text(v.brand)),
                    DataCell(Text(v.model)),
                    DataCell(StatusBadge(status: v.status)),
                    DataCell(
                      PopupMenuButton<int>(
                        tooltip: 'Reassign driver',
                        onSelected: (selected) => _handleAssignDriver(
                          context,
                          v,
                          selected == -1 ? null : selected,
                        ),
                        itemBuilder: (context) => [
                          const PopupMenuItem<int>(
                            value: -1,
                            child: Text('Unassigned'),
                          ),
                          ..._viewModel.drivers.map(
                            (d) => PopupMenuItem<int>(
                              value: d.id,
                              child: Text('${d.name} (${d.licenseNumber})'),
                            ),
                          ),
                        ],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              v.driverName ?? 'Unassigned',
                              style: TextStyle(
                                color: v.driverName != null
                                    ? AppTheme.textPrimary
                                    : AppTheme.textMuted,
                                fontWeight: v.driverName != null
                                    ? FontWeight.w500
                                    : FontWeight.normal,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.arrow_drop_down,
                              size: 18,
                              color: AppTheme.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                    DataCell(
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(
                              Icons.visibility_outlined,
                              size: 18,
                              color: AppTheme.deepBlue,
                            ),
                            tooltip: 'View details & maintenance',
                            onPressed: () => context.go('/vehicles/${v.id}'),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 18,
                              color: AppTheme.corporateBlue,
                            ),
                            tooltip: 'Edit vehicle',
                            onPressed: () =>
                                context.go('/vehicles/edit/${v.id}'),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: AppTheme.errorRed,
                            ),
                            tooltip: 'Delete vehicle',
                            onPressed: () => _handleDelete(context, v),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isLoading = _viewModel.isLoading;
        final errorMessage = _viewModel.errorMessage;
        final vehicles = _viewModel.vehicles;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Page Header with main action button
              PageHeader(
                title: 'Fleet Vehicles',
                subtitle: isLoading
                    ? 'Loading company vehicles...'
                    : 'Manage and monitor all ${_viewModel.totalElements} registered company vehicles.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/vehicles/new'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Register Vehicle'),
                ),
              ),

              _buildToolbar(),

              // Table / state container card
              Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildContent(isLoading, errorMessage, vehicles),
                    if (!isLoading && errorMessage == null && vehicles.isNotEmpty)
                      _buildPaginationFooter(),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
