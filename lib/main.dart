import 'package:flutter/material.dart';
import 'core/theme.dart';
import 'screens/products/products_screen.dart';
import 'screens/planning/planning_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/schedule/schedule_screen.dart';

void main() {
  runApp(const ScheduleAIApp());
}

class ScheduleAIApp extends StatelessWidget {
  const ScheduleAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ScheduleAI',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      home: const AppShell(),
    );
  }
}

// ── Navigation shell ──────────────────────────────────────────────────────────
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;

  static const _navItems = [
    _NavItem(icon: Icons.inventory_2_outlined, activeIcon: Icons.inventory_2,
        label: 'Products'),
    _NavItem(icon: Icons.calendar_month_outlined, activeIcon: Icons.calendar_month,
        label: 'Planning'),
    _NavItem(icon: Icons.view_timeline_outlined, activeIcon: Icons.view_timeline,
        label: 'Schedule'),
    _NavItem(icon: Icons.settings_outlined, activeIcon: Icons.settings,
        label: 'Settings'),
  ];

  static const _screens = [
    ProductsScreen(),
    PlanningScreen(),
    ScheduleScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(children: [
        // ── Top bar ────────────────────────────────────────────────────────
        Container(
          height: 48,
          color: AppColors.borderDark,
          child: Row(children: [
            // Logo / app name
            Container(
              width: 200,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.schedule, size: 14,
                      color: AppColors.borderDark),
                ),
                const SizedBox(width: 10),
                const Text('ScheduleAI',
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 13, fontWeight: FontWeight.w700,
                      color: Color(0xFFF5F3EE), letterSpacing: 0.05,
                    )),
              ]),
            ),

            // Nav tabs
            ..._navItems.asMap().entries.map((entry) {
              final i     = entry.key;
              final item  = entry.value;
              final active = i == _selectedIndex;
              return InkWell(
                onTap: () => setState(() => _selectedIndex = i),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: active ? AppColors.accent : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Row(children: [
                    Icon(active ? item.activeIcon : item.icon,
                        size: 15,
                        color: active
                            ? AppColors.accent
                            : const Color(0xFF9CA3AF)),
                    const SizedBox(width: 6),
                    Text(item.label,
                        style: TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w500,
                          color: active
                              ? const Color(0xFFF5F3EE)
                              : const Color(0xFF9CA3AF),
                        )),
                  ]),
                ),
              );
            }),

            const Spacer(),

            // Status indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                Container(
                  width: 6, height: 6,
                  decoration: const BoxDecoration(
                    color: AppColors.ok,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text('API connected',
                    style: TextStyle(
                      fontSize: 10, color: Color(0xFF9CA3AF),
                      fontFamily: 'JetBrainsMono',
                    )),
              ]),
            ),
          ]),
        ),

        // ── Screen content ─────────────────────────────────────────────────
        Expanded(child: _screens[_selectedIndex]),
      ]),
    );
  }
}

class _NavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _NavItem({required this.icon, required this.activeIcon, required this.label});
}