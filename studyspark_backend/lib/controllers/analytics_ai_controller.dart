import 'package:shelf/shelf.dart';
import '../repositories/academic_repository.dart';
import '../repositories/analytics_repository.dart';
import '../repositories/user_repository.dart';
import '../services/ai_service.dart';
import '../validators/http_helpers.dart';
import '../validators/request_validators.dart';

class AnalyticsAiController {
  final AcademicRepository academic;
  final AnalyticsRepository analytics;
  final UserRepository users;
  final AiService ai;

  AnalyticsAiController(this.academic, this.analytics, this.users, this.ai);

  // ==================== DASHBOARD ====================
  Future<Response> dashboard(Request request) async {
    final userId = getAuthUserId(request);
    final summary = await analytics.getDashboardSummary(userId);
    return jsonSuccess(summary);
  }

  // ==================== FOCUS SESSIONS ====================
  Future<Response> listFocusSessions(Request request) async {
    final userId = getAuthUserId(request);
    final limit = (int.tryParse(request.url.queryParameters['limit'] ?? '50') ?? 50).clamp(1, 200);
    final sessions = await analytics.listFocusSessions(userId, limit: limit);
    return jsonSuccess(sessions);
  }

  Future<Response> focusStats(Request request) async {
    final userId = getAuthUserId(request);
    return jsonSuccess(await analytics.getFocusStats(userId));
  }

