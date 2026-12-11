import '../database/database.dart';

class UserRepository {
  final DatabaseService db;
  UserRepository(this.db);

  Future<Map<String, dynamic>?> findByEmail(String email) {
    return db.queryOne(
      'SELECT * FROM users WHERE LOWER(email) = LOWER(@email) LIMIT 1',
      parameters: {'email': email},
    );
  }

  Future<Map<String, dynamic>?> findPublicById(String userId) {
    return db.queryOne(
      '''
      SELECT id, full_name, email, university, major, academic_year,
             daily_study_goal_hours::float8 AS daily_study_goal_hours,
             bio, avatar_url, is_active, created_at, updated_at
      FROM users
      WHERE id = @id::uuid
      LIMIT 1
      ''',
      parameters: {'id': userId},
    );
  }

  Future<Map<String, dynamic>> createUser({
    required String fullName,
    required String email,
    required String passwordHash,
    String university = '',
    String major = '',
    String academicYear = 'Undergraduate',
  }) async {
    final user = await db.queryOne(
      '''
      INSERT INTO users (full_name, email, password_hash, university, major, academic_year)
      VALUES (@fullName, @email, @passwordHash, @university, @major, @academicYear)
      RETURNING id, full_name, email, university, major, academic_year,
                daily_study_goal_hours::float8 AS daily_study_goal_hours,
                bio, avatar_url, is_active, created_at, updated_at
      ''',
      parameters: {
        'fullName': fullName,
        'email': email,
        'passwordHash': passwordHash,
        'university': university,
        'major': major,
        'academicYear': academicYear,
      },
    );
    await db.execute(
      '''
      INSERT INTO user_settings (user_id)
      VALUES (@userId::uuid)
      ON CONFLICT (user_id) DO NOTHING
      ''',
      parameters: {'userId': user!['id']},
    );
    return user;
  }

  Future<Map<String, dynamic>?> updateProfile(
    String userId, {
    required String fullName,
    required String university,
    required String major,
    required String academicYear,
    required double dailyStudyGoalHours,
    required String bio,
  }) {
    return db.queryOne(
      '''
      UPDATE users
      SET full_name = @fullName,
          university = @university,
          major = @major,
          academic_year = @academicYear,
          daily_study_goal_hours = @dailyGoal,
          bio = @bio,
          updated_at = NOW()
      WHERE id = @id::uuid
      RETURNING id, full_name, email, university, major, academic_year,
                daily_study_goal_hours::float8 AS daily_study_goal_hours,
                bio, avatar_url, is_active, created_at, updated_at
      ''',
      parameters: {
        'id': userId,
        'fullName': fullName,
        'university': university,
        'major': major,
        'academicYear': academicYear,
        'dailyGoal': dailyStudyGoalHours,
        'bio': bio,
      },
    );
  }

  Future<void> updatePassword(String userId, String passwordHash) async {
    await db.execute(
      '''
      UPDATE users
      SET password_hash = @passwordHash, updated_at = NOW()
      WHERE id = @id::uuid
      ''',
      parameters: {'id': userId, 'passwordHash': passwordHash},
    );
  }

  Future<void> storeRefreshToken({
    required String tokenId,
    required String userId,
    required String tokenHash,
    required DateTime expiresAt,
  }) async {
    await db.execute(
      '''
      INSERT INTO refresh_tokens (id, user_id, token_hash, expires_at)
      VALUES (@id::uuid, @userId::uuid, @tokenHash, @expiresAt)
      ''',
      parameters: {
        'id': tokenId,
        'userId': userId,
        'tokenHash': tokenHash,
        'expiresAt': expiresAt.toUtc(),
      },
    );
  }

  Future<Map<String, dynamic>?> findValidRefreshToken(String tokenHash) {
    return db.queryOne(
      '''
      SELECT rt.*, u.email
      FROM refresh_tokens rt
      JOIN users u ON u.id = rt.user_id
      WHERE rt.token_hash = @tokenHash
        AND rt.revoked_at IS NULL
        AND rt.expires_at > NOW()
      LIMIT 1
      ''',
      parameters: {'tokenHash': tokenHash},
    );
  }

