import 'dart:io';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:studyspark_backend/config/app_config.dart';
import 'package:studyspark_backend/controllers/academic_controller.dart';
import 'package:studyspark_backend/controllers/analytics_ai_controller.dart';
import 'package:studyspark_backend/controllers/auth_controller.dart';
import 'package:studyspark_backend/controllers/study_plan_controller.dart';
import 'package:studyspark_backend/database/database.dart';
import 'package:studyspark_backend/repositories/academic_repository.dart';
import 'package:studyspark_backend/repositories/analytics_repository.dart';
import 'package:studyspark_backend/repositories/user_repository.dart';
import 'package:studyspark_backend/routes/api_router.dart';
import 'package:studyspark_backend/services/ai_service.dart';
import 'package:studyspark_backend/services/security_service.dart';

Future<void> main(List<String> args) async {
  final config = AppConfig.load();
  final db = DatabaseService(config);

  print('Starting StudySpark Dart Backend...');
  print('Connecting to PostgreSQL at ${config.dbHost}:${config.dbPort}/${config.dbName}...');

  try {
    await db.initialize();
    print('PostgreSQL connected and migrations verified.');
  } catch (e) {
    stderr.writeln('FATAL: Failed to connect to PostgreSQL: $e');
    exit(1);
  }

  final security = SecurityService(config);
  final aiService = AiService(config);
  final userRepo = UserRepository(db);
  final academicRepo = AcademicRepository(db);
  final analyticsRepo = AnalyticsRepository(db);

  final handler = buildAppRouter(
    config: config,
    db: db,
    security: security,
    authController: AuthController(userRepo, security),
    academicController: AcademicController(academicRepo, analyticsRepo),
    studyPlanController: StudyPlanController(academicRepo),
    analyticsAiController: AnalyticsAiController(academicRepo, analyticsRepo, userRepo, aiService),
  );

  final server = await shelf_io.serve(
    handler,
    config.host,
    config.port,
  );

  print('StudySpark API server listening on http://${server.address.host}:${server.port}');
  print('AI Provider status: ${config.isAiConfigured ? '${config.aiProvider} (${config.aiModel})' : 'Fallback mode (AI_API_KEY not configured)'}');

  ProcessSignal.sigint.watch().listen((_) async {
    print('\nShutting down StudySpark server...');
    await server.close(force: true);
    await db.close();
    exit(0);
  });
}
