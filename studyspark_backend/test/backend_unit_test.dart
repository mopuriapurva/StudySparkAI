import 'package:studyspark_backend/config/app_config.dart';
import 'package:studyspark_backend/services/ai_service.dart';
import 'package:studyspark_backend/services/security_service.dart';
import 'package:studyspark_backend/validators/http_helpers.dart';
import 'package:studyspark_backend/validators/request_validators.dart';
import 'package:test/test.dart';

void main() {
  const config = AppConfig(
    host: '127.0.0.1',
    port: 8080,
    environment: 'test',
    logLevel: 'info',
    dbHost: 'localhost',
    dbPort: 5432,
    dbName: 'studyspark',
    dbUser: 'studyspark_user',
    dbPassword: 'password',
    dbSsl: false,
    jwtSecret: 'test-access-secret-minimum-32-characters',
    jwtRefreshSecret: 'test-refresh-secret-minimum-32-characters',
    jwtAccessExpiryMinutes: 15,
    jwtRefreshExpiryDays: 7,
    aiProvider: 'none',
    aiApiKey: '',
    aiModel: 'gpt-4o-mini',
    corsOrigin: '*',
  );

  group('SecurityService', () {
    final security = SecurityService(config);

    test('hashes and verifies password securely with unique salts', () {
      final h1 = security.hashPassword('StudySpark@2026');
      final h2 = security.hashPassword('StudySpark@2026');
      expect(h1, isNot(equals(h2)));
      expect(security.verifyPassword('StudySpark@2026', h1), isTrue);
      expect(security.verifyPassword('WrongPassword', h1), isFalse);
    });

    test('generates and verifies access and refresh JWTs', () {
      final access = security.generateAccessToken(userId: 'u-1', email: 'a@b.com');
      final refresh = security.generateRefreshToken(userId: 'u-1', email: 'a@b.com', tokenId: 't-1');
      final decodedAccess = security.verifyAccessToken(access);
      final decodedRefresh = security.verifyRefreshToken(refresh);
      expect(decodedAccess?['sub'], equals('u-1'));
      expect(decodedRefresh?['jti'], equals('t-1'));
      expect(security.verifyAccessToken(refresh), isNull);
    });
  });

  group('RequestValidators', () {
    test('validates emails and rejects malformed ones', () {
      expect(RequestValidators.requireEmail({'email': 'Student@Uni.EDU'}), equals('student@uni.edu'));
      expect(() => RequestValidators.requireEmail({'email': 'not-an-email'}), throwsA(isA<ApiException>()));
    });

    test('validates enums and UUIDs', () {
      expect(
        RequestValidators.requireEnum({'priority': 'HIGH'}, 'priority', ['low', 'medium', 'high']),
        equals('high'),
      );
      expect(
        () => RequestValidators.requireUuid('bad-uuid'),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('AiService Fallback', () {
    final ai = AiService(config);

    test('returns honest fallback status when AI credentials are absent', () async {
      final res = await ai.breakdownTask(taskTitle: 'Write Calculus Lab Report', estimatedMinutes: 80);
      expect(res['ai_connected'], isFalse);
      expect(res['mode'], equals('fallback'));
      expect((res['steps'] as List).length, greaterThanOrEqualTo(4));
    });
  });
}
