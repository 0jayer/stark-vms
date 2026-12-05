import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../../../../data/models/maintenance_record.dart';
import '../../../../data/models/vehicle_document.dart';
import '../view_models/dashboard_view_model.dart';
import '../../../core/widgets/page_header.dart';
import '../../../core/widgets/status_badge.dart';

/// Dashboard overview displaying fleet statistics, document alerts, maintenance activity,
/// and recently added vehicles from the backend.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.viewModel});

  final DashboardViewModel viewModel;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Color _amberText = Color(0xFFD97706);
  static const Color _amberBg = Color(0xFFFFFBEB);
  static const Color _amberBorder = Color(0xFFFDE68A);

  DashboardViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel.loadDashboard();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final isLoading = _viewModel.isLoading;
        final errorMessage = _viewModel.errorMessage;
        final vehicles = _viewModel.vehicles;
        final hasNoData = _viewModel.summary == null && vehicles.isEmpty;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: 'Fleet Dashboard',
                subtitle: isLoading ? 'Loading fleet data from backend...' : 'Real-time overview of Stark Group vehicles, drivers, and compliance.',
                action: FilledButton.icon(
                  onPressed: () => context.go('/vehicles/new'),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Register Vehicle'),
                ),
              ),
              if (isLoading && hasNoData)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (errorMessage != null && hasNoData)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 48,
                      horizontal: 24,
                    ),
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
                            'Failed to load dashboard data',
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
                            onPressed: _viewModel.loadDashboard,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              else
                _buildDashboardContent(context),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDashboardContent(BuildContext context) {
    final recentVehicles = _viewModel.recentVehicles;
    final urgentDocuments = _viewModel.urgentDocuments;
    final recentMaintenance = _viewModel.recentMaintenance;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Vehicle KPI row
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = _responsiveCardWidth(constraints.maxWidth);

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Total Vehicles',
                  value: _viewModel.totalCount.toString(),
                  description: 'Total fleet size',
                  icon: Icons.local_shipping_outlined,
                  iconColor: AppTheme.deepBlue,
                  iconBg: AppTheme.neutralBg,
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Active',
                  value: _viewModel.activeCount.toString(),
                  description: 'In service & ready',
                  icon: Icons.check_circle_outline,
                  iconColor: AppTheme.successGreen,
                  iconBg: AppTheme.successGreenBg,
                  titleColor: AppTheme.successGreen,
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Maintenance',
                  value: _viewModel.maintenanceCount.toString(),
                  description: 'Scheduled or repair',
                  icon: Icons.build_outlined,
                  iconColor: AppTheme.maintenanceText,
                  iconBg: AppTheme.maintenanceBg,
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Inactive',
                  value: _viewModel.inactiveCount.toString(),
                  description: 'Decommissioned or idle',
                  icon: Icons.pause_circle_outline,
                  iconColor: AppTheme.neutralText,
                  iconBg: AppTheme.neutralBg,
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 16),

        // Operations, Drivers & Compliance KPI row
        LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth = _responsiveCardWidth(constraints.maxWidth);

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Total Drivers',
                  value: _viewModel.totalDrivers.toString(),
                  description: 'View all drivers',
                  icon: Icons.badge_outlined,
                  iconColor: AppTheme.corporateBlue,
                  iconBg: AppTheme.lightBlueHover,
                  onTap: () => context.go('/drivers'),
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Expired Documents',
                  value: _viewModel.expiredDocuments.toString(),
                  description: 'Immediate renewal needed',
                  icon: Icons.error_outline,
                  iconColor: AppTheme.errorRed,
                  iconBg: AppTheme.errorRedBg,
                  titleColor: AppTheme.errorRed,
                  valueColor: _viewModel.expiredDocuments > 0
                      ? AppTheme.errorRed
                      : AppTheme.deepBlue,
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Expiring Soon',
                  value: _viewModel.expiringSoonDocuments.toString(),
                  description: 'Within 30 days',
                  icon: Icons.schedule_outlined,
                  iconColor: _amberText,
                  iconBg: _amberBg,
                  titleColor: _amberText,
                  valueColor: _viewModel.expiringSoonDocuments > 0
                      ? _amberText
                      : AppTheme.deepBlue,
                ),
                _buildMetricCard(
                  width: cardWidth,
                  title: 'Maintenance Records',
                  value: _viewModel.totalMaintenanceRecords.toString(),
                  description:
                      'Total cost: \$${_viewModel.totalMaintenanceCost.toStringAsFixed(2)}',
                  icon: Icons.receipt_long_outlined,
                  iconColor: AppTheme.deepBlue,
                  iconBg: AppTheme.neutralBg,
                ),
              ],
            );
          },
        ),

        const SizedBox(height: 32),

        // Document Expiry Alerts & Recent Maintenance cards
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 900;
            final alertsCard = _buildDocumentAlertsCard(
              context,
              urgentDocuments,
            );
            final maintenanceCard = _buildRecentMaintenanceCard(
              context,
              recentMaintenance,
            );

            if (isWide) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: alertsCard),
                  const SizedBox(width: 16),
                  Expanded(child: maintenanceCard),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                alertsCard,
                const SizedBox(height: 16),
                maintenanceCard,
              ],
            );
          },
        ),

        const SizedBox(height: 32),

        // Recent Vehicles section header
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recently Added Vehicles',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.deepBlue,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Latest additions to the company fleet registry.',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            TextButton.icon(
              onPressed: () => context.go('/vehicles'),
              icon: const Icon(Icons.arrow_forward, size: 16),
              label: const Text('View All Vehicles'),
            ),
          ],
        ),

        const SizedBox(height: 12),

        // Recent Vehicles Table Card
        Card(
          child: recentVehicles.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48, horizontal: 24),
                  child: Center(
                    child: Text(
                      'No vehicles registered yet.',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: constraints.maxWidth,
                        ),
                        child: DataTable(
                          columns: const [
                            DataColumn(label: Text('Vehicle Number')),
                            DataColumn(label: Text('Company')),
                            DataColumn(label: Text('Type')),
                            DataColumn(label: Text('Brand & Model')),
                            DataColumn(label: Text('Status')),
                            DataColumn(label: Text('Action')),
                          ],
                          rows: recentVehicles.map((v) {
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
                                DataCell(Text('${v.brand} ${v.model}')),
                                DataCell(StatusBadge(status: v.status)),
                                DataCell(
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
                                ),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  double _responsiveCardWidth(double maxWidth) {
    int columns = 1;
    if (maxWidth >= 1000) {
      columns = 4;
    } else if (maxWidth >= 560) {
      columns = 2;
    }
    return (maxWidth - ((columns - 1) * 16)) / columns;
  }

  Widget _buildDocumentAlertsCard(
    BuildContext context,
    List<VehicleDocument> urgentDocuments,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Document Expiry Alerts',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.deepBlue,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Expired or expiring within 30 days.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            if (urgentDocuments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'All vehicle documents are up to date.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ...urgentDocuments.map((doc) {
                return InkWell(
                  onTap: () => context.go('/vehicles/${doc.vehicleId}'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${doc.vehicleNumber} • ${doc.documentType.label}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppTheme.deepBlue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Expires ${VehicleDocument.formatDate(doc.expiryDate)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        _buildExpiryBadge(doc.expiryStatus),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentMaintenanceCard(
    BuildContext context,
    List<MaintenanceRecord> recentMaintenance,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Recent Maintenance',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.deepBlue,
              ),
            ),
            const SizedBox(height: 2),
            const Text(
              'Latest service logs across the fleet.',
              style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 16),
            if (recentMaintenance.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No maintenance records logged yet.',
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ...recentMaintenance.map((record) {
                return InkWell(
                  onTap: () => context.go('/vehicles/${record.vehicleId}'),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 4,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${record.vehicleNumber} • ${record.maintenanceType}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                  color: AppTheme.deepBlue,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${MaintenanceRecord.formatDate(record.serviceDate)} • ${record.workshop}',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '\$${record.cost.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppTheme.deepBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }

  Widget _buildExpiryBadge(DocumentExpiryStatus status) {
    final (Color fg, Color bg, Color border) = switch (status) {
      DocumentExpiryStatus.expired => (
        AppTheme.errorRed,
        AppTheme.errorRedBg,
        AppTheme.errorRedBorder,
      ),
      DocumentExpiryStatus.expiringSoon => (_amberText, _amberBg, _amberBorder),
      DocumentExpiryStatus.valid => (
        AppTheme.successGreen,
        AppTheme.successGreenBg,
        AppTheme.successGreenBorder,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Text(
        status.label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }

  Widget _buildMetricCard({
    required double width,
    required String title,
    required String value,
    required String description,
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    Color? titleColor,
    Color? valueColor,
    VoidCallback? onTap,
  }) {
    final content = Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: titleColor ?? AppTheme.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: iconColor),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: valueColor ?? AppTheme.deepBlue,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12, color: AppTheme.textMuted),
          ),
        ],
      ),
    );

    return SizedBox(
      width: width,
      child: Card(
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                child: content,
              )
            : content,
      ),
    );
  }
}
