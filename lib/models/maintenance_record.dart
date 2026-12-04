enum MaintenanceType {
  routineService('ROUTINE_SERVICE', 'Routine Service'),
  oilChange('OIL_CHANGE', 'Oil Change'),
  tireReplacement('TIRE_REPLACEMENT', 'Tire Replacement'),
  brakeService('BRAKE_SERVICE', 'Brake Service'),
  engineRepair('ENGINE_REPAIR', 'Engine Repair'),
  bodyWork('BODY_WORK', 'Body Work'),
  inspection('INSPECTION', 'Inspection'),
  fuel('FUEL', 'Fuel'),
  partsReplacement('PARTS_REPLACEMENT', 'Parts Replacement'),
  battery('BATTERY', 'Battery'),
  acService('AC_SERVICE', 'AC Service'),
  carWash('CAR_WASH', 'Car Wash'),
  tollParking('TOLL_PARKING', 'Toll / Parking'),
  other('OTHER', 'Other');

  const MaintenanceType(this.apiValue, this.label);
  final String apiValue;
  final String label;

  static MaintenanceType fromApi(String? value) {
    return MaintenanceType.values.firstWhere(
      (e) => e.apiValue == value,
      orElse: () => MaintenanceType.other,
    );
  }
}

class MaintenanceRecord {
  const MaintenanceRecord({
    this.id,
    this.vehicleId,
    this.vehicleNumber,
    required this.serviceDate,
    required this.maintenanceType,
    required this.cost,
    this.workshopVendor,
    this.odometerReading,
    this.notes,
    this.createdAt,
  });

  final int? id;
  final int? vehicleId;
  final String? vehicleNumber;
  final DateTime serviceDate;
  final MaintenanceType maintenanceType;
  final double cost;
  final String? workshopVendor;
  final int? odometerReading;
  final String? notes;
  final DateTime? createdAt;

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) {
    return MaintenanceRecord(
      id: (json['id'] as num?)?.toInt(),
      vehicleId: (json['vehicleId'] as num?)?.toInt(),
      vehicleNumber: json['vehicleNumber'] as String?,
      serviceDate: DateTime.parse(json['serviceDate'] as String),
      maintenanceType:
          MaintenanceType.fromApi(json['maintenanceType'] as String?),
      cost: (json['cost'] as num?)?.toDouble() ?? 0.0,
      workshopVendor: json['workshopVendor'] as String?,
      odometerReading: (json['odometerReading'] as num?)?.toInt(),
      notes: json['notes'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      'serviceDate': serviceDate.toIso8601String().split('T').first,
      'maintenanceType': maintenanceType.apiValue,
      'cost': cost,
      if (workshopVendor != null && workshopVendor!.isNotEmpty)
        'workshopVendor': workshopVendor,
      if (odometerReading != null) 'odometerReading': odometerReading,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }
}

