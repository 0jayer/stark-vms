/// Represents a driver entity matching the Spring Boot backend contract.
class Driver {
  final int id;
  final String name;
  final String phone;
  final String licenseNumber;
  final DateTime licenseExpiry;
  final String? notes;

  const Driver({
    required this.id,
    required this.name,
    required this.phone,
    required this.licenseNumber,
    required this.licenseExpiry,
    this.notes,
  });

  /// Formats [date] as `YYYY-MM-DD` for Spring Boot `LocalDate` serialization.
  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  /// Deserializes a [Driver] from a backend JSON map.
  factory Driver.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = (rawId is int) ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawExpiry = json['licenseExpiry'] as String?;
    final parsedExpiry = rawExpiry != null && rawExpiry.isNotEmpty
        ? DateTime.tryParse(rawExpiry)
        : null;

    return Driver(
      id: id,
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      licenseNumber: json['licenseNumber'] as String? ?? '',
      licenseExpiry: parsedExpiry ?? DateTime.now(),
      notes: json['notes'] as String?,
    );
  }

  /// Serializes this [Driver] to a backend JSON map.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'licenseNumber': licenseNumber,
      'licenseExpiry': formatDate(licenseExpiry),
      'notes': notes,
    };
  }

  /// Creates a copy of this driver with optional replacement fields.
  Driver copyWith({
    int? id,
    String? name,
    String? phone,
    String? licenseNumber,
    DateTime? licenseExpiry,
    String? notes,
    bool clearNotes = false,
  }) {
    return Driver(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      licenseNumber: licenseNumber ?? this.licenseNumber,
      licenseExpiry: licenseExpiry ?? this.licenseExpiry,
      notes: clearNotes ? null : (notes ?? this.notes),
    );
  }
}

