import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/study_charts.dart';

class AnalyticsScreen extends ConsumerStatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  ConsumerState<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends ConsumerState<AnalyticsScreen> {
  String _range = '7d';
  Map<String, dynamic>? _data;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res =
          await ref.read(apiClientProvider).get('/api/analytics?range=$_range') as Map<String, dynamic>;
      if (mounted) setState(() => _data = res);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Productivity Analytics',
                style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            DropdownButton<String>(
              value: _range,
              items: const [
                DropdownMenuItem(value: '7d', child: Text('Last 7 Days')),
                DropdownMenuItem(value: '14d', child: Text('Last 14 Days')),
                DropdownMenuItem(value: '30d', child: Text('Last 30 Days')),
                DropdownMenuItem(value: '90d', child: Text('Last 90 Days')),
              ],
              onChanged: (v) {
                if (v != null && v != _range) {
                  setState(() => _range = v);
                  _load();
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (_loading)
          const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
        else if (_error != null)
          ErrorBannerCard(message: _error!, onRetry: _load)
        else if (_data != null) ...[
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 900 ? 3 : 2;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 2.0,
                children: [
                  StatMetricCard(
                    identifier: 'analytics_daily_hours',
                    title: 'Daily Study Hours',
                    value: '${((_data!['daily_study_hours'] as num?) ?? 0).toStringAsFixed(1)}h',
                    subtitle: 'Today',
                    icon: Icons.today,
                    color: AppTheme.primaryIndigo,
                  ),
                  StatMetricCard(
                    identifier: 'analytics_weekly_hours',
                    title: 'Weekly Study Hours',
                    value: '${((_data!['weekly_study_hours'] as num?) ?? 0).toStringAsFixed(1)}h',
                    subtitle: '7-day window',
                    icon: Icons.calendar_view_week,
                    color: AppTheme.secondaryTeal,
                  ),
                  StatMetricCard(
                    identifier: 'analytics_monthly_hours',
                    title: 'Monthly Study Hours',
                    value: '${((_data!['monthly_study_hours'] as num?) ?? 0).toStringAsFixed(1)}h',
                    subtitle: '30-day window',
                    icon: Icons.calendar_month,
                    color: const Color(0xFF7C3AED),
                  ),
                  StatMetricCard(
                    identifier: 'analytics_completion_rate',
                    title: 'Task Completion Rate',
                    value: '${((_data!['task_completion_rate'] as num?) ?? 0).toStringAsFixed(1)}%',
                    subtitle:
                        '${_data!['completed_tasks'] ?? 0} of ${_data!['total_tasks'] ?? 0} tasks',
                    icon: Icons.done_all,
                    color: AppTheme.successEmerald,
                  ),
                  StatMetricCard(
                    identifier: 'analytics_streak',
                    title: 'Study Streak',
                    value: '${_data!['current_streak'] ?? 0} days',
                    subtitle: 'Active streak',
                    icon: Icons.local_fire_department,
                    color: AppTheme.accentAmber,
                  ),
                  StatMetricCard(
                    identifier: 'analytics_sessions',
                    title: 'Focus Sessions',
                    value: '${_data!['total_focus_sessions'] ?? 0}',
                    subtitle: 'Total completed',
                    icon: Icons.timer,
                    color: AppTheme.dangerRose,
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: StudyHoursBarChart(
                series: (_data!['daily_series'] as List<dynamic>? ?? [])
                    .cast<Map<String, dynamic>>(),
                title: 'Daily Focus Minutes (${_range.toUpperCase()})',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Subject-Wise Analytics',
                      style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  ..._buildSubjectRows(
                      (_data!['subject_breakdown'] as List<dynamic>? ?? [])
                          .cast<Map<String, dynamic>>()),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<Widget> _buildSubjectRows(List<Map<String, dynamic>> subjects) {
    if (subjects.isEmpty) {
      return [const Text('Add subjects and log tasks or focus sessions to see breakdown.')];
    }
    return subjects.map((s) {
      final focusMin = (s['focus_minutes'] as num?)?.toInt() ?? 0;
      final done = (s['completed_tasks'] as num?)?.toInt() ?? 0;
      final pending = (s['pending_tasks'] as num?)?.toInt() ?? 0;
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          backgroundColor: AppTheme.parseHexColor(s['color_hex']?.toString()),
          radius: 10,
        ),
        title: Text(s['name']?.toString() ?? ''),
        subtitle: Text('$done completed tasks • $pending pending'),
        trailing: Text('${(focusMin / 60.0).toStringAsFixed(1)} hrs focus',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      );
    }).toList();
  }
}
