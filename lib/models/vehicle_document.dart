enum DocumentType {
  registration('REGISTRATION', 'Registration'),
  taxToken('TAX_TOKEN', 'Tax Token'),
  insurance('INSURANCE', 'Insurance'),
  fitnessCertificate('FITNESS_CERTIFICATE', 'Fitness Certificate'),
  routePermit('ROUTE_PERMIT', 'Route Permit'),
  drivingLicense('DRIVING_LICENSE', 'Driving License'),
  other('OTHER', 'Other');

  const DocumentType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DocumentType fromApi(String? value) {
    return DocumentType.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => DocumentType.other,
    );
  }
}

enum DocumentExpiryStatus {
  valid('VALID', 'Valid'),
  expiringSoon('EXPIRING_SOON', 'Expiring Soon'),
  expired('EXPIRED', 'Expired'),
  noExpiry('NO_EXPIRY', 'No Expiry');

  const DocumentExpiryStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DocumentExpiryStatus fromApi(String? value) {
    return DocumentExpiryStatus.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => DocumentExpiryStatus.noExpiry,
    );
  }
}

class VehicleDocument {
  const VehicleDocument({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.documentType,
    this.documentNumber,
    this.fileName,
    this.contentType,
    this.fileSize,
    this.hasFile = false,
    this.issueDate,
    this.expiryDate,
    required this.expiryStatus,
    this.daysUntilExpiry,
    this.notes,
    this.createdAt,
  });

  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final DocumentType documentType;
  final String? documentNumber;
  final String? fileName;
  final String? contentType;
  final int? fileSize;
  final bool hasFile;
  final DateTime? issueDate;
  final DateTime? expiryDate;
  final DocumentExpiryStatus expiryStatus;
  final int? daysUntilExpiry;
  final String? notes;
  final DateTime? createdAt;

  factory VehicleDocument.fromJson(Map<String, dynamic> json) {
    return VehicleDocument(
      id: (json['id'] as num).toInt(),
      vehicleId: (json['vehicleId'] as num).toInt(),
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      documentType: DocumentType.fromApi(json['documentType'] as String?),
      documentNumber: json['documentNumber'] as String?,
      fileName: json['fileName'] as String?,
      contentType: json['contentType'] as String?,
      fileSize: (json['fileSize'] as num?)?.toInt(),
      hasFile: json['hasFile'] as bool? ?? false,
      issueDate: json['issueDate'] != null
          ? DateTime.tryParse(json['issueDate'] as String)
          : null,
      expiryDate: json['expiryDate'] != null
          ? DateTime.tryParse(json['expiryDate'] as String)
          : null,
      expiryStatus:
          DocumentExpiryStatus.fromApi(json['expiryStatus'] as String?),
      daysUntilExpiry: (json['daysUntilExpiry'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}

