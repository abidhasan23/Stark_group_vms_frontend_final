class DriverAssignment {
  const DriverAssignment({
    required this.id,
    required this.vehicleId,
    required this.vehicleNumber,
    required this.vehicleBrandModel,
    required this.driverId,
    required this.driverName,
    required this.driverPhone,
    this.driverLicenseNumber,
    required this.assignedAt,
    this.unassignedAt,
    required this.active,
    this.notes,
    this.createdAt,
  });

  final int id;
  final int vehicleId;
  final String vehicleNumber;
  final String vehicleBrandModel;
  final int driverId;
  final String driverName;
  final String driverPhone;
  final String? driverLicenseNumber;
  final DateTime assignedAt;
  final DateTime? unassignedAt;
  final bool active;
  final String? notes;
  final DateTime? createdAt;

  factory DriverAssignment.fromJson(Map<String, dynamic> json) {
    return DriverAssignment(
      id: (json['id'] as num).toInt(),
      vehicleId: (json['vehicleId'] as num).toInt(),
      vehicleNumber: json['vehicleNumber'] as String? ?? '',
      vehicleBrandModel: json['vehicleBrandModel'] as String? ?? '',
      driverId: (json['driverId'] as num).toInt(),
      driverName: json['driverName'] as String? ?? '',
      driverPhone: json['driverPhone'] as String? ?? '',
      driverLicenseNumber: json['driverLicenseNumber'] as String?,
      assignedAt: DateTime.parse(json['assignedAt'] as String),
      unassignedAt: json['unassignedAt'] != null
          ? DateTime.tryParse(json['unassignedAt'] as String)
          : null,
      active: json['active'] as bool? ?? false,
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }
}

