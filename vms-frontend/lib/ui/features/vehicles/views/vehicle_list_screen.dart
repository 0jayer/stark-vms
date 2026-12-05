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
  VehicleListViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.loadVehicles();
    });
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
                    : 'Manage and monitor all ${vehicles.length} registered company vehicles.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/vehicles/new'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Register Vehicle'),
                ),
              ),

              // Table / state container card
              Card(child: _buildContent(isLoading, errorMessage, vehicles)),
            ],
          ),
        );
      },
    );
  }
}
