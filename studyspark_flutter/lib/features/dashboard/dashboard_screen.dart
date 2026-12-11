import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/study_charts.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashAsync = ref.watch(dashboardProvider);
    final auth = ref.watch(authProvider);
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(dashboardProvider),
      child: dashAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => ListView(
          padding: const EdgeInsets.all(20),
          children: [
            ErrorBannerCard(
              message: err.toString(),
              onRetry: () => ref.invalidate(dashboardProvider),
            ),
          ],
        ),
        data: (data) {
          final user = auth.user;
          final todaySchedule = (data['today_schedule'] as List<dynamic>? ?? []);
          final pendingTasks = (data['pending_tasks'] as List<dynamic>? ?? []);
          final assignments = (data['upcoming_assignments'] as List<dynamic>? ?? []);
          final exams = (data['upcoming_examinations'] as List<dynamic>? ?? []);
          final weeklyProgress =
              (data['weekly_progress'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
          final activity = (data['recent_activity'] as List<dynamic>? ?? []);

          final dailyHours = ((data['daily_study_hours'] as num?) ?? 0).toDouble();
          final weeklyHours = ((data['weekly_study_hours'] as num?) ?? 0).toDouble();
          final completionRate = ((data['task_completion_rate'] as num?) ?? 0).toDouble();
          final streak = (data['current_streak'] as num?)?.toInt() ?? 0;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Welcome header & Quick actions
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final wide = constraints.maxWidth > 680;
                      final greeting = Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Semantics(
                            identifier: 'dashboard_welcome_text',
                            label: 'Welcome back, ${user?.fullName ?? 'Student'}',
                            child: Text(
                              'Welcome back, ${user?.fullName.split(' ').first ?? 'Student'}!',
                              style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${DateFormat('EEEE, MMM d').format(DateTime.now())} • Daily Goal: ${user?.dailyStudyGoalHours.toStringAsFixed(1) ?? '4.0'} hrs',
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      );

                      final quickActions = Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          SemanticActionButton(
                            identifier: 'quick_action_add_task',
                            label: 'Quick Add Task',
                            onPressed: () => ref.read(selectedNavIndexProvider.notifier).state = 2,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.add_task, size: 18),
                                SizedBox(width: 6),
                                Text('Tasks'),
                              ],
                            ),
                          ),
                          SemanticActionButton(
                            identifier: 'quick_action_focus',
                            label: 'Quick Start Focus',
                            outlined: true,
                            onPressed: () => ref.read(selectedNavIndexProvider.notifier).state = 5,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.timer_outlined, size: 18),
                                SizedBox(width: 6),
                                Text('Focus Timer'),
                              ],
                            ),
                          ),
                          SemanticActionButton(
                            identifier: 'quick_action_ai',
                            label: 'Quick Ask AI',
                            outlined: true,
                            onPressed: () => ref.read(selectedNavIndexProvider.notifier).state = 6,
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.auto_awesome, size: 18),
                                SizedBox(width: 6),
                                Text('AI Assistant'),
                              ],
                            ),
                          ),
                        ],
                      );

                      if (wide) {
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: greeting),
                            const SizedBox(width: 16),
                            quickActions,
                          ],
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [greeting, const SizedBox(height: 16), quickActions],
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // KPI Grid
              LayoutBuilder(
                builder: (context, c) {
                  final cols = c.maxWidth >= 960
                      ? 4
                      : c.maxWidth >= 560
                          ? 2
                          : 1;
                  return GridView.count(
                    crossAxisCount: cols,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    childAspectRatio: cols == 1 ? 2.6 : 1.75,
                    children: [
                      StatMetricCard(
                        identifier: 'kpi_daily_hours',
                        title: 'Daily Study Hours',
                        value: '${dailyHours.toStringAsFixed(1)}h',
                        subtitle: 'Logged today via focus',
                        icon: Icons.schedule,
                        color: AppTheme.primaryIndigo,
                      ),
                      StatMetricCard(
                        identifier: 'kpi_weekly_hours',
                        title: 'Weekly Progress',
                        value: '${weeklyHours.toStringAsFixed(1)}h',
                        subtitle: 'Last 7 days total',
                        icon: Icons.trending_up,
                        color: AppTheme.secondaryTeal,
                      ),
                      StatMetricCard(
                        identifier: 'kpi_completion_rate',
                        title: 'Task Completion',
                        value: '${completionRate.toStringAsFixed(0)}%',
                        subtitle: '${pendingTasks.length} pending tasks',
                        icon: Icons.check_circle_outline,
                        color: AppTheme.successEmerald,
                      ),
                      StatMetricCard(
                        identifier: 'kpi_streak',
                        title: 'Study Streak',
                        value: '$streak days',
                        subtitle: 'Keep consistency alive',
                        icon: Icons.local_fire_department_outlined,
                        color: AppTheme.accentAmber,
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Weekly chart + Today's Schedule
              LayoutBuilder(
                builder: (context, c) {
                  final chartCard = Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: StudyHoursBarChart(
                        series: weeklyProgress,
                        title: 'Weekly Study Minutes',
                      ),
                    ),
                  );
                  final scheduleCard = Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Today's Study Schedule",
                                style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              TextButton(
                                onPressed: () =>
                                    ref.read(selectedNavIndexProvider.notifier).state = 1,
                                child: const Text('Planner'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (todaySchedule.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 24),
                              child: Text('No study blocks scheduled for today. Generate a plan in Study Planner!'),
                            )
                          else
                            ...todaySchedule.take(4).map((p) {
                              final plan = p as Map<String, dynamic>;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: CircleAvatar(
                                  backgroundColor:
                                      AppTheme.primaryIndigo.withValues(alpha: 0.12),
                                  child: const Icon(Icons.menu_book,
                                      size: 18, color: AppTheme.primaryIndigo),
                                ),
                                title: Text(plan['title']?.toString() ?? ''),
                                subtitle: Text(
                                    '${plan['start_time']} - ${plan['end_time']} • ${plan['subject_name'] ?? 'General'}'),
                                trailing: PriorityBadge(
                                    priority: plan['priority']?.toString() ?? 'medium'),
                              );
                            }),
                        ],
                      ),
                    ),
                  );

                  if (c.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: chartCard),
                        const SizedBox(width: 16),
                        Expanded(flex: 2, child: scheduleCard),
                      ],
                    );
                  }
                  return Column(
                    children: [chartCard, const SizedBox(height: 16), scheduleCard],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Pending Tasks + Upcoming Assignments & Exams
              LayoutBuilder(
                builder: (context, c) {
                  final tasksCard = Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Pending Tasks',
                                  style: theme.textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              TextButton(
                                onPressed: () =>
                                    ref.read(selectedNavIndexProvider.notifier).state = 2,
                                child: const Text('View All'),
                              ),
                            ],
                          ),
                          if (pendingTasks.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text('All caught up! No pending tasks.'),
                            )
                          else
                            ...pendingTasks.take(5).map((t) {
                              final task = t as Map<String, dynamic>;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(task['title']?.toString() ?? ''),
                                subtitle: Text(task['category']?.toString() ?? 'Study'),
                                trailing:
                                    PriorityBadge(priority: task['priority']?.toString() ?? 'medium'),
                              );
                            }),
                        ],
                      ),
                    ),
                  );

                  final deadlinesCard = Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Upcoming Assignments & Exams',
                              style: theme.textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          if (assignments.isEmpty && exams.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Text('No upcoming assignments or examinations.'),
                            )
                          else ...[
                            ...assignments.take(3).map((a) {
                              final item = a as Map<String, dynamic>;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const Icon(Icons.assignment_outlined,
                                    color: AppTheme.secondaryTeal),
                                title: Text(item['title']?.toString() ?? ''),
                                subtitle: Text(
                                    'Assignment • Due ${_formatDate(item['due_date']?.toString())}'),
                              );
                            }),
                            ...exams.take(3).map((e) {
                              final item = e as Map<String, dynamic>;
                              return ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading:
                                    const Icon(Icons.school_outlined, color: AppTheme.dangerRose),
                                title: Text(item['title']?.toString() ?? ''),
                                subtitle: Text(
                                    '${item['exam_type']} • ${_formatDate(item['exam_date']?.toString())}'),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  );

                  if (c.maxWidth >= 900) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: tasksCard),
                        const SizedBox(width: 16),
                        Expanded(child: deadlinesCard),
                      ],
                    );
                  }
                  return Column(
                    children: [tasksCard, const SizedBox(height: 16), deadlinesCard],
                  );
                },
              ),
              const SizedBox(height: 16),

              // Recent Activity
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Recent Activity',
                          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      if (activity.isEmpty)
                        const Text('Start creating tasks or focus sessions to see activity.')
                      else
                        ...activity.take(6).map((a) {
                          final item = a as Map<String, dynamic>;
                          return ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              item['type'] == 'focus'
                                  ? Icons.timer
                                  : item['type'] == 'assignment'
                                      ? Icons.assignment
                                      : Icons.task_alt,
                              size: 18,
                            ),
                            title: Text(item['title']?.toString() ?? ''),
                            trailing: Text(item['detail']?.toString() ?? ''),
                          );
                        }),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDate(String? iso) {
    if (iso == null) return 'TBD';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    return DateFormat('MMM d, y').format(dt.toLocal());
  }
}
