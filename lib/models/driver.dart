enum DriverStatus {
  active('ACTIVE', 'Active'),
  inTrip('IN_TRIP', 'In Trip'),
  onLeave('ON_LEAVE', 'On Leave'),
  inactive('INACTIVE', 'Inactive');

  const DriverStatus(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static DriverStatus fromApi(String? value) {
    return DriverStatus.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => DriverStatus.active,
    );
  }
}

class Driver {
  const Driver({
    this.id,
    required this.name,
    required this.phone,
    required this.licenseNumber,
    this.licenseExpiryDate,
    this.email,
    this.address,
    this.status = DriverStatus.active,
    this.notes,
    this.createdAt,
    this.updatedAt,
  });

  final int? id;
  final String name;
  final String phone;
  final String licenseNumber;
  final DateTime? licenseExpiryDate;
  final String? email;
  final String? address;
  final DriverStatus status;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory Driver.fromJson(Map<String, dynamic> json) {
    return Driver(
      id: (json['id'] as num?)?.toInt(),
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      licenseNumber: json['licenseNumber'] as String? ?? '',
      licenseExpiryDate: json['licenseExpiryDate'] != null
          ? DateTime.tryParse(json['licenseExpiryDate'] as String)
          : null,
      email: json['email'] as String?,
      address: json['address'] as String?,
      status: DriverStatus.fromApi(json['status'] as String?),
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'name': name,
      'phone': phone,
      'licenseNumber': licenseNumber,
      if (licenseExpiryDate != null)
        'licenseExpiryDate':
            licenseExpiryDate!.toIso8601String().split('T').first,
      if (email != null && email!.isNotEmpty) 'email': email,
      if (address != null && address!.isNotEmpty) 'address': address,
      'status': status.apiValue,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }
}

