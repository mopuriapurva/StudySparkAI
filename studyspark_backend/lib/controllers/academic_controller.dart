import 'package:shelf/shelf.dart';
import '../repositories/academic_repository.dart';
import '../repositories/analytics_repository.dart';
import '../validators/http_helpers.dart';
import '../validators/request_validators.dart';

class AcademicController {
  final AcademicRepository repo;
  final AnalyticsRepository analytics;

  AcademicController(this.repo, this.analytics);

  // ==================== SUBJECTS ====================
  Future<Response> listSubjects(Request request) async {
    final userId = getAuthUserId(request);
    final search = request.url.queryParameters['q']?.trim() ?? '';
    final items = await repo.listSubjects(userId, search: search);
    return jsonSuccess(items);
  }

  Future<Response> createSubject(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final name = RequestValidators.requireNonEmptyString(body, 'name', maxLength: 120);
    final code = RequestValidators.optionalString(body, 'code', maxLength: 32);
    final instructor = RequestValidators.optionalString(body, 'instructor', maxLength: 120);
    final colorHex = RequestValidators.optionalString(body, 'color_hex', fallback: '#4F46E5', maxLength: 16);
    final credits = RequestValidators.optionalInt(body, 'credits', fallback: 3, min: 1, max: 20);
    final targetHours = RequestValidators.optionalDouble(body, 'target_hours_per_week', fallback: 5.0, min: 0.5, max: 80);

    try {
      final created = await repo.createSubject(
        userId,
        name: name,
        code: code,
        instructor: instructor,
        colorHex: colorHex,
        credits: credits,
        targetHoursPerWeek: targetHours,
      );
      return jsonSuccess(created, statusCode: 201);
    } catch (e) {
      if (e.toString().contains('23505') || e.toString().toLowerCase().contains('unique')) {
        throw ApiException(409, 'DUPLICATE_SUBJECT', 'Subject "$name" already exists.');
      }
      rethrow;
    }
  }

