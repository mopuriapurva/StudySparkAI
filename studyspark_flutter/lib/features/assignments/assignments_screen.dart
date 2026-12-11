import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class AssignmentsScreen extends ConsumerStatefulWidget {
  const AssignmentsScreen({super.key});

  @override
  ConsumerState<AssignmentsScreen> createState() => _AssignmentsScreenState();
}

class _AssignmentsScreenState extends ConsumerState<AssignmentsScreen> {
  String _statusFilter = 'all';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(assignmentsProvider);
    final subjects = ref.watch(subjectsProvider).valueOrNull ?? [];

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 240,
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Search assignments...',
                    prefixIcon: Icon(Icons.search),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
                ),
              ),
              DropdownButton<String>(
                value: _statusFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                  DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                  DropdownMenuItem(value: 'completed', child: Text('Completed')),
                ],
                onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
              ),
              SemanticActionButton(
                identifier: 'add_assignment_btn',
                label: 'Add Assignment',
                onPressed: () => _openDialog(subjects: subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.add, size: 18), SizedBox(width: 6), Text('Add Assignment')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: async.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(message: e.toString()),
            ),
            data: (items) {
              final filtered = items.where((a) {
                if (_statusFilter != 'all' && a.status != _statusFilter) return false;
                if (_search.isNotEmpty && !a.title.toLowerCase().contains(_search)) return false;
                return true;
              }).toList();

              if (filtered.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.assignment_outlined,
                    title: 'No Assignments Found',
                    message: 'Track coursework deadlines, grade weights, and submission status here.',
                    action: FilledButton(
                      onPressed: () => _openDialog(subjects: subjects),
                      child: const Text('Add Assignment'),
                    ),
                  ),
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, idx) {
                  final a = filtered[idx];
                  final isDone = a.status == 'completed' || a.status == 'submitted';
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        isDone ? Icons.check_circle : Icons.pending_actions,
                        color: isDone ? AppTheme.successEmerald : AppTheme.accentAmber,
                      ),
                      title: Text(a.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(
                        '${a.subjectName ?? 'General'} • Due ${DateFormat('MMM d, y').format(a.dueDate.toLocal())} • Weight ${a.gradeWeight.toStringAsFixed(0)}% • Status: ${a.status}',
                      ),
                      trailing: Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          PriorityBadge(priority: a.priority),
                          if (!isDone)
                            Semantics(
                              identifier: 'submit_assignment_${a.id}',
                              label: 'Mark Submitted',
                              button: true,
                              child: OutlinedButton(
                                onPressed: () async {
                                  await ref
                                      .read(apiClientProvider)
                                      .patch('/api/assignments/${a.id}/submit', body: {});
                                  ref.invalidate(assignmentsProvider);
                                  ref.invalidate(dashboardProvider);
                                },
                                child: const Text('Mark Done'),
                              ),
                            ),
                          IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _openDialog(subjects: subjects, existing: a),
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                            onPressed: () => _delete(a),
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

  Future<void> _openDialog({
    required List<SubjectModel> subjects,
    AssignmentModel? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final linkCtrl = TextEditingController(text: existing?.submissionLink ?? '');
    final weightCtrl = TextEditingController(text: (existing?.gradeWeight ?? 15).toString());
    String priority = existing?.priority ?? 'medium';
    String status = existing?.status ?? 'pending';
    String? subjectId = existing?.subjectId;
    DateTime dueDate = existing?.dueDate ?? DateTime.now().add(const Duration(days: 5));

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Add Assignment' : 'Edit Assignment'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'assignment_title_field',
                  label: 'Assignment Title',
                  textField: true,
                  child: TextField(
                    key: const Key('assignment_title_field'),
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: descCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Description'),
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
                Row(
                  children: [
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
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: weightCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Weight %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'pending', child: Text('Pending')),
                    DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                    DropdownMenuItem(value: 'submitted', child: Text('Submitted')),
                    DropdownMenuItem(value: 'completed', child: Text('Completed')),
                  ],
                  onChanged: (v) => setModalState(() => status = v ?? 'pending'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: linkCtrl,
                  decoration: const InputDecoration(labelText: 'Submission URL (optional)'),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Due: ${DateFormat('yyyy-MM-dd').format(dueDate)}'),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dueDate,
                          firstDate: DateTime.now().subtract(const Duration(days: 30)),
                          lastDate: DateTime.now().add(const Duration(days: 730)),
                        );
                        if (picked != null) setModalState(() => dueDate = picked);
                      },
                      child: const Text('Change Due Date'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            Semantics(
              identifier: 'assignment_save_btn',
              label: 'Save Assignment',
              button: true,
              child: FilledButton(
                key: const Key('assignment_save_btn'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'subject_id': subjectId,
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'priority': priority,
                    'status': status,
                    'due_date': dueDate.toUtc().toIso8601String(),
                    'submission_link': linkCtrl.text.trim(),
                    'grade_weight': double.tryParse(weightCtrl.text) ?? 15.0,
                  };
                  if (existing == null) {
                    await api.post('/api/assignments', body: payload);
                  } else {
                    await api.put('/api/assignments/${existing.id}', body: payload);
                  }
                  ref.invalidate(assignmentsProvider);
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

  Future<void> _delete(AssignmentModel a) async {
    final ok = await showDeleteConfirmDialog(
      context,
      title: 'Delete Assignment',
      message: 'Delete "${a.title}"?',
    );
    if (!ok) return;
    await ref.read(apiClientProvider).delete('/api/assignments/${a.id}');
    ref.invalidate(assignmentsProvider);
    ref.invalidate(dashboardProvider);
  }
}
