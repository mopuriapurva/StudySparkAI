import 'http_helpers.dart';

class RequestValidators {
  static final RegExp _emailRegex =
      RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
  static final RegExp _uuidRegex = RegExp(
      r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$');

  static String requireNonEmptyString(
    Map<String, dynamic> body,
    String field, {
    int maxLength = 255,
  }) {
    final value = body[field];
    if (value == null || value.toString().trim().isEmpty) {
      throw ApiException(422, 'VALIDATION_ERROR', '$field is required.');
    }
    final trimmed = value.toString().trim();
    if (trimmed.length > maxLength) {
      throw ApiException(
          422, 'VALIDATION_ERROR', '$field must be at most $maxLength characters.');
    }
    return trimmed;
  }

  static String optionalString(
    Map<String, dynamic> body,
    String field, {
    String fallback = '',
    int maxLength = 2000,
  }) {
    final value = body[field];
    if (value == null) return fallback;
    final trimmed = value.toString().trim();
    if (trimmed.length > maxLength) {
      throw ApiException(
          422, 'VALIDATION_ERROR', '$field must be at most $maxLength characters.');
    }
    return trimmed;
  }

  static String requireEmail(Map<String, dynamic> body, {String field = 'email'}) {
    final email = requireNonEmptyString(body, field, maxLength: 255).toLowerCase();
    if (!_emailRegex.hasMatch(email)) {
      throw ApiException(422, 'VALIDATION_ERROR', 'Please enter a valid email address.');
    }
    return email;
  }

  static String requirePassword(Map<String, dynamic> body,
      {String field = 'password', int minLength = 8}) {
    final value = body[field]?.toString() ?? '';
    if (value.length < minLength) {
      throw ApiException(
        422,
        'VALIDATION_ERROR',
        '$field must be at least $minLength characters long.',
      );
    }
    return value;
  }

  static String requireEnum(
    Map<String, dynamic> body,
    String field,
    List<String> allowed, {
    String? fallback,
  }) {
    final raw = body[field];
    if (raw == null || raw.toString().trim().isEmpty) {
      if (fallback != null) return fallback;
      throw ApiException(422, 'VALIDATION_ERROR', '$field is required.');
    }
    final val = raw.toString().trim().toLowerCase();
    if (!allowed.contains(val)) {
      throw ApiException(
        422,
        'VALIDATION_ERROR',
        '$field must be one of: ${allowed.join(', ')}.',
      );
    }
    return val;
  }

  static void requireUuid(String value, {String field = 'id'}) {
    if (!_uuidRegex.hasMatch(value)) {
      throw ApiException(400, 'INVALID_ID', 'Invalid $field format.');
    }
  }

  static String? optionalUuid(Map<String, dynamic> body, String field) {
    final raw = body[field];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final val = raw.toString().trim();
    if (!_uuidRegex.hasMatch(val)) {
      throw ApiException(422, 'VALIDATION_ERROR', 'Invalid $field UUID format.');
    }
    return val;
  }

  static int optionalInt(
    Map<String, dynamic> body,
    String field, {
    required int fallback,
    int min = 0,
    int max = 100000,
  }) {
    final raw = body[field];
    if (raw == null) return fallback;
    final parsed = raw is int ? raw : int.tryParse(raw.toString());
    if (parsed == null || parsed < min || parsed > max) {
      throw ApiException(
          422, 'VALIDATION_ERROR', '$field must be an integer between $min and $max.');
    }
    return parsed;
  }

  static double optionalDouble(
    Map<String, dynamic> body,
    String field, {
    required double fallback,
    double min = 0,
    double max = 1000,
  }) {
    final raw = body[field];
    if (raw == null) return fallback;
    final parsed = raw is num ? raw.toDouble() : double.tryParse(raw.toString());
    if (parsed == null || parsed < min || parsed > max) {
      throw ApiException(
          422, 'VALIDATION_ERROR', '$field must be a number between $min and $max.');
    }
    return parsed;
  }

  static DateTime requireDateTime(Map<String, dynamic> body, String field) {
    final raw = requireNonEmptyString(body, field, maxLength: 64);
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) {
      throw ApiException(422, 'VALIDATION_ERROR', '$field must be a valid ISO-8601 date.');
    }
    return parsed.toUtc();
  }

  static DateTime? optionalDateTime(Map<String, dynamic> body, String field) {
    final raw = body[field];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    final parsed = DateTime.tryParse(raw.toString().trim());
    if (parsed == null) {
      throw ApiException(422, 'VALIDATION_ERROR', '$field must be a valid ISO-8601 date.');
    }
    return parsed.toUtc();
  }

  static ({int page, int limit, int offset}) parsePagination(Map<String, String> query) {
    final page = (int.tryParse(query['page'] ?? '1') ?? 1).clamp(1, 10000);
    final limit = (int.tryParse(query['limit'] ?? '25') ?? 25).clamp(1, 100);
    return (page: page, limit: limit, offset: (page - 1) * limit);
  }
}
