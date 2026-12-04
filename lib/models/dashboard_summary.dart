import 'driver_assignment.dart';
import 'maintenance_record.dart';
import 'vehicle_document.dart';

class DashboardSummary {
  const DashboardSummary({
    required this.totalVehicles,
    required this.activeVehicles,
    required this.maintenanceVehicles,
    required this.inactiveVehicles,
    required this.totalDrivers,
    required this.activeDrivers,
    required this.assignedVehicles,
    required this.unassignedVehicles,
    required this.totalDocuments,
    required this.validDocuments,
    required this.expiredDocuments,
    required this.expiringSoonDocuments,
    required this.totalMaintenanceRecords,
    required this.totalMaintenanceCost,
    required this.expiringDocumentsList,
    required this.recentMaintenanceList,
    required this.activeAssignmentsList,
  });

  final int totalVehicles;
  final int activeVehicles;
  final int maintenanceVehicles;
  final int inactiveVehicles;
  final int totalDrivers;
  final int activeDrivers;
  final int assignedVehicles;
  final int unassignedVehicles;
  final int totalDocuments;
  final int validDocuments;
  final int expiredDocuments;
  final int expiringSoonDocuments;
  final int totalMaintenanceRecords;
  final double totalMaintenanceCost;
  final List<VehicleDocument> expiringDocumentsList;
  final List<MaintenanceRecord> recentMaintenanceList;
  final List<DriverAssignment> activeAssignmentsList;

  factory DashboardSummary.fromJson(Map<String, dynamic> json) {
    final expDocs = (json['expiringDocumentsList'] as List<dynamic>? ?? [])
        .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
        .toList();
    final recentMaint = (json['recentMaintenanceList'] as List<dynamic>? ?? [])
        .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
    final activeAssignments =
        (json['activeAssignmentsList'] as List<dynamic>? ?? [])
            .map((e) => DriverAssignment.fromJson(e as Map<String, dynamic>))
            .toList();

    return DashboardSummary(
      totalVehicles: (json['totalVehicles'] as num?)?.toInt() ?? 0,
      activeVehicles: (json['activeVehicles'] as num?)?.toInt() ?? 0,
      maintenanceVehicles: (json['maintenanceVehicles'] as num?)?.toInt() ?? 0,
      inactiveVehicles: (json['inactiveVehicles'] as num?)?.toInt() ?? 0,
      totalDrivers: (json['totalDrivers'] as num?)?.toInt() ?? 0,
      activeDrivers: (json['activeDrivers'] as num?)?.toInt() ?? 0,
      assignedVehicles: (json['assignedVehicles'] as num?)?.toInt() ?? 0,
      unassignedVehicles: (json['unassignedVehicles'] as num?)?.toInt() ?? 0,
      totalDocuments: (json['totalDocuments'] as num?)?.toInt() ?? 0,
      validDocuments: (json['validDocuments'] as num?)?.toInt() ?? 0,
      expiredDocuments: (json['expiredDocuments'] as num?)?.toInt() ?? 0,
      expiringSoonDocuments:
          (json['expiringSoonDocuments'] as num?)?.toInt() ?? 0,
      totalMaintenanceRecords:
          (json['totalMaintenanceRecords'] as num?)?.toInt() ?? 0,
      totalMaintenanceCost:
          (json['totalMaintenanceCost'] as num?)?.toDouble() ?? 0.0,
      expiringDocumentsList: expDocs,
      recentMaintenanceList: recentMaint,
      activeAssignmentsList: activeAssignments,
    );
  }
}
