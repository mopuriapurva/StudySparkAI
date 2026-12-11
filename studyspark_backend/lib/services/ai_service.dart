import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class AiService {
  final AppConfig config;
  AiService(this.config);

  Future<Map<String, dynamic>> generateStudySuggestions({
    required List<Map<String, dynamic>> subjects,
    required List<Map<String, dynamic>> pendingTasks,
    required List<Map<String, dynamic>> upcomingExams,
    String goal = '',
  }) async {
    final prompt = '''
You are an academic productivity coach. Based on the student's current workload:
Subjects: ${subjects.map((s) => s['name']).join(', ')}
Pending tasks count: ${pendingTasks.length}
Upcoming exams: ${upcomingExams.map((e) => '${e['title']} on ${e['exam_date']}').join('; ')}
Student goal: $goal
Give 4 concise, actionable study suggestions as a JSON array of strings under key "suggestions", plus a short "focus_strategy" string.
''';

    final live = await _tryLiveAi(prompt);
    if (live != null) {
      return {
        'mode': 'live_ai',
        'ai_connected': true,
        'provider': config.aiProvider,
        'model': config.aiModel,
        'response': live,
        'suggestions': _extractLines(live),
      };
    }

    final suggestions = <String>[];
    if (upcomingExams.isNotEmpty) {
      final nextExam = upcomingExams.first;
      suggestions.add(
          'Prioritize spaced repetition for "${nextExam['title']}" using 25-minute Pomodoro blocks.');
    }
    if (pendingTasks.isNotEmpty) {
      final high = pendingTasks.where((t) => t['priority'] == 'high' || t['priority'] == 'urgent').toList();
      if (high.isNotEmpty) {
        suggestions.add(
            'Complete high-priority task "${high.first['title']}" during your peak energy window first.');
      } else {
        suggestions.add('Batch ${pendingTasks.length} pending tasks into two 45-minute execution sprints.');
      }
    }
    if (subjects.isNotEmpty) {
      suggestions.add(
          'Rotate across ${subjects.take(3).map((s) => s['name']).join(', ')} to prevent cognitive fatigue.');
    } else {
      suggestions.add('Add your enrolled subjects in Study Planning so schedules align with credit weight.');
    }
    suggestions.add(
        'End today with a 15-minute active recall review and update topic confidence scores in Revision.');

    return {
      'mode': 'fallback',
      'ai_connected': false,
      'provider': 'rule_based_fallback',
      'notice':
          'Live AI provider is not configured (set AI_PROVIDER and AI_API_KEY in backend .env). Showing deterministic study recommendations derived from your workspace data.',
      'suggestions': suggestions,
      'focus_strategy':
          'Use 25/5 Pomodoro intervals for problem sets and 50/10 deep work blocks for reading.',
    };
  }

  Future<Map<String, dynamic>> breakdownTask({
    required String taskTitle,
    String description = '',
    int estimatedMinutes = 60,
  }) async {
    final prompt =
        'Break down the student task "$taskTitle" ($description, ~$estimatedMinutes min) into 4-6 concrete timed subtasks.';
    final live = await _tryLiveAi(prompt);
    if (live != null) {
      return {
        'mode': 'live_ai',
        'ai_connected': true,
        'provider': config.aiProvider,
        'task_title': taskTitle,
        'steps': _extractLines(live)
            .asMap()
            .entries
            .map((e) => {
                  'step_number': e.key + 1,
                  'title': e.value,
                  'estimated_minutes': (estimatedMinutes / 4).round().clamp(10, 60),
                })
            .toList(),
        'raw_response': live,
      };
    }

    final chunk = (estimatedMinutes / 4).round().clamp(10, 60);
    return {
      'mode': 'fallback',
      'ai_connected': false,
      'provider': 'rule_based_fallback',
      'notice':
          'Live AI provider is not configured. Showing structured academic task breakdown.',
      'task_title': taskTitle,
      'steps': [
        {
          'step_number': 1,
          'title': 'Review requirements and gather notes/resources for "$taskTitle"',
          'estimated_minutes': chunk,
        },
        {
          'step_number': 2,
          'title': 'Outline key sections, formulas, or deliverables',
          'estimated_minutes': chunk,
        },
        {
          'step_number': 3,
          'title': 'Execute core draft / problem solving without distractions',
          'estimated_minutes': chunk,
        },
        {
          'step_number': 4,
          'title': 'Self-check accuracy, formatting, and finalize submission',
          'estimated_minutes': chunk,
        },
      ],
    };
  }

  Future<Map<String, dynamic>> revisionRecommendations({
    required List<Map<String, dynamic>> exams,
    required List<Map<String, dynamic>> revisions,
  }) async {
    final weakTopics = revisions
        .where((r) => (r['is_completed'] == false) && ((r['confidence_level'] as int? ?? 3) <= 3))
        .toList();

    final prompt =
        'Recommend a revision sequence for exams: ${exams.map((e) => e['title']).join(', ')} and low-confidence topics: ${weakTopics.map((w) => w['topic_name']).join(', ')}.';
    final live = await _tryLiveAi(prompt);
    if (live != null) {
      return {
        'mode': 'live_ai',
        'ai_connected': true,
        'provider': config.aiProvider,
        'recommendations': _extractLines(live),
        'raw_response': live,
      };
    }

    final recs = <String>[];
    if (weakTopics.isNotEmpty) {
      for (final topic in weakTopics.take(4)) {
        recs.add(
            'High priority: Revisit "${topic['topic_name']}" (confidence ${topic['confidence_level']}/5) using active recall flashcards.');
      }
    } else {
      recs.add('Schedule 3 spaced-repetition checkpoints (Day 1, Day 3, Day 7) for each upcoming exam.');
    }
    if (exams.isNotEmpty) {
      recs.add(
          'Simulate timed exam conditions for "${exams.first['title']}" 48 hours before the exam date.');
    }
    return {
      'mode': 'fallback',
      'ai_connected': false,
      'provider': 'rule_based_fallback',
      'notice': 'Live AI provider is not configured. Showing spaced-repetition fallback recommendations.',
      'recommendations': recs,
    };
  }

  Future<Map<String, dynamic>> answerAcademicQuestion({
    required String question,
    String subject = '',
  }) async {
    final prompt =
        'Answer this student academic question clearly with step-by-step reasoning${subject.isNotEmpty ? ' in $subject' : ''}: $question';
    final live = await _tryLiveAi(prompt);
    if (live != null) {
      return {
        'mode': 'live_ai',
        'ai_connected': true,
        'provider': config.aiProvider,
        'question': question,
        'answer': live,
      };
    }

    return {
      'mode': 'fallback',
      'ai_connected': false,
      'provider': 'rule_based_fallback',
      'notice':
          'Live AI provider is not configured. Configure AI_PROVIDER (openai or gemini) and AI_API_KEY on the backend to enable generative answers.',
      'question': question,
      'answer':
          'Structured Study Guide for "$question"${subject.isNotEmpty ? ' ($subject)' : ''}:\n'
          '1. Identify core definitions and governing principles.\n'
          '2. Break the problem into known inputs vs. target unknowns.\n'
          '3. Work through a concrete example step-by-step.\n'
          '4. Verify units, boundary conditions, and summarize the key takeaway in 2 sentences.',
    };
  }

  Future<Map<String, dynamic>> personalizedStudyPlan({
    required List<Map<String, dynamic>> subjects,
    required double dailyHours,
    String focusGoal = '',
  }) async {
    final prompt =
        'Create a balanced daily study plan for $dailyHours hours across subjects: ${subjects.map((s) => s['name']).join(', ')}. Goal: $focusGoal';
    final live = await _tryLiveAi(prompt);
    if (live != null) {
      return {
        'mode': 'live_ai',
        'ai_connected': true,
        'provider': config.aiProvider,
        'daily_hours': dailyHours,
        'plan_notes': live,
        'blocks': _buildDeterministicBlocks(subjects, dailyHours),
      };
    }

    return {
      'mode': 'fallback',
      'ai_connected': false,
      'provider': 'rule_based_fallback',
      'notice': 'Live AI provider is not configured. Generated balanced time-blocked plan locally.',
      'daily_hours': dailyHours,
      'plan_notes':
          'Allocated ${(dailyHours * 60).round()} total minutes across ${subjects.isEmpty ? 2 : subjects.length} focus blocks with built-in recall breaks.',
      'blocks': _buildDeterministicBlocks(subjects, dailyHours),
    };
  }

  List<Map<String, dynamic>> _buildDeterministicBlocks(
      List<Map<String, dynamic>> subjects, double dailyHours) {
    final totalMinutes = (dailyHours * 60).round().clamp(30, 720);
    final items = subjects.isEmpty
        ? [
            {'name': 'Core Subject Review', 'id': null},
            {'name': 'Practice & Active Recall', 'id': null},
          ]
        : subjects.take(4).toList();
    final perBlock = (totalMinutes / items.length).round().clamp(25, 180);
    final blocks = <Map<String, dynamic>>[];
    var minuteCursor = 9 * 60; // start 09:00
    for (final s in items) {
      final startH = (minuteCursor ~/ 60).toString().padLeft(2, '0');
      final startM = (minuteCursor % 60).toString().padLeft(2, '0');
      final endCursor = minuteCursor + perBlock;
      final endH = (endCursor ~/ 60).toString().padLeft(2, '0');
      final endM = (endCursor % 60).toString().padLeft(2, '0');
      blocks.add({
        'subject_id': s['id'],
        'subject_name': s['name'],
        'start_time': '$startH:$startM',
        'end_time': '$endH:$endM',
        'allocated_minutes': perBlock,
        'recommended_method': 'Pomodoro 25/5 + 5-min summary',
      });
      minuteCursor = endCursor + 15;
    }
    return blocks;
  }

  List<String> _extractLines(String text) {
    return text
        .split('\n')
        .map((l) => l.replaceFirst(RegExp(r'^[-*\d.)\s]+'), '').trim())
        .where((l) => l.isNotEmpty)
        .take(6)
        .toList();
  }

  Future<String?> _tryLiveAi(String prompt) async {
    if (!config.isAiConfigured) return null;
    try {
      final provider = config.aiProvider.toLowerCase();
      if (provider == 'openai') {
        final resp = await http
            .post(
              Uri.parse('https://api.openai.com/v1/chat/completions'),
              headers: {
                'Authorization': 'Bearer ${config.aiApiKey}',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'model': config.aiModel,
                'messages': [
                  {'role': 'system', 'content': 'You are StudySpark AI academic assistant.'},
                  {'role': 'user', 'content': prompt},
                ],
                'temperature': 0.5,
              }),
            )
            .timeout(const Duration(seconds: 20));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final choices = data['choices'] as List<dynamic>?;
          if (choices != null && choices.isNotEmpty) {
            return choices.first['message']['content']?.toString();
          }
        }
      } else if (provider == 'gemini') {
        final model = config.aiModel.isEmpty ? 'gemini-2.0-flash' : config.aiModel;
        final resp = await http
            .post(
              Uri.parse(
                  'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${config.aiApiKey}'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'contents': [
                  {
                    'parts': [
                      {'text': prompt}
                    ]
                  }
                ]
              }),
            )
            .timeout(const Duration(seconds: 20));
        if (resp.statusCode >= 200 && resp.statusCode < 300) {
          final data = jsonDecode(resp.body) as Map<String, dynamic>;
          final candidates = data['candidates'] as List<dynamic>?;
          if (candidates != null && candidates.isNotEmpty) {
            return candidates.first['content']['parts'].first['text']?.toString();
          }
        }
      }
    } catch (e) {
      print('[AI_SERVICE] Live provider call failed, using fallback: $e');
    }
    return null;
  }
}
