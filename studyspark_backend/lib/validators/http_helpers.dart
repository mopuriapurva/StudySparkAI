import 'dart:convert';
import 'package:shelf/shelf.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  ApiException(
    this.statusCode,
    this.code,
    this.message, {
    this.details,
  });
}

Future<Map<String, dynamic>> parseJsonBody(Request request) async {
  try {
    final raw = await request.readAsString();
    if (raw.trim().isEmpty) {
      return <String, dynamic>{};
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) {
      throw ApiException(400, 'INVALID_JSON', 'Request body must be a JSON object.');
    }
    return decoded;
  } on FormatException {
    throw ApiException(400, 'INVALID_JSON', 'Malformed JSON request body.');
  }
}

Response jsonSuccess(
  dynamic data, {
  int statusCode = 200,
  Map<String, dynamic>? meta,
}) {
  final payload = <String, dynamic>{
    'success': true,
    'data': data,
    if (meta != null) 'meta': meta,
  };
  return Response(
    statusCode,
    body: jsonEncode(payload),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

Response jsonError(
  int statusCode,
  String code,
  String message, {
  Map<String, dynamic>? details,
}) {
  final payload = <String, dynamic>{
    'success': false,
    'error': {
      'code': code,
      'message': message,
      if (details != null) 'details': details,
    },
  };
  return Response(
    statusCode,
    body: jsonEncode(payload),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

String getAuthUserId(Request request) {
  final userId = request.context['userId'] as String?;
  if (userId == null || userId.isEmpty) {
    throw ApiException(401, 'UNAUTHORIZED', 'Authentication required.');
  }
  return userId;
}

String getAuthUserEmail(Request request) {
  return (request.context['userEmail'] as String?) ?? '';
}
