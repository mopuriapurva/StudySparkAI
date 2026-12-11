import 'dart:io';
import 'package:dotenv/dotenv.dart';

class AppConfig {
  final String host;
  final int port;
  final String environment;
  final String logLevel;

  final String dbHost;
  final int dbPort;
  final String dbName;
  final String dbUser;
  final String dbPassword;
  final bool dbSsl;

  final String jwtSecret;
  final String jwtRefreshSecret;
  final int jwtAccessExpiryMinutes;
  final int jwtRefreshExpiryDays;

  final String aiProvider;
  final String aiApiKey;
  final String aiModel;
  final String corsOrigin;

  const AppConfig({
    required this.host,
    required this.port,
    required this.environment,
    required this.logLevel,
    required this.dbHost,
    required this.dbPort,
    required this.dbName,
    required this.dbUser,
    required this.dbPassword,
    required this.dbSsl,
    required this.jwtSecret,
    required this.jwtRefreshSecret,
    required this.jwtAccessExpiryMinutes,
    required this.jwtRefreshExpiryDays,
    required this.aiProvider,
    required this.aiApiKey,
    required this.aiModel,
    required this.corsOrigin,
  });

  bool get isAiConfigured =>
      aiProvider.isNotEmpty &&
      aiProvider.toLowerCase() != 'none' &&
      aiApiKey.trim().isNotEmpty;

  factory AppConfig.load() {
    final env = DotEnv(includePlatformEnvironment: true, quiet: true);
    for (final candidate in ['.env', '../.env', '../../.env']) {
      if (File(candidate).existsSync()) {
        env.load([candidate]);
        break;
      }
    }

    String getVal(String key, String fallback) {
      final fromEnv = env[key] ?? Platform.environment[key];
      if (fromEnv == null || fromEnv.trim().isEmpty) return fallback;
      return fromEnv.trim();
    }

    return AppConfig(
      host: getVal('SERVER_HOST', '0.0.0.0'),
      port: int.tryParse(getVal('SERVER_PORT', '8080')) ?? 8080,
      environment: getVal('ENVIRONMENT', 'development'),
      logLevel: getVal('LOG_LEVEL', 'info'),
      dbHost: getVal('DB_HOST', 'localhost'),
      dbPort: int.tryParse(getVal('DB_PORT', '5432')) ?? 5432,
      dbName: getVal('DB_NAME', 'studyspark'),
      dbUser: getVal('DB_USER', 'studyspark_user'),
      dbPassword: getVal('DB_PASSWORD', 'studyspark_dev_pass'),
      dbSsl: getVal('DB_SSL', 'false').toLowerCase() == 'true',
      jwtSecret: getVal('JWT_SECRET', 'studyspark-dev-jwt-secret-key-change-in-production-32chars'),
      jwtRefreshSecret: getVal('JWT_REFRESH_SECRET', 'studyspark-dev-refresh-secret-key-change-in-prod-32chars'),
      jwtAccessExpiryMinutes: int.tryParse(getVal('JWT_ACCESS_EXPIRY_MINUTES', '60')) ?? 60,
      jwtRefreshExpiryDays: int.tryParse(getVal('JWT_REFRESH_EXPIRY_DAYS', '7')) ?? 7,
      aiProvider: getVal('AI_PROVIDER', 'none'),
      aiApiKey: getVal('AI_API_KEY', ''),
      aiModel: getVal('AI_MODEL', 'gpt-4o-mini'),
      corsOrigin: getVal('CORS_ORIGIN', '*'),
    );
  }
}
