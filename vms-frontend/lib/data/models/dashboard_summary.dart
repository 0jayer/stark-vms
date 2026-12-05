import 'maintenance_record.dart';
import 'vehicle_document.dart';

/// Aggregated fleet summary returned by `GET /api/dashboard/summary`.
class DashboardSummary {
  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;
  final int totalDrivers;
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;
  final List<VehicleDocument> urgentDocuments;
  final List<MaintenanceRecord> recentMaintenance;

  const DashboardSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.maintenanceVehicles,
    required this.inactiveVehicles,
    required this.totalDrivers,
    required this.expiredDocuments,
    required this.expiringSoonDocuments,
    required this.totalMaintenanceRecords,
    required this.totalMaintenanceCost,
    required this.urgentDocuments,
    required this.recentMaintenance,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final rawUrgent = json['urgentDocuments'];
    final urgentDocuments = rawUrgent is List
        ? rawUrgent
              .map((item) => VehicleDocument.fromJson(item as Map<String, dynamic>))
              .toList()
        : <VehicleDocument>[];

    final rawMaintenance = json['recentMaintenance'];
    final recentMaintenance = rawMaintenance is List
        ? rawMaintenance
              .map((item) => MaintenanceRecord.fromJson(item as Map<String, dynamic>))
              .toList()
        : <MaintenanceRecord>[];

    return DashboardSummary(
      totalVehicles: _asInt(json['totalVehicles']),
      activeVehicles: _asInt(json['activeVehicles']),
      maintenanceVehicles: _asInt(json['maintenanceVehicles']),
      inactiveVehicles: _asInt(json['inactiveVehicles']),
      totalDrivers: _asInt(json['totalDrivers']),
      expiredDocuments: _asInt(json['expiredDocuments']),
      expiringSoonDocuments: _asInt(json['expiringSoonDocuments']),
      totalMaintenanceRecords: _asInt(json['totalMaintenanceRecords']),
      totalMaintenanceCost: _asDouble(json['totalMaintenanceCost']),
      urgentDocuments: urgentDocuments,
      recentMaintenance: recentMaintenance,
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0.0;
  }
}

