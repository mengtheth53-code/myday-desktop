import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../services/auth_service.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'habits_screen.dart';
import 'my_job_screen.dart';
import 'planner_screen.dart';
import 'settings_screen.dart';
import 'social_hub_screen.dart';
import 'tasks_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final _authService = AuthService();

  static const List<String> _titles = [
    'Today',
    'My Planner',
    'All Tasks',
    'Habits',
    'Goals',
    'My Job',
    'Social Hub',
  ];

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 840;
    final isWideDesktop = screenWidth >= 1120;

    final bodyStack = IndexedStack(
      index: _currentIndex,
      children: [
        DashboardScreen(
          onNavigateToTasks: () => setState(() => _currentIndex = 2),
          onNavigateToHabits: () => setState(() => _currentIndex = 3),
        ),
        const PlannerScreen(),
        const TasksScreen(),
        const HabitsScreen(),
        const GoalsScreen(),
        const MyJobScreen(),
        const SocialHubScreen(),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.check_circle_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Text(_titles[_currentIndex]),
            if (isDesktop) ...[
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.success.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.success.withValues(alpha: 0.25)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.storage_rounded, size: 13, color: AppTheme.success),
                    SizedBox(width: 5),
                    Text(
                      'Offline SQLite',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppTheme.success),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings & Backup (.db)',
            icon: const Icon(Icons.backup_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          PopupMenuButton<String>(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.primaryLight,
              child: Text(
                (user?.username.isNotEmpty == true) ? user!.username[0].toUpperCase() : 'M',
                style: const TextStyle(color: AppTheme.primary, fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            itemBuilder: (ctx) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.fullName ?? user?.username ?? 'Meng Theth',
                      style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.textPrimary),
                    ),
                    Text(
                      user?.role ?? 'Offline Personal Mode',
                      style: const TextStyle(fontSize: 11, color: AppTheme.primary),
                    ),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    Icon(Icons.settings_rounded, size: 18, color: AppTheme.textPrimary),
                    SizedBox(width: 8),
                    Text('Settings & Backup', style: TextStyle(color: AppTheme.textPrimary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(Icons.switch_account_rounded, size: 18, color: AppTheme.textSecondary),
                    SizedBox(width: 8),
                    Text('Switch / Sign In', style: TextStyle(color: AppTheme.textSecondary, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ],
            onSelected: (val) {
              if (val == 'settings') {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              } else if (val == 'logout') {
                _authService.logout();
              }
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: isDesktop
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _currentIndex,
                  extended: isWideDesktop,
                  backgroundColor: Colors.white,
                  indicatorColor: AppTheme.primaryLight,
                  selectedIconTheme: const IconThemeData(color: AppTheme.primary),
                  selectedLabelTextStyle: const TextStyle(
                    color: AppTheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                  onDestinationSelected: (index) => setState(() => _currentIndex = index),
                  trailing: Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: isWideDesktop
                            ? Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                child: OutlinedButton.icon(
                                  onPressed: () {
                                    Navigator.of(context).push(
                                      MaterialPageRoute(builder: (_) => const SettingsScreen()),
                                    );
                                  },
                                  icon: const Icon(Icons.backup_rounded, size: 18),
                                  label: const Text('Backup / Settings'),
                                ),
                              )
                            : IconButton(
                                tooltip: 'Backup & Settings',
                                onPressed: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => const SettingsScreen()),
                                  );
                                },
                                icon: const Icon(Icons.settings_rounded),
                              ),
                      ),
                    ),
                  ),
                  destinations: const [
                    NavigationRailDestination(
                      icon: Icon(Icons.today_outlined),
                      selectedIcon: Icon(Icons.today_rounded),
                      label: Text('Today'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.calendar_month_outlined),
                      selectedIcon: Icon(Icons.calendar_month_rounded),
                      label: Text('Planner'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.checklist_outlined),
                      selectedIcon: Icon(Icons.checklist_rounded),
                      label: Text('Tasks'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.repeat_outlined),
                      selectedIcon: Icon(Icons.repeat_rounded),
                      label: Text('Habits'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.flag_outlined),
                      selectedIcon: Icon(Icons.flag_rounded),
                      label: Text('Goals'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.business_center_outlined),
                      selectedIcon: Icon(Icons.business_center_rounded),
                      label: Text('My Job'),
                    ),
                    NavigationRailDestination(
                      icon: Icon(Icons.share_outlined),
                      selectedIcon: Icon(Icons.share_rounded),
                      label: Text('Social Hub'),
                    ),
                  ],
                ),
                const VerticalDivider(width: 1, thickness: 1, color: AppTheme.border),
                Expanded(child: bodyStack),
              ],
            )
          : bodyStack,
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) => setState(() => _currentIndex = index),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.today_outlined),
                  selectedIcon: Icon(Icons.today_rounded, color: AppTheme.primary),
                  label: 'Today',
                ),
                NavigationDestination(
                  icon: Icon(Icons.calendar_month_outlined),
                  selectedIcon: Icon(Icons.calendar_month_rounded, color: AppTheme.primary),
                  label: 'Planner',
                ),
                NavigationDestination(
                  icon: Icon(Icons.checklist_outlined),
                  selectedIcon: Icon(Icons.checklist_rounded, color: AppTheme.primary),
                  label: 'Tasks',
                ),
                NavigationDestination(
                  icon: Icon(Icons.repeat_outlined),
                  selectedIcon: Icon(Icons.repeat_rounded, color: AppTheme.primary),
                  label: 'Habits',
                ),
                NavigationDestination(
                  icon: Icon(Icons.flag_outlined),
                  selectedIcon: Icon(Icons.flag_rounded, color: AppTheme.primary),
                  label: 'Goals',
                ),
                NavigationDestination(
                  icon: Icon(Icons.business_center_outlined),
                  selectedIcon: Icon(Icons.business_center_rounded, color: AppTheme.primary),
                  label: 'My Job',
                ),
                NavigationDestination(
                  icon: Icon(Icons.share_outlined),
                  selectedIcon: Icon(Icons.share_rounded, color: AppTheme.primary),
                  label: 'Social',
                ),
              ],
            ),
    );
  }
}
