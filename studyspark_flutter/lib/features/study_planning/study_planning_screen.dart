import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class StudyPlanningScreen extends ConsumerStatefulWidget {
  const StudyPlanningScreen({super.key});

  @override
  ConsumerState<StudyPlanningScreen> createState() => _StudyPlanningScreenState();
}

class _StudyPlanningScreenState extends ConsumerState<StudyPlanningScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  String get _selectedDateIso => DateFormat('yyyy-MM-dd').format(_selectedDate);

  @override
  Widget build(BuildContext context) {
    final subjectsAsync = ref.watch(subjectsProvider);
    final plansAsync = ref.watch(studyPlansProvider);

    return Column(
      children: [
        Material(
          color: Theme.of(context).cardColor,
          child: TabBar(
            controller: _tabCtrl,
            tabs: const [
              Tab(icon: Icon(Icons.view_agenda_outlined), text: 'Study Plans'),
              Tab(icon: Icon(Icons.calendar_month_outlined), text: 'Calendar'),
              Tab(icon: Icon(Icons.book_outlined), text: 'Subjects'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildPlansTab(plansAsync, subjectsAsync),
              _buildCalendarTab(plansAsync),
              _buildSubjectsTab(subjectsAsync),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPlansTab(
    AsyncValue<List<StudyPlanModel>> plansAsync,
    AsyncValue<List<SubjectModel>> subjectsAsync,
  ) {
    final subjects = subjectsAsync.valueOrNull ?? [];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            children: [
              SemanticActionButton(
                identifier: 'generate_study_schedule_btn',
                label: 'Generate Schedule',
                onPressed: () => _openGenerateScheduleDialog(subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_fix_high, size: 18),
                    SizedBox(width: 8),
                    Text('Generate Daily Schedule'),
                  ],
                ),
              ),
              SemanticActionButton(
                identifier: 'add_study_plan_btn',
                label: 'Add Study Plan',
                outlined: true,
                onPressed: () => _openPlanDialog(subjects: subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18),
                    SizedBox(width: 8),
                    Text('Add Study Block'),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: plansAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(
                message: e.toString(),
                onRetry: () => ref.invalidate(studyPlansProvider),
              ),
            ),
            data: (plans) {
              if (plans.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.event_note_outlined,
                    title: 'No Study Plans Yet',
                    message:
                        'Add a subject or click "Generate Daily Schedule" to build a time-blocked study plan.',
                    action: FilledButton(
                      onPressed: () => _openGenerateScheduleDialog(subjects),
                      child: const Text('Generate Schedule'),
                    ),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(studyPlansProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: plans.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final plan = plans[idx];
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 10,
                          height: 44,
                          decoration: BoxDecoration(
                            color: AppTheme.parseHexColor(plan.subjectColor),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        title: Text(plan.title,
                            style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '${plan.plannedDate} • ${plan.startTime}–${plan.endTime} (${plan.allocatedMinutes} min)'
                          '${plan.topic.isNotEmpty ? '\nTopic: ${plan.topic}' : ''}',
                        ),
                        isThreeLine: plan.topic.isNotEmpty,
                        trailing: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PriorityBadge(priority: plan.priority),
                            IconButton(
                              tooltip: 'Edit',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _openPlanDialog(subjects: subjects, existing: plan),
                            ),
                            IconButton(
                              tooltip: 'Delete',
                              icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                              onPressed: () => _deletePlan(plan),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCalendarTab(AsyncValue<List<StudyPlanModel>> plansAsync) {
    final plans = plansAsync.valueOrNull ?? [];
    final firstOfMonth = DateTime(_selectedDate.year, _selectedDate.month, 1);
    final daysInMonth = DateTime(_selectedDate.year, _selectedDate.month + 1, 0).day;
    final startOffset = firstOfMonth.weekday % 7;

    final dayPlans = plans.where((p) => p.plannedDate == _selectedDateIso).toList();

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      onPressed: () => setState(() => _selectedDate =
                          DateTime(_selectedDate.year, _selectedDate.month - 1, 1)),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedDate),
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      onPressed: () => setState(() => _selectedDate =
                          DateTime(_selectedDate.year, _selectedDate.month + 1, 1)),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Text('Sun', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Mon', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Tue', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Wed', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Thu', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Fri', style: TextStyle(fontWeight: FontWeight.w600)),
                    Text('Sat', style: TextStyle(fontWeight: FontWeight.w600)),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                    childAspectRatio: 2.2,
                  ),
                  itemCount: startOffset + daysInMonth,
                  itemBuilder: (context, idx) {
                    if (idx < startOffset) return const SizedBox.shrink();
                    final day = idx - startOffset + 1;
                    final dt = DateTime(_selectedDate.year, _selectedDate.month, day);
                    final iso = DateFormat('yyyy-MM-dd').format(dt);
                    final isSelected = iso == _selectedDateIso;
                    final hasPlans = plans.any((p) => p.plannedDate == iso);
                    return Semantics(
                      identifier: 'calendar_day_$day',
                      label: 'Calendar Day $day',
                      button: true,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _selectedDate = dt),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppTheme.primaryIndigo
                                : hasPlans
                                    ? AppTheme.primaryIndigo.withValues(alpha: 0.1)
                                    : null,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$day',
                                style: TextStyle(
                                  color: isSelected ? Colors.white : null,
                                  fontWeight:
                                      isSelected || hasPlans ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                              if (hasPlans)
                                Container(
                                  margin: const EdgeInsets.only(top: 2),
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected ? Colors.white : AppTheme.secondaryTeal,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Schedule for $_selectedDateIso',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (dayPlans.isEmpty)
          const EmptyStateCard(
            icon: Icons.calendar_today_outlined,
            title: 'No Plans on This Day',
            message: 'Select another date or create a study block for this date.',
          )
        else
          ...dayPlans.map((p) => Card(
                child: ListTile(
                  title: Text(p.title),
                  subtitle: Text('${p.startTime} - ${p.endTime} • ${p.topic}'),
                  trailing: PriorityBadge(priority: p.priority),
                ),
              )),
      ],
    );
  }

  Widget _buildSubjectsTab(AsyncValue<List<SubjectModel>> subjectsAsync) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Enrolled Subjects',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              SemanticActionButton(
                identifier: 'add_subject_btn',
                label: 'Add Subject',
                onPressed: () => _openSubjectDialog(),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.add, size: 18), SizedBox(width: 6), Text('Add Subject')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: subjectsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(message: e.toString()),
            ),
            data: (subjects) {
              if (subjects.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.school_outlined,
                    title: 'No Subjects Added',
                    message: 'Add your courses/subjects to organize tasks, plans, and exams.',
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: subjects.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final s = subjects[idx];
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppTheme.parseHexColor(s.colorHex),
                        child: Text(
                          s.name.isNotEmpty ? s.name[0].toUpperCase() : 'S',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text(s.code.isNotEmpty ? '${s.code} • ${s.name}' : s.name,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                          '${s.credits} credits • ${s.targetHoursPerWeek} hrs/week${s.instructor.isNotEmpty ? ' • ${s.instructor}' : ''}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openSubjectDialog(existing: s),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                            onPressed: () => _deleteSubject(s),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openSubjectDialog({SubjectModel? existing}) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final codeCtrl = TextEditingController(text: existing?.code ?? '');
    final instructorCtrl = TextEditingController(text: existing?.instructor ?? '');
    final hoursCtrl =
        TextEditingController(text: (existing?.targetHoursPerWeek ?? 5.0).toString());
    String colorHex = existing?.colorHex ?? '#4F46E5';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Subject' : 'Edit Subject'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'subject_name_field',
                  label: 'Subject Name',
                  textField: true,
                  child: TextField(
                    key: const Key('subject_name_field'),
                    controller: nameCtrl,
                    decoration: const InputDecoration(labelText: 'Subject Name *'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: codeCtrl,
                  decoration: const InputDecoration(labelText: 'Course Code (e.g. CS301)'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: instructorCtrl,
                  decoration: const InputDecoration(labelText: 'Instructor'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: hoursCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Target Hours / Week'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: ['#4F46E5', '#0D9488', '#EA580C', '#E11D48', '#7C3AED']
                      .map((hex) => ChoiceChip(
                            label: Text(hex),
                            selected: colorHex == hex,
                            onSelected: (_) => setModalState(() => colorHex = hex),
                          ))
                      .toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            Semantics(
              identifier: 'subject_save_btn',
              label: 'Save Subject',
              button: true,
              child: FilledButton(
                key: const Key('subject_save_btn'),
                onPressed: () async {
                  if (nameCtrl.text.trim().isEmpty) return;
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'name': nameCtrl.text.trim(),
                    'code': codeCtrl.text.trim(),
                    'instructor': instructorCtrl.text.trim(),
                    'color_hex': colorHex,
                    'target_hours_per_week': double.tryParse(hoursCtrl.text) ?? 5.0,
                  };
                  if (existing == null) {
                    await api.post('/api/subjects', body: payload);
                  } else {
                    await api.put('/api/subjects/${existing.id}', body: payload);
                  }
                  ref.invalidate(subjectsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteSubject(SubjectModel s) async {
    final ok = await showDeleteConfirmDialog(
      context,
      title: 'Delete Subject',
      message: 'Remove "${s.name}"? Linked items will remain uncategorized.',
    );
    if (!ok) return;
    await ref.read(apiClientProvider).delete('/api/subjects/${s.id}');
    ref.invalidate(subjectsProvider);
  }

  Future<void> _openPlanDialog({
    required List<SubjectModel> subjects,
    StudyPlanModel? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final topicCtrl = TextEditingController(text: existing?.topic ?? '');
    final dateCtrl = TextEditingController(text: existing?.plannedDate ?? _selectedDateIso);
    final startCtrl = TextEditingController(text: existing?.startTime ?? '09:00');
    final endCtrl = TextEditingController(text: existing?.endTime ?? '10:30');
    final minCtrl = TextEditingController(text: (existing?.allocatedMinutes ?? 90).toString());
    String priority = existing?.priority ?? 'medium';
    String? subjectId = existing?.subjectId;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Study Block' : 'Edit Study Block'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'plan_title_field',
                  label: 'Study Plan Title',
                  textField: true,
                  child: TextField(
                    key: const Key('plan_title_field'),
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: topicCtrl,
                  decoration: const InputDecoration(labelText: 'Topic'),
                ),
                const SizedBox(height: 10),
                if (subjects.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: subjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('General')),
                      ...subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: (v) => setModalState(() => subjectId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: startCtrl,
                        decoration: const InputDecoration(labelText: 'Start (HH:mm)'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: endCtrl,
                        decoration: const InputDecoration(labelText: 'End (HH:mm)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Minutes'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: priority,
                        decoration: const InputDecoration(labelText: 'Priority'),
                        items: const [
                          DropdownMenuItem(value: 'low', child: Text('Low')),
                          DropdownMenuItem(value: 'medium', child: Text('Medium')),
                          DropdownMenuItem(value: 'high', child: Text('High')),
                          DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                        ],
                        onChanged: (v) => setModalState(() => priority = v ?? 'medium'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            Semantics(
              identifier: 'plan_save_btn',
              label: 'Save Study Plan',
              button: true,
              child: FilledButton(
                key: const Key('plan_save_btn'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'subject_id': subjectId,
                    'title': titleCtrl.text.trim(),
                    'topic': topicCtrl.text.trim(),
                    'priority': priority,
                    'planned_date': dateCtrl.text.trim(),
                    'start_time': startCtrl.text.trim(),
                    'end_time': endCtrl.text.trim(),
                    'allocated_minutes': int.tryParse(minCtrl.text) ?? 90,
                  };
                  if (existing == null) {
                    await api.post('/api/study-plans', body: payload);
                  } else {
                    await api.put('/api/study-plans/${existing.id}', body: payload);
                  }
                  ref.invalidate(studyPlansProvider);
                  ref.invalidate(dashboardProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openGenerateScheduleDialog(List<SubjectModel> subjects) async {
    final hoursCtrl = TextEditingController(text: '4');
    final topicsCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Generate Daily Study Schedule'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: hoursCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Available Study Hours Today'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: topicsCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Topics (comma-separated, optional)',
                hintText: 'Linear Algebra, Data Structures, Essay Draft',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          Semantics(
            identifier: 'confirm_generate_schedule_btn',
            label: 'Generate',
            button: true,
            child: FilledButton(
              onPressed: () async {
                final topics = topicsCtrl.text
                    .split(',')
                    .map((t) => t.trim())
                    .where((t) => t.isNotEmpty)
                    .toList();
                await ref.read(apiClientProvider).post('/api/study-plans/generate', body: {
                  'available_hours': double.tryParse(hoursCtrl.text) ?? 4.0,
                  'planned_date': _selectedDateIso,
                  if (topics.isNotEmpty) 'topics': topics,
                });
                ref.invalidate(studyPlansProvider);
                ref.invalidate(dashboardProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Generate'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _deletePlan(StudyPlanModel plan) async {
    final ok = await showDeleteConfirmDialog(
      context,
      title: 'Delete Study Plan',
      message: 'Delete "${plan.title}"?',
    );
    if (!ok) return;
    await ref.read(apiClientProvider).delete('/api/study-plans/${plan.id}');
    ref.invalidate(studyPlansProvider);
    ref.invalidate(dashboardProvider);
  }
}
