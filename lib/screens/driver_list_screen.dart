import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../models/driver.dart';
import '../models/driver_assignment.dart';
import '../providers/vehicle_providers.dart';

class DriverListScreen extends ConsumerStatefulWidget {
  const DriverListScreen({super.key});

  @override
  ConsumerState<DriverListScreen> createState() => _DriverListScreenState();
}

class _DriverListScreenState extends ConsumerState<DriverListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  List<Driver> _drivers = [];
  int _currentPage = 0;
  int _pageSize = 10;
  int _totalElements = 0;
  int _totalPages = 0;
  bool _hasPrevious = false;
  bool _hasNext = false;
  bool _isLoading = true;
  String? _error;
  DriverStatus? _statusFilter;

  @override
  void initState() {
    super.initState();
    _loadDrivers(0);
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDrivers([int? pageIndex]) async {
    final targetPage = pageIndex ?? _currentPage;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final page = await ref.read(fleetRepositoryProvider).getDrivers(
            page: targetPage,
            size: _pageSize,
            search: _searchCtrl.text.trim(),
            status: _statusFilter,
          );
      if (!mounted) return;
      setState(() {
        _drivers = page.content;
        _currentPage = page.number;
        _totalElements = page.totalElements;
        _totalPages = page.totalPages;
        _hasPrevious = page.hasPrevious;
        _hasNext = page.hasNext;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (mounted) _loadDrivers(0);
    });
  }

  Future<void> _openDriverDialog({Driver? existing}) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => _DriverFormDialog(driver: existing),
    );
    if (saved == true) {
      ref.invalidate(allDriversProvider);
      ref.invalidate(dashboardSummaryProvider);
      _loadDrivers(existing == null ? 0 : _currentPage);
    }
  }

  Future<void> _openDriverDetailDialog(Driver driver) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _DriverDetailDialog(driver: driver),
    );
  }

  Future<void> _deleteDriver(Driver driver) async {
    final id = driver.id;
    if (id == null) return;
    final confirmed = await showShadDialog<bool>(
      context: context,
      builder: (ctx) => ShadDialog.alert(
        title: const Text('Delete Driver'),
        description: Text(
          'Remove ${driver.name} (${driver.licenseNumber})? Any assigned vehicles will become unassigned.',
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
      await ref.read(fleetRepositoryProvider).deleteDriver(id);
      if (!mounted) return;
      ShadToaster.of(context).show(
        ShadToast(
          title: const Text('Driver deleted'),
          description: Text('${driver.name} was removed.'),
        ),
      );
      ref.invalidate(allDriversProvider);
      ref.invalidate(dashboardSummaryProvider);
      final target =
          _drivers.length <= 1 && _currentPage > 0 ? _currentPage - 1 : _currentPage;
      _loadDrivers(target);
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

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final dateFmt = DateFormat('MMM d, yyyy');
    final now = DateTime.now();

    return SingleChildScrollView(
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
                          'Driver Management',
                          style: theme.textTheme.h3.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$_totalElements drivers registered • Manage profiles, licenses, and vehicle assignments.',
                          style: theme.textTheme.muted,
                        ),
                      ],
                    ),
                  ),
                  ShadButton(
                    onPressed: () => _openDriverDialog(),
                    leading: const Icon(LucideIcons.plus, size: 16),
                    child: const Text('Add Driver'),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              ShadCard(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SizedBox(
                      width: 320,
                      child: ShadInput(
                        controller: _searchCtrl,
                        placeholder: const Text(
                          'Search name, phone, license, email...',
                        ),
                        leading: const Padding(
                          padding: EdgeInsets.only(left: 10),
                          child: Icon(LucideIcons.search, size: 16),
                        ),
                        onChanged: _onSearchChanged,
                        onSubmitted: (_) => _loadDrivers(0),
                      ),
                    ),
                    SizedBox(
                      width: 180,
                      child: ShadSelect<DriverStatus?>(
                        placeholder: const Text('All Statuses'),
                        initialValue: _statusFilter,
                        onChanged: (val) {
                          setState(() => _statusFilter = val);
                          _loadDrivers(0);
                        },
                        options: [
                          const ShadOption<DriverStatus?>(
                            value: null,
                            child: Text('All Statuses'),
                          ),
                          ...DriverStatus.values.map(
                            (s) => ShadOption<DriverStatus?>(
                              value: s,
                              child: Text(s.label),
                            ),
                          ),
                        ],
                        selectedOptionBuilder: (_, val) =>
                            Text(val?.label ?? 'All Statuses'),
                      ),
                    ),
                    ShadButton.outline(
                      onPressed: () => _loadDrivers(0),
                      leading: const Icon(LucideIcons.search, size: 15),
                      child: const Text('Search'),
                    ),
                    if (_searchCtrl.text.isNotEmpty || _statusFilter != null)
                      ShadButton.outline(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _statusFilter = null);
                          _loadDrivers(0);
                        },
                        leading: const Icon(LucideIcons.x, size: 14),
                        child: const Text('Clear'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                ShadCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Text(_error!, style: theme.textTheme.p),
                      const SizedBox(height: 12),
                      ShadButton(
                        onPressed: () => _loadDrivers(_currentPage),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                )
              else if (_drivers.isEmpty)
                ShadCard(
                  padding: const EdgeInsets.all(36),
                  child: Center(
                    child: Text(
                      'No drivers found.',
                      style: theme.textTheme.muted,
                    ),
                  ),
                )
              else ...[
                Column(
                  children: _drivers.map((d) {
                    final expiry = d.licenseExpiryDate;
                    final isExpired = expiry != null &&
                        expiry.isBefore(DateTime(now.year, now.month, now.day));
                    final isExpiringSoon = !isExpired &&
                        expiry != null &&
                        expiry.difference(now).inDays <= 30;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.card,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.colorScheme.border),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondary,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(LucideIcons.userCheck, size: 18),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      d.name,
                                      style: theme.textTheme.p.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (d.id != null)
                                      ShadBadge.outline(
                                        child: Text('ID #${d.id}'),
                                      ),
                                    ShadBadge.secondary(
                                      child: Text(d.status.label),
                                    ),
                                    if (isExpired)
                                      const ShadBadge.destructive(
                                        child: Text('License Expired'),
                                      )
                                    else if (isExpiringSoon)
                                      ShadBadge.outline(
                                        child: Text(
                                          'License Expiring (${expiry.difference(now).inDays}d)',
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Phone: ${d.phone}  •  License: ${d.licenseNumber}'
                                  '${expiry != null ? '  •  Exp: ${dateFmt.format(expiry)}' : ''}',
                                  style: theme.textTheme.muted
                                      .copyWith(fontSize: 13),
                                ),
                                if ((d.email?.isNotEmpty ?? false) ||
                                    (d.address?.isNotEmpty ?? false)) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    [
                                      if (d.email?.isNotEmpty == true) d.email!,
                                      if (d.address?.isNotEmpty == true)
                                        d.address!,
                                    ].join('  •  '),
                                    style: theme.textTheme.muted
                                        .copyWith(fontSize: 12),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          ShadButton.outline(
                            size: ShadButtonSize.sm,
                            onPressed: () => _openDriverDetailDialog(d),
                            leading: const Icon(LucideIcons.eye, size: 14),
                            child: const Text('View'),
                          ),
                          const SizedBox(width: 8),
                          ShadIconButton.outline(
                            onPressed: () => _openDriverDialog(existing: d),
                            icon: const Icon(LucideIcons.pencil, size: 15),
                          ),
                          const SizedBox(width: 8),
                          ShadIconButton.destructive(
                            onPressed: () => _deleteDriver(d),
                            icon: const Icon(LucideIcons.trash2, size: 15),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                ShadCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  child: Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Showing ${(_currentPage * _pageSize) + 1}–${((_currentPage + 1) * _pageSize).clamp(0, _totalElements)} of $_totalElements drivers (Page ${_currentPage + 1} of ${_totalPages == 0 ? 1 : _totalPages})',
                        style: theme.textTheme.muted.copyWith(fontSize: 13),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ShadSelect<int>(
                            minWidth: 74,
                            initialValue: _pageSize,
                            allowDeselection: false,
                            selectedOptionBuilder: (_, v) => Text('$v / pg'),
                            options: const [5, 10, 20, 50]
                                .map((s) =>
                                    ShadOption(value: s, child: Text('$s')))
                                .toList(),
                            onChanged: (v) {
                              if (v != null && v != _pageSize) {
                                setState(() => _pageSize = v);
                                _loadDrivers(0);
                              }
                            },
                          ),
                          const SizedBox(width: 10),
                          ShadButton.outline(
                            size: ShadButtonSize.sm,
                            onPressed: _hasPrevious
                                ? () => _loadDrivers(_currentPage - 1)
                                : null,
                            leading:
                                const Icon(LucideIcons.chevronLeft, size: 14),
                            child: const Text('Prev'),
                          ),
                          const SizedBox(width: 6),
                          ShadButton.outline(
                            size: ShadButtonSize.sm,
                            onPressed: _hasNext
                                ? () => _loadDrivers(_currentPage + 1)
                                : null,
                            trailing:
                                const Icon(LucideIcons.chevronRight, size: 14),
                            child: const Text('Next'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DriverDetailDialog extends ConsumerStatefulWidget {
  const _DriverDetailDialog({required this.driver});

  final Driver driver;

  @override
  ConsumerState<_DriverDetailDialog> createState() =>
      _DriverDetailDialogState();
}

class _DriverDetailDialogState extends ConsumerState<_DriverDetailDialog> {
  List<DriverAssignment>? _assignments;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final id = widget.driver.id;
    if (id == null) {
      setState(() {
        _assignments = const [];
        _loading = false;
      });
      return;
    }
    try {
      final list =
          await ref.read(fleetRepositoryProvider).getDriverAssignments(id);
      if (!mounted) return;
      setState(() {
        _assignments = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.driver;
    final theme = ShadTheme.of(context);
    final dateFmt = DateFormat('MMM d, yyyy');
    final dtFmt = DateFormat('MMM d, yyyy • h:mm a');

    return ShadDialog(
      title: Text('${d.name} (ID #${d.id ?? '—'})'),
      actions: [
        ShadButton.outline(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
      child: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _InfoTile('Status', d.status.label),
              _InfoTile('Phone', d.phone),
              _InfoTile('Email', d.email?.isNotEmpty == true ? d.email! : '—'),
              _InfoTile(
                'Address',
                d.address?.isNotEmpty == true ? d.address! : '—',
              ),
              _InfoTile('License Number', d.licenseNumber),
              _InfoTile(
                'License Expiry',
                d.licenseExpiryDate != null
                    ? dateFmt.format(d.licenseExpiryDate!)
                    : '—',
              ),
              if (d.notes != null && d.notes!.isNotEmpty)
                _InfoTile('Notes', d.notes!),
              const SizedBox(height: 16),
              Text(
                'VEHICLE ASSIGNMENT HISTORY',
                style: theme.textTheme.muted.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Text(_error!, style: theme.textTheme.muted)
              else if (_assignments == null || _assignments!.isEmpty)
                Text(
                  'No vehicle assignments recorded for this driver.',
                  style: theme.textTheme.muted,
                )
              else
                Column(
                  children: _assignments!.map((a) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(10),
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
                                  '${a.vehicleNumber} • ${a.vehicleBrandModel}',
                                  style: theme.textTheme.p.copyWith(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  'Assigned: ${dtFmt.format(a.assignedAt.toLocal())}'
                                  '${a.unassignedAt != null ? ' → Ended: ${dtFmt.format(a.unassignedAt!.toLocal())}' : ''}',
                                  style: theme.textTheme.muted
                                      .copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          ShadBadge.secondary(
                            child: Text(a.active ? 'Active' : 'Ended'),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.muted.copyWith(fontSize: 13)),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: theme.textTheme.p.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DriverFormDialog extends ConsumerStatefulWidget {
  const _DriverFormDialog({this.driver});

  final Driver? driver;

  @override
  ConsumerState<_DriverFormDialog> createState() => _DriverFormDialogState();
}

class _DriverFormDialogState extends ConsumerState<_DriverFormDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _licenseCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _notesCtrl;
  DateTime? _licenseExpiry;
  DriverStatus _status = DriverStatus.active;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final d = widget.driver;
    _nameCtrl = TextEditingController(text: d?.name ?? '');
    _phoneCtrl = TextEditingController(text: d?.phone ?? '');
    _licenseCtrl = TextEditingController(text: d?.licenseNumber ?? '');
    _emailCtrl = TextEditingController(text: d?.email ?? '');
    _addressCtrl = TextEditingController(text: d?.address ?? '');
    _notesCtrl = TextEditingController(text: d?.notes ?? '');
    _licenseExpiry = d?.licenseExpiryDate;
    _status = d?.status ?? DriverStatus.active;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _licenseCtrl.dispose();
    _emailCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          _licenseExpiry ?? DateTime.now().add(const Duration(days: 365)),
      firstDate: DateTime(2015),
      lastDate: DateTime(2040),
    );
    if (picked != null) {
      setState(() => _licenseExpiry = picked);
    }
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty ||
        _phoneCtrl.text.trim().isEmpty ||
        _licenseCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Name, phone, and license number are required.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final payload = Driver(
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      licenseNumber: _licenseCtrl.text.trim(),
      licenseExpiryDate: _licenseExpiry,
      email: _emailCtrl.text.trim(),
      address: _addressCtrl.text.trim(),
      status: _status,
      notes: _notesCtrl.text.trim(),
    );
    try {
      final repo = ref.read(fleetRepositoryProvider);
      if (widget.driver?.id == null) {
        await repo.createDriver(payload);
      } else {
        await repo.updateDriver(widget.driver!.id!, payload);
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
    return ShadDialog(
      title: Text(widget.driver == null ? 'Add Driver' : 'Edit Driver'),
      actions: [
        ShadButton.outline(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        ShadButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Saving...' : 'Save Driver'),
        ),
      ],
      child: SizedBox(
        width: 440,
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
                const SizedBox(height: 12),
              ],
              ShadInputFormField(
                controller: _nameCtrl,
                label: const Text('Full Name *'),
                placeholder: const Text('e.g. Rahim Uddin'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _phoneCtrl,
                label: const Text('Phone *'),
                placeholder: const Text('e.g. +8801711000001'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _licenseCtrl,
                label: const Text('License Number *'),
                placeholder: const Text('e.g. DL-DHA-2023-1001'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'License Expiry',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ShadButton.outline(
                          onPressed: _pickExpiryDate,
                          leading: const Icon(LucideIcons.calendar, size: 14),
                          child: Text(
                            _licenseExpiry != null
                                ? dateFmt.format(_licenseExpiry!)
                                : 'Select date',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Status',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 6),
                        ShadSelect<DriverStatus>(
                          initialValue: _status,
                          onChanged: (v) {
                            if (v != null) setState(() => _status = v);
                          },
                          options: DriverStatus.values
                              .map((s) =>
                                  ShadOption(value: s, child: Text(s.label)))
                              .toList(),
                          selectedOptionBuilder: (_, v) => Text(v.label),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _emailCtrl,
                label: const Text('Email'),
                placeholder: const Text('driver@starkgroup.com'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _addressCtrl,
                label: const Text('Address'),
                placeholder: const Text('Dhaka, Bangladesh'),
              ),
              const SizedBox(height: 10),
              ShadInputFormField(
                controller: _notesCtrl,
                label: const Text('Notes'),
                placeholder: const Text('Experience, shifts, remarks...'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
