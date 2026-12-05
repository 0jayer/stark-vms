import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../data/models/driver.dart';
import '../../../core/widgets/confirm_delete_dialog.dart';
import '../../../core/widgets/page_header.dart';
import '../view_models/driver_list_view_model.dart';

/// Screen displaying the list of all fleet drivers loaded from the backend.
class DriverListScreen extends StatefulWidget {
  const DriverListScreen({super.key, required this.viewModel});

  final DriverListViewModel viewModel;

  @override
  State<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends State<DriverListScreen> {
  DriverListViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.loadDrivers();
    });
  }

  Future<void> _handleDelete(BuildContext context, Driver driver) async {
    final confirmed = await showConfirmDeleteDriverDialog(
      context: context,
      driverName: driver.name,
    );

    if (confirmed != true || !context.mounted) return;

    final errorMessage = await _viewModel.deleteDriver(driver.id);
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          errorMessage ?? 'Driver "${driver.name}" removed successfully',
        ),
        backgroundColor:
            errorMessage != null ? AppTheme.errorRed : AppTheme.deepBlue,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _isExpired(DateTime expiry) {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final expiryDate = DateTime(expiry.year, expiry.month, expiry.day);
    return expiryDate.isBefore(todayDate);
  }

  Widget _buildContent(
    bool isLoading,
    String? errorMessage,
    List<Driver> drivers,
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
                'Failed to load drivers',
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
                onPressed: _viewModel.loadDrivers,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (drivers.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 64, horizontal: 24),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.badge_outlined,
                size: 48,
                color: AppTheme.textMuted,
              ),
              SizedBox(height: 12),
              Text(
                'No drivers currently registered',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.deepBlue,
                ),
              ),
              SizedBox(height: 4),
              Text(
                'Click "Add Driver" above to register your first fleet driver.',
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
                DataColumn(label: Text('Name')),
                DataColumn(label: Text('Phone')),
                DataColumn(label: Text('License #')),
                DataColumn(label: Text('License Expiry')),
                DataColumn(label: Text('Actions')),
              ],
              rows: drivers.map((d) {
                final expired = _isExpired(d.licenseExpiry);
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        d.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.deepBlue,
                        ),
                      ),
                    ),
                    DataCell(Text(d.phone)),
                    DataCell(Text(d.licenseNumber)),
                    DataCell(
                      Text(
                        Driver.formatDate(d.licenseExpiry),
                        style: TextStyle(
                          color: expired
                              ? AppTheme.errorRed
                              : AppTheme.textPrimary,
                          fontWeight:
                              expired ? FontWeight.w600 : FontWeight.normal,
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
                            tooltip: 'Edit driver',
                            onPressed: () =>
                                context.go('/drivers/edit/${d.id}'),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: AppTheme.errorRed,
                            ),
                            tooltip: 'Delete driver',
                            onPressed: () => _handleDelete(context, d),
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
        final drivers = _viewModel.drivers;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Fleet Drivers',
                subtitle: isLoading
                    ? 'Loading fleet drivers...'
                    : 'Manage and monitor all ${drivers.length} registered fleet drivers.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/drivers/new'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Driver'),
                ),
              ),
              Card(child: _buildContent(isLoading, errorMessage, drivers)),
            ],
          ),
        );
      },
    );
  }
}

