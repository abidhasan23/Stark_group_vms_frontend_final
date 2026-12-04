import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/driver_assignment.dart';
import '../models/maintenance_record.dart';
import '../models/page_response.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';

class FleetApi {
  const FleetApi(this._dio);

  final Dio _dio;

  static String enumToApi(Enum value) {
    final name = value.name;
    final buffer = StringBuffer();
    for (var i = 0; i < name.length; i++) {
      final ch = name[i];
      if (ch.toUpperCase() == ch && ch.toLowerCase() != ch && i > 0) {
        buffer.write('_');
      }
      buffer.write(ch.toUpperCase());
    }
    return buffer.toString();
  }

  Future<PageResponse<Vehicle>> getVehicles({
    int page = 0,
    int size = 10,
    String? search,
    VehicleStatus? status,
    VehicleType? vehicleType,
    FuelType? fuelType,
    String sortBy = 'id',
    String sortDir = 'desc',
  }) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/vehicles',
      queryParameters: {
        'page': page,
        'size': size,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null) 'status': enumToApi(status),
        if (vehicleType != null) 'vehicleType': enumToApi(vehicleType),
        if (fuelType != null) 'fuelType': enumToApi(fuelType),
        'sortBy': sortBy,
        'sortDir': sortDir,
      },
    );
    return PageResponse<Vehicle>.fromJson(
      resp.data!,
      (json) => Vehicle.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<Vehicle> updateVehicleStatus(int id, VehicleStatus status) async {
    final resp = await _dio.patch<Map<String, dynamic>>(
      '/vehicles/$id/status',
      data: {'status': enumToApi(status)},
    );
    return Vehicle.fromJson(resp.data!);
  }

  Future<Vehicle> assignDriver(
    int id,
    int? driverId, {
    String? notes,
  }) async {
    final resp = await _dio.patch<Map<String, dynamic>>(
      '/vehicles/$id/assign-driver',
      data: {
        'driverId': driverId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
    return Vehicle.fromJson(resp.data!);
  }

  Future<List<DriverAssignment>> getVehicleAssignments(int vehicleId) async {
    final resp =
        await _dio.get<List<dynamic>>('/vehicles/$vehicleId/assignments');
    return (resp.data ?? [])
        .map((e) => DriverAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<DriverAssignment>> getDriverAssignments(int driverId) async {
    final resp =
        await _dio.get<List<dynamic>>('/drivers/$driverId/assignments');
    return (resp.data ?? [])
        .map((e) => DriverAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<DriverAssignment>> getAssignments({bool activeOnly = false}) async {
    final resp = await _dio.get<List<dynamic>>(
      '/assignments',
      queryParameters: {'activeOnly': activeOnly},
    );
    return (resp.data ?? [])
        .map((e) => DriverAssignment.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<DriverAssignment> assignDriverWithHistory({
    required int vehicleId,
    required int driverId,
    String? notes,
    bool replaceExisting = true,
  }) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/vehicles/$vehicleId/assignments',
      data: {
        'driverId': driverId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
        'replaceExisting': replaceExisting,
      },
    );
    return DriverAssignment.fromJson(resp.data!);
  }

  Future<void> unassignDriver(int vehicleId, {String? notes}) async {
    await _dio.post<void>(
      '/vehicles/$vehicleId/assignments/unassign',
      data: {
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      },
    );
  }

  // ── Drivers ───────────────────────────────────────────────────────────────

  Future<PageResponse<Driver>> getDrivers({
    int page = 0,
    int size = 20,
    String? search,
    DriverStatus? status,
  }) async {
    final resp = await _dio.get<Map<String, dynamic>>(
      '/drivers',
      queryParameters: {
        'page': page,
        'size': size,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (status != null) 'status': status.apiValue,
      },
    );
    return PageResponse<Driver>.fromJson(
      resp.data!,
      (json) => Driver.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<List<Driver>> getAllDrivers() async {
    final resp = await _dio.get<List<dynamic>>('/drivers/all');
    return (resp.data ?? [])
        .map((e) => Driver.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Driver> createDriver(Driver driver) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/drivers',
      data: driver.toJson(),
    );
    return Driver.fromJson(resp.data!);
  }

  Future<Driver> updateDriver(int id, Driver driver) async {
    final resp = await _dio.put<Map<String, dynamic>>(
      '/drivers/$id',
      data: driver.toJson(),
    );
    return Driver.fromJson(resp.data!);
  }

  Future<void> deleteDriver(int id) async {
    await _dio.delete<void>('/drivers/$id');
  }

  // ── Documents ─────────────────────────────────────────────────────────────

  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async {
    final resp = await _dio.get<List<dynamic>>('/vehicles/$vehicleId/documents');
    return (resp.data ?? [])
        .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<VehicleDocument>> getExpiringDocuments() async {
    final resp = await _dio.get<List<dynamic>>('/documents/expiring');
    return (resp.data ?? [])
        .map((e) => VehicleDocument.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<VehicleDocument> uploadDocument({
    required int vehicleId,
    required DocumentType documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final formMap = <String, dynamic>{
      'documentType': documentType.apiValue,
      if (documentNumber != null && documentNumber.trim().isNotEmpty)
        'documentNumber': documentNumber.trim(),
      if (issueDate != null)
        'issueDate': issueDate.toIso8601String().split('T').first,
      if (expiryDate != null)
        'expiryDate': expiryDate.toIso8601String().split('T').first,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (fileBytes != null && fileName != null)
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
    };

    final resp = await _dio.post<Map<String, dynamic>>(
      '/vehicles/$vehicleId/documents',
      data: FormData.fromMap(formMap),
    );
    return VehicleDocument.fromJson(resp.data!);
  }

  Future<VehicleDocument> updateDocument({
    required int documentId,
    required DocumentType documentType,
    String? documentNumber,
    DateTime? issueDate,
    DateTime? expiryDate,
    String? notes,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    final formMap = <String, dynamic>{
      'documentType': documentType.apiValue,
      if (documentNumber != null && documentNumber.trim().isNotEmpty)
        'documentNumber': documentNumber.trim(),
      if (issueDate != null)
        'issueDate': issueDate.toIso8601String().split('T').first,
      if (expiryDate != null)
        'expiryDate': expiryDate.toIso8601String().split('T').first,
      if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      if (fileBytes != null && fileName != null)
        'file': MultipartFile.fromBytes(fileBytes, filename: fileName),
    };

    final resp = await _dio.put<Map<String, dynamic>>(
      '/documents/$documentId',
      data: FormData.fromMap(formMap),
    );
    return VehicleDocument.fromJson(resp.data!);
  }

  String documentFileUrl(int documentId, {bool download = false}) {
    final base = ApiConfig.baseUrl.endsWith('/')
        ? ApiConfig.baseUrl.substring(0, ApiConfig.baseUrl.length - 1)
        : ApiConfig.baseUrl;
    return '$base/documents/$documentId/file${download ? '?download=true' : ''}';
  }

  Future<void> deleteDocument(int documentId) async {
    await _dio.delete<void>('/documents/$documentId');
  }

  // ── Maintenance ───────────────────────────────────────────────────────────

  Future<List<MaintenanceRecord>> getVehicleMaintenance(int vehicleId) async {
    final resp =
        await _dio.get<List<dynamic>>('/vehicles/$vehicleId/maintenance');
    return (resp.data ?? [])
        .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<MaintenanceRecord> createMaintenance(
    int vehicleId,
    MaintenanceRecord record,
  ) async {
    final resp = await _dio.post<Map<String, dynamic>>(
      '/vehicles/$vehicleId/maintenance',
      data: record.toJson(),
    );
    return MaintenanceRecord.fromJson(resp.data!);
  }

  Future<MaintenanceRecord> updateMaintenance(
    int id,
    MaintenanceRecord record,
  ) async {
    final resp = await _dio.put<Map<String, dynamic>>(
      '/maintenance/$id',
      data: record.toJson(),
    );
    return MaintenanceRecord.fromJson(resp.data!);
  }

  Future<void> deleteMaintenance(int id) async {
    await _dio.delete<void>('/maintenance/$id');
  }

  // ── Dashboard ─────────────────────────────────────────────────────────────

  Future<DashboardSummary> getDashboardSummary() async {
    final resp = await _dio.get<Map<String, dynamic>>('/dashboard/summary');
    return DashboardSummary.fromJson(resp.data!);
  }
}

