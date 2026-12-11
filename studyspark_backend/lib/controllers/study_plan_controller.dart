import 'package:shelf/shelf.dart';
import '../repositories/academic_repository.dart';
import '../validators/http_helpers.dart';
import '../validators/request_validators.dart';

class StudyPlanController {
  final AcademicRepository repo;
  StudyPlanController(this.repo);

  Future<Response> list(Request request) async {
    final userId = getAuthUserId(request);
    final date = request.url.queryParameters['date'];
    final status = request.url.queryParameters['status'];
    final items = await repo.listStudyPlans(userId, date: date, status: status);
    return jsonSuccess(items);
  }

  Future<Response> create(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 180);
    final topic = RequestValidators.optionalString(body, 'topic', maxLength: 200);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final plannedDate = RequestValidators.optionalString(
      body,
      'planned_date',
      fallback: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      maxLength: 32,
    ).substring(0, 10);
    final startTime = RequestValidators.optionalString(body, 'start_time', fallback: '09:00', maxLength: 16);
    final endTime = RequestValidators.optionalString(body, 'end_time', fallback: '10:30', maxLength: 16);
    final allocatedMinutes =
        RequestValidators.optionalInt(body, 'allocated_minutes', fallback: 90, min: 15, max: 720);
    final availableHours =
        RequestValidators.optionalDouble(body, 'available_hours', fallback: 4.0, min: 0.5, max: 24.0);
    final deadlineRaw = body['deadline']?.toString().trim();
    final deadline = (deadlineRaw != null && deadlineRaw.isNotEmpty) ? deadlineRaw.substring(0, 10) : null;
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['scheduled', 'in_progress', 'completed', 'skipped'],
      fallback: 'scheduled',
    );
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 2000);
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');

    final created = await repo.createStudyPlan(
      userId,
      subjectId: subjectId,
      title: title,
      topic: topic,
      priority: priority,
      plannedDate: plannedDate,
      startTime: startTime,
      endTime: endTime,
      allocatedMinutes: allocatedMinutes,
      availableHours: availableHours,
      deadline: deadline,
      status: status,
      notes: notes,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> generateSchedule(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final availableHours =
        RequestValidators.optionalDouble(body, 'available_hours', fallback: 4.0, min: 0.5, max: 16.0);
    final plannedDate = RequestValidators.optionalString(
      body,
      'planned_date',
      fallback: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      maxLength: 32,
    ).substring(0, 10);
    final topicsInput = body['topics'];
    final subjects = await repo.listSubjects(userId);

    final createdPlans = <Map<String, dynamic>>[];
    final totalMinutes = (availableHours * 60).round();

    if (topicsInput is List && topicsInput.isNotEmpty) {
      final perTopic = (totalMinutes / topicsInput.length).round().clamp(30, 180);
      var cursor = 9 * 60;
      for (var i = 0; i < topicsInput.length; i++) {
        final item = topicsInput[i];
        final topicTitle = item is Map ? (item['topic']?.toString() ?? 'Study Topic ${i + 1}') : item.toString();
        final priority = item is Map ? (item['priority']?.toString() ?? 'medium') : 'medium';
        final subjectId = item is Map ? item['subject_id']?.toString() : (subjects.isNotEmpty ? subjects[i % subjects.length]['id'] as String : null);
        final startH = (cursor ~/ 60).toString().padLeft(2, '0');
        final startM = (cursor % 60).toString().padLeft(2, '0');
        final end = cursor + perTopic;
        final endH = (end ~/ 60).toString().padLeft(2, '0');
        final endM = (end % 60).toString().padLeft(2, '0');

        final plan = await repo.createStudyPlan(
          userId,
          subjectId: subjectId,
          title: 'Study: $topicTitle',
          topic: topicTitle,
          priority: ['low', 'medium', 'high', 'urgent'].contains(priority) ? priority : 'medium',
          plannedDate: plannedDate,
          startTime: '$startH:$startM',
          endTime: '$endH:$endM',
          allocatedMinutes: perTopic,
          availableHours: availableHours,
          deadline: null,
          status: 'scheduled',
          notes: 'Auto-generated daily study block',
        );
        createdPlans.add(plan);
        cursor = end + 15;
      }
    } else if (subjects.isNotEmpty) {
      final sliceCount = subjects.length.clamp(1, 4);
      final perBlock = (totalMinutes / sliceCount).round().clamp(30, 180);
      var cursor = 9 * 60;
      for (var i = 0; i < sliceCount; i++) {
        final s = subjects[i];
        final startH = (cursor ~/ 60).toString().padLeft(2, '0');
        final startM = (cursor % 60).toString().padLeft(2, '0');
        final end = cursor + perBlock;
        final endH = (end ~/ 60).toString().padLeft(2, '0');
        final endM = (end % 60).toString().padLeft(2, '0');
        final plan = await repo.createStudyPlan(
          userId,
          subjectId: s['id'] as String,
          title: '${s['name']} Deep Study',
          topic: 'Core concepts & practice problems',
          priority: i == 0 ? 'high' : 'medium',
          plannedDate: plannedDate,
          startTime: '$startH:$startM',
          endTime: '$endH:$endM',
          allocatedMinutes: perBlock,
          availableHours: availableHours,
          deadline: null,
          status: 'scheduled',
          notes: 'Auto-generated from enrolled subjects',
        );
        createdPlans.add(plan);
        cursor = end + 15;
      }
    } else {
      final plan = await repo.createStudyPlan(
        userId,
        subjectId: null,
        title: 'Focused Study Session',
        topic: 'Active recall & summary notes',
        priority: 'medium',
        plannedDate: plannedDate,
        startTime: '09:00',
        endTime: '11:00',
        allocatedMinutes: totalMinutes.clamp(30, 240),
        availableHours: availableHours,
        deadline: null,
        status: 'scheduled',
        notes: 'Default generated study block',
      );
      createdPlans.add(plan);
    }

    return jsonSuccess(createdPlans, statusCode: 201);
  }

  Future<Response> update(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 180);
    final topic = RequestValidators.optionalString(body, 'topic', maxLength: 200);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final plannedDate = RequestValidators.optionalString(
      body,
      'planned_date',
      fallback: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      maxLength: 32,
    ).substring(0, 10);
    final startTime = RequestValidators.optionalString(body, 'start_time', fallback: '09:00', maxLength: 16);
    final endTime = RequestValidators.optionalString(body, 'end_time', fallback: '10:30', maxLength: 16);
    final allocatedMinutes =
        RequestValidators.optionalInt(body, 'allocated_minutes', fallback: 90, min: 15, max: 720);
    final availableHours =
        RequestValidators.optionalDouble(body, 'available_hours', fallback: 4.0, min: 0.5, max: 24.0);
    final deadlineRaw = body['deadline']?.toString().trim();
    final deadline = (deadlineRaw != null && deadlineRaw.isNotEmpty) ? deadlineRaw.substring(0, 10) : null;
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['scheduled', 'in_progress', 'completed', 'skipped'],
      fallback: 'scheduled',
    );
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 2000);
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');

    final updated = await repo.updateStudyPlan(
      userId,
      id,
      subjectId: subjectId,
      title: title,
      topic: topic,
      priority: priority,
      plannedDate: plannedDate,
      startTime: startTime,
      endTime: endTime,
      allocatedMinutes: allocatedMinutes,
      availableHours: availableHours,
      deadline: deadline,
      status: status,
      notes: notes,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Study plan not found.');
    return jsonSuccess(updated);
  }

  Future<Response> delete(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteStudyPlan(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Study plan not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }
}
