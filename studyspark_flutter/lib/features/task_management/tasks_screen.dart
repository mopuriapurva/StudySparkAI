import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _priorityFilter = 'all';

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksProvider);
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
                width: 260,
                child: Semantics(
                  identifier: 'tasks_search_field',
                  label: 'Search Tasks',
                  textField: true,
                  child: TextField(
                    key: const Key('tasks_search_field'),
                    decoration: const InputDecoration(
                      hintText: 'Search tasks...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
                  ),
                ),
              ),
              DropdownButton<String>(
                value: _statusFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Statuses')),
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                  DropdownMenuItem(value: 'completed', child: Text('Completed')),
                ],
                onChanged: (v) => setState(() => _statusFilter = v ?? 'all'),
              ),
              DropdownButton<String>(
                value: _priorityFilter,
                items: const [
                  DropdownMenuItem(value: 'all', child: Text('All Priorities')),
                  DropdownMenuItem(value: 'urgent', child: Text('Urgent')),
                  DropdownMenuItem(value: 'high', child: Text('High')),
                  DropdownMenuItem(value: 'medium', child: Text('Medium')),
                  DropdownMenuItem(value: 'low', child: Text('Low')),
                ],
                onChanged: (v) => setState(() => _priorityFilter = v ?? 'all'),
              ),
              SemanticActionButton(
                identifier: 'add_task_btn',
                label: 'New Task',
                onPressed: () => _openTaskDialog(subjects: subjects),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [Icon(Icons.add, size: 18), SizedBox(width: 6), Text('New Task')],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: tasksAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(20),
              child: ErrorBannerCard(
                message: e.toString(),
                onRetry: () => ref.invalidate(tasksProvider),
              ),
            ),
            data: (allTasks) {
              final filtered = allTasks.where((t) {
                if (_statusFilter != 'all' && t.status != _statusFilter) return false;
                if (_priorityFilter != 'all' && t.priority != _priorityFilter) return false;
                if (_searchQuery.isNotEmpty &&
                    !t.title.toLowerCase().contains(_searchQuery) &&
                    !t.description.toLowerCase().contains(_searchQuery) &&
                    !t.category.toLowerCase().contains(_searchQuery)) {
                  return false;
                }
                return true;
              }).toList();

              if (filtered.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(20),
                  child: EmptyStateCard(
                    icon: Icons.task_alt_outlined,
                    title: 'No Matching Tasks',
                    message: 'Create a new task or adjust your search and filter criteria.',
                    action: FilledButton(
                      onPressed: () => _openTaskDialog(subjects: subjects),
                      child: const Text('Create Task'),
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                onRefresh: () async => ref.invalidate(tasksProvider),
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, idx) {
                    final task = filtered[idx];
                    return Card(
                      child: ListTile(
                        leading: Semantics(
                          identifier: 'task_checkbox_${task.id}',
                          label: 'Toggle ${task.title}',
                          child: Checkbox(
                            value: task.isCompleted,
                            onChanged: (checked) async {
                              await ref.read(apiClientProvider).patch(
                                '/api/tasks/${task.id}/complete',
                                body: {'completed': checked ?? !task.isCompleted},
                              );
                              ref.invalidate(tasksProvider);
                              ref.invalidate(dashboardProvider);
                            },
                          ),
                        ),
                        title: Text(
                          task.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        subtitle: Text(
                          '${task.category}'
                          '${task.subjectName != null ? ' • ${task.subjectName}' : ''}'
                          '${task.dueDate != null ? ' • Due ${DateFormat('MMM d').format(task.dueDate!.toLocal())}' : ''}'
                          ' • ${task.estimatedMinutes} min',
                        ),
                        trailing: Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            PriorityBadge(priority: task.priority),
                            IconButton(
                              tooltip: 'Edit Task',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () =>
                                  _openTaskDialog(subjects: subjects, existing: task),
                            ),
                            IconButton(
                              tooltip: 'Delete Task',
                              icon: const Icon(Icons.delete_outline, color: AppTheme.dangerRose),
                              onPressed: () => _deleteTask(task),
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

  Future<void> _openTaskDialog({
    required List<SubjectModel> subjects,
    TaskModel? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final catCtrl = TextEditingController(text: existing?.category ?? 'Study');
    final minCtrl = TextEditingController(text: (existing?.estimatedMinutes ?? 45).toString());
    String priority = existing?.priority ?? 'medium';
    String status = existing?.status ?? 'pending';
    String? subjectId = existing?.subjectId;
    DateTime? dueDate = existing?.dueDate;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          title: Text(existing == null ? 'Create Task' : 'Edit Task'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Semantics(
                  identifier: 'task_title_field',
                  label: 'Task Title',
                  textField: true,
                  child: TextField(
                    key: const Key('task_title_field'),
                    controller: titleCtrl,
                    decoration: const InputDecoration(labelText: 'Title *'),
                  ),
                ),
                const SizedBox(height: 10),
                Semantics(
                  identifier: 'task_description_field',
                  label: 'Task Description',
                  textField: true,
                  child: TextField(
                    key: const Key('task_description_field'),
                    controller: descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Description'),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: catCtrl,
                        decoration: const InputDecoration(labelText: 'Category'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: minCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Est. Minutes'),
                      ),
                    ),
                  ],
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
                      child: DropdownButtonFormField<String>(
                        initialValue: status,
                        decoration: const InputDecoration(labelText: 'Status'),
                        items: const [
                          DropdownMenuItem(value: 'pending', child: Text('Pending')),
                          DropdownMenuItem(value: 'in_progress', child: Text('In Progress')),
                          DropdownMenuItem(value: 'completed', child: Text('Completed')),
                        ],
                        onChanged: (v) => setModalState(() => status = v ?? 'pending'),
                      ),
                    ),
                  ],
                ),
                if (subjects.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String?>(
                    initialValue: subjectId,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('None')),
                      ...subjects.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))),
                    ],
                    onChanged: (v) => setModalState(() => subjectId = v),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(dueDate == null
                        ? 'No due date'
                        : 'Due: ${DateFormat('yyyy-MM-dd').format(dueDate!)}'),
                    TextButton(
                      onPressed: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: dueDate ?? DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now().subtract(const Duration(days: 365)),
                          lastDate: DateTime.now().add(const Duration(days: 1095)),
                        );
                        if (picked != null) setModalState(() => dueDate = picked);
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
              identifier: 'task_save_btn',
              label: 'Save Task',
              button: true,
              child: FilledButton(
                key: const Key('task_save_btn'),
                onPressed: () async {
                  if (titleCtrl.text.trim().isEmpty) return;
                  final api = ref.read(apiClientProvider);
                  final payload = {
                    'subject_id': subjectId,
                    'title': titleCtrl.text.trim(),
                    'description': descCtrl.text.trim(),
                    'category': catCtrl.text.trim().isEmpty ? 'Study' : catCtrl.text.trim(),
                    'priority': priority,
                    'status': status,
                    'estimated_minutes': int.tryParse(minCtrl.text) ?? 45,
                    if (dueDate != null) 'due_date': dueDate!.toUtc().toIso8601String(),
                  };
                  if (existing == null) {
                    await api.post('/api/tasks', body: payload);
                  } else {
                    await api.put('/api/tasks/${existing.id}', body: payload);
                  }
                  ref.invalidate(tasksProvider);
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

  Future<void> _deleteTask(TaskModel task) async {
    final ok = await showDeleteConfirmDialog(
      context,
      title: 'Delete Task',
      message: 'Are you sure you want to delete "${task.title}"?',
    );
    if (!ok) return;
    await ref.read(apiClientProvider).delete('/api/tasks/${task.id}');
    ref.invalidate(tasksProvider);
    ref.invalidate(dashboardProvider);
  }
}
