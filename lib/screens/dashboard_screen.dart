import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/dashboard_summary.dart';
import '../models/driver_assignment.dart';
import '../models/maintenance_record.dart';
import '../models/vehicle.dart';
import '../models/vehicle_document.dart';
import '../providers/vehicle_providers.dart';
import '../widgets/vehicle_detail_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
  });

  final VoidCallback onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;

  Future<List<Vehicle>?> _loadVehicles(BuildContext context, WidgetRef ref) async {
    try {
      ref.invalidate(allVehiclesProvider);
      final vehicles = await ref.read(allVehiclesProvider.future);
      if (vehicles.isEmpty) {
        if (context.mounted) {
          ShadToaster.of(context).show(
            const ShadToast(
              title: Text('No vehicles yet'),
              description: Text('Add a vehicle first.'),
            ),
          );
        }
        return null;
      }
      return vehicles;
    } catch (e) {
      if (context.mounted) {
        ShadToaster.of(context).show(
          ShadToast.destructive(
            title: const Text('Could not load vehicles'),
            description: Text(e.toString()),
          ),
        );
      }
      return null;
    }
  }

  Future<void> _addExpense(BuildContext context, WidgetRef ref) async {
    final vehicles = await _loadVehicles(context, ref);
    if (vehicles == null || !context.mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => MaintenanceFormDialog(vehicles: vehicles),
    );
    if (saved == true) ref.invalidate(dashboardSummaryProvider);
  }

  Future<void> _addDocument(BuildContext context, WidgetRef ref) async {
    final vehicles = await _loadVehicles(context, ref);
    if (vehicles == null || !context.mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => DocumentFormDialog(vehicles: vehicles),
    );
    if (saved == true) ref.invalidate(dashboardSummaryProvider);
  }

  Future<void> _refresh(BuildContext context, WidgetRef ref) async {
    ref.invalidate(allVehiclesProvider);
    ref.invalidate(allDriversProvider);
    try {
      await ref.refresh(dashboardSummaryProvider.future);
      if (context.mounted) {
        ShadToaster.of(context).show(
          const ShadToast(title: Text('Dashboard refreshed')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ShadToaster.of(context).show(
          ShadToast.destructive(
            title: const Text('Refresh failed'),
            description: Text('Showing last loaded data. $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final summaryAsync = ref.watch(dashboardSummaryProvider);
    final isRefreshing = summaryAsync.isLoading;
    final theme = ShadTheme.of(context);

    return RefreshIndicator(
      onRefresh: () => _refresh(context, ref),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1200),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fleet Overview & Summary',
                            style: theme.textTheme.h3.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Real-time fleet status, document expiry tracking, maintenance costs, and driver assignments.',
                            style: theme.textTheme.muted,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Wrap(
                      alignment: WrapAlignment.end,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ShadButton(
                          onPressed: () => _addExpense(context, ref),
                          leading: const Icon(LucideIcons.plus, size: 15),
                          child: const Text('Add Expense'),
                        ),
                        ShadButton(
                          onPressed: () => _addDocument(context, ref),
                          leading: const Icon(LucideIcons.upload, size: 15),
                          child: const Text('Add Document'),
                        ),
                        ShadButton.outline(
                          onPressed:
                              isRefreshing ? null : () => _refresh(context, ref),
                          leading: isRefreshing
                              ? const SizedBox(
                                  width: 15,
                                  height: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(LucideIcons.refreshCw, size: 15),
                          child: Text(isRefreshing ? 'Refreshing...' : 'Refresh'),
                        ),
                      ],
                    ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                summaryAsync.when(
                  skipLoadingOnRefresh: true,
                  skipLoadingOnReload: true,
                  skipError: true,
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 64),
                    child: Center(child: CircularProgressIndicator()),
                  ),
                  error: (err, _) => ShadCard(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        children: [
                          const Icon(
                            LucideIcons.circleAlert,
                            size: 36,
                            color: Color(0xFFB42318),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Failed to load dashboard summary',
                            style: theme.textTheme.h4,
                          ),
                          const SizedBox(height: 6),
                          Text(err.toString(), style: theme.textTheme.muted),
                          const SizedBox(height: 16),
                          ShadButton(
                            onPressed: () =>
                                ref.invalidate(dashboardSummaryProvider),
                            child: const Text('Retry'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  data: (summary) => _DashboardContent(
                    summary: summary,
                    onNavigateToVehicles: onNavigateToVehicles,
                    onNavigateToDrivers: onNavigateToDrivers,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.summary,
    required this.onNavigateToVehicles,
    required this.onNavigateToDrivers,
  });

  final DashboardSummary summary;
  final VoidCallback onNavigateToVehicles;
  final VoidCallback onNavigateToDrivers;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final dateFmt = DateFormat('MMM d, yyyy');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Fleet Status Breakdown KPIs
        LayoutBuilder(
          builder: (context, constraints) {
            final cols = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 600
                    ? 2
                    : 1;
            final cardWidth =
                (constraints.maxWidth - (cols - 1) * 16) / cols;

            return Wrap(
              spacing: 16,
              runSpacing: 16,
              children: [
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Total Vehicles',
                    value: '${summary.totalVehicles}',
                    subtitle:
                        '${summary.assignedVehicles} assigned • ${summary.unassignedVehicles} unassigned',
                    icon: LucideIcons.car,
                    accentColor: const Color(0xFF0F172A),
                    onTap: onNavigateToVehicles,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Active Vehicles',
                    value: '${summary.activeVehicles}',
                    subtitle: '${summary.inactiveVehicles} inactive vehicles',
                    icon: LucideIcons.circleCheck,
                    accentColor: const Color(0xFF027A48),
                    onTap: onNavigateToVehicles,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Under Maintenance',
                    value: '${summary.maintenanceVehicles}',
                    subtitle:
                        '${summary.totalMaintenanceRecords} service records',
                    icon: LucideIcons.wrench,
                    accentColor: const Color(0xFFB54708),
                    onTap: onNavigateToVehicles,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Total Maintenance Cost',
                    value:
                        '৳${summary.totalMaintenanceCost.toStringAsFixed(0)}',
                    subtitle: 'Across ${summary.totalMaintenanceRecords} logs',
                    icon: LucideIcons.wallet,
                    accentColor: const Color(0xFF175CD3),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Expired Documents',
                    value: '${summary.expiredDocuments}',
                    subtitle: 'Out of ${summary.totalDocuments} total docs',
                    icon: LucideIcons.fileX,
                    accentColor: const Color(0xFFB42318),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Expiring Soon Docs',
                    value: '${summary.expiringSoonDocuments}',
                    subtitle: '${summary.validDocuments} valid documents',
                    icon: LucideIcons.fileWarning,
                    accentColor: const Color(0xFFB54708),
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Active Drivers',
                    value: '${summary.activeDrivers}/${summary.totalDrivers}',
                    subtitle: 'Registered fleet drivers',
                    icon: LucideIcons.users,
                    accentColor: const Color(0xFF0F172A),
                    onTap: onNavigateToDrivers,
                  ),
                ),
                SizedBox(
                  width: cardWidth,
                  child: _KpiCard(
                    title: 'Assigned Vehicles',
                    value: '${summary.assignedVehicles}',
                    subtitle:
                        '${summary.activeAssignmentsList.length} active assignments',
                    icon: LucideIcons.userCheck,
                    accentColor: const Color(0xFF027A48),
                    onTap: onNavigateToDrivers,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _ExpiringDocsCard(
                  docs: summary.expiringDocumentsList,
                  dateFmt: dateFmt,
                  theme: theme,
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: _RecentMaintenanceCard(
                  records: summary.recentMaintenanceList,
                  dateFmt: dateFmt,
                  theme: theme,
                ),
              ),
            ],
          )
        else ...[
          _ExpiringDocsCard(
            docs: summary.expiringDocumentsList,
            dateFmt: dateFmt,
            theme: theme,
          ),
          const SizedBox(height: 20),
          _RecentMaintenanceCard(
            records: summary.recentMaintenanceList,
            dateFmt: dateFmt,
            theme: theme,
          ),
        ],
        const SizedBox(height: 20),
        _ActiveAssignmentsCard(
          assignments: summary.activeAssignmentsList,
          totalVehicles: summary.totalVehicles,
          assignedVehicles: summary.assignedVehicles,
          unassignedVehicles: summary.unassignedVehicles,
          dateFmt: dateFmt,
          theme: theme,
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: ShadCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.muted.copyWith(
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 18, color: accentColor),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: theme.textTheme.h2.copyWith(
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: theme.textTheme.muted.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpiringDocsCard extends StatelessWidget {
  const _ExpiringDocsCard({
    required this.docs,
    required this.dateFmt,
    required this.theme,
  });

  final List<VehicleDocument> docs;
  final DateFormat dateFmt;
  final ShadThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ShadCard(
      padding: const EdgeInsets.all(20),
      title: const Text('Document Expiry Alerts'),
      description: const Text('Documents expired or expiring within 30 days'),
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: docs.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'All vehicle documents are up to date.',
                    style: theme.textTheme.muted,
                  ),
                ),
              )
            : Column(
                children: docs.map((doc) {
                  final isExpired =
                      doc.expiryStatus == DocumentExpiryStatus.expired;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.colorScheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${doc.vehicleNumber} • ${doc.documentType.label}',
                                style: theme.textTheme.p.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                doc.expiryDate != null
                                    ? 'Expires: ${dateFmt.format(doc.expiryDate!)}'
                                    : 'No expiry date',
                                style:
                                    theme.textTheme.muted.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isExpired
                                ? const Color(0xFFFEF3F2)
                                : const Color(0xFFFFFAEB),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isExpired
                                  ? const Color(0xFFFECDCA)
                                  : const Color(0xFFFEDF89),
                            ),
                          ),
                          child: Text(
                            isExpired
                                ? 'Expired'
                                : 'In ${doc.daysUntilExpiry ?? 0}d',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isExpired
                                  ? const Color(0xFFB42318)
                                  : const Color(0xFFB54708),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }
}

class _RecentMaintenanceCard extends StatelessWidget {
  const _RecentMaintenanceCard({
    required this.records,
    required this.dateFmt,
    required this.theme,
  });

  final List<MaintenanceRecord> records;
  final DateFormat dateFmt;
  final ShadThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ShadCard(
      padding: const EdgeInsets.all(20),
      title: const Text('Recent Maintenance & Expenses'),
      description: const Text('Latest service and repair logs across the fleet'),
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: records.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No maintenance records logged yet.',
                    style: theme.textTheme.muted,
                  ),
                ),
              )
            : Column(
                children: records.map((rec) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.colorScheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${rec.vehicleNumber ?? 'Vehicle'} • ${rec.maintenanceType.label}',
                                style: theme.textTheme.p.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${dateFmt.format(rec.serviceDate)}${rec.workshopVendor != null ? ' • ${rec.workshopVendor}' : ''}',
                                style:
                                    theme.textTheme.muted.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '৳${rec.cost.toStringAsFixed(0)}',
                          style: theme.textTheme.p.copyWith(
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }
}

class _ActiveAssignmentsCard extends StatelessWidget {
  const _ActiveAssignmentsCard({
    required this.assignments,
    required this.totalVehicles,
    required this.assignedVehicles,
    required this.unassignedVehicles,
    required this.dateFmt,
    required this.theme,
  });

  final List<DriverAssignment> assignments;
  final int totalVehicles;
  final int assignedVehicles;
  final int unassignedVehicles;
  final DateFormat dateFmt;
  final ShadThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ShadCard(
      padding: const EdgeInsets.all(20),
      title: const Text('Driver & Vehicle Assignment Summary'),
      description: Text(
        '$assignedVehicles of $totalVehicles vehicles assigned • $unassignedVehicles unassigned',
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 16),
        child: assignments.isEmpty
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No active driver-vehicle assignments right now.',
                    style: theme.textTheme.muted,
                  ),
                ),
              )
            : Column(
                children: assignments.map((a) {
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.colorScheme.border),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFECFDF3),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            LucideIcons.userCheck,
                            size: 16,
                            color: Color(0xFF027A48),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${a.vehicleNumber} (${a.vehicleBrandModel}) → ${a.driverName}',
                                style: theme.textTheme.p.copyWith(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Phone: ${a.driverPhone}  •  Assigned: ${dateFmt.format(a.assignedAt.toLocal())}'
                                '${a.notes != null && a.notes!.isNotEmpty ? '  •  ${a.notes}' : ''}',
                                style:
                                    theme.textTheme.muted.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        const ShadBadge.secondary(child: Text('Active')),
                      ],
                    ),
                  );
                }).toList(),
              ),
      ),
    );
  }
}
