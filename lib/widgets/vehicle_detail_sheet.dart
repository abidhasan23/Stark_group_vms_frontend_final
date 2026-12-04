import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/driver.dart';
import '../models/driver_assignment.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../providers/vehicle_providers.dart';
import 'vehicle_badges.dart';

Future<void> showVehicleDetailSheet({
  required BuildContext context,
  required Vehicle vehicle,
  required VoidCallback onEdit,
  required VoidCallback onDelete,
  VoidCallback? onVehicleChanged,
  int initialTab = 0,
}) {
  return showShadSheet<void>(
    context: context,
    side: ShadSheetSide.right,
    builder: (sheetContext) => _VehicleDetailSheet(
      vehicle: vehicle,
      initialTab: initialTab,
      onEdit: () {
        Navigator.of(sheetContext).pop();
        onEdit();
      },
      onDelete: () {
        Navigator.of(sheetContext).pop();
        onDelete();
      },
      onVehicleChanged: onVehicleChanged,
    ),
  );
}

class _VehicleDetailSheet extends ConsumerStatefulWidget {
  const _VehicleDetailSheet({
    required this.vehicle,
    required this.onEdit,
    required this.onDelete,
    this.onVehicleChanged,
    this.initialTab = 0,
  });

  final Vehicle vehicle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback? onVehicleChanged;
  final int initialTab;

  @override
  ConsumerState<_VehicleDetailSheet> createState() =>
      _VehicleDetailSheetState();
}

class _VehicleDetailSheetState extends ConsumerState<_VehicleDetailSheet> {
  late Vehicle _vehicle;
  late int _tabIndex; // 0: Overview, 1: Documents, 2: Maintenance, 3: Assignments
  bool _updatingOverview = false;

  List<VehicleDocument>? _documents;
  bool _loadingDocs = false;
  String? _docsError;

  List<MaintenanceRecord>? _maintenance;
  bool _loadingMaint = false;
  String? _maintError;

  List<DriverAssignment>? _assignments;
  bool _loadingAssignments = false;
  String? _assignmentsError;

  @override
  void initState() {
    super.initState();
    _vehicle = widget.vehicle;
    _tabIndex = widget.initialTab;
    _loadDocuments();
    _loadMaintenance();
    _loadAssignments();
  }

  Future<void> _loadDocuments() async {
    final id = _vehicle.id;
    if (id == null) return;
    setState(() {
      _loadingDocs = true;
      _docsError = null;
    });
    try {
      final docs =
          await ref.read(fleetRepositoryProvider).getVehicleDocuments(id);
      if (!mounted) return;
      setState(() {
        _documents = docs;
        _loadingDocs = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _docsError = e.toString();
        _loadingDocs = false;
      });
    }
  }

  Future<void> _loadMaintenance() async {
    final id = _vehicle.id;
    if (id == null) return;
    setState(() {
      _loadingMaint = true;
      _maintError = null;
    });
    try {
      final list =
          await ref.read(fleetRepositoryProvider).getVehicleMaintenance(id);
      if (!mounted) return;
      setState(() {
        _maintenance = list;
        _loadingMaint = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _maintError = e.toString();
        _loadingMaint = false;
      });
    }
  }

  Future<void> _loadAssignments() async {
    final id = _vehicle.id;
    if (id == null) return;
    setState(() {
      _loadingAssignments = true;
      _assignmentsError = null;
    });
    try {
      final list =
          await ref.read(fleetRepositoryProvider).getVehicleAssignments(id);
      if (!mounted) return;
      setState(() {
        _assignments = list;
        _loadingAssignments = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _assignmentsError = e.toString();
        _loadingAssignments = false;
      });
    }
  }

