import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyspark_flutter/models/models.dart';
import 'package:studyspark_flutter/services/api_client.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Data Models', () {
    test('TaskModel parses JSON and computes completion state', () {
      final task = TaskModel.fromJson({
        'id': '123',
        'title': 'Review Algorithms',
        'priority': 'high',
        'status': 'completed',
        'estimated_minutes': 60,
      });
      expect(task.id, equals('123'));
      expect(task.isCompleted, isTrue);
      expect(task.estimatedMinutes, equals(60));
    });

    test('ExaminationModel computes daysRemaining', () {
      final future = DateTime.now().add(const Duration(days: 10, hours: 2));
      final exam = ExaminationModel.fromJson({
        'id': 'e1',
        'title': 'DBMS Final',
        'exam_date': future.toIso8601String(),
      });
      expect(exam.daysRemaining, greaterThanOrEqualTo(9));
    });
  });

  group('ApiClient', () {
    test('sends bearer token and unwraps success data', () async {
      final mockHttp = MockClient((req) async {
        expect(req.headers['Authorization'], equals('Bearer access-123'));
        return http.Response(
          jsonEncode({
            'success': true,
            'data': [
              {'id': 't1', 'title': 'Mocked Task'}
            ]
          }),
          200,
        );
      });

      final client = ApiClient(httpClient: mockHttp);
      await client.setTokens(accessToken: 'access-123', refreshToken: 'refresh-123');
      final data = await client.get('/api/tasks') as List<dynamic>;
      expect(data.length, equals(1));
      expect(data.first['title'], equals('Mocked Task'));
    });

    test('throws ApiClientException on API error response', () async {
      final mockHttp = MockClient((req) async {
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'VALIDATION_ERROR', 'message': 'Title required'}
          }),
          422,
        );
      });

      final client = ApiClient(httpClient: mockHttp);
      expect(
        () => client.post('/api/tasks', body: {}, auth: false),
        throwsA(isA<ApiClientException>()),
      );
    });
  });
}
