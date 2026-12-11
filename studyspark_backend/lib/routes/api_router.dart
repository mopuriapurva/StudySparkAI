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

  // Protected API routes
  final protected = Router();
  protected.post('/api/auth/logout', authController.logout);
  protected.post('/api/auth/change-password', authController.changePassword);
  protected.get('/api/auth/me', authController.me);

  protected.get('/api/dashboard', analyticsAiController.dashboard);

  protected.get('/api/subjects', academicController.listSubjects);
  protected.post('/api/subjects', academicController.createSubject);
  protected.put('/api/subjects/<id>', academicController.updateSubject);
  protected.delete('/api/subjects/<id>', academicController.deleteSubject);

  protected.get('/api/study-plans', studyPlanController.list);
  protected.post('/api/study-plans', studyPlanController.create);
  protected.post('/api/study-plans/generate', studyPlanController.generateSchedule);
  protected.put('/api/study-plans/<id>', studyPlanController.update);
  protected.delete('/api/study-plans/<id>', studyPlanController.delete);

  protected.get('/api/tasks', academicController.listTasks);
  protected.post('/api/tasks', academicController.createTask);
  protected.get('/api/tasks/<id>', academicController.getTask);
  protected.put('/api/tasks/<id>', academicController.updateTask);
  protected.patch('/api/tasks/<id>/complete', academicController.toggleTaskComplete);
  protected.delete('/api/tasks/<id>', academicController.deleteTask);

  protected.get('/api/assignments', academicController.listAssignments);
  protected.post('/api/assignments', academicController.createAssignment);
  protected.put('/api/assignments/<id>', academicController.updateAssignment);
  protected.patch('/api/assignments/<id>/submit', academicController.submitAssignment);
  protected.delete('/api/assignments/<id>', academicController.deleteAssignment);

  protected.get('/api/examinations', academicController.listExaminations);
  protected.post('/api/examinations', academicController.createExamination);
  protected.put('/api/examinations/<id>', academicController.updateExamination);
  protected.delete('/api/examinations/<id>', academicController.deleteExamination);

  protected.get('/api/revisions', academicController.listRevisions);
  protected.post('/api/revisions', academicController.createRevision);
  protected.put('/api/revisions/<id>', academicController.updateRevision);
  protected.patch('/api/revisions/<id>/toggle', academicController.toggleRevision);
  protected.delete('/api/revisions/<id>', academicController.deleteRevision);

  protected.get('/api/focus-sessions', analyticsAiController.listFocusSessions);
  protected.get('/api/focus-sessions/stats', analyticsAiController.focusStats);
  protected.post('/api/focus-sessions', analyticsAiController.createFocusSession);
  protected.put('/api/focus-sessions/<id>', analyticsAiController.updateFocusSession);
  protected.delete('/api/focus-sessions/<id>', analyticsAiController.deleteFocusSession);

  protected.get('/api/analytics', analyticsAiController.getAnalytics);

  protected.post('/api/ai/study-suggestions', analyticsAiController.aiStudySuggestions);
  protected.post('/api/ai/task-breakdown', analyticsAiController.aiTaskBreakdown);
  protected.post('/api/ai/revision-recommendations', analyticsAiController.aiRevisionRecommendations);
  protected.post('/api/ai/ask', analyticsAiController.aiAskQuestion);
  protected.post('/api/ai/study-plan', analyticsAiController.aiPersonalizedPlan);

  protected.get('/api/profile', analyticsAiController.getProfile);
  protected.put('/api/profile', analyticsAiController.updateProfile);
  protected.get('/api/settings', analyticsAiController.getSettings);
  protected.put('/api/settings', analyticsAiController.updateSettings);

  protected.get('/api/notifications', analyticsAiController.listNotifications);
  protected.post('/api/notifications', analyticsAiController.createNotification);
  protected.patch('/api/notifications/<id>/read', analyticsAiController.markNotificationRead);
  protected.post('/api/notifications/read-all', analyticsAiController.markAllNotificationsRead);
  protected.delete('/api/notifications/<id>', analyticsAiController.deleteNotification);

  final protectedHandler = const Pipeline()
      .addMiddleware(authMiddleware(security))
      .addHandler(protected.call);

  final cascade = Cascade().add(root.call).add(protectedHandler).add(notFoundJsonResponse);

  return const Pipeline()
      .addMiddleware(corsMiddleware(config.corsOrigin))
      .addMiddleware(loggingMiddleware())
      .addMiddleware(errorHandlingMiddleware())
      .addHandler(cascade.handler);
}