  Future<void> _changeStatus(VehicleStatus newStatus) async {
    final id = _vehicle.id;
    if (id == null || newStatus == _vehicle.status) return;
    setState(() => _updatingOverview = true);
    try {
      final updated = await ref
          .read(fleetRepositoryProvider)
          .updateVehicleStatus(id, newStatus);
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _updatingOverview = false;
      });
      ref.invalidate(dashboardSummaryProvider);
      widget.onVehicleChanged?.call();
      ShadToaster.of(context).show(
        ShadToast(
          title: const Text('Status updated'),
          description: Text('Vehicle status set to ${newStatus.label}.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _updatingOverview = false);
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Failed to update status'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _assignDriver(int? driverId, {String? notes}) async {
    final id = _vehicle.id;
    if (id == null) return;
    setState(() => _updatingOverview = true);
    try {
      final updated = await ref
          .read(fleetRepositoryProvider)
          .assignDriver(id, driverId, notes: notes);
      if (!mounted) return;
      setState(() {
        _vehicle = updated;
        _updatingOverview = false;
      });
      ref.invalidate(dashboardSummaryProvider);
      _loadAssignments();
      widget.onVehicleChanged?.call();
      ShadToaster.of(context).show(
        ShadToast(
          title: const Text('Driver assignment updated'),
          description: Text(
            updated.driverName != null
                ? 'Assigned to ${updated.driverName}.'
                : 'Driver unassigned.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _updatingOverview = false);
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Failed to assign driver'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _openDocumentDialog({
    VehicleDocument? existing,
    DocumentType? initialType,
  }) async {
    final id = _vehicle.id;
    if (id == null) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => DocumentFormDialog(
        vehicleId: id,
        existing: existing,
        initialType: initialType,
      ),
    );
    if (saved == true) {
      ref.invalidate(dashboardSummaryProvider);
      _loadDocuments();
    }
  }

  Future<void> _openViewDocumentDialog(VehicleDocument doc) async {
    final fileUrl = ref.read(fleetRepositoryProvider).documentFileUrl(doc.id);
    final downloadUrl = ref
        .read(fleetRepositoryProvider)
        .documentFileUrl(doc.id, download: true);
    await showDialog<void>(
      context: context,
      builder: (ctx) => _DocumentViewDialog(
        doc: doc,
        fileUrl: fileUrl,
        downloadUrl: downloadUrl,
      ),
    );
  }

  Future<void> _deleteDocument(VehicleDocument doc) async {
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (ctx) => ShadDialog.alert(
        title: const Text('Delete Document'),
        description: Text(
          'Delete ${doc.documentType.label}${doc.documentNumber != null ? ' (#${doc.documentNumber})' : ''}?',
        ),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(fleetRepositoryProvider).deleteDocument(doc.id);
      if (!mounted) return;
      ref.invalidate(dashboardSummaryProvider);
      _loadDocuments();
      ShadToaster.of(context).show(
        const ShadToast(title: Text('Document deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Delete failed'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _openMaintenanceDialog({MaintenanceRecord? existing}) async {
    final id = _vehicle.id;
    if (id == null) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => MaintenanceFormDialog(
        vehicleId: id,
        existing: existing,
      ),
    );
    if (saved == true) {
      ref.invalidate(dashboardSummaryProvider);
      _loadMaintenance();
    }
  }

  Future<void> _deleteMaintenance(MaintenanceRecord record) async {
    if (record.id == null) return;
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (ctx) => ShadDialog.alert(
        title: const Text('Delete Maintenance Record'),
        description: Text(
          'Delete ${record.maintenanceType.label} record from ${_formatDate(record.serviceDate)}?',
        ),
        actions: [
          ShadButton.outline(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ShadButton.destructive(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await ref.read(fleetRepositoryProvider).deleteMaintenance(record.id!);
      if (!mounted) return;
      ref.invalidate(dashboardSummaryProvider);
      _loadMaintenance();
      ShadToaster.of(context).show(
        const ShadToast(title: Text('Maintenance record deleted')),
      );
    } catch (e) {
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast.destructive(
          title: const Text('Delete failed'),
          description: Text(e.toString()),
        ),
      );
    }
  }

  Future<void> _openAssignDriverDialog(List<Driver> drivers) async {
    final id = _vehicle.id;
    if (id == null) return;
    final assigned = await showDialog<bool>(
      context: context,
      builder: (_) => _AssignDriverDialog(
        vehicle: _vehicle,
        drivers: drivers,
        onAssigned: () {
          ref.invalidate(dashboardSummaryProvider);
          _loadAssignments();
          widget.onVehicleChanged?.call();
        },
      ),
    );
    if (assigned == true && mounted) {
      final refreshed =
          await ref.read(vehicleRepositoryProvider).getVehicleById(id);
      if (!mounted) return;
      setState(() => _vehicle = refreshed);
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('MMM d, yyyy').format(dt.toLocal());
  }

  String _formatDateTime(DateTime? dt) {
    if (dt == null) return '—';
    return DateFormat('MMM d, yyyy • h:mm a').format(dt.toLocal());
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final driversAsync = ref.watch(allDriversProvider);

    return ShadSheet(
      constraints: const BoxConstraints(maxWidth: 580),
      title: Row(
        children: [
          VehicleTypeAvatar(type: _vehicle.vehicleType),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _vehicle.vehicleNumber,
                  style: theme.textTheme.h4.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${_vehicle.brand} ${_vehicle.model}',
                  style: theme.textTheme.muted.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
      description: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            VehicleStatusBadge(status: _vehicle.status),
            VehicleTypeBadge(type: _vehicle.vehicleType),
            if (_vehicle.id != null)
              ShadBadge.outline(child: Text('ID #${_vehicle.id}')),
          ],
        ),
      ),
      actions: [
        ShadButton.outline(
          onPressed: widget.onEdit,
          leading: const Icon(LucideIcons.pencil, size: 15),
          child: const Text('Edit Vehicle'),
        ),
        ShadButton.destructive(
          onPressed: widget.onDelete,
          leading: const Icon(LucideIcons.trash2, size: 15),
          child: const Text('Delete'),
        ),
      ],
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _TabPill(
                    label: 'Overview',
                    selected: _tabIndex == 0,
                    onTap: () => setState(() => _tabIndex = 0),
                  ),
                  const SizedBox(width: 8),
                  _TabPill(
                    label: 'Documents (${_documents?.length ?? 0})',
                    selected: _tabIndex == 1,
                    onTap: () => setState(() => _tabIndex = 1),
                  ),
                  const SizedBox(width: 8),
                  _TabPill(
                    label: 'Expenses (${_maintenance?.length ?? 0})',
                    selected: _tabIndex == 2,
                    onTap: () => setState(() => _tabIndex = 2),
                  ),
                  const SizedBox(width: 8),
                  _TabPill(
                    label: 'Assignments (${_assignments?.length ?? 0})',
                    selected: _tabIndex == 3,
                    onTap: () => setState(() => _tabIndex = 3),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_tabIndex == 0)
              _buildOverviewTab(theme, driversAsync)
            else if (_tabIndex == 1)
              _buildDocumentsTab(theme)
            else if (_tabIndex == 2)
              _buildMaintenanceTab(theme)
            else
              _buildAssignmentsTab(theme, driversAsync),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewTab(
    ShadThemeData theme,
    AsyncValue<List<Driver>> driversAsync,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'VEHICLE STATUS',
          style: theme.textTheme.muted.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            VehicleStatus.active,
            VehicleStatus.maintenance,
            VehicleStatus.inactive,
          ].map((s) {
            final isSelected = _vehicle.status == s;
            return isSelected
                ? ShadButton(
                    size: ShadButtonSize.sm,
                    onPressed:
                        _updatingOverview ? null : () => _changeStatus(s),
                    child: Text(s.label),
                  )
                : ShadButton.outline(
                    size: ShadButtonSize.sm,
                    onPressed:
                        _updatingOverview ? null : () => _changeStatus(s),
                    child: Text(s.label),
                  );
          }).toList(),
        ),
        const SizedBox(height: 18),
        Text(
          'CURRENT ASSIGNED DRIVER',
          style: theme.textTheme.muted.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        driversAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => Text(
            'Unable to load drivers: $e',
            style: theme.textTheme.muted,
          ),
          data: (drivers) => ShadSelect<int?>(
            placeholder: const Text('Unassigned'),
            initialValue: _vehicle.driverId,
            onChanged: _updatingOverview ? null : (val) => _assignDriver(val),
            options: [
              const ShadOption<int?>(
                value: null,
                child: Text('Unassigned'),
              ),
              ...drivers.map(
                (d) => ShadOption<int?>(
                  value: d.id,
                  child: Text('${d.name} (${d.phone})'),
                ),
              ),
            ],
            selectedOptionBuilder: (_, val) {
              if (val == null) return const Text('Unassigned');
              final match = drivers.where((d) => d.id == val).firstOrNull;
              return Text(
                match != null
                    ? '${match.name} (${match.phone})'
                    : (_vehicle.driverName ?? 'Assigned'),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
        _DetailSection(
          title: 'Specifications',
          items: [
            _DetailItem('Brand', _vehicle.brand),
            _DetailItem('Model', _vehicle.model),
            _DetailItem(
              'Manufacturing Year',
              _vehicle.manufacturingYear?.toString() ?? '—',
            ),
            _DetailItem(
              'Color',
              _vehicle.color?.isNotEmpty == true ? _vehicle.color! : '—',
            ),
            _DetailItem('Fuel Type', _vehicle.fuelType.label),
            _DetailItem(
              'Seating Capacity',
              _vehicle.seatingCapacity != null
                  ? '${_vehicle.seatingCapacity} seats'
                  : '—',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _DetailSection(
          title: 'Record Metadata',
          items: [
            _DetailItem('Created', _formatDate(_vehicle.createdAt)),
            _DetailItem('Last Updated', _formatDate(_vehicle.updatedAt)),
          ],
        ),
      ],
    );
  }

  Widget _buildDocumentsTab(ShadThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Vehicle Documents',
              style: theme.textTheme.p.copyWith(fontWeight: FontWeight.w600),
            ),
            ShadButton(
              size: ShadButtonSize.sm,
              onPressed: () => _openDocumentDialog(),
              leading: const Icon(LucideIcons.upload, size: 14),
              child: const Text('Upload Document'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_loadingDocs && _docsError == null) _buildMissingDocsHint(theme),
        if (_loadingDocs)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_docsError != null)
          Text(_docsError!, style: theme.textTheme.muted)
        else if (_documents == null || _documents!.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.border),
            ),
            child: Center(
              child: Text(
                'No documents uploaded for this vehicle yet.',
                style: theme.textTheme.muted,
              ),
            ),
          )
        else
          Column(
            children: _documents!.map((doc) {
              final (bg, fg, label) = switch (doc.expiryStatus) {
                DocumentExpiryStatus.expired => (
                    const Color(0xFFFEF3F2),
                    const Color(0xFFB42318),
                    'Expired',
                  ),
                DocumentExpiryStatus.expiringSoon => (
                    const Color(0xFFFFFAEB),
                    const Color(0xFFB54708),
                    'Expiring in ${doc.daysUntilExpiry ?? 0}d',
                  ),
                DocumentExpiryStatus.valid => (
                    const Color(0xFFECFDF3),
                    const Color(0xFF027A48),
                    'Valid',
                  ),
                DocumentExpiryStatus.noExpiry => (
                    const Color(0xFFF2F4F7),
                    const Color(0xFF475467),
                    'No Expiry',
                  ),
              };
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${doc.documentType.label}${doc.documentNumber != null ? ' • #${doc.documentNumber}' : ''}',
                            style: theme.textTheme.p.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: bg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            label,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Issue: ${_formatDate(doc.issueDate)}  •  Expiry: ${_formatDate(doc.expiryDate)}'
                      '${doc.fileName != null ? '  •  ${doc.fileName}' : ''}',
                      style: theme.textTheme.muted.copyWith(fontSize: 12),
                    ),
                    if (doc.notes != null && doc.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        doc.notes!,
                        style: theme.textTheme.muted.copyWith(fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      alignment: WrapAlignment.end,
                      children: [
                        ShadButton.outline(
                          size: ShadButtonSize.sm,
                          onPressed: () => _openViewDocumentDialog(doc),
                          leading: const Icon(LucideIcons.eye, size: 13),
                          child: const Text('View'),
                        ),
                        if (doc.hasFile)
                          ShadButton.outline(
                            size: ShadButtonSize.sm,
                            onPressed: () async {
                              final url = ref
                                  .read(fleetRepositoryProvider)
                                  .documentFileUrl(doc.id, download: true);
                              await launchUrl(Uri.parse(url));
                            },
                            leading: const Icon(LucideIcons.download, size: 13),
                            child: const Text('Download'),
                          ),
                        ShadButton.outline(
                          size: ShadButtonSize.sm,
                          onPressed: () => _openDocumentDialog(existing: doc),
                          leading: const Icon(LucideIcons.pencil, size: 13),
                          child: const Text('Edit'),
                        ),
                        ShadIconButton.destructive(
                          onPressed: () => _deleteDocument(doc),
                          icon: const Icon(LucideIcons.trash2, size: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  static const List<DocumentType> _requiredDocTypes = [
    DocumentType.registration,
    DocumentType.taxToken,
    DocumentType.fitnessCertificate,
    DocumentType.insurance,
    DocumentType.drivingLicense,
  ];

  Widget _buildMissingDocsHint(ShadThemeData theme) {
    final existing = (_documents ?? []).map((d) => d.documentType).toSet();
    final missing =
        _requiredDocTypes.where((t) => !existing.contains(t)).toList();
    if (missing.isEmpty) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFAEB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFFEDF89)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Not added yet - tap to add with expiry date:',
            style: theme.textTheme.muted.copyWith(
              fontSize: 12,
              color: const Color(0xFFB54708),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: missing
                .map(
                  (t) => ShadButton.outline(
                    size: ShadButtonSize.sm,
                    onPressed: () => _openDocumentDialog(initialType: t),
                    leading: const Icon(LucideIcons.plus, size: 13),
                    child: Text(t.label),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryBreakdown(ShadThemeData theme, double totalCost) {
    final records = _maintenance ?? [];
    if (records.isEmpty || totalCost <= 0) return const SizedBox.shrink();
    final totals = <MaintenanceType, double>{};
    final counts = <MaintenanceType, int>{};
    for (final r in records) {
      totals[r.maintenanceType] =
          (totals[r.maintenanceType] ?? 0.0) + r.cost;
      counts[r.maintenanceType] = (counts[r.maintenanceType] ?? 0) + 1;
    }
    final entries = totals.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.colorScheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'COST BY CATEGORY',
            style: theme.textTheme.muted.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.7,
            ),
          ),
          const SizedBox(height: 10),
          ...entries.map((e) {
            final pct = (e.value / totalCost).clamp(0.0, 1.0);
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${e.key.label} (${counts[e.key] ?? 0})',
                          style: theme.textTheme.p.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      Text(
                        '৳${e.value.toStringAsFixed(2)}  •  ${(pct * 100).toStringAsFixed(0)}%',
                        style: theme.textTheme.muted.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: pct,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFE2E8F0),
                      color: const Color(0xFF175CD3),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMaintenanceTab(ShadThemeData theme) {
    final totalCost = (_maintenance ?? []).fold<double>(
      0.0,
      (sum, item) => sum + item.cost,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Maintenance & Expense History',
                  style:
                      theme.textTheme.p.copyWith(fontWeight: FontWeight.w600),
                ),
                Text(
                  'Total Spend: ৳${totalCost.toStringAsFixed(2)}',
                  style: theme.textTheme.muted.copyWith(fontSize: 12),
                ),
              ],
            ),
            ShadButton(
              size: ShadButtonSize.sm,
              onPressed: () => _openMaintenanceDialog(),
              leading: const Icon(LucideIcons.plus, size: 14),
              child: const Text('Add Expense'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (!_loadingMaint && _maintError == null)
          _buildCategoryBreakdown(theme, totalCost),
        if (_loadingMaint)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_maintError != null)
          Text(_maintError!, style: theme.textTheme.muted)
        else if (_maintenance == null || _maintenance!.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.border),
            ),
            child: Center(
              child: Text(
                'No expenses logged for this vehicle yet. Tap "Add Expense".',
                style: theme.textTheme.muted,
              ),
            ),
          )
        else
          Column(
            children: _maintenance!.map((rec) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            rec.maintenanceType.label,
                            style: theme.textTheme.p.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Text(
                          '৳${rec.cost.toStringAsFixed(2)}',
                          style: theme.textTheme.p.copyWith(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Date: ${_formatDate(rec.serviceDate)}'
                      '${rec.workshopVendor != null && rec.workshopVendor!.isNotEmpty ? '  •  ${rec.workshopVendor}' : ''}'
                      '${rec.odometerReading != null ? '  •  ${rec.odometerReading} km' : ''}',
                      style: theme.textTheme.muted.copyWith(fontSize: 12),
                    ),
                    if (rec.notes != null && rec.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        rec.notes!,
                        style: theme.textTheme.muted.copyWith(fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        ShadButton.outline(
                          size: ShadButtonSize.sm,
                          onPressed: () =>
                              _openMaintenanceDialog(existing: rec),
                          leading: const Icon(LucideIcons.pencil, size: 13),
                          child: const Text('Edit'),
                        ),
                        const SizedBox(width: 8),
                        ShadIconButton.destructive(
                          onPressed: () => _deleteMaintenance(rec),
                          icon: const Icon(LucideIcons.trash2, size: 14),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }

  Widget _buildAssignmentsTab(
    ShadThemeData theme,
    AsyncValue<List<Driver>> driversAsync,
  ) {
    final activeAssignment =
        (_assignments ?? []).where((a) => a.active).firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Driver Assignments & History',
              style: theme.textTheme.p.copyWith(fontWeight: FontWeight.w600),
            ),
            driversAsync.maybeWhen(
              data: (drivers) => ShadButton(
                size: ShadButtonSize.sm,
                onPressed: () => _openAssignDriverDialog(drivers),
                leading: const Icon(LucideIcons.userPlus, size: 14),
                child: Text(
                  activeAssignment != null ? 'Replace Driver' : 'Assign Driver',
                ),
              ),
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (activeAssignment != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFABEFC6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      LucideIcons.userCheck,
                      size: 16,
                      color: Color(0xFF027A48),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Active Assignment: ${activeAssignment.driverName}',
                        style: theme.textTheme.p.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF027A48),
                          fontSize: 13,
                        ),
                      ),
                    ),
                    ShadButton.outline(
                      size: ShadButtonSize.sm,
                      onPressed:
                          _updatingOverview ? null : () => _assignDriver(null),
                      child: const Text('Unassign'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  'Phone: ${activeAssignment.driverPhone}'
                  '${activeAssignment.driverLicenseNumber != null ? '  •  License: ${activeAssignment.driverLicenseNumber}' : ''}',
                  style: theme.textTheme.muted.copyWith(fontSize: 12),
                ),
                Text(
                  'Assigned: ${_formatDateTime(activeAssignment.assignedAt)}',
                  style: theme.textTheme.muted.copyWith(fontSize: 12),
                ),
                if (activeAssignment.notes != null &&
                    activeAssignment.notes!.isNotEmpty)
                  Text(
                    'Notes: ${activeAssignment.notes}',
                    style: theme.textTheme.muted.copyWith(fontSize: 12),
                  ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.border),
            ),
            child: Text(
              'No active driver currently assigned to this vehicle.',
              style: theme.textTheme.muted.copyWith(fontSize: 13),
            ),
          ),
        const SizedBox(height: 16),
        Text(
          'ASSIGNMENT HISTORY',
          style: theme.textTheme.muted.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        if (_loadingAssignments)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (_assignmentsError != null)
          Text(_assignmentsError!, style: theme.textTheme.muted)
        else if (_assignments == null || _assignments!.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: theme.colorScheme.border),
            ),
            child: Center(
              child: Text(
                'No assignment history recorded yet.',
                style: theme.textTheme.muted,
              ),
            ),
          )
        else
          Column(
            children: _assignments!.map((a) {
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: theme.colorScheme.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            a.driverName,
                            style: theme.textTheme.p.copyWith(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: a.active
                                ? const Color(0xFFECFDF3)
                                : const Color(0xFFF2F4F7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            a.active ? 'Active' : 'Ended',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: a.active
                                  ? const Color(0xFF027A48)
                                  : const Color(0xFF475467),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Assigned: ${_formatDateTime(a.assignedAt)}',
                      style: theme.textTheme.muted.copyWith(fontSize: 12),
                    ),
                    if (a.unassignedAt != null)
                      Text(
                        'Ended: ${_formatDateTime(a.unassignedAt)}',
                        style: theme.textTheme.muted.copyWith(fontSize: 12),
                      ),
                    if (a.notes != null && a.notes!.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        a.notes!,
                        style: theme.textTheme.muted.copyWith(fontSize: 12),
                      ),
                    ],
                  ],
                ),
              );
            }).toList(),
          ),
      ],
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return selected
        ? ShadButton(
            size: ShadButtonSize.sm,
            onPressed: onTap,
            child: Text(label),
          )
        : ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: onTap,
            child: Text(label),
          );
  }
}

class _DocumentViewDialog extends StatelessWidget {
  const _DocumentViewDialog({
    required this.doc,
    required this.fileUrl,
    required this.downloadUrl,
  });

  final VehicleDocument doc;
  final String fileUrl;
  final String downloadUrl;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('MMM d, yyyy');
    final isImage = doc.contentType?.startsWith('image/') ?? false;

    return ShadDialog(
      title: Text('${doc.documentType.label} Details'),
      actions: [
        if (doc.hasFile) ...[
          ShadButton.outline(
            onPressed: () => launchUrl(Uri.parse(fileUrl)),
            leading: const Icon(LucideIcons.externalLink, size: 14),
            child: const Text('Open in Tab'),
          ),
          ShadButton(
            onPressed: () => launchUrl(Uri.parse(downloadUrl)),
            leading: const Icon(LucideIcons.download, size: 14),
            child: const Text('Download'),
          ),
        ],
        ShadButton.outline(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
      child: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _DetailSection(
              title: 'Document Metadata',
              items: [
                _DetailItem('Vehicle', doc.vehicleNumber),
                _DetailItem('Type', doc.documentType.label),
                _DetailItem('Document #', doc.documentNumber ?? '—'),
                _DetailItem(
                  'Issue Date',
                  doc.issueDate != null ? dateFmt.format(doc.issueDate!) : '—',
                ),
                _DetailItem(
                  'Expiry Date',
                  doc.expiryDate != null
                      ? dateFmt.format(doc.expiryDate!)
                      : '—',
                ),
                _DetailItem('Status', doc.expiryStatus.label),
                _DetailItem('File', doc.fileName ?? 'No file attached'),
                if (doc.notes != null && doc.notes!.isNotEmpty)
                  _DetailItem('Notes', doc.notes!),
              ],
            ),
            if (doc.hasFile && isImage) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  fileUrl,
                  height: 220,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Image preview unavailable.'),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class DocumentFormDialog extends ConsumerStatefulWidget {
  const DocumentFormDialog({
    super.key,
    this.vehicleId,
    this.vehicles,
    this.existing,
    this.initialType,
  });

  final int? vehicleId;
  final List<Vehicle>? vehicles;
  final VehicleDocument? existing;
  final DocumentType? initialType;

  @override
  ConsumerState<DocumentFormDialog> createState() => _DocumentFormDialogState();
}

class _DocumentFormDialogState extends ConsumerState<DocumentFormDialog> {
  int? _selectedVehicleId;
  late DocumentType _type;
  late final TextEditingController _docNumCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _issueDate;
  DateTime? _expiryDate;
  Uint8List? _fileBytes;
  String? _fileName;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedVehicleId = widget.vehicleId ?? widget.vehicles?.firstOrNull?.id;
    _type = e?.documentType ?? widget.initialType ?? DocumentType.registration;
    _docNumCtrl = TextEditingController(text: e?.documentNumber ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _issueDate = e?.issueDate;
    _expiryDate = e?.expiryDate;
  }

  @override
  void dispose() {
    _docNumCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(withData: true);
    if (result != null && result.files.isNotEmpty) {
      final f = result.files.first;
      setState(() {
        _fileBytes = f.bytes;
        _fileName = f.name;
      });
    }
  }

  Future<void> _pickDate(bool isExpiry) async {
    final current = isExpiry ? _expiryDate : _issueDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() {
        if (isExpiry) {
          _expiryDate = picked;
        } else {
          _issueDate = picked;
        }
      });
    }
  }

  Future<void> _submit() async {
    final targetVehicleId = _selectedVehicleId ?? widget.vehicleId;
    if (!_isEditing && targetVehicleId == null) {
      setState(() => _error = 'Please select a vehicle.');
      return;
    }
    if (_issueDate != null &&
        _expiryDate != null &&
        _expiryDate!.isBefore(_issueDate!)) {
      setState(() => _error = 'Expiry date cannot be before issue date.');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final repo = ref.read(fleetRepositoryProvider);
      if (_isEditing) {
        await repo.updateDocument(
          documentId: widget.existing!.id,
          documentType: _type,
          documentNumber: _docNumCtrl.text.trim(),
          issueDate: _issueDate,
          expiryDate: _expiryDate,
          notes: _notesCtrl.text.trim(),
          fileBytes: _fileBytes,
          fileName: _fileName,
        );
      } else {
        await repo.uploadDocument(
          vehicleId: targetVehicleId!,
          documentType: _type,
          documentNumber: _docNumCtrl.text.trim(),
          issueDate: _issueDate,
          expiryDate: _expiryDate,
          notes: _notesCtrl.text.trim(),
          fileBytes: _fileBytes,
          fileName: _fileName,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy-MM-dd');
    final showVehiclePicker = !_isEditing &&
        widget.vehicleId == null &&
        (widget.vehicles?.isNotEmpty ?? false);

    return ShadDialog(
      title: Text(
          _isEditing ? 'Update Vehicle Document' : 'Upload Vehicle Document'),
      actions: [
        ShadButton.outline(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving
              ? (_isEditing ? 'Updating...' : 'Uploading...')
              : (_isEditing ? 'Save Changes' : 'Upload')),
        ),
      ],
      child: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ShadAlert.destructive(
                  title: const Text('Document error'),
                  description: Text(_error!),
                ),
                const SizedBox(height: 10),
              ],
              if (showVehiclePicker) ...[
                const Text(
                  'Vehicle *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 6),
                ShadSelect<int>(
                  initialValue: _selectedVehicleId,
                  onChanged: (v) => setState(() => _selectedVehicleId = v),
                  options: widget.vehicles!
                      .where((v) => v.id != null)
                      .map(
                        (v) => ShadOption<int>(
                          value: v.id!,
                          child: Text('${v.vehicleNumber} (${v.brand} ${v.model})'),
                        ),
                      )
                      .toList(),
                  selectedOptionBuilder: (_, val) {
                    final m =
                        widget.vehicles!.where((v) => v.id == val).firstOrNull;
                    return Text(m != null
                        ? '${m.vehicleNumber} (${m.brand} ${m.model})'
                        : 'Select vehicle');
                  },
                ),
                const SizedBox(height: 10),
              ],
              const Text(
                'Document Type',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              ShadSelect<DocumentType>(
                initialValue: _type,
                onChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
                options: DocumentType.values
                    .map((t) => ShadOption(value: t, child: Text(t.label)))
                    .toList(),
                selectedOptionBuilder: (_, v) => Text(v.label),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _docNumCtrl,
                label: const Text('Document Number'),
                placeholder: const Text('e.g. INS-2026-001'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ShadButton.outline(
                      onPressed: () => _pickDate(false),
                      leading: const Icon(LucideIcons.calendar, size: 14),
                      child: Text(
                        _issueDate != null
                            ? 'Issue: ${dateFmt.format(_issueDate!)}'
                            : 'Issue Date',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ShadButton.outline(
                      onPressed: () => _pickDate(true),
                      leading: const Icon(LucideIcons.calendar, size: 14),
                      child: Text(
                        _expiryDate != null
                            ? 'Expiry: ${dateFmt.format(_expiryDate!)}'
                            : 'Expiry Date',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Set the expiry date so the dashboard can alert before it expires.',
                style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 10),
              ShadButton.outline(
                onPressed: _pickFile,
                leading: const Icon(LucideIcons.paperclip, size: 14),
                child: Text(
                  _fileName ??
                      (widget.existing?.fileName != null
                          ? 'Keep: ${widget.existing!.fileName} (tap to replace)'
                          : 'Choose File (PDF / Image)'),
                ),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _notesCtrl,
                label: const Text('Notes'),
                placeholder: const Text('Optional notes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class MaintenanceFormDialog extends ConsumerStatefulWidget {
  const MaintenanceFormDialog({
    super.key,
    this.vehicleId,
    this.vehicles,
    this.existing,
  });

  final int? vehicleId;
  final List<Vehicle>? vehicles;
  final MaintenanceRecord? existing;

  @override
  ConsumerState<MaintenanceFormDialog> createState() =>
      _MaintenanceFormDialogState();
}

class _MaintenanceFormDialogState extends ConsumerState<MaintenanceFormDialog> {
  int? _selectedVehicleId;
  late MaintenanceType _type;
  late DateTime _serviceDate;
  late final TextEditingController _costCtrl;
  late final TextEditingController _vendorCtrl;
  late final TextEditingController _odometerCtrl;
  late final TextEditingController _notesCtrl;
  bool _saving = false;
  String? _error;

  bool get _isEditing => widget.existing?.id != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _selectedVehicleId = widget.vehicleId ?? widget.vehicles?.firstOrNull?.id;
    _type = e?.maintenanceType ?? MaintenanceType.routineService;
    _serviceDate = e?.serviceDate ?? DateTime.now();
    _costCtrl = TextEditingController(
      text: e != null ? e.cost.toStringAsFixed(2) : '',
    );
    _vendorCtrl = TextEditingController(text: e?.workshopVendor ?? '');
    _odometerCtrl = TextEditingController(
      text: e?.odometerReading?.toString() ?? '',
    );
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
  }

  @override
  void dispose() {
    _costCtrl.dispose();
    _vendorCtrl.dispose();
    _odometerCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _serviceDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (picked != null) setState(() => _serviceDate = picked);
  }

  Future<void> _save() async {
    final targetVehicleId = _selectedVehicleId ?? widget.vehicleId;
    if (!_isEditing && targetVehicleId == null) {
      setState(() => _error = 'Please select a vehicle.');
      return;
    }
    final cost = double.tryParse(_costCtrl.text.trim());
    if (cost == null || cost < 0) {
      setState(() => _error = 'Enter a valid non-negative cost.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final record = MaintenanceRecord(
      id: widget.existing?.id,
      serviceDate: _serviceDate,
      maintenanceType: _type,
      cost: cost,
      workshopVendor: _vendorCtrl.text.trim(),
      odometerReading: int.tryParse(_odometerCtrl.text.trim()),
      notes: _notesCtrl.text.trim(),
    );
    try {
      final repo = ref.read(fleetRepositoryProvider);
      if (_isEditing) {
        await repo.updateMaintenance(widget.existing!.id!, record);
      } else {
        await repo.createMaintenance(targetVehicleId!, record);
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('yyyy-MM-dd');
    final showVehiclePicker = !_isEditing &&
        widget.vehicleId == null &&
        (widget.vehicles?.isNotEmpty ?? false);

    return ShadDialog(
      title: Text(
        _isEditing ? 'Update Expense' : 'Add Expense',
      ),
      actions: [
        ShadButton.outline(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving
              ? 'Saving...'
              : (_isEditing ? 'Update Record' : 'Save Record')),
        ),
      ],
      child: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_error != null) ...[
                ShadAlert.destructive(
                  title: const Text('Error'),
                  description: Text(_error!),
                ),
                const SizedBox(height: 10),
              ],
              if (showVehiclePicker) ...[
                const Text(
                  'Vehicle *',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 6),
                ShadSelect<int>(
                  initialValue: _selectedVehicleId,
                  onChanged: (v) => setState(() => _selectedVehicleId = v),
                  options: widget.vehicles!
                      .where((v) => v.id != null)
                      .map(
                        (v) => ShadOption<int>(
                          value: v.id!,
                          child: Text('${v.vehicleNumber} (${v.brand} ${v.model})'),
                        ),
                      )
                      .toList(),
                  selectedOptionBuilder: (_, val) {
                    final m =
                        widget.vehicles!.where((v) => v.id == val).firstOrNull;
                    return Text(m != null
                        ? '${m.vehicleNumber} (${m.brand} ${m.model})'
                        : 'Select vehicle');
                  },
                ),
                const SizedBox(height: 10),
              ],
              const Text(
                'Expense Category',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 6),
              ShadSelect<MaintenanceType>(
                initialValue: _type,
                onChanged: (v) {
                  if (v != null) setState(() => _type = v);
                },
                options: MaintenanceType.values
                    .map((t) => ShadOption(value: t, child: Text(t.label)))
                    .toList(),
                selectedOptionBuilder: (_, v) => Text(v.label),
              ),
              const SizedBox(height: 10),
              ShadButton.outline(
                onPressed: _pickDate,
                leading: const Icon(LucideIcons.calendar, size: 14),
                child: Text('Service Date: ${dateFmt.format(_serviceDate)}'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _costCtrl,
                label: const Text('Cost (৳) *'),
                placeholder: const Text('e.g. 4500'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _vendorCtrl,
                label: const Text('Workshop / Vendor'),
                placeholder: const Text('e.g. Stark Auto Workshop'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _odometerCtrl,
                label: const Text('Odometer (km)'),
                placeholder: const Text('e.g. 42500'),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _notesCtrl,
                label: const Text('Notes'),
                placeholder: const Text('Parts replaced, inspection notes...'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AssignDriverDialog extends ConsumerStatefulWidget {
  const _AssignDriverDialog({
    required this.vehicle,
    required this.drivers,
    required this.onAssigned,
  });

  final Vehicle vehicle;
  final List<Driver> drivers;
  final VoidCallback onAssigned;

  @override
  ConsumerState<_AssignDriverDialog> createState() =>
      _AssignDriverDialogState();
}

class _AssignDriverDialogState extends ConsumerState<_AssignDriverDialog> {
  int? _driverId;
  final _notesCtrl = TextEditingController();
  bool _replaceExisting = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _driverId = widget.drivers.firstOrNull?.id;
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_driverId == null) {
      setState(() => _error = 'Select a driver to assign.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(fleetRepositoryProvider).assignDriverWithHistory(
            vehicleId: widget.vehicle.id!,
            driverId: _driverId!,
            notes: _notesCtrl.text.trim(),
            replaceExisting: _replaceExisting,
          );
      widget.onAssigned();
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasCurrent = widget.vehicle.driverId != null;
    return ShadDialog(
      title: Text(hasCurrent ? 'Replace Assigned Driver' : 'Assign Driver'),
      actions: [
        ShadButton.outline(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton(
          onPressed: _saving ? null : _submit,
          child: Text(_saving ? 'Saving...' : 'Confirm Assignment'),
        ),
      ],
      child: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null) ...[
              ShadAlert.destructive(
                title: const Text('Assignment blocked'),
                description: Text(_error!),
              ),
              const SizedBox(height: 10),
            ],
            if (hasCurrent) ...[
              ShadAlert(
                title: Text('Currently assigned: ${widget.vehicle.driverName}'),
                description: const Text(
                  'Replacing closes the current active assignment in history.',
                ),
              ),
              const SizedBox(height: 10),
            ],
            const Text(
              'Select Driver',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            ShadSelect<int?>(
              initialValue: _driverId,
              options: widget.drivers
                  .map(
                    (d) => ShadOption<int?>(
                      value: d.id,
                      child: Text('${d.name} • ${d.phone}'),
                    ),
                  )
                  .toList(),
              selectedOptionBuilder: (_, val) {
                final m = widget.drivers.where((d) => d.id == val).firstOrNull;
                return Text(m != null ? '${m.name} • ${m.phone}' : 'Select');
              },
              onChanged: (v) => setState(() => _driverId = v),
            ),
            const SizedBox(height: 10),
            ShadInputFormField(
              controller: _notesCtrl,
              label: const Text('Assignment Notes'),
              placeholder: const Text('Route, shift, or handover notes...'),
            ),
            if (hasCurrent) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  ShadCheckbox(
                    value: _replaceExisting,
                    onChanged: (v) => setState(() => _replaceExisting = v),
                    label:
                        const Text('Replace active assignment automatically'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  const _DetailSection({required this.title, required this.items});

  final String title;
  final List<_DetailItem> items;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: theme.textTheme.muted.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: theme.colorScheme.border),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        items[i].label,
                        style: theme.textTheme.muted.copyWith(fontSize: 13),
                      ),
                      const SizedBox(width: 16),
                      Flexible(
                        child: Text(
                          items[i].value,
                          textAlign: TextAlign.right,
                          style: theme.textTheme.p.copyWith(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1)
                  Divider(height: 1, color: theme.colorScheme.border),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _DetailItem {
  const _DetailItem(this.label, this.value);

  final String label;
  final String value;
}
