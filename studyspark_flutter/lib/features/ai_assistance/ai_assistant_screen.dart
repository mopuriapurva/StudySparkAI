import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_theme.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class AiAssistantScreen extends ConsumerStatefulWidget {
  const AiAssistantScreen({super.key});

  @override
  ConsumerState<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends ConsumerState<AiAssistantScreen> {
  final _questionCtrl = TextEditingController();
  final _taskTitleCtrl = TextEditingController();
  final _subjectCtrl = TextEditingController();
  bool _loading = false;
  Map<String, dynamic>? _lastResult;
  String _activeTitle = '';

  @override
  void dispose() {
    _questionCtrl.dispose();
    _taskTitleCtrl.dispose();
    _subjectCtrl.dispose();
    super.dispose();
  }

  Future<void> _callAi(String title, String path, Map<String, dynamic> body) async {
    setState(() {
      _loading = true;
      _activeTitle = title;
    });
    try {
      final data =
          await ref.read(apiClientProvider).post(path, body: body) as Map<String, dynamic>;
      setState(() => _lastResult = data);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('AI Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLive = _lastResult?['ai_connected'] == true;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          color: (isLive ? AppTheme.successEmerald : AppTheme.accentAmber).withValues(alpha: 0.1),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(
                  isLive ? Icons.cloud_done_outlined : Icons.psychology_alt_outlined,
                  color: isLive ? AppTheme.successEmerald : AppTheme.accentAmber,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _lastResult == null
                        ? 'StudySpark AI Assistant routes through your Dart backend (no keys in frontend). Run any tool below to check live AI or fallback mode.'
                        : isLive
                            ? 'Connected to live AI provider (${_lastResult!['provider']}).'
                            : (_lastResult!['notice']?.toString() ??
                                'Fallback mode active: deterministic academic recommendations.'),
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick AI Actions
        Wrap(
          spacing: 12,
          runSpacing: 10,
          children: [
            SemanticActionButton(
              identifier: 'ai_study_suggestions_btn',
              label: 'Get Study Suggestions',
              onPressed: _loading
                  ? null
                  : () => _callAi('Study Suggestions', '/api/ai/study-suggestions', {}),
              child: const Text('Study Suggestions'),
            ),
            SemanticActionButton(
              identifier: 'ai_revision_recs_btn',
              label: 'Revision Recommendations',
              outlined: true,
              onPressed: _loading
                  ? null
                  : () => _callAi(
                      'Revision Recommendations', '/api/ai/revision-recommendations', {}),
              child: const Text('Revision Recommendations'),
            ),
            SemanticActionButton(
              identifier: 'ai_personalized_plan_btn',
              label: 'Generate Personalized Plan',
              outlined: true,
              onPressed: _loading
                  ? null
                  : () => _callAi(
                      'Personalized Study Plan', '/api/ai/study-plan', {'daily_hours': 4}),
              child: const Text('Personalized Study Plan'),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Task Breakdown & Academic Q&A
        LayoutBuilder(
          builder: (context, c) {
            final breakdownCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('AI Task Breakdown',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    Semantics(
                      identifier: 'ai_task_title_field',
                      label: 'Task to Break Down',
                      textField: true,
                      child: TextField(
                        key: const Key('ai_task_title_field'),
                        controller: _taskTitleCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Task Title',
                          hintText: 'e.g. Prepare Operating Systems Midterm',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      identifier: 'ai_task_breakdown_btn',
                      label: 'Break Down Task',
                      button: true,
                      child: FilledButton(
                        onPressed: _loading
                            ? null
                            : () {
                                if (_taskTitleCtrl.text.trim().isEmpty) return;
                                _callAi('Task Breakdown', '/api/ai/task-breakdown', {
                                  'task_title': _taskTitleCtrl.text.trim(),
                                  'estimated_minutes': 80,
                                });
                              },
                        child: const Text('Break Down Into Steps'),
                      ),
                    ),
                  ],
                ),
              ),
            );

            final qaCard = Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Academic Question Assistant',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _subjectCtrl,
                      decoration: const InputDecoration(labelText: 'Subject (Optional)'),
                    ),
                    const SizedBox(height: 10),
                    Semantics(
                      identifier: 'ai_question_field',
                      label: 'Academic Question',
                      textField: true,
                      child: TextField(
                        key: const Key('ai_question_field'),
                        controller: _questionCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Ask a study question',
                          hintText: 'Explain Dijkstra shortest path algorithm...',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      identifier: 'ai_ask_btn',
                      label: 'Ask Academic Question',
                      button: true,
                      child: FilledButton(
                        onPressed: _loading
                            ? null
                            : () {
                                if (_questionCtrl.text.trim().isEmpty) return;
                                _callAi('Academic Q&A', '/api/ai/ask', {
                                  'question': _questionCtrl.text.trim(),
                                  'subject': _subjectCtrl.text.trim(),
                                });
                              },
                        child: const Text('Ask Assistant'),
                      ),
                    ),
                  ],
                ),
              ),
            );

            if (c.maxWidth >= 850) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: breakdownCard),
                  const SizedBox(width: 16),
                  Expanded(child: qaCard),
                ],
              );
            }
            return Column(children: [breakdownCard, const SizedBox(height: 16), qaCard]);
          },
        ),
        const SizedBox(height: 16),

        if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),

        if (_lastResult != null && !_loading)
          Semantics(
            identifier: 'ai_result_card',
            label: 'AI Response',
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(_activeTitle,
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        Chip(
                          label: Text(isLive ? 'LIVE AI' : 'FALLBACK'),
                        ),
                      ],
                    ),
                    const Divider(),
                    ..._renderResultBody(_lastResult!),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _renderResultBody(Map<String, dynamic> data) {
    final widgets = <Widget>[];
    if (data['suggestions'] is List) {
      for (final s in data['suggestions'] as List) {
        widgets.add(ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.lightbulb_outline, color: AppTheme.primaryIndigo),
          title: Text(s.toString()),
        ));
      }
    }
    if (data['recommendations'] is List) {
      for (final r in data['recommendations'] as List) {
        widgets.add(ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.fact_check_outlined, color: AppTheme.secondaryTeal),
          title: Text(r.toString()),
        ));
      }
    }
    if (data['steps'] is List) {
      for (final step in data['steps'] as List) {
        final m = step as Map<String, dynamic>;
        widgets.add(ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(radius: 14, child: Text('${m['step_number']}')),
          title: Text(m['title']?.toString() ?? ''),
          trailing: Text('${m['estimated_minutes']} min'),
        ));
      }
    }
    if (data['blocks'] is List) {
      for (final b in data['blocks'] as List) {
        final m = b as Map<String, dynamic>;
        widgets.add(ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.schedule),
          title: Text('${m['subject_name']} (${m['start_time']}–${m['end_time']})'),
          subtitle: Text(m['recommended_method']?.toString() ?? ''),
          trailing: Text('${m['allocated_minutes']} min'),
        ));
      }
    }
    if (data['answer'] != null) {
      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Text(data['answer'].toString()),
      ));
    }
    if (data['focus_strategy'] != null) {
      widgets.add(Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Strategy: ${data['focus_strategy']}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
      ));
    }
    return widgets;
  }
}
