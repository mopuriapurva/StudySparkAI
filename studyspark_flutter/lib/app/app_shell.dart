import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/app_theme.dart';
import '../features/ai_assistance/ai_assistant_screen.dart';
import '../features/analytics/analytics_screen.dart';
import '../features/assignments/assignments_screen.dart';
import '../features/dashboard/dashboard_screen.dart';
import '../features/exam_planning/exams_revision_screen.dart';
import '../features/focus_tracking/focus_screen.dart';
import '../features/profile/profile_settings_screen.dart';
import '../features/study_planning/study_planning_screen.dart';
import '../features/task_management/tasks_screen.dart';
import '../providers/app_providers.dart';

class _NavDestination {
  final String id;
  final String label;
  final IconData icon;
  final Widget page;

  const _NavDestination({
    required this.id,
    required this.label,
    required this.icon,
    required this.page,
  });
}

class AppShell extends ConsumerWidget {
  const AppShell({super.key});

  static final List<_NavDestination> _destinations = [
    const _NavDestination(
      id: 'nav_dashboard',
      label: 'Dashboard',
      icon: Icons.dashboard_outlined,
      page: DashboardScreen(),
    ),
    const _NavDestination(
      id: 'nav_study_planner',
      label: 'Study Planner',
      icon: Icons.calendar_month_outlined,
      page: StudyPlanningScreen(),
    ),
    const _NavDestination(
      id: 'nav_tasks',
      label: 'Tasks',
      icon: Icons.task_alt_outlined,
      page: TasksScreen(),
    ),
    const _NavDestination(
      id: 'nav_assignments',
      label: 'Assignments',
      icon: Icons.assignment_outlined,
      page: AssignmentsScreen(),
    ),
    const _NavDestination(
      id: 'nav_exams',
      label: 'Exams & Revision',
      icon: Icons.school_outlined,
      page: ExamsRevisionScreen(),
    ),
    const _NavDestination(
      id: 'nav_focus',
      label: 'Focus Timer',
      icon: Icons.timer_outlined,
      page: FocusScreen(),
    ),
    const _NavDestination(
      id: 'nav_ai',
      label: 'AI Assistant',
      icon: Icons.auto_awesome_outlined,
      page: AiAssistantScreen(),
    ),
    const _NavDestination(
      id: 'nav_analytics',
      label: 'Analytics',
      icon: Icons.insights_outlined,
      page: AnalyticsScreen(),
    ),
    const _NavDestination(
      id: 'nav_profile',
      label: 'Profile & Settings',
      icon: Icons.settings_outlined,
      page: ProfileSettingsScreen(),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIdx = ref.watch(selectedNavIndexProvider).clamp(0, _destinations.length - 1);
    final auth = ref.watch(authProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 900;
    final current = _destinations[selectedIdx];

    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          identifier: 'page_header_title',
          label: current.label,
          child: Text(current.label, style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
        actions: [
          Semantics(
            identifier: 'notifications_btn',
            label: 'Notifications',
            button: true,
            child: IconButton(
              tooltip: 'Notifications',
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () => _showNotificationsSheet(context, ref),
            ),
          ),
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: ActionChip(
                avatar: CircleAvatar(
                  backgroundColor: AppTheme.primaryIndigo,
                  child: Text(
                    (auth.user?.fullName.isNotEmpty == true)
                        ? auth.user!.fullName[0].toUpperCase()
                        : 'S',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ),
                label: Text(auth.user?.fullName ?? 'Student'),
                onPressed: () => ref.read(selectedNavIndexProvider.notifier).state = 8,
              ),
            ),
        ],
      ),
      drawer: isDesktop
          ? null
          : Drawer(
              child: SafeArea(
                child: Column(
                  children: [
                    UserAccountsDrawerHeader(
                      decoration: const BoxDecoration(color: AppTheme.primaryIndigo),
                      accountName: Text(auth.user?.fullName ?? 'Student'),
                      accountEmail: Text(auth.user?.email ?? ''),
                      currentAccountPicture: const CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(Icons.auto_awesome, color: AppTheme.primaryIndigo),
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: _destinations.length,
                        itemBuilder: (context, idx) {
                          final d = _destinations[idx];
                          return Semantics(
                            identifier: d.id,
                            label: d.label,
                            button: true,
                            child: ListTile(
                              selected: idx == selectedIdx,
                              leading: Icon(d.icon),
                              title: Text(d.label),
                              onTap: () {
                                ref.read(selectedNavIndexProvider.notifier).state = idx;
                                Navigator.pop(context);
                              },
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
      body: Row(
        children: [
          if (isDesktop)
            Container(
              width: 240,
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                border: Border(
                  right: BorderSide(color: Theme.of(context).dividerColor.withValues(alpha: 0.4)),
                ),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryIndigo,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.auto_awesome, color: Colors.white, size: 20),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'StudySpark',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Expanded(
                    child: ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      itemCount: _destinations.length,
                      itemBuilder: (context, idx) {
                        final d = _destinations[idx];
                        final selected = idx == selectedIdx;
                        return Semantics(
                          identifier: d.id,
                          label: d.label,
                          button: true,
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: ListTile(
                              key: Key(d.id),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              selected: selected,
                              selectedTileColor: AppTheme.primaryIndigo.withValues(alpha: 0.12),
                              leading: Icon(
                                d.icon,
                                color: selected ? AppTheme.primaryIndigo : null,
                              ),
                              title: Text(
                                d.label,
                                style: TextStyle(
                                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                                  color: selected ? AppTheme.primaryIndigo : null,
                                ),
                              ),
                              onTap: () =>
                                  ref.read(selectedNavIndexProvider.notifier).state = idx,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          Expanded(child: current.page),
        ],
      ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: selectedIdx < 5 ? selectedIdx : 0,
              onDestinationSelected: (idx) =>
                  ref.read(selectedNavIndexProvider.notifier).state = idx,
              destinations: const [
                NavigationDestination(icon: Icon(Icons.dashboard_outlined), label: 'Home'),
                NavigationDestination(icon: Icon(Icons.calendar_month_outlined), label: 'Plan'),
                NavigationDestination(icon: Icon(Icons.task_alt_outlined), label: 'Tasks'),
                NavigationDestination(icon: Icon(Icons.assignment_outlined), label: 'Work'),
                NavigationDestination(icon: Icon(Icons.school_outlined), label: 'Exams'),
              ],
            ),
    );
  }

  void _showNotificationsSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Consumer(
        builder: (ctx, ref, _) {
          final notifsAsync = ref.watch(notificationsProvider);
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Notifications',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    TextButton(
                      onPressed: () async {
                        await ref.read(apiClientProvider).post('/api/notifications/read-all');
                        ref.invalidate(notificationsProvider);
                      },
                      child: const Text('Mark all read'),
                    ),
                  ],
                ),
                const Divider(),
                notifsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error: $e'),
                  data: (list) {
                    if (list.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(child: Text('No notifications yet.')),
                      );
                    }
                    return SizedBox(
                      height: 260,
                      child: ListView.builder(
                        itemCount: list.length,
                        itemBuilder: (_, idx) {
                          final n = list[idx];
                          return ListTile(
                            leading: Icon(
                              n['is_read'] == true
                                  ? Icons.notifications_none
                                  : Icons.notifications_active,
                              color: AppTheme.primaryIndigo,
                            ),
                            title: Text(n['title']?.toString() ?? ''),
                            subtitle: Text(n['message']?.toString() ?? ''),
                          );
                        },
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
