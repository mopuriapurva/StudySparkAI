import 'package:shelf/shelf.dart';
import 'package:uuid/uuid.dart';
import '../repositories/user_repository.dart';
import '../services/security_service.dart';
import '../validators/http_helpers.dart';
import '../validators/request_validators.dart';

class AuthController {
  final UserRepository users;
  final SecurityService security;
  final Uuid _uuid = const Uuid();

  AuthController(this.users, this.security);

  Future<Response> register(Request request) async {
    final body = await parseJsonBody(request);
    final fullName = RequestValidators.requireNonEmptyString(body, 'full_name', maxLength: 120);
    final email = RequestValidators.requireEmail(body);
    final password = RequestValidators.requirePassword(body);
    final university = RequestValidators.optionalString(body, 'university', maxLength: 160);
    final major = RequestValidators.optionalString(body, 'major', maxLength: 120);
    final academicYear =
        RequestValidators.optionalString(body, 'academic_year', fallback: 'Undergraduate', maxLength: 60);

    final existing = await users.findByEmail(email);
    if (existing != null) {
      throw ApiException(409, 'EMAIL_EXISTS', 'An account with this email already exists.');
    }

    final hash = security.hashPassword(password);
    final user = await users.createUser(
      fullName: fullName,
      email: email,
      passwordHash: hash,
      university: university,
      major: major,
      academicYear: academicYear,
    );

    final tokens = await _issueTokens(user['id'] as String, user['email'] as String);
    return jsonSuccess(
      {'user': user, ...tokens},
      statusCode: 201,
    );
  }

  Future<Response> login(Request request) async {
    final body = await parseJsonBody(request);
    final email = RequestValidators.requireEmail(body);
    final password = RequestValidators.requirePassword(body, minLength: 1);

    final userRow = await users.findByEmail(email);
    if (userRow == null || !security.verifyPassword(password, userRow['password_hash'] as String)) {
      throw ApiException(401, 'INVALID_CREDENTIALS', 'Invalid email or password.');
    }
    if (userRow['is_active'] == false) {
      throw ApiException(403, 'ACCOUNT_DISABLED', 'This account has been disabled.');
    }

    final publicUser = await users.findPublicById(userRow['id'] as String);
    final tokens = await _issueTokens(userRow['id'] as String, userRow['email'] as String);
    return jsonSuccess({'user': publicUser, ...tokens});
  }

  Future<Response> refresh(Request request) async {
    final body = await parseJsonBody(request);
    final refreshToken = RequestValidators.requireNonEmptyString(body, 'refresh_token', maxLength: 2000);

    final payload = security.verifyRefreshToken(refreshToken);
    if (payload == null) {
      throw ApiException(401, 'INVALID_REFRESH_TOKEN', 'Refresh token is invalid or expired.');
    }

    final tokenHash = security.hashToken(refreshToken);
    final stored = await users.findValidRefreshToken(tokenHash);
    if (stored == null) {
      throw ApiException(401, 'REFRESH_TOKEN_REVOKED', 'Refresh token has been revoked or expired.');
    }

    await users.revokeRefreshToken(tokenHash);
    final userId = stored['user_id'] as String;
    final email = stored['email'] as String;
    final tokens = await _issueTokens(userId, email);
    final user = await users.findPublicById(userId);
    return jsonSuccess({'user': user, ...tokens});
  }

  Future<Response> logout(Request request) async {
    final body = await parseJsonBody(request);
    final refreshToken = body['refresh_token']?.toString().trim() ?? '';
    if (refreshToken.isNotEmpty) {
      await users.revokeRefreshToken(security.hashToken(refreshToken));
    } else {
      final userId = request.context['userId'] as String?;
      if (userId != null) {
        await users.revokeAllUserRefreshTokens(userId);
      }
    }
    return jsonSuccess({'logged_out': true});
  }

  Future<Response> forgotPassword(Request request) async {
    final body = await parseJsonBody(request);
    final email = RequestValidators.requireEmail(body);
    final user = await users.findByEmail(email);

    if (user == null) {
      // Do not leak account existence while supporting safe dev workflow
      return jsonSuccess({
        'message': 'If an account exists for $email, password reset instructions have been generated.',
      });
    }

    final code = security.generateResetCode();
    await users.createPasswordResetToken(
      userId: user['id'] as String,
      resetCode: code,
      expiresAt: DateTime.now().toUtc().add(const Duration(minutes: 30)),
    );

    return jsonSuccess({
      'message': 'Password reset code generated. Valid for 30 minutes.',
      // Returned in development mode so end-to-end forgot/reset flows can be tested without SMTP
      if (security.config.environment == 'development') 'reset_code': code,
    });
  }

  Future<Response> resetPassword(Request request) async {
    final body = await parseJsonBody(request);
    final email = RequestValidators.requireEmail(body);
    final resetCode = RequestValidators.requireNonEmptyString(body, 'reset_code', maxLength: 64);
    final newPassword = RequestValidators.requirePassword(body, field: 'new_password');

    final tokenRow = await users.findValidResetToken(email: email, resetCode: resetCode);
    if (tokenRow == null) {
      throw ApiException(400, 'INVALID_RESET_CODE', 'Reset code is invalid or expired.');
    }

    final userId = tokenRow['user_id'] as String;
    await users.updatePassword(userId, security.hashPassword(newPassword));
    await users.markResetTokenUsed(tokenRow['id'] as String);
    await users.revokeAllUserRefreshTokens(userId);

    return jsonSuccess({'message': 'Password has been reset successfully.'});
  }

  Future<Response> changePassword(Request request) async {
    final userId = getAuthUserId(request);
    final email = getAuthUserEmail(request);
    final body = await parseJsonBody(request);
    final currentPassword = RequestValidators.requirePassword(body, field: 'current_password', minLength: 1);
    final newPassword = RequestValidators.requirePassword(body, field: 'new_password');

    final userRow = await users.findByEmail(email);
    if (userRow == null || !security.verifyPassword(currentPassword, userRow['password_hash'] as String)) {
      throw ApiException(401, 'INVALID_PASSWORD', 'Current password is incorrect.');
    }

    await users.updatePassword(userId, security.hashPassword(newPassword));
    return jsonSuccess({'message': 'Password updated successfully.'});
  }

  Future<Response> me(Request request) async {
    final userId = getAuthUserId(request);
    final user = await users.findPublicById(userId);
    if (user == null) {
      throw ApiException(404, 'USER_NOT_FOUND', 'User profile not found.');
    }
    return jsonSuccess(user);
  }

  Future<Map<String, dynamic>> _issueTokens(String userId, String email) async {
    final tokenId = _uuid.v4();
    final accessToken = security.generateAccessToken(userId: userId, email: email);
    final refreshToken = security.generateRefreshToken(userId: userId, email: email, tokenId: tokenId);
    await users.storeRefreshToken(
      tokenId: tokenId,
      userId: userId,
      tokenHash: security.hashToken(refreshToken),
      expiresAt: DateTime.now().toUtc().add(Duration(days: security.config.jwtRefreshExpiryDays)),
    );
    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
      'token_type': 'Bearer',
      'expires_in_minutes': security.config.jwtAccessExpiryMinutes,
    };
  }
}
