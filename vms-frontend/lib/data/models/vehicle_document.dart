/// Supported vehicle document categories matching the backend `DocumentType` enum.
enum DocumentType {
  registration('Registration', 'REGISTRATION'),
  taxToken('Tax Token', 'TAX_TOKEN'),
  insurance('Insurance', 'INSURANCE'),
  fitnessCertificate('Fitness Certificate', 'FITNESS_CERTIFICATE'),
  other('Other', 'OTHER');

  final String label;
  final String backendValue;
  const DocumentType(this.label, this.backendValue);

  static DocumentType fromBackendString(String? value) {
    final normalized = value?.trim().toUpperCase();
    for (final t in DocumentType.values) {
      if (t.backendValue == normalized) return t;
    }
    return DocumentType.other;
  }
}

/// Expiry status computed by the backend `DocumentExpiryEvaluator`.
enum DocumentExpiryStatus {
  expired('Expired', 'EXPIRED'),
  expiringSoon('Expiring Soon', 'EXPIRING_SOON'),
  valid('Valid', 'VALID');

  final String label;
  final String backendValue;
  const DocumentExpiryStatus(this.label, this.backendValue);

  static DocumentExpiryStatus fromBackendString(String? value) {
    final normalized = value?.trim().toUpperCase();
    for (final s in DocumentExpiryStatus.values) {
      if (s.backendValue == normalized) return s;
    }
    return DocumentExpiryStatus.valid;
  }
}

/// Metadata for a vehicle document stored in the backend.
class VehicleDocument {
  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final DocumentType documentType;
  final String? title;
  final String fileName;
  final String contentType;
  final int fileSize;
  final DateTime expiryDate;
  final DocumentExpiryStatus expiryStatus;
  final DateTime? uploadedAt;

  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.documentType,
    this.title,
    required this.fileName,
    required this.contentType,
    required this.fileSize,
    required this.expiryDate,
    required this.expiryStatus,
    this.uploadedAt,
  });

  static String formatDate(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'];
    final id = (rawId is int) ? rawId : int.tryParse(rawId?.toString() ?? '') ?? 0;

    final rawVehicleId = json['vehicleId'];
    final vehicleId = (rawVehicleId is int)
        ? rawVehicleId
        : int.tryParse(rawVehicleId?.toString() ?? '') ?? 0;

    final rawExpiry = json['expiryDate'] as String?;
    final parsedExpiry = rawExpiry != null && rawExpiry.isNotEmpty
        ? DateTime.tryParse(rawExpiry)
        : null;

    final rawUploadedAt = json['uploadedAt'] as String?;
    final parsedUploadedAt = rawUploadedAt != null && rawUploadedAt.isNotEmpty
        ? DateTime.tryParse(rawUploadedAt)
        : null;

    return VehicleDocument(
      id: id,
      vehicleId: vehicleId,
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      documentType: DocumentType.fromBackendString(json['documentType'] as String?),
      title: json['title'] as String?,
      fileName: json['fileName'] as String? ?? '',
      contentType: json['contentType'] as String? ?? 'application/octet-stream',
      fileSize: (json['fileSize'] as num?)?.toInt() ?? 0,
      expiryDate: parsedExpiry ?? DateTime.now(),
      expiryStatus: DocumentExpiryStatus.fromBackendString(
        json['expiryStatus'] as String?,
      ),
      uploadedAt: parsedUploadedAt,
    );
  }
}

