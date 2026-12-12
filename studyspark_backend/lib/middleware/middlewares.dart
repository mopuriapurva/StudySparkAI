import 'dart:convert';
import 'package:shelf/shelf.dart';
import '../services/security_service.dart';
import '../validators/http_helpers.dart';

Middleware errorHandlingMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      try {
        return await innerHandler(request);
      } on ApiException catch (e) {
        return jsonError(e.statusCode, e.code, e.message, details: e.details);
      } catch (e, stack) {
        print('[ERROR] ${request.method} ${request.requestedUri.path}: $e\n$stack');
        return jsonError(
          500,
          'INTERNAL_SERVER_ERROR',
          'An unexpected internal server error occurred.',
        );
      }
    };
  };
}

Middleware loggingMiddleware() {
  return (Handler innerHandler) {
    return (Request request) async {
      final sw = Stopwatch()..start();
      final response = await innerHandler(request);
      sw.stop();
      print(
        '[${DateTime.now().toUtc().toIso8601String()}] '
        '${request.method} /${request.url.path} -> ${response.statusCode} (${sw.elapsedMilliseconds}ms)',
      );
      return response;
    };
  };
}

Middleware corsMiddleware(String allowedOrigin) {
  return (Handler innerHandler) {
    return (Request request) async {
      final headers = {
        'Access-Control-Allow-Origin': allowedOrigin,
        'Access-Control-Allow-Methods': 'GET, POST, PUT, PATCH, DELETE, OPTIONS',
        'Access-Control-Allow-Headers':
            'Origin, Content-Type, Accept, Authorization, X-Requested-With, Access-Control-Request-Private-Network',
        'Access-Control-Allow-Private-Network': 'true',
        'Access-Control-Max-Age': '86400',
      };
      if (request.method == 'OPTIONS') {
        return Response(204, headers: headers);
      }
      final response = await innerHandler(request);
      return response.change(headers: headers);
    };
  };
}

Middleware authMiddleware(SecurityService security) {
  return (Handler innerHandler) {
    return (Request request) async {
      final authHeader = request.headers['authorization'] ?? request.headers['Authorization'];
      if (authHeader == null || !authHeader.startsWith('Bearer ')) {
        return jsonError(401, 'UNAUTHORIZED', 'Missing or invalid Authorization header.');
      }
      final token = authHeader.substring(7).trim();
      if (token.isEmpty) {
        return jsonError(401, 'UNAUTHORIZED', 'Empty bearer token.');
      }
      final payload = security.verifyAccessToken(token);
      if (payload == null) {
        return jsonError(401, 'TOKEN_EXPIRED_OR_INVALID', 'Access token is invalid or expired.');
      }
      final userId = payload['sub']?.toString() ?? '';
      final email = payload['email']?.toString() ?? '';
      if (userId.isEmpty) {
        return jsonError(401, 'UNAUTHORIZED', 'Token missing user subject.');
      }
      final updated = request.change(context: {
        ...request.context,
        'userId': userId,
        'userEmail': email,
      });
      return innerHandler(updated);
    };
  };
}

Response notFoundJsonResponse(Request request) {
  return Response(
    404,
    body: jsonEncode({
      'success': false,
      'error': {
        'code': 'NOT_FOUND',
        'message': 'Route ${request.method} /${request.url.path} not found.',
      },
    }),
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}
