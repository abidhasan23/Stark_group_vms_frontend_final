import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../services/auth_service.dart';
import 'dashboard_screen.dart';
import 'driver_list_screen.dart';
import 'login_screen.dart';
import 'vehicle_list_screen.dart';

class HomeShellScreen extends StatefulWidget {
  const HomeShellScreen({super.key});

  @override
  State<HomeShellScreen> createState() => _HomeShellScreenState();
}

class _HomeShellScreenState extends State<HomeShellScreen> {
  int _selectedIndex = 0; // 0: Dashboard, 1: Vehicles, 2: Drivers

  Future<void> _logout() async {
    await AuthService.clearSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: Column(
        children: [
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.card,
              border: Border(
                bottom: BorderSide(color: theme.colorScheme.border),
              ),
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1248),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: const Color(0xFF0F172A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          LucideIcons.truck,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (isWide) ...[
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Stark Group VMS',
                              style: theme.textTheme.p.copyWith(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              'Fleet Management System',
                              style: theme.textTheme.muted.copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 28),
                      ],
                      _NavButton(
                        icon: LucideIcons.layoutDashboard,
                        label: 'Dashboard',
                        selected: _selectedIndex == 0,
                        onTap: () => setState(() => _selectedIndex = 0),
                      ),
                      const SizedBox(width: 8),
                      _NavButton(
                        icon: LucideIcons.car,
                        label: 'Vehicles',
                        selected: _selectedIndex == 1,
                        onTap: () => setState(() => _selectedIndex = 1),
                      ),
                      const SizedBox(width: 8),
                      _NavButton(
                        icon: LucideIcons.users,
                        label: 'Drivers',
                        selected: _selectedIndex == 2,
                        onTap: () => setState(() => _selectedIndex = 2),
                      ),
                      const Spacer(),
                      ShadButton.outline(
                        size: ShadButtonSize.sm,
                        onPressed: _logout,
                        leading: const Icon(LucideIcons.logOut, size: 14),
                        child: Text(isWide ? 'Sign Out' : ''),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: IndexedStack(
              index: _selectedIndex,
              children: [
                DashboardScreen(
                  onNavigateToVehicles: () =>
                      setState(() => _selectedIndex = 1),
                  onNavigateToDrivers: () =>
                      setState(() => _selectedIndex = 2),
                ),
                const VehicleListScreen(embeddedInShell: true),
                const DriverListScreen(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return selected
        ? ShadButton(
            size: ShadButtonSize.sm,
            onPressed: onTap,
            leading: Icon(icon, size: 15),
            child: Text(label),
          )
        : ShadButton.ghost(
            size: ShadButtonSize.sm,
            onPressed: onTap,
            leading: Icon(icon, size: 15),
            child: Text(label),
          );
  }
}
