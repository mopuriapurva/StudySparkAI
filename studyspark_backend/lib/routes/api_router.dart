import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import '../config/app_config.dart';
import '../controllers/academic_controller.dart';
import '../controllers/analytics_ai_controller.dart';
import '../controllers/auth_controller.dart';
import '../controllers/study_plan_controller.dart';
import '../database/database.dart';
import '../middleware/middlewares.dart';
import '../services/security_service.dart';
import '../validators/http_helpers.dart';

Handler buildAppRouter({
  required AppConfig config,
  required DatabaseService db,
  required SecurityService security,
  required AuthController authController,
  required AcademicController academicController,
  required StudyPlanController studyPlanController,
  required AnalyticsAiController analyticsAiController,
}) {
  final root = Router();

  Future<Response> healthHandler(Request request) async {
    final dbOk = await db.healthCheck();
    return jsonSuccess({
      'status': dbOk ? 'healthy' : 'degraded',
      'service': 'studyspark_backend',
      'database': dbOk ? 'connected' : 'disconnected',
      'ai_configured': config.isAiConfigured,
      'timestamp': DateTime.now().toUtc().toIso8601String(),
    }, statusCode: dbOk ? 200 : 503);
  }

  Response docsHandler(Request request) {
    return jsonSuccess({
      'name': 'StudySpark REST API',
      'version': '1.0.0',
      'auth': 'Bearer JWT Access Token + Refresh Token Rotation',
      'endpoints': [
        'GET /api/health',
        'POST /api/auth/register',
        'POST /api/auth/login',
        'POST /api/auth/refresh',
        'POST /api/auth/logout',
        'POST /api/auth/forgot-password',
        'POST /api/auth/reset-password',
        'POST /api/auth/change-password',
        'GET /api/auth/me',
        'GET /api/dashboard',
        'GET/POST /api/subjects, PUT/DELETE /api/subjects/<id>',
        'GET/POST /api/study-plans, POST /api/study-plans/generate, PUT/DELETE /api/study-plans/<id>',
        'GET/POST /api/tasks, GET/PUT/DELETE /api/tasks/<id>, PATCH /api/tasks/<id>/complete',
        'GET/POST /api/assignments, PUT/DELETE /api/assignments/<id>, PATCH /api/assignments/<id>/submit',
        'GET/POST /api/examinations, PUT/DELETE /api/examinations/<id>',
        'GET/POST /api/revisions, PUT/DELETE /api/revisions/<id>, PATCH /api/revisions/<id>/toggle',
        'GET/POST /api/focus-sessions, GET /api/focus-sessions/stats, PUT/DELETE /api/focus-sessions/<id>',
        'GET /api/analytics?range=7d|30d|90d',
        'POST /api/ai/study-suggestions, /api/ai/task-breakdown, /api/ai/revision-recommendations, /api/ai/ask, /api/ai/study-plan',
        'GET/PUT /api/profile',
        'GET/PUT /api/settings',
        'GET/POST /api/notifications, PATCH /api/notifications/<id>/read, POST /api/notifications/read-all, DELETE /api/notifications/<id>',
      ],
    });
  }

  // Public routes
  root.get('/health', healthHandler);
  root.get('/api/health', healthHandler);
  root.get('/api/docs', docsHandler);
  root.post('/api/auth/register', authController.register);
  root.post('/api/auth/login', authController.login);
  root.post('/api/auth/refresh', authController.refresh);
  root.post('/api/auth/forgot-password', authController.forgotPassword);
  root.post('/api/auth/reset-password', authController.resetPassword);

  final auth = authMiddleware(security);
  Handler guard(Function fn) {
    return (Request req) {
      final h = fn is Handler ? fn : (Request r) => Function.apply(fn, [r]) as Future<Response>;
      return auth(h)(req);
    };
  }

  Future<Response> Function(Request, String) guard1(
      Future<Response> Function(Request, String) fn) {
    return (Request req, String id) {
      return Future.value(auth((r) => fn(r, id))(req));
    };
  }

  root.post('/api/auth/logout', guard(authController.logout));
  root.post('/api/auth/change-password', guard(authController.changePassword));
  root.get('/api/auth/me', guard(authController.me));

  root.get('/api/dashboard', guard(analyticsAiController.dashboard));

  root.get('/api/subjects', guard(academicController.listSubjects));
  root.post('/api/subjects', guard(academicController.createSubject));
  root.put('/api/subjects/<id>', guard1(academicController.updateSubject));
  root.delete('/api/subjects/<id>', guard1(academicController.deleteSubject));

  root.get('/api/study-plans', guard(studyPlanController.list));
  root.post('/api/study-plans', guard(studyPlanController.create));
  root.post('/api/study-plans/generate', guard(studyPlanController.generateSchedule));
  root.put('/api/study-plans/<id>', guard1(studyPlanController.update));
  root.delete('/api/study-plans/<id>', guard1(studyPlanController.delete));

  root.get('/api/tasks', guard(academicController.listTasks));
  root.post('/api/tasks', guard(academicController.createTask));
  root.get('/api/tasks/<id>', guard1(academicController.getTask));
  root.put('/api/tasks/<id>', guard1(academicController.updateTask));
  root.patch('/api/tasks/<id>/complete', guard1(academicController.toggleTaskComplete));
  root.delete('/api/tasks/<id>', guard1(academicController.deleteTask));

  root.get('/api/assignments', guard(academicController.listAssignments));
  root.post('/api/assignments', guard(academicController.createAssignment));
  root.put('/api/assignments/<id>', guard1(academicController.updateAssignment));
  root.patch('/api/assignments/<id>/submit', guard1(academicController.submitAssignment));
  root.delete('/api/assignments/<id>', guard1(academicController.deleteAssignment));

  root.get('/api/examinations', guard(academicController.listExaminations));
  root.post('/api/examinations', guard(academicController.createExamination));
  root.put('/api/examinations/<id>', guard1(academicController.updateExamination));
  root.delete('/api/examinations/<id>', guard1(academicController.deleteExamination));

  root.get('/api/revisions', guard(academicController.listRevisions));
  root.post('/api/revisions', guard(academicController.createRevision));
  root.put('/api/revisions/<id>', guard1(academicController.updateRevision));
  root.patch('/api/revisions/<id>/toggle', guard1(academicController.toggleRevision));
  root.delete('/api/revisions/<id>', guard1(academicController.deleteRevision));

  root.get('/api/focus-sessions', guard(analyticsAiController.listFocusSessions));
  root.get('/api/focus-sessions/stats', guard(analyticsAiController.focusStats));
  root.post('/api/focus-sessions', guard(analyticsAiController.createFocusSession));
  root.put('/api/focus-sessions/<id>', guard1(analyticsAiController.updateFocusSession));
  root.delete('/api/focus-sessions/<id>', guard1(analyticsAiController.deleteFocusSession));

  root.get('/api/analytics', guard(analyticsAiController.getAnalytics));

  root.post('/api/ai/study-suggestions', guard(analyticsAiController.aiStudySuggestions));
  root.post('/api/ai/task-breakdown', guard(analyticsAiController.aiTaskBreakdown));
  root.post('/api/ai/revision-recommendations', guard(analyticsAiController.aiRevisionRecommendations));
  root.post('/api/ai/ask', guard(analyticsAiController.aiAskQuestion));
  root.post('/api/ai/study-plan', guard(analyticsAiController.aiPersonalizedPlan));

  root.get('/api/profile', guard(analyticsAiController.getProfile));
  root.put('/api/profile', guard(analyticsAiController.updateProfile));
  root.get('/api/settings', guard(analyticsAiController.getSettings));
  root.put('/api/settings', guard(analyticsAiController.updateSettings));

  root.get('/api/notifications', guard(analyticsAiController.listNotifications));
  root.post('/api/notifications', guard(analyticsAiController.createNotification));
  root.patch('/api/notifications/<id>/read', guard1(analyticsAiController.markNotificationRead));
  root.post('/api/notifications/read-all', guard(analyticsAiController.markAllNotificationsRead));
  root.delete('/api/notifications/<id>', guard1(analyticsAiController.deleteNotification));

  final cascade = Cascade().add(root.call).add(notFoundJsonResponse);

  return const Pipeline()
      .addMiddleware(corsMiddleware(config.corsOrigin))
      .addMiddleware(loggingMiddleware())
      .addMiddleware(errorHandlingMiddleware())
      .addHandler(cascade.handler);
}
