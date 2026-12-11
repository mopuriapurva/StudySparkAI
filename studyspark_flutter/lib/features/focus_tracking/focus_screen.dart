import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/study_charts.dart';

class FocusScreen extends ConsumerStatefulWidget {
  const FocusScreen({super.key});

  @override
  ConsumerState<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends ConsumerState<FocusScreen> {
  Timer? _timer;
  String _mode = 'pomodoro'; // pomodoro | deep_work | custom
  int _workMinutes = 25;
  int _breakMinutes = 5;
  bool _isBreak = false;
  bool _running = false;
  late int _remainingSeconds;
  String? _selectedSubjectId;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = _workMinutes * 60;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _selectMode(String mode, int work, int brk) {
    _timer?.cancel();
    setState(() {
      _mode = mode;
      _workMinutes = work;
      _breakMinutes = brk;
      _isBreak = false;
      _running = false;
      _remainingSeconds = work * 60;
    });
  }

  void _startOrResume() {
    if (_running) return;
    setState(() => _running = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_remainingSeconds <= 1) {
        t.cancel();
        setState(() {
          _remainingSeconds = 0;
          _running = false;
        });
        if (!_isBreak) {
          _saveFocusSession(completedMinutes: _workMinutes);
        }
      } else {
        setState(() => _remainingSeconds--);
      }
    });
  }

  void _pause() {
    _timer?.cancel();
    setState(() => _running = false);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _running = false;
      _remainingSeconds = (_isBreak ? _breakMinutes : _workMinutes) * 60;
    });
  }

  void _toggleBreak() {
    _timer?.cancel();
    setState(() {
      _isBreak = !_isBreak;
      _running = false;
      _remainingSeconds = (_isBreak ? _breakMinutes : _workMinutes) * 60;
    });
  }

  Future<void> _saveFocusSession({int? completedMinutes}) async {
    setState(() => _saving = true);
    final elapsedMin = completedMinutes ??
        (((_workMinutes * 60) - _remainingSeconds) / 60).ceil().clamp(1, _workMinutes);
    try {
      await ref.read(apiClientProvider).post('/api/focus-sessions', body: {
        'subject_id': _selectedSubjectId,
        'mode': _mode,
        'planned_minutes': _workMinutes,
        'completed_minutes': elapsedMin,
        'break_minutes': _breakMinutes,
        'status': 'completed',
        'notes': _isBreak ? 'Break completed' : 'Focus sprint logged',
      });
      ref.invalidate(focusSessionsProvider);
      ref.invalidate(focusStatsProvider);
      ref.invalidate(dashboardProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Saved $elapsedMin min focus session to your history!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save session: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _openCustomTimerDialog() async {
    final workCtrl = TextEditingController(text: _workMinutes.toString());
    final breakCtrl = TextEditingController(text: _breakMinutes.toString());
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Custom Timer Settings'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: workCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Focus Minutes'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: breakCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Break Minutes'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final w = (int.tryParse(workCtrl.text) ?? 30).clamp(1, 180);
              final b = (int.tryParse(breakCtrl.text) ?? 5).clamp(1, 60);
              _selectMode('custom', w, b);
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statsAsync = ref.watch(focusStatsProvider);
    final sessionsAsync = ref.watch(focusSessionsProvider);
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? [];

    final totalSec = (_isBreak ? _breakMinutes : _workMinutes) * 60;
    final progress = totalSec == 0 ? 0.0 : 1.0 - (_remainingSeconds / totalSec);
    final mins = (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (_remainingSeconds % 60).toString().padLeft(2, '0');

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Stats Row
        statsAsync.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => ErrorBannerCard(message: e.toString()),
          data: (stats) => LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 750 ? 4 : 2;
              return GridView.count(
                crossAxisCount: cols,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.9,
                children: [
                  StatMetricCard(
                    identifier: 'focus_today_minutes',
                    title: 'Today Focus',
                    value: '${stats['today_minutes'] ?? 0}m',
                    subtitle: '${((stats['today_hours'] as num?) ?? 0).toStringAsFixed(1)} hrs',
                    icon: Icons.today,
                    color: AppTheme.primaryIndigo,
                  ),
                  StatMetricCard(
                    identifier: 'focus_week_minutes',
                    title: 'This Week',
                    value: '${stats['week_minutes'] ?? 0}m',
                    subtitle: '${((stats['week_hours'] as num?) ?? 0).toStringAsFixed(1)} hrs',
                    icon: Icons.date_range,
                    color: AppTheme.secondaryTeal,
                  ),
                  StatMetricCard(
                    identifier: 'focus_total_sessions',
                    title: 'Sessions',
                    value: '${stats['total_sessions'] ?? 0}',
                    subtitle: 'Completed sprints',
                    icon: Icons.bolt,
                    color: AppTheme.successEmerald,
                  ),
                  StatMetricCard(
                    identifier: 'focus_streak_days',
                    title: 'Current Streak',
                    value: '${stats['current_streak'] ?? 0}d',
                    subtitle: 'Consistent study days',
                    icon: Icons.local_fire_department,
                    color: AppTheme.accentAmber,
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 16),

        // Timer Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    ChoiceChip(
                      label: const Text('Pomodoro (25/5)'),
                      selected: _mode == 'pomodoro',
                      onSelected: (_) => _selectMode('pomodoro', 25, 5),
                    ),
                    ChoiceChip(
                      label: const Text('Deep Work (50/10)'),
                      selected: _mode == 'deep_work',
                      onSelected: (_) => _selectMode('deep_work', 50, 10),
                    ),
                    ChoiceChip(
                      label: Text(_mode == 'custom'
                          ? 'Custom ($_workMinutes/$_breakMinutes)'
                          : 'Custom Timer'),
                      selected: _mode == 'custom',
                      onSelected: (_) => _openCustomTimerDialog(),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                CircularProgressRing(
                  progress: progress,
                  centerText: '$mins:$secs',
                  subtitle: _isBreak ? 'Break Mode' : 'Focus Mode',
                  color: _isBreak ? AppTheme.secondaryTeal : AppTheme.primaryIndigo,
                ),
                const SizedBox(height: 20),
                if (subjects.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: DropdownButtonFormField<String?>(
                      initialValue: _selectedSubjectId,
                      decoration: const InputDecoration(labelText: 'Focus Subject (Optional)'),
                      items: [
                        const DropdownMenuItem(value: null, child: Text('General Study')),
                        ...subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                      ],
                      onChanged: (v) => setState(() => _selectedSubjectId = v),
                    ),
                  ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    SemanticActionButton(
                      identifier: 'focus_start_pause_btn',
                      label: _running ? 'Pause Timer' : 'Start Timer',
                      onPressed: _running ? _pause : _startOrResume,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(_running ? Icons.pause : Icons.play_arrow),
                          const SizedBox(width: 6),
                          Text(_running
                              ? 'Pause'
                              : (_remainingSeconds < totalSec ? 'Resume' : 'Start')),
                        ],
                      ),
                    ),
                    SemanticActionButton(
                      identifier: 'focus_reset_btn',
                      label: 'Reset Timer',
                      outlined: true,
                      onPressed: _reset,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [Icon(Icons.refresh), SizedBox(width: 6), Text('Reset')],
                      ),
                    ),
                    SemanticActionButton(
                      identifier: 'focus_break_btn',
                      label: _isBreak ? 'Switch to Focus' : 'Take Break',
                      outlined: true,
                      onPressed: _toggleBreak,
                      child: Text(_isBreak ? 'Focus Mode' : 'Break Mode'),
                    ),
                    SemanticActionButton(
                      identifier: 'focus_save_session_btn',
                      label: 'Complete and Save Session',
                      onPressed: _saving ? null : () => _saveFocusSession(),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check),
                          SizedBox(width: 6),
                          Text('Log Session'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Session History
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Focus Session History',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                sessionsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, _) => Text('Error loading history: $e'),
                  data: (sessions) {
                    if (sessions.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.symmetric(vertical: 16),
                        child: Text('No sessions logged yet. Start a timer and click Log Session!'),
                      );
                    }
                    return Column(
                      children: sessions.take(15).map((s) {
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(
                            child: Icon(Icons.timer_outlined, size: 18),
                          ),
                          title: Text(
                              '${s.mode.toUpperCase()} • ${s.completedMinutes} min completed'),
                          subtitle: Text(
                            '${s.subjectName ?? 'General'} • ${DateFormat('MMM d, HH:mm').format(s.startedAt.toLocal())}',
                          ),
                          trailing: Text(s.status),
                        );
                      }).toList(),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
