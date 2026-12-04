import 'dart:typed_data';
import 'package:dio/dio.dart';

import '../models/dashboard_summary.dart';
import '../models/driver.dart';
import '../models/driver_assignment.dart';
import '../models/maintenance_record.dart';
import '../models/page_response.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../network/fleet_api.dart';
import 'vehicle_repository.dart';

class FleetRepository {
  const FleetRepository(this._api);

  final FleetApi _api;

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
    try {
      return await _api.getVehicles(
        page: page,
        size: size,
        search: search,
        status: status,
        vehicleType: vehicleType,
        fuelType: fuelType,
        sortBy: sortBy,
        sortDir: sortDir,
      );
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<Vehicle> updateVehicleStatus(int id, VehicleStatus status) async {
    try {
      return await _api.updateVehicleStatus(id, status);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<Vehicle> assignDriver(int id, int? driverId, {String? notes}) async {
    try {
      return await _api.assignDriver(id, driverId, notes: notes);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<DriverAssignment>> getVehicleAssignments(int vehicleId) async {
    try {
      return await _api.getVehicleAssignments(vehicleId);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<DriverAssignment>> getDriverAssignments(int driverId) async {
    try {
      return await _api.getDriverAssignments(driverId);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<DriverAssignment>> getAssignments({bool activeOnly = false}) async {
    try {
      return await _api.getAssignments(activeOnly: activeOnly);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<DriverAssignment> assignDriverWithHistory({
    required int vehicleId,
    required int driverId,
    String? notes,
    bool replaceExisting = true,
  }) async {
    try {
      return await _api.assignDriverWithHistory(
        vehicleId: vehicleId,
        driverId: driverId,
        notes: notes,
        replaceExisting: replaceExisting,
      );
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<void> unassignDriver(int vehicleId, {String? notes}) async {
    try {
      await _api.unassignDriver(vehicleId, notes: notes);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<PageResponse<Driver>> getDrivers({
    int page = 0,
    int size = 20,
    String? search,
    DriverStatus? status,
  }) async {
    try {
      return await _api.getDrivers(
        page: page,
        size: size,
        search: search,
        status: status,
      );
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<Driver>> getAllDrivers() async {
    try {
      return await _api.getAllDrivers();
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<Driver> createDriver(Driver driver) async {
    try {
      return await _api.createDriver(driver);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<Driver> updateDriver(int id, Driver driver) async {
    try {
      return await _api.updateDriver(id, driver);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<void> deleteDriver(int id) async {
    try {
      await _api.deleteDriver(id);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<VehicleDocument>> getVehicleDocuments(int vehicleId) async {
    try {
      return await _api.getVehicleDocuments(vehicleId);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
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
    try {
      return await _api.uploadDocument(
        vehicleId: vehicleId,
        documentType: documentType,
        documentNumber: documentNumber,
        issueDate: issueDate,
        expiryDate: expiryDate,
        notes: notes,
        fileBytes: fileBytes,
        fileName: fileName,
      );
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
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
    try {
      return await _api.updateDocument(
        documentId: documentId,
        documentType: documentType,
        documentNumber: documentNumber,
        issueDate: issueDate,
        expiryDate: expiryDate,
        notes: notes,
        fileBytes: fileBytes,
        fileName: fileName,
      );
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  String documentFileUrl(int documentId, {bool download = false}) =>
      _api.documentFileUrl(documentId, download: download);

  Future<void> deleteDocument(int documentId) async {
    try {
      await _api.deleteDocument(documentId);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<List<MaintenanceRecord>> getVehicleMaintenance(int vehicleId) async {
    try {
      return await _api.getVehicleMaintenance(vehicleId);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<MaintenanceRecord> createMaintenance(
    int vehicleId,
    MaintenanceRecord record,
  ) async {
    try {
      return await _api.createMaintenance(vehicleId, record);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<MaintenanceRecord> updateMaintenance(
    int id,
    MaintenanceRecord record,
  ) async {
    try {
      return await _api.updateMaintenance(id, record);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<void> deleteMaintenance(int id) async {
    try {
      await _api.deleteMaintenance(id);
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }

  Future<DashboardSummary> getDashboardSummary() async {
    try {
      return await _api.getDashboardSummary();
    } on DioException catch (e) {
      throw VehicleRepository.mapDioError(e);
    }
  }
}