  Future<Response> createFocusSession(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final mode = RequestValidators.requireEnum(
      body,
      'mode',
      ['pomodoro', 'custom', 'deep_work'],
      fallback: 'pomodoro',
    );
    final plannedMinutes =
        RequestValidators.optionalInt(body, 'planned_minutes', fallback: 25, min: 1, max: 600);
    final completedMinutes =
        RequestValidators.optionalInt(body, 'completed_minutes', fallback: plannedMinutes, min: 0, max: 600);
    final breakMinutes =
        RequestValidators.optionalInt(body, 'break_minutes', fallback: 5, min: 0, max: 120);
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['running', 'paused', 'completed', 'cancelled'],
      fallback: 'completed',
    );
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 1000);
    final subjectId = RequestValidators.optionalUuid(body, 'subject_id');
    final taskId = RequestValidators.optionalUuid(body, 'task_id');

    final created = await analytics.createFocusSession(
      userId,
      subjectId: subjectId,
      taskId: taskId,
      mode: mode,
      plannedMinutes: plannedMinutes,
      completedMinutes: completedMinutes,
      breakMinutes: breakMinutes,
      status: status,
      notes: notes,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> updateFocusSession(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final body = await parseJsonBody(request);
    final completedMinutes =
        RequestValidators.optionalInt(body, 'completed_minutes', fallback: 25, min: 0, max: 600);
    final status = RequestValidators.requireEnum(
      body,
      'status',
      ['running', 'paused', 'completed', 'cancelled'],
      fallback: 'completed',
    );
    final notes = RequestValidators.optionalString(body, 'notes', maxLength: 1000);

    final updated = await analytics.updateFocusSession(
      userId,
      id,
      completedMinutes: completedMinutes,
      status: status,
      notes: notes,
    );
    if (updated == null) throw ApiException(404, 'NOT_FOUND', 'Focus session not found.');
    return jsonSuccess(updated);
  }

  Future<Response> deleteFocusSession(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final deleted = await analytics.deleteFocusSession(userId, id);
    if (!deleted) throw ApiException(404, 'NOT_FOUND', 'Focus session not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }

  // ==================== ANALYTICS ====================
  Future<Response> getAnalytics(Request request) async {
    final userId = getAuthUserId(request);
    final range = request.url.queryParameters['range'] ?? '7d';
    final days = switch (range) {
      '30d' => 30,
      '90d' => 90,
      '14d' => 14,
      _ => 7,
    };
    final data = await analytics.getAnalytics(userId, days: days);
    return jsonSuccess(data);
  }

  // ==================== AI ASSISTANCE ====================
  Future<Response> aiStudySuggestions(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final goal = RequestValidators.optionalString(body, 'goal', maxLength: 500);
    final subjects = await academic.listSubjects(userId);
    final tasksRes = await academic.listTasks(userId, status: 'pending', limit: 20);
    final exams = await academic.listExaminations(userId);
    final res = await ai.generateStudySuggestions(
      subjects: subjects,
      pendingTasks: tasksRes.items,
      upcomingExams: exams,
      goal: goal,
    );
    return jsonSuccess(res);
  }

  Future<Response> aiTaskBreakdown(Request request) async {
    getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'task_title', maxLength: 200);
    final description = RequestValidators.optionalString(body, 'description', maxLength: 1000);
    final estimated =
        RequestValidators.optionalInt(body, 'estimated_minutes', fallback: 60, min: 15, max: 600);
    final res = await ai.breakdownTask(
      taskTitle: title,
      description: description,
      estimatedMinutes: estimated,
    );
    return jsonSuccess(res);
  }

  Future<Response> aiRevisionRecommendations(Request request) async {
    final userId = getAuthUserId(request);
    final exams = await academic.listExaminations(userId);
    final revisions = await academic.listRevisions(userId);
    final res = await ai.revisionRecommendations(exams: exams, revisions: revisions);
    return jsonSuccess(res);
  }

  Future<Response> aiAskQuestion(Request request) async {
    getAuthUserId(request);
    final body = await parseJsonBody(request);
    final question = RequestValidators.requireNonEmptyString(body, 'question', maxLength: 1500);
    final subject = RequestValidators.optionalString(body, 'subject', maxLength: 120);
    final res = await ai.answerAcademicQuestion(question: question, subject: subject);
    return jsonSuccess(res);
  }

  Future<Response> aiPersonalizedPlan(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final dailyHours =
        RequestValidators.optionalDouble(body, 'daily_hours', fallback: 4.0, min: 0.5, max: 16.0);
    final focusGoal = RequestValidators.optionalString(body, 'focus_goal', maxLength: 500);
    final subjects = await academic.listSubjects(userId);
    final res = await ai.personalizedStudyPlan(
      subjects: subjects,
      dailyHours: dailyHours,
      focusGoal: focusGoal,
    );
    return jsonSuccess(res);
  }

  // ==================== PROFILE & SETTINGS ====================
  Future<Response> getProfile(Request request) async {
    final userId = getAuthUserId(request);
    final profile = await users.findPublicById(userId);
    if (profile == null) throw ApiException(404, 'USER_NOT_FOUND', 'Profile not found.');
    return jsonSuccess(profile);
  }

  Future<Response> updateProfile(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final fullName = RequestValidators.requireNonEmptyString(body, 'full_name', maxLength: 120);
    final university = RequestValidators.optionalString(body, 'university', maxLength: 160);
    final major = RequestValidators.optionalString(body, 'major', maxLength: 120);
    final academicYear =
        RequestValidators.optionalString(body, 'academic_year', fallback: 'Undergraduate', maxLength: 60);
    final dailyGoal =
        RequestValidators.optionalDouble(body, 'daily_study_goal_hours', fallback: 4.0, min: 0.5, max: 20.0);
    final bio = RequestValidators.optionalString(body, 'bio', maxLength: 1000);

    final updated = await users.updateProfile(
      userId,
      fullName: fullName,
      university: university,
      major: major,
      academicYear: academicYear,
      dailyStudyGoalHours: dailyGoal,
      bio: bio,
    );
    if (updated == null) throw ApiException(404, 'USER_NOT_FOUND', 'Profile not found.');
    return jsonSuccess(updated);
  }

  Future<Response> getSettings(Request request) async {
    final userId = getAuthUserId(request);
    return jsonSuccess(await users.getSettings(userId));
  }

  Future<Response> updateSettings(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final themeMode = RequestValidators.requireEnum(
      body,
      'theme_mode',
      ['light', 'dark', 'system'],
      fallback: 'system',
    );
    final workMin =
        RequestValidators.optionalInt(body, 'pomodoro_work_minutes', fallback: 25, min: 5, max: 180);
    final breakMin =
        RequestValidators.optionalInt(body, 'pomodoro_break_minutes', fallback: 5, min: 1, max: 60);
    final longBreakMin =
        RequestValidators.optionalInt(body, 'long_break_minutes', fallback: 15, min: 5, max: 90);
    final emailNotif = body['email_notifications'] is bool ? body['email_notifications'] as bool : true;
    final pushNotif = body['push_notifications'] is bool ? body['push_notifications'] as bool : true;
    final examRem = body['exam_reminders'] is bool ? body['exam_reminders'] as bool : true;
    final assignRem = body['assignment_reminders'] is bool ? body['assignment_reminders'] as bool : true;
    final digestTime = RequestValidators.optionalString(body, 'daily_digest_time', fallback: '08:00', maxLength: 16);

    final updated = await users.updateSettings(
      userId,
      themeMode: themeMode,
      pomodoroWorkMinutes: workMin,
      pomodoroBreakMinutes: breakMin,
      longBreakMinutes: longBreakMin,
      emailNotifications: emailNotif,
      pushNotifications: pushNotif,
      examReminders: examRem,
      assignmentReminders: assignRem,
      dailyDigestTime: digestTime,
    );
    return jsonSuccess(updated);
  }

  // ==================== NOTIFICATIONS ====================
  Future<Response> listNotifications(Request request) async {
    final userId = getAuthUserId(request);
    return jsonSuccess(await academic.listNotifications(userId));
  }

  Future<Response> createNotification(Request request) async {
    final userId = getAuthUserId(request);
    final body = await parseJsonBody(request);
    final title = RequestValidators.requireNonEmptyString(body, 'title', maxLength: 180);
    final message = RequestValidators.requireNonEmptyString(body, 'message', maxLength: 1000);
    final category = RequestValidators.optionalString(body, 'category', fallback: 'general', maxLength: 40);
    final created = await academic.createNotification(
      userId,
      title: title,
      message: message,
      category: category,
    );
    return jsonSuccess(created, statusCode: 201);
  }

  Future<Response> markNotificationRead(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final ok = await academic.markNotificationRead(userId, id);
    if (!ok) throw ApiException(404, 'NOT_FOUND', 'Notification not found.');
    return jsonSuccess({'id': id, 'is_read': true});
  }

  Future<Response> markAllNotificationsRead(Request request) async {
    final userId = getAuthUserId(request);
    await academic.markAllNotificationsRead(userId);
    return jsonSuccess({'marked_all_read': true});
  }

  Future<Response> deleteNotification(Request request, String id) async {
    final userId = getAuthUserId(request);
    RequestValidators.requireUuid(id);
    final ok = await academic.deleteNotification(userId, id);
    if (!ok) throw ApiException(404, 'NOT_FOUND', 'Notification not found.');
    return jsonSuccess({'deleted': true, 'id': id});
  }
}