  Future<Response> updateSubject(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final name = RequestValidators.requireNonEmptyString(body, 'name', maxLength: 120);
    final code = RequestValidators.optionalString(body, 'code', maxLength: 32);
    final instructor = RequestValidators.optionalString(body, 'instructor', maxLength: 120);
    final colorHex = RequestValidators.optionalString(body, 'color_hex', fallback: '#4F46E5', maxLength: 16);
    final credits = RequestValidators.optionalInt(body, 'credits', fallback: 3, min: 1, max: 20);
    final targetHours = RequestValidators.optionalDouble(body, 'target_hours_per_week', fallback: 5.0, min: 0.5, max: 80);

    final updated = await repo.updateSubject(
      userId,
      id,
      name: name,
      code: code,
      instructor: instructor,
      colorHex: colorHex,
      credits: credits,
      targetHoursPerWeek: targetHours,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Subject not found.');
    return jsonSuccess(updated);
  }

  Future<Response> deleteSubject(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteSubject(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Subject not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }

  // ==================== TASKS ====================
  Future<Response> listTasks(Request request) async {
    final userId = getAuthUserId(request);
    final q = request.url.queryParameters;
    final pageInfo = RequestValidators.parsePagination(q);
    final result = await repo.listTasks(
      userId,
      search: q['q']?.trim() ?? '',
      status: q['status']?.trim() ?? '',
      priority: q['priority']?.trim() ?? '',
      category: q['category']?.trim() ?? '',
      limit: pageInfo.limit,
      offset: pageInfo.offset,
    );
    return jsonSuccess(
      result.items,
      meta: {
        'page': pageInfo.page,
        'limit': pageInfo.limit,
        'total': result.total,
      },
    );
  }

  Future<Response> getTask(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final task = await repo.getTask(userId, id);
    if (task == null) throw ApiException(404, 'NOT_FOUND', 'Task not found.');
    return jsonSuccess(task);
  }

  Future<Response> createTask(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final description = RequestValidators.optionalString(body, 'description', maxLength: 2000);
    final category = RequestValidators.optionalString(body, 'category', fallback: 'Study', maxLength: 60);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['pending', 'in_progress', 'completed'],
      fallback: 'pending',
    );
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final dueDate = RequestValidators.optionalDateTime(body, 'due_date');
    final estimatedMinutes =
        RequestValidators.optionalInt(body, 'estimated_minutes', fallback: 45, min: 5, max: 1440);

    final created = await repo.createTask(
      userId,
      subjectId: subjectId,
      title: title,
      description: description,
      category: category,
      priority: priority,
      status: status,
      dueDate: dueDate,
      estimatedMinutes: estimatedMinutes,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> updateTask(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final description = RequestValidators.optionalString(body, 'description', maxLength: 2000);
    final category = RequestValidators.optionalString(body, 'category', fallback: 'Study', maxLength: 60);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['pending', 'in_progress', 'completed'],
      fallback: 'pending',
    );
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final dueDate = RequestValidators.optionalDateTime(body, 'due_date');
    final estimatedMinutes =
        RequestValidators.optionalInt(body, 'estimated_minutes', fallback: 45, min: 5, max: 1440);

    final existing = await repo.getTask(userId, id);
    if (existing == null) throw ApiException(404, 'NOT_FOUND', 'Task not found.');
    final wasCompleted = existing['status'] == 'completed';

    final updated = await repo.updateTask(
      userId,
      id,
      subjectId: subjectId,
      title: title,
      description: description,
      category: category,
      priority: priority,
      status: status,
      dueDate: dueDate,
      estimatedMinutes: estimatedMinutes,
    );
    if (!wasCompleted && status == 'completed') {
      await analytics.syncDailyProductivity(userId, addedTasksCompleted: 1);
    }
    return jsonSuccess(updated);
  }

  Future<Response> toggleTaskComplete(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final existing = await repo.getTask(userId, id);
    if (existing == null) throw ApiException(404, 'NOT_FOUND', 'Task not found.');

    final completed = body['completed'] is bool
        ? body['completed'] as bool
        : existing['status'] != 'completed';
    final updated = await repo.toggleTaskComplete(userId, id, completed);
    if (existing['status'] != 'completed' && completed) {
      await analytics.syncDailyProductivity(userId, addedTasksCompleted: 1);
    }
    return jsonSuccess(updated);
  }

  Future<Response> deleteTask(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteTask(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Task not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }

  // ==================== ASSIGNMENTS ====================
  Future<Response> listAssignments(Request request) async {
    final userId = getAuthUserId(request);
    final q = request.url.queryParameters;
    final items = await repo.listAssignments(
      userId,
      status: q['status']?.trim() ?? '',
      search: q['q']?.trim() ?? '',
    );
    return jsonSuccess(items);
  }

  Future<Response> createAssignment(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final description = RequestValidators.optionalString(body, 'description', maxLength: 2000);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['pending', 'in_progress', 'submitted', 'completed'],
      fallback: 'pending',
    );
    final dueDate = RequestValidators.requireDateTime(body, 'due_date');
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final submissionLink = RequestValidators.optionalString(body, 'submission_link', maxLength: 500);
    final gradeWeight = RequestValidators.optionalDouble(body, 'grade_weight', fallback: 10.0, min: 0, max: 100);

    final created = await repo.createAssignment(
      userId,
      subjectId: subjectId,
      title: title,
      description: description,
      priority: priority,
      status: status,
      dueDate: dueDate,
      submissionLink: submissionLink,
      gradeWeight: gradeWeight,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> updateAssignment(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final description = RequestValidators.optionalString(body, 'description', maxLength: 2000);
    final priority = RequestValidators.requireEnum(
      body,
      'priority',
      ['low', 'medium', 'high', 'urgent'],
      fallback: 'medium',
    );
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['pending', 'in_progress', 'submitted', 'completed'],
      fallback: 'pending',
    );
    final dueDate = RequestValidators.requireDateTime(body, 'due_date');
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final submissionLink = RequestValidators.optionalString(body, 'submission_link', maxLength: 500);
    final gradeWeight = RequestValidators.optionalDouble(body, 'grade_weight', fallback: 10.0, min: 0, max: 100);

    final updated = await repo.updateAssignment(
      userId,
      id,
      subjectId: subjectId,
      title: title,
      description: description,
      priority: priority,
      status: status,
      dueDate: dueDate,
      submissionLink: submissionLink,
      gradeWeight: gradeWeight,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Assignment not found.');
    return jsonSuccess(updated);
  }

  Future<Response> submitAssignment(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final link = RequestValidators.optionalString(body, 'submission_link', maxLength: 500);
    final updated = await repo.submitAssignment(userId, id, submissionLink: link);
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Assignment not found.');
    return jsonSuccess(updated);
  }

  Future<Response> deleteAssignment(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteAssignment(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Assignment not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }

  // ==================== EXAMINATIONS & REVISIONS ====================
  Future<Response> listExaminations(Request request) async {
    final userId = getAuthUserId(request);
    return jsonSuccess(await repo.listExaminations(userId));
  }

  Future<Response> createExamination(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final examType = RequestValidators.optionalString(body, 'exam_type', fallback: 'Midterm', maxLength: 40);
    final examDate = RequestValidators.requireDateTime(body, 'exam_date');
    final durationMinutes =
        RequestValidators.optionalInt(body, 'duration_minutes', fallback: 120, min: 15, max: 600);
    final location = RequestValidators.optionalString(body, 'location', maxLength: 160);
    final syllabusTopics = RequestValidators.optionalString(body, 'syllabus_topics', maxLength: 2000);
    final targetScore = RequestValidators.optionalDouble(body, 'target_score', fallback: 90.0, min: 0, max: 100);
    final reminderEnabled = body['reminder_enabled'] is bool ? body['reminder_enabled'] as bool : true;
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['upcoming', 'completed', 'cancelled'],
      fallback: 'upcoming',
    );
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');

    final created = await repo.createExamination(
      userId,
      subjectId: subjectId,
      title: title,
      examType: examType,
      examDate: examDate,
      durationMinutes: durationMinutes,
      location: location,
      syllabusTopics: syllabusTopics,
      targetScore: targetScore,
      reminderEnabled: reminderEnabled,
      status: status,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> updateExamination(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 200);
    final examType = RequestValidators.optionalString(body, 'exam_type', fallback: 'Midterm', maxLength: 40);
    final examDate = RequestValidators.requireDateTime(body, 'exam_date');
    final durationMinutes =
        RequestValidators.optionalInt(body, 'duration_minutes', fallback: 120, min: 15, max: 600);
    final location = RequestValidators.optionalString(body, 'location', maxLength: 160);
    final syllabusTopics = RequestValidators.optionalString(body, 'syllabus_topics', maxLength: 2000);
    final targetScore = RequestValidators.optionalDouble(body, 'target_score', fallback: 90.0, min: 0, max: 100);
    final reminderEnabled = body['reminder_enabled'] is bool ? body['reminder_enabled'] as bool : true;
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['upcoming', 'completed', 'cancelled'],
      fallback: 'upcoming',
    );
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');

    final updated = await repo.updateExamination(
      userId,
      id,
      subjectId: subjectId,
      title: title,
      examType: examType,
      examDate: examDate,
      durationMinutes: durationMinutes,
      location: location,
      syllabusTopics: syllabusTopics,
      targetScore: targetScore,
      reminderEnabled: reminderEnabled,
      status: status,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Examination not found.');
    return jsonSuccess(updated);
  }

  Future<Response> deleteExamination(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteExamination(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Examination not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }

  Future<Response> listRevisions(Request request) async {
    final userId = getAuthUserId(request);
    final examId = request.url.queryParameters['examination_id'];
    return jsonSuccess(await repo.listRevisions(userId, examinationId: examId));
  }

  Future<Response> createRevision(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final topicName = RequestValidators.requireNonEmptyString(body, 'topic_name', maxLength: 200);
    final scheduledDate = RequestValidators.optionalString(
      body,
      'scheduled_date',
      fallback: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      maxLength: 32,
    );
    final confidence = RequestValidators.optionalInt(body, 'confidence_level', fallback: 2, min: 1, max: 5);
    final isCompleted = body['is_completed'] is bool ? body['is_completed'] as bool : false;
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 2000);
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final examId = RequestValidators.optionalUuid(body, 'examination_id');

    final created = await repo.createRevision(
      userId,
      subjectId: subjectId,
      examinationId: examId,
      topicName: topicName,
      scheduledDate: scheduledDate.substring(0, 10),
      confidenceLevel: confidence,
      isCompleted: isCompleted,
      notes: notes,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> updateRevision(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final topicName = RequestValidators.requireNonEmptyString(body, 'topic_name', maxLength: 200);
    final scheduledDate = RequestValidators.optionalString(
      body,
      'scheduled_date',
      fallback: DateTime.now().toUtc().toIso8601String().substring(0, 10),
      maxLength: 32,
    );
    final confidence = RequestValidators.optionalInt(body, 'confidence_level', fallback: 2, min: 1, max: 5);
    final isCompleted = body['is_completed'] is bool ? body['is_completed'] as bool : false;
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 2000);
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final examId = RequestValidators.optionalUuid(body, 'examination_id');

    final updated = await repo.updateRevision(
      userId,
      id,
      subjectId: subjectId,
      examinationId: examId,
      topicName: topicName,
      scheduledDate: scheduledDate.substring(0, 10),
      confidenceLevel: confidence,
      isCompleted: isCompleted,
      notes: notes,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Revision schedule not found.');
    return jsonSuccess(updated);
  }

  Future<Response> toggleRevision(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final existing = await repo.getRevision(userId, id);
    if (existing == null) throw ApiException(404, 'NOT_FOUND', 'Revision schedule not found.');
    final body = await parseJsonBody(request);
    final isCompleted = body['is_completed'] is bool
        ? body['is_completed'] as bool
        : !(existing['is_completed'] as bool);
    final updated = await repo.toggleRevision(userId, id, isCompleted);
    return jsonSuccess(updated);
  }

  Future<Response> deleteRevision(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await repo.deleteRevision(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Revision schedule not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }
}
