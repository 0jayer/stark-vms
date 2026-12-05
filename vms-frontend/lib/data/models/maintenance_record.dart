/// Represents a vehicle maintenance record matching the Spring Boot backend contract.
class MaintenanceRecord {
  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final DateTime serviceDate;
  final String maintenanceType;
  final double cost;
  final String workshop;
  final String? notes;

  const MaintenanceRecord({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    required this.workshop,
    this.notes,
  });

  /// Formats [date] as `YYYY-MM-DD` for Spring Boot `LocalDate` serialization.
  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Deserializes a [MaintenanceRecord] from a backend JSON map.
  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = (rawId is int) ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawVehicleId = json['vehicleId'];
    final vehicleId = (rawVehicleId is int)
        ? rawVehicleId
        : int.tryParse(rawVehicleId?.toString() ?? '') ?? 0;

    final rawDate = json['serviceDate'] as String?;
    final parsedDate = rawDate != null && rawDate.isNotEmpty
        ? DateTime.tryParse(rawDate)
        : null;

    final rawCost = json['cost'];
    final cost = rawCost is num
        ? rawCost.toDouble()
        : double.tryParse(rawCost?.toString() ?? '') ?? 0.0;

    return MaintenanceRecord(
      id: id,
      vehicleId: vehicleId,
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      serviceDate: parsedDate ?? DateTime.now(),
      maintenanceType: json['maintenanceType'] as String? ?? '',
      cost: cost,
      workshop: json['workshop'] as String? ?? '',
      notes: json['notes'] as String?,
    );
  }

  /// Serializes this [MaintenanceRecord] to a backend JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'vehicleId': vehicleId,
      'vehicleNumber': vehicleNumber,
      'serviceDate': formatDate(serviceDate),
      'maintenanceType': maintenanceType,
      'cost': cost,
      'workshop': workshop,
      'notes': notes,
    };
  }

  /// Creates a copy of this record with optional replacement fields.
  MaintenanceRecord copyWith({
    int? id,
    int? vehicleId,
    String? vehicleNumber,
    DateTime? serviceDate,
    String? maintenanceType,
    double? cost,
    String? workshop,
    String? notes,
    bool clearNotes = false,
  }) {
    return MaintenanceRecord(
      id: id ?? this.id,
      vehicleId: vehicleId ?? this.vehicleId,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      serviceDate: serviceDate ?? this.serviceDate,
      maintenanceType: maintenanceType ?? this.maintenanceType,
      cost: cost ?? this.cost,
      workshop: workshop ?? this.workshop,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }
}