  Future<void> revokeRefreshToken(String tokenHash) async {
    await db.execute(
      'UPDATE refresh_tokens SET revoked_at = NOW() WHERE token_hash = @tokenHash',
      parameters: {'tokenHash': tokenHash},
    );
  }

  Future<void> revokeAllUserRefreshTokens(String userId) async {
    await db.execute(
      'UPDATE refresh_tokens SET revoked_at = NOW() WHERE user_id = @userId::uuid AND revoked_at IS NULL',
      parameters: {'userId': userId},
    );
  }

  Future<void> createPasswordResetToken({
    required String userId,
    required String resetCode,
    required DateTime expiresAt,
  }) async {
    await db.execute(
      '''
      INSERT INTO password_reset_tokens (user_id, reset_code, expires_at)
      VALUES (@userId::uuid, @resetCode, @expiresAt)
      ''',
      parameters: {
        'userId': userId,
        'resetCode': resetCode,
        'expiresAt': expiresAt.toUtc(),
      },
    );
  }

  Future<Map<String, dynamic>?> findValidResetToken({
    required String email,
    required String resetCode,
  }) {
    return db.queryOne(
      '''
      SELECT prt.*, u.email
      FROM password_reset_tokens prt
      JOIN users u ON u.id = prt.user_id
      WHERE LOWER(u.email) = LOWER(@email)
        AND prt.reset_code = @resetCode
        AND prt.used_at IS NULL
        AND prt.expires_at > NOW()
      ORDER BY prt.created_at DESC
      LIMIT 1
      ''',
      parameters: {'email': email, 'resetCode': resetCode},
    );
  }

  Future<void> markResetTokenUsed(String id) async {
    await db.execute(
      'UPDATE password_reset_tokens SET used_at = NOW() WHERE id = @id::uuid',
      parameters: {'id': id},
    );
  }

  Future<Map<String, dynamic>> getSettings(String userId) async {
    final existing = await db.queryOne(
      'SELECT * FROM user_settings WHERE user_id = @userId::uuid LIMIT 1',
      parameters: {'userId': userId},
    );
    if (existing != null) return existing;
    final created = await db.queryOne(
      'INSERT INTO user_settings (user_id) VALUES (@userId::uuid) RETURNING *',
      parameters: {'userId': userId},
    );
    return created!;
  }

  Future<Map<String, dynamic>> updateSettings(
    String userId, {
    required String themeMode,
    required int pomodoroWorkMinutes,
    required int pomodoroBreakMinutes,
    required int longBreakMinutes,
    required bool emailNotifications,
    required bool pushNotifications,
    required bool examReminders,
    required bool assignmentReminders,
    required String dailyDigestTime,
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO user_settings (
        user_id, theme_mode, pomodoro_work_minutes, pomodoro_break_minutes,
        long_break_minutes, email_notifications, push_notifications,
        exam_reminders, assignment_reminders, daily_digest_time
      )
      VALUES (
        @userId::uuid, @themeMode, @workMin, @breakMin, @longBreakMin,
        @emailNotif, @pushNotif, @examRem, @assignRem, @digestTime
      )
      ON CONFLICT (user_id) DO UPDATE SET
        theme_mode = EXCLUDED.theme_mode,
        pomodoro_work_minutes = EXCLUDED.pomodoro_work_minutes,
        pomodoro_break_minutes = EXCLUDED.pomodoro_break_minutes,
        long_break_minutes = EXCLUDED.long_break_minutes,
        email_notifications = EXCLUDED.email_notifications,
        push_notifications = EXCLUDED.push_notifications,
        exam_reminders = EXCLUDED.exam_reminders,
        assignment_reminders = EXCLUDED.assignment_reminders,
        daily_digest_time = EXCLUDED.daily_digest_time,
        updated_at = NOW()
      RETURNING *
      ''',
      parameters: {
        'userId': userId,
        'themeMode': themeMode,
        'workMin': pomodoroWorkMinutes,
        'breakMin': pomodoroBreakMinutes,
        'longBreakMin': longBreakMinutes,
        'emailNotif': emailNotifications,
        'pushNotif': pushNotifications,
        'examRem': examReminders,
        'assignRem': assignmentReminders,
        'digestTime': dailyDigestTime,
      },
    );
    return row!;
  }
}
