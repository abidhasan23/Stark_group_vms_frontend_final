import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../config/api_config.dart';
import '../models/vehicle.dart';
import '../providers/vehicle_providers.dart';
import '../repositories/vehicle_repository.dart';
import '../services/auth_service.dart';
import '../widgets/vehicle_delete_dialog.dart';
import '../widgets/vehicle_detail_sheet.dart';
import '../widgets/vehicle_row_card.dart';
import 'login_screen.dart';
import 'vehicle_form_screen.dart';

class VehicleListScreen extends ConsumerStatefulWidget {
  const VehicleListScreen({super.key, this.embeddedInShell = false});

  final bool embeddedInShell;

  @override
  ConsumerState<VehicleListScreen> createState() => _VehicleListScreenState();
}

class _VehicleListScreenState extends ConsumerState<VehicleListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  Timer? _searchDebounce;

  List<Vehicle> _items = [];
  int _currentPage = 0;
  int _pageSize = ApiConfig.defaultPageSize;
  int _totalElements = 0;
  int _totalPages = 0;
  bool _hasNext = false;
  bool _hasPrevious = false;
  bool _isLoading = true;
  Object? _error;
  int _generation = 0;

  String _searchQuery = '';
  VehicleStatus? _statusFilter;
  VehicleType? _typeFilter;
  FuelType? _fuelFilter;
  String _sortBy = 'id';
  String _sortDir = 'desc';
  int _filterResetCount = 0;

  bool get _hasActiveFilters =>
      _searchQuery.isNotEmpty ||
      _statusFilter != null ||
      _typeFilter != null ||
      _fuelFilter != null ||
      _sortBy != 'id' ||
      _sortDir != 'desc';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _fetchPage(0));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchPage(int targetPage) async {
    final gen = ++_generation;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ref.read(fleetRepositoryProvider).getVehicles(
            page: targetPage,
            size: _pageSize,
            search: _searchQuery,
            status: _statusFilter,
            vehicleType: _typeFilter,
            fuelType: _fuelFilter,
            sortBy: _sortBy,
            sortDir: _sortDir,
          );
      if (!mounted || gen != _generation) return;

      ref
          .read(totalVehiclesCountProvider.notifier)
          .setCount(response.totalElements);

      setState(() {
        _items = response.content;
        _currentPage = response.number;
        _totalElements = response.totalElements;
        _totalPages = response.totalPages;
        _hasNext = response.hasNext;
        _hasPrevious = response.hasPrevious;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || gen != _generation) return;
      setState(() {
        _error = e;
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      final trimmed = value.trim();
      if (trimmed == _searchQuery) return;
      setState(() => _searchQuery = trimmed);
      _fetchPage(0);
    });
  }

  void _refresh() {
    _fetchPage(_currentPage);
  }

  void _clearFilters() {
    _searchDebounce?.cancel();
    _searchCtrl.clear();
    setState(() {
      _searchQuery = '';
      _statusFilter = null;
      _typeFilter = null;
      _fuelFilter = null;
      _sortBy = 'id';
      _sortDir = 'desc';
      _filterResetCount++;
    });
    _fetchPage(0);
  }

  Future<void> _openForm({Vehicle? vehicle}) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => VehicleFormScreen(vehicle: vehicle),
      ),
    );
    if (changed == true) {
      ref.invalidate(dashboardSummaryProvider);
      _fetchPage(vehicle == null ? 0 : _currentPage);
    }
  }

  Future<void> _confirmDelete(Vehicle vehicle) async {
    final id = vehicle.id;
    if (id == null) return;
    final confirmed = await showVehicleDeleteDialog(context, vehicle);
    if (confirmed != true || !mounted) return;

    final toaster = ShadToaster.of(context);
    try {
      await ref.read(vehicleRepositoryProvider).deleteVehicle(id);
      if (!mounted) return;
      toaster.show(ShadToast(
        title: const Text('Vehicle deleted'),
        description: Text(
          '${vehicle.vehicleNumber} has been removed from the fleet.',
        ),
      ));
      ref.invalidate(dashboardSummaryProvider);
      final targetPage =
          _items.length <= 1 && _currentPage > 0 ? _currentPage - 1 : _currentPage;
      _fetchPage(targetPage);
    } on VehicleApiException catch (e) {
      if (!mounted) return;
      toaster.show(ShadToast.destructive(
        title: const Text('Delete failed'),
        description: Text(e.message),
      ));
    } catch (_) {
      if (!mounted) return;
      toaster.show(const ShadToast.destructive(
        title: Text('Delete failed'),
        description: Text('An unexpected error occurred.'),
      ));
    }
  }

  Future<void> _logout() async {
    await AuthService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final totalCount = ref.watch(totalVehiclesCountProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 960;
    final theme = ShadTheme.of(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Column(
        children: [
          if (!widget.embeddedInShell)
            _TopBar(
              totalCount: totalCount,
              username: AuthService.username ?? 'User',
              role: AuthService.role ?? 'USER',
              onRefresh: _refresh,
              onLogout: _logout,
            ),
          Expanded(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1248),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isWide ? 24 : 16,
                    vertical: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (widget.embeddedInShell) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Fleet Vehicles',
                                    style: theme.textTheme.h3.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$_totalElements total records matching current query',
                                    style: theme.textTheme.muted,
                                  ),
                                ],
                              ),
                            ),
                            ShadButton.outline(
                              size: ShadButtonSize.sm,
                              onPressed: _refresh,
                              leading:
                                  const Icon(LucideIcons.refreshCw, size: 14),
                              child: const Text('Refresh'),
                            ),
                            const SizedBox(width: 10),
                            ShadButton(
                              key: const ValueKey('add-btn'),
                              onPressed: () => _openForm(),
                              leading: const Icon(LucideIcons.plus, size: 15),
                              child: const Text('Add Vehicle'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                      ],
                      _FilterBar(
                        searchCtrl: _searchCtrl,
                        statusFilter: _statusFilter,
                        typeFilter: _typeFilter,
                        fuelFilter: _fuelFilter,
                        sortBy: _sortBy,
                        sortDir: _sortDir,
                        resetCount: _filterResetCount,
                        hasActiveFilters: _hasActiveFilters,
                        showAddButton: !widget.embeddedInShell,
                        onSearchChanged: _onSearchChanged,
                        onSearchSubmitted: (v) {
                          _searchDebounce?.cancel();
                          setState(() => _searchQuery = v.trim());
                          _fetchPage(0);
                        },
                        onStatusFilter: (s) {
                          setState(() => _statusFilter = s);
                          _fetchPage(0);
                        },
                        onTypeFilter: (t) {
                          setState(() => _typeFilter = t);
                          _fetchPage(0);
                        },
                        onFuelFilter: (f) {
                          setState(() => _fuelFilter = f);
                          _fetchPage(0);
                        },
                        onSortByChanged: (s) {
                          setState(() => _sortBy = s);
                          _fetchPage(0);
                        },
                        onToggleSortDir: () {
                          setState(() {
                            _sortDir = _sortDir == 'asc' ? 'desc' : 'asc';
                          });
                          _fetchPage(0);
                        },
                        onAdd: () => _openForm(),
                        onClear: _clearFilters,
                      ),
                      const SizedBox(height: 14),
                      Expanded(child: _buildBody()),
                      if (!_isLoading && _error == null && _totalElements > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: _PaginationBar(
                            currentPage: _currentPage,
                            pageSize: _pageSize,
                            totalElements: _totalElements,
                            totalPages: _totalPages,
                            hasPrevious: _hasPrevious,
                            hasNext: _hasNext,
                            onPageSelected: _fetchPage,
                            onPageSizeChanged: (newSize) {
                              setState(() => _pageSize = newSize);
                              _fetchPage(0);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return _SkeletonList(isWide: MediaQuery.sizeOf(context).width >= 960);
    }
    if (_error != null) {
      return _ErrorCard(error: _error, onRetry: () => _fetchPage(_currentPage));
    }
    if (_items.isEmpty) {
      if (_hasActiveFilters) {
        return _NoMatches(onClear: _clearFilters);
      }
      return _EmptyState(onAdd: () => _openForm());
    }

    return ListView.separated(
      itemCount: _items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (ctx, i) {
        final vehicle = _items[i];
        return VehicleRowCard(
          key: ValueKey(vehicle.id),
          vehicle: vehicle,
          onTap: () => showVehicleDetailSheet(
            context: context,
            vehicle: vehicle,
            onEdit: () => _openForm(vehicle: vehicle),
            onDelete: () => _confirmDelete(vehicle),
            onVehicleChanged: _refresh,
          ),
          onDocuments: () => showVehicleDetailSheet(
            context: context,
            vehicle: vehicle,
            initialTab: 1,
            onEdit: () => _openForm(vehicle: vehicle),
            onDelete: () => _confirmDelete(vehicle),
            onVehicleChanged: _refresh,
          ),
          onMaintenance: () => showVehicleDetailSheet(
            context: context,
            vehicle: vehicle,
            initialTab: 2,
            onEdit: () => _openForm(vehicle: vehicle),
            onDelete: () => _confirmDelete(vehicle),
            onVehicleChanged: _refresh,
          ),
          onEdit: () => _openForm(vehicle: vehicle),
          onDelete: () => _confirmDelete(vehicle),
        );
      },
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.totalCount,
    required this.username,
    required this.role,
    required this.onRefresh,
    required this.onLogout,
  });

  final int? totalCount;
  final String username;
  final String role;
  final VoidCallback onRefresh;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 20,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          child: Row(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF3B82F6), Color(0xFF6366F1)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      LucideIcons.car,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Stark Group VMS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (totalCount != null)
                        Text(
                          '$totalCount vehicles in fleet',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 11,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              const Spacer(),
              ShadTooltip(
                builder: (_) => const Text('Refresh'),
                child: ShadIconButton.ghost(
                  onPressed: onRefresh,
                  icon: const Icon(
                    LucideIcons.refreshCw,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      LucideIcons.userCircle2,
                      size: 15,
                      color: Color(0xFF94A3B8),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      username,
                      style: const TextStyle(
                        color: Color(0xFFCBD5E1),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        role,
                        style: const TextStyle(
                          color: Color(0xFF93C5FD),
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ShadTooltip(
                builder: (_) => const Text('Sign out'),
                child: ShadIconButton.ghost(
                  onPressed: onLogout,
                  icon: const Icon(
                    LucideIcons.logOut,
                    size: 16,
                    color: Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.searchCtrl,
    required this.statusFilter,
    required this.typeFilter,
    required this.fuelFilter,
    required this.sortBy,
    required this.sortDir,
    required this.resetCount,
    required this.hasActiveFilters,
    required this.showAddButton,
    required this.onSearchChanged,
    required this.onSearchSubmitted,
    required this.onStatusFilter,
    required this.onTypeFilter,
    required this.onFuelFilter,
    required this.onSortByChanged,
    required this.onToggleSortDir,
    required this.onAdd,
    required this.onClear,
  });

  final TextEditingController searchCtrl;
  final VehicleStatus? statusFilter;
  final VehicleType? typeFilter;
  final FuelType? fuelFilter;
  final String sortBy;
  final String sortDir;
  final int resetCount;
  final bool hasActiveFilters;
  final bool showAddButton;
  final ValueChanged<String> onSearchChanged;
  final ValueChanged<String> onSearchSubmitted;
  final ValueChanged<VehicleStatus?> onStatusFilter;
  final ValueChanged<VehicleType?> onTypeFilter;
  final ValueChanged<FuelType?> onFuelFilter;
  final ValueChanged<String> onSortByChanged;
  final VoidCallback onToggleSortDir;
  final VoidCallback onAdd;
  final VoidCallback onClear;

  static const Map<String, String> _sortLabels = {
    'id': 'Sort: Newest',
    'vehicleNumber': 'Sort: Number',
    'brand': 'Sort: Brand',
    'model': 'Sort: Model',
    'manufacturingYear': 'Sort: Year',
    'status': 'Sort: Status',
  };

  @override
  Widget build(BuildContext context) {
    return ShadCard(
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 280,
            child: ShadInput(
              controller: searchCtrl,
              placeholder: const Text(
                'Search number, brand, model, driver…',
              ),
              leading: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Icon(LucideIcons.search, size: 15),
              ),
              onChanged: onSearchChanged,
              onSubmitted: onSearchSubmitted,
            ),
          ),
          ShadSelect<String>(
            key: ValueKey('status-filter-$resetCount'),
            minWidth: 150,
            initialValue: statusFilter?.name ?? 'all',
            allowDeselection: false,
            placeholder: const Text('All statuses'),
            selectedOptionBuilder: (_, v) => Text(
              v == 'all'
                  ? 'Status: All'
                  : VehicleStatus.values.firstWhere((s) => s.name == v).label,
            ),
            options: [
              const ShadOption(value: 'all', child: Text('All statuses')),
              ...[
                VehicleStatus.active,
                VehicleStatus.maintenance,
                VehicleStatus.inactive,
                VehicleStatus.available,
                VehicleStatus.inUse,
              ].map(
                (s) => ShadOption(value: s.name, child: Text(s.label)),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              onStatusFilter(
                v == 'all'
                    ? null
                    : VehicleStatus.values.firstWhere((s) => s.name == v),
              );
            },
          ),
          ShadSelect<String>(
            key: ValueKey('type-filter-$resetCount'),
            minWidth: 150,
            initialValue: typeFilter?.name ?? 'all',
            allowDeselection: false,
            placeholder: const Text('All types'),
            selectedOptionBuilder: (_, v) => Text(
              v == 'all'
                  ? 'Type: All'
                  : VehicleType.values.firstWhere((t) => t.name == v).label,
            ),
            options: [
              const ShadOption(value: 'all', child: Text('All vehicle types')),
              ...VehicleType.values.map(
                (t) => ShadOption(value: t.name, child: Text(t.label)),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              onTypeFilter(
                v == 'all'
                    ? null
                    : VehicleType.values.firstWhere((t) => t.name == v),
              );
            },
          ),
          ShadSelect<String>(
            key: ValueKey('fuel-filter-$resetCount'),
            minWidth: 140,
            initialValue: fuelFilter?.name ?? 'all',
            allowDeselection: false,
            placeholder: const Text('All fuels'),
            selectedOptionBuilder: (_, v) => Text(
              v == 'all'
                  ? 'Fuel: All'
                  : FuelType.values.firstWhere((f) => f.name == v).label,
            ),
            options: [
              const ShadOption(value: 'all', child: Text('All fuel types')),
              ...FuelType.values.map(
                (f) => ShadOption(value: f.name, child: Text(f.label)),
              ),
            ],
            onChanged: (v) {
              if (v == null) return;
              onFuelFilter(
                v == 'all'
                    ? null
                    : FuelType.values.firstWhere((f) => f.name == v),
              );
            },
          ),
          ShadSelect<String>(
            key: ValueKey('sort-by-$resetCount'),
            minWidth: 150,
            initialValue: sortBy,
            allowDeselection: false,
            selectedOptionBuilder: (_, v) => Text(_sortLabels[v] ?? 'Sort'),
            options: _sortLabels.entries
                .map((e) => ShadOption(value: e.key, child: Text(e.value)))
                .toList(),
            onChanged: (v) {
              if (v != null) onSortByChanged(v);
            },
          ),
          ShadButton.outline(
            size: ShadButtonSize.sm,
            onPressed: onToggleSortDir,
            leading: Icon(
              sortDir == 'asc'
                  ? LucideIcons.arrowUpNarrowWide
                  : LucideIcons.arrowDownWideNarrow,
              size: 14,
            ),
            child: Text(sortDir == 'asc' ? 'Asc' : 'Desc'),
          ),
          if (hasActiveFilters)
            ShadButton.outline(
              key: const ValueKey('clear-btn'),
              onPressed: onClear,
              size: ShadButtonSize.sm,
              leading: const Icon(LucideIcons.x, size: 13),
              child: const Text('Reset'),
            ),
          if (showAddButton)
            ShadButton(
              key: const ValueKey('add-btn'),
              onPressed: onAdd,
              leading: const Icon(LucideIcons.plus, size: 15),
              child: const Text('Add Vehicle'),
            ),
        ],
      ),
    );
  }
}

class _PaginationBar extends StatelessWidget {
  const _PaginationBar({
    required this.currentPage,
    required this.pageSize,
    required this.totalElements,
    required this.totalPages,
    required this.hasPrevious,
    required this.hasNext,
    required this.onPageSelected,
    required this.onPageSizeChanged,
  });

  final int currentPage;
  final int pageSize;
  final int totalElements;
  final int totalPages;
  final bool hasPrevious;
  final bool hasNext;
  final ValueChanged<int> onPageSelected;
  final ValueChanged<int> onPageSizeChanged;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final start = totalElements == 0 ? 0 : (currentPage * pageSize) + 1;
    final end = ((currentPage + 1) * pageSize).clamp(0, totalElements);

    final pages = <int>[];
    final maxButtons = 5;
    var startPage = (currentPage - 2).clamp(0, (totalPages - 1).clamp(0, 999));
    var endPage = (startPage + maxButtons - 1).clamp(0, (totalPages - 1).clamp(0, 999));
    if (endPage - startPage + 1 < maxButtons) {
      startPage = (endPage - maxButtons + 1).clamp(0, 999);
    }
    for (var p = startPage; p <= endPage; p++) {
      pages.add(p);
    }

    return ShadCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $start–$end of $totalElements vehicles (Page ${currentPage + 1} of ${totalPages == 0 ? 1 : totalPages})',
            style: theme.textTheme.muted.copyWith(fontSize: 13),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Per page:',
                style: theme.textTheme.muted.copyWith(fontSize: 12),
              ),
              const SizedBox(width: 8),
              ShadSelect<int>(
                minWidth: 76,
                initialValue: pageSize,
                allowDeselection: false,
                selectedOptionBuilder: (_, v) => Text('$v'),
                options: const [5, 10, 20, 50]
                    .map((s) => ShadOption(value: s, child: Text('$s')))
                    .toList(),
                onChanged: (v) {
                  if (v != null && v != pageSize) onPageSizeChanged(v);
                },
              ),
              const SizedBox(width: 12),
              ShadButton.outline(
                size: ShadButtonSize.sm,
                onPressed: hasPrevious
                    ? () => onPageSelected(currentPage - 1)
                    : null,
                leading: const Icon(LucideIcons.chevronLeft, size: 14),
                child: const Text('Prev'),
              ),
              const SizedBox(width: 6),
              for (final p in pages) ...[
                if (p == currentPage)
                  ShadButton(
                    size: ShadButtonSize.sm,
                    onPressed: () {},
                    child: Text('${p + 1}'),
                  )
                else
                  ShadButton.outline(
                    size: ShadButtonSize.sm,
                    onPressed: () => onPageSelected(p),
                    child: Text('${p + 1}'),
                  ),
                const SizedBox(width: 4),
              ],
              const SizedBox(width: 2),
              ShadButton.outline(
                size: ShadButtonSize.sm,
                onPressed:
                    hasNext ? () => onPageSelected(currentPage + 1) : null,
                trailing: const Icon(LucideIcons.chevronRight, size: 14),
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (_, __) => VehicleRowCard(
          vehicle: VehicleRowCard.placeholderVehicle,
          onEdit: () {},
          onDelete: () {},
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: ShadCard(
          padding: const EdgeInsets.all(40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  LucideIcons.truck,
                  size: 36,
                  color: theme.colorScheme.foreground,
                ),
              ),
              const SizedBox(height: 20),
              Text('No vehicles yet', style: theme.textTheme.h3),
              const SizedBox(height: 8),
              Text(
                'Add the first vehicle to your Stark Group fleet.',
                style: theme.textTheme.muted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ShadButton(
                onPressed: onAdd,
                leading: const Icon(LucideIcons.plus, size: 16),
                child: const Text('Register Vehicle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final Object? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final message = error is VehicleApiException
        ? (error as VehicleApiException).message
        : 'Unable to load vehicles. Check that the backend is running.';
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ShadCard(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.wifiOff,
                size: 32,
                color: theme.colorScheme.destructive,
              ),
              const SizedBox(height: 16),
              Text('Could not load vehicles', style: theme.textTheme.h4),
              const SizedBox(height: 8),
              Text(
                message,
                style: theme.textTheme.muted,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ShadButton(
                onPressed: onRetry,
                leading: const Icon(LucideIcons.refreshCw, size: 15),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches({required this.onClear});

  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.search, size: 32, color: Color(0xFF94A3B8)),
          const SizedBox(height: 12),
          const Text(
            'No vehicles match your search or filter.',
            style: TextStyle(color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          ShadButton.outline(
            onPressed: onClear,
            child: const Text('Clear filters'),
          ),
        ],
      ),
    );
  }
}
