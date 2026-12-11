import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class ExamsRevisionScreen extends ConsumerStatefulWidget {
  const ExamsRevisionScreen({super.key});

  @override
  ConsumerState<ExamsRevisionScreen> createState() => _ExamsRevisionScreenState();
}

class _ExamsRevisionScreenState extends ConsumerState<ExamsRevisionScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final examsAsync = ref.watch(examinationsProvider);
    final revisionsAsync = ref.watch(revisionsProvider);
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? [];

    return Column(
      children: [
        Material(
          color: Theme.of(context).cardColor,
          child: TabBar(
            controller: _tabCtrl,
            tabs: const [
              Tab(icon: Icon(Icons.school_outlined), text: 'Examinations & Countdown'),
              Tab(icon: Icon(Icons.fact_check_outlined), text: 'Revision Planner'),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _buildExamsTab(examsAsync, subjects),
              _buildRevisionsTab(revisionsAsync, examsAsync.valueOrNull ?? [], subjects),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExamsTab(
    AsyncValue<List<ExaminationModel>> examsAsync,
    List<SubjectModel> subjects,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Exam Schedule & Countdown',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              SemanticActionButton(
                identifier: 'add_exam_btn',
                label: 'Add Examination',
                onPressed: () => _openExamDialog(subjects: subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.add, size: 18), SizedBox(width: 6), Text('Add Exam')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: examsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(message: e.toString()),
            ),
            data: (exams) {
              if (exams.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.school_outlined,
                    title: 'No Examinations Scheduled',
                    message: 'Add upcoming midterms, finals, or quizzes to track countdowns.',
                    action: FilledButton(
                      onPressed: () => _openExamDialog(subjects: subjects),
                      child: const Text('Schedule Exam'),
                    ),
                  ),
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: exams.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final e = exams[idx];
                  final days = e.daysRemaining;
                  final badgeColor = days <= 3
                      ? AppTheme.dangerRose
                      : days <= 10
                          ? AppTheme.accentAmber
                          : AppTheme.secondaryTeal;
                  return Card(
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          days >= 0 ? '${days}d' : 'Past',
                          style: TextStyle(color: badgeColor, fontWeight: FontWeight.bold),
                        ),
                      ),
                      title: Text('${e.title} (${e.examType})',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${e.subjectName ?? 'General'} • ${DateFormat('MMM d, y • HH:mm').format(e.examDate.toLocal())}'
                        '${e.location.isNotEmpty ? ' • ${e.location}' : ''}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openExamDialog(subjects: subjects, existing: e),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                            onPressed: () => _deleteExam(e),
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

  Widget _buildRevisionsTab(
    AsyncValue<List<RevisionModel>> revisionsAsync,
    List<ExaminationModel> exams,
    List<SubjectModel> subjects,
  ) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Topic Revision Tracker',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold)),
              SemanticActionButton(
                identifier: 'add_revision_btn',
                label: 'Add Revision Topic',
                onPressed: () => _openRevisionDialog(exams: exams, subjects: subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.add, size: 18), SizedBox(width: 6), Text('Add Topic')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: revisionsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(message: e.toString()),
            ),
            data: (revisions) {
              if (revisions.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.fact_check_outlined,
                    title: 'No Revision Topics Yet',
                    message: 'Break down your exam syllabus into topics and track confidence.',
                  ),
                );
              }
              final completed = revisions.where((r) => r.isCompleted).length;
              final progress = completed / revisions.length;
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Revision Progress: $completed / ${revisions.length} topics (${(progress * 100).round()}%)',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(value: progress, minHeight: 8),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...revisions.map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          child: ListTile(
                            leading: Checkbox(
                              value: r.isCompleted,
                              onChanged: (v) async {
                                await ref.read(apiClientProvider).patch(
                                  '/api/revisions/${r.id}/toggle',
                                  body: {'is_completed': v ?? !r.isCompleted},
                                );
                                ref.invalidate(revisionsProvider);
                              },
                            ),
                            title: Text(
                              r.topicName,
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                decoration: r.isCompleted ? TextDecoration.lineThrough : null,
                              ),
                            ),
                            subtitle: Text(
                              '${r.examinationTitle ?? r.subjectName ?? 'General'} • Scheduled ${r.scheduledDate} • Confidence ${r.confidenceLevel}/5',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                              onPressed: () async {
                                await ref.read(apiClientProvider).delete('/api/revisions/${r.id}');
                                ref.invalidate(revisionsProvider);
                              },
                            ),
                          ),
                        ),
                      )),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Future<void> _openExamDialog({
    required List<SubjectModel> subjects,
    ExaminationModel? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final locationCtrl = TextEditingController(text: existing?.location ?? '');
    final syllabusCtrl = TextEditingController(text: existing?.syllabusTopics ?? '');
    String examType = existing?.examType ?? 'Midterm';
    String? subjectId = existing?.subjectId;
    DateTime examDate = existing?.examDate ?? DateTime.now().add(const Duration(days: 14));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Schedule Examination' : 'Edit Examination'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'exam_title_field',
                  label: 'Examination Title',
                  textField: true,
                  child: TextField(
                    key: const Key('exam_title_field'),
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: examType,
                  decoration: const InputDecoration(labelText: 'Exam Type'),
                  items: const [
                    DropdownMenuItem(value: 'Quiz', child: Text('Quiz')),
                    DropdownMenuItem(value: 'Midterm', child: Text('Midterm')),
                    DropdownMenuItem(value: 'Final', child: Text('Final')),
                    DropdownMenuItem(value: 'Lab Practical', child: Text('Lab Practical')),
                  ],
                  onChanged: (v) => setModalState(() => examType = v ?? 'Midterm'),
                ),
                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: subjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('General')),
                      ...subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: (v) => setModalState(() => subjectId = v),
                  ),
                ],
                const SizedBox(height: 10),
                TextField(
                  controller: locationCtrl,
                  decoration: const InputDecoration(labelText: 'Location / Room'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: syllabusCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Syllabus Topics'),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Date: ${DateFormat('yyyy-MM-dd').format(examDate)}'),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: examDate,
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setModalState(() => examDate = picked);
                      },
                      child: const Text('Pick Date'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            Semantics(
              identifier: 'exam_save_btn',
              label: 'Save Examination',
              button: true,
              child: FilledButton(
                key: const Key('exam_save_btn'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'subject_id': subjectId,
                    'title': titleCtrl.text.trim(),
                    'exam_type': examType,
                    'exam_date': examDate.toUtc().toIso8601String(),
                    'location': locationCtrl.text.trim(),
                    'syllabus_topics': syllabusCtrl.text.trim(),
                  };
                  if (existing == null) {
                    await api.post('/api/examinations', body: payload);
                  } else {
                    await api.put('/api/examinations/${existing.id}', body: payload);
                  }
                  ref.invalidate(examinationsProvider);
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

  Future<void> _openRevisionDialog({
    required List<ExaminationModel> exams,
    required List<SubjectModel> subjects,
  }) async {
    final topicCtrl = TextEditingController();
    final dateCtrl =
        TextEditingController(text: DateFormat('yyyy-MM-dd').format(DateTime.now()));
    int confidence = 3;
    String? examId = exams.isNotEmpty ? exams.first.id : null;
    String? subjectId = subjects.isNotEmpty ? subjects.first.id : null;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: const Text('Add Revision Topic'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'revision_topic_field',
                  label: 'Topic Name',
                  textField: true,
                  child: TextField(
                    key: const Key('revision_topic_field'),
                    controller: topicCtrl,
                    decoration: const InputDecoration(labelText: 'Topic Name *'),
                  ),
                ),
                const SizedBox(height: 10),
                if (exams.isNotEmpty)
                  DropdownButtonFormField<String?>(
                    initialValue: examId,
                    decoration: const InputDecoration(labelText: 'Linked Exam'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('None')),
                      ...exams.map((e) => DropdownMenuItem(value: e.id, child: Text(e.title))),
                    ],
                    onChanged: (v) => setModalState(() => examId = v),
                  ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(labelText: 'Scheduled Date (YYYY-MM-DD)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<int>(
                  initialValue: confidence,
                  decoration: const InputDecoration(labelText: 'Confidence Level (1-5)'),
                  items: [1, 2, 3, 4, 5]
                      .map((c) => DropdownMenuItem(value: c, child: Text('$c / 5')))
                      .toList(),
                  onChanged: (v) => setModalState(() => confidence = v ?? 3),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            Semantics(
              identifier: 'revision_save_btn',
              label: 'Save Revision',
              button: true,
              child: FilledButton(
                onPressed: () async {
                  if (topicCtrl.text.trim().isEmpty) return;
                  await ref.read(apiClientProvider).post('/api/revisions', body: {
                    'subject_id': subjectId,
                    'examination_id': examId,
                    'topic_name': topicCtrl.text.trim(),
                    'scheduled_date': dateCtrl.text.trim(),
                    'confidence_level': confidence,
                  });
                  ref.invalidate(revisionsProvider);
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

  Future<void> _deleteExam(ExaminationModel e) async {
    final ok = await showDeleteConfirmDialog(
      context,
      title: 'Delete Examination',
      message: 'Delete "${e.title}"?',
    );
    if (!ok) return;
    await ref.read(apiClientProvider).delete('/api/examinations/${e.id}');
    ref.invalidate(examinationsProvider);
    ref.invalidate(dashboardProvider);
  }
}
