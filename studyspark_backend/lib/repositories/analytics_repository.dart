import '../database/database.dart';

class AnalyticsRepository {
  final DatabaseService db;
  AnalyticsRepository(this.db);

  Future<List<Map<String, dynamic>>> listFocusSessions(String userId, {int limit = 50}) {
    return db.query(
      '''
      SELECT fs.*, s.name AS subject_name, s.color_hex AS subject_color, t.title AS task_title
      FROM focus_sessions fs
      LEFT JOIN subjects s ON s.id = fs.subject_id
      LEFT JOIN tasks t ON t.id = fs.task_id
      WHERE fs.user_id = @userId::uuid
      ORDER BY fs.started_at DESC
      LIMIT @limit
      ''',
      parameters: {'userId': userId, 'limit': limit},
    );
  }

  Future<Map<String, dynamic>> createFocusSession(
    String userId, {
    String? subjectId,
    String? taskId,
    required String mode,
    required int plannedMinutes,
    required int completedMinutes,
    required int breakMinutes,
    required String status,
    required String notes,
  }) async {
    final endedAt = (status == 'completed' || status == 'cancelled') ? DateTime.now().toUtc() : null;
    final row = await db.queryOne(
      '''
      INSERT INTO focus_sessions (
        user_id, subject_id, task_id, mode, planned_minutes, completed_minutes,
        break_minutes, status, notes, started_at, ended_at
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @taskId::uuid, @mode::text, @plannedMinutes::int,
        @completedMinutes::int, @breakMinutes::int, @status::text, @notes::text, NOW(), @endedAt::timestamptz
      )
      RETURNING *
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'taskId': taskId,
        'mode': mode,
        'plannedMinutes': plannedMinutes,
        'completedMinutes': completedMinutes,
        'breakMinutes': breakMinutes,
        'status': status,
        'notes': notes,
        'endedAt': endedAt,
      },
    );
    if (completedMinutes > 0) {
      await syncDailyProductivity(userId, addedStudyMinutes: completedMinutes, addedFocusSessions: 1);
    }
    return row!;
  }

  Future<Map<String, dynamic>?> updateFocusSession(
    String userId,
    String id, {
    required int completedMinutes,
    required String status,
    required String notes,
  }) async {
    final existing = await db.queryOne(
      'SELECT * FROM focus_sessions WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    if (existing == null) return null;
    final prevMinutes = (existing['completed_minutes'] as int?) ?? 0;
    final delta = (completedMinutes - prevMinutes).clamp(0, 10000);
    final DateTime? endedAt = (status == 'completed' || status == 'cancelled')
        ? (existing['ended_at'] != null
            ? DateTime.tryParse(existing['ended_at'].toString())?.toUtc() ?? DateTime.now().toUtc()
            : DateTime.now().toUtc())
        : null;

    final updated = await db.queryOne(
      '''
      UPDATE focus_sessions
      SET completed_minutes = @completedMinutes::int,
          status = @status::text,
          notes = @notes::text,
          ended_at = @endedAt::timestamptz
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING *
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'completedMinutes': completedMinutes,
        'status': status,
        'notes': notes,
        'endedAt': endedAt,
      },
    );
    if (delta > 0) {
      await syncDailyProductivity(userId, addedStudyMinutes: delta);
    }
    return updated;
  }

  Future<bool> deleteFocusSession(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM focus_sessions WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  Future<void> syncDailyProductivity(
    String userId, {
    int addedStudyMinutes = 0,
    int addedTasksCompleted = 0,
    int addedFocusSessions = 0,
  }) async {
    final prevDay = await db.queryOne(
      '''
      SELECT streak_days FROM productivity_records
      WHERE user_id = @userId::uuid AND record_date = CURRENT_DATE - INTERVAL '1 day'
      LIMIT 1
      ''',
      parameters: {'userId': userId},
    );
    final prevStreak = (prevDay?['streak_days'] as int?) ?? 0;
    await db.execute(
      '''
      INSERT INTO productivity_records (
        user_id, record_date, study_minutes, tasks_completed, focus_sessions_count, streak_days, productivity_score
      )
      VALUES (
        @userId::uuid, CURRENT_DATE, @studyMin::int, @tasksDone::int, @focusCount::int, @streak::int,
        LEAST(100, (@studyMin::int * 0.4 + @tasksDone::int * 12 + @focusCount::int * 8))
      )
      ON CONFLICT (user_id, record_date) DO UPDATE SET
        study_minutes = productivity_records.study_minutes + EXCLUDED.study_minutes,
        tasks_completed = productivity_records.tasks_completed + EXCLUDED.tasks_completed,
        focus_sessions_count = productivity_records.focus_sessions_count + EXCLUDED.focus_sessions_count,
        streak_days = GREATEST(productivity_records.streak_days, @streak),
        productivity_score = LEAST(100, (
          (productivity_records.study_minutes + EXCLUDED.study_minutes) * 0.4 +
          (productivity_records.tasks_completed + EXCLUDED.tasks_completed) * 12 +
          (productivity_records.focus_sessions_count + EXCLUDED.focus_sessions_count) * 8
        )),
        updated_at = NOW()
      ''',
      parameters: {
        'userId': userId,
        'studyMin': addedStudyMinutes,
        'tasksDone': addedTasksCompleted,
        'focusCount': addedFocusSessions,
        'streak': prevStreak + 1,
      },
    );
  }

  Future<Map<String, dynamic>> getFocusStats(String userId) async {
    final summary = await db.queryOne(
      '''
      SELECT
        COALESCE(SUM(completed_minutes), 0)::int AS total_minutes,
        COUNT(*)::int AS total_sessions,
        COALESCE(SUM(CASE WHEN started_at::date = CURRENT_DATE THEN completed_minutes ELSE 0 END), 0)::int AS today_minutes,
        COALESCE(SUM(CASE WHEN started_at >= NOW() - INTERVAL '7 days' THEN completed_minutes ELSE 0 END), 0)::int AS week_minutes
      FROM focus_sessions
      WHERE user_id = @userId::uuid
      ''',
      parameters: {'userId': userId},
    );

    final streakRow = await db.queryOne(
      '''
      SELECT COALESCE(MAX(streak_days), 0)::int AS current_streak
      FROM productivity_records
      WHERE user_id = @userId::uuid
        AND record_date >= CURRENT_DATE - INTERVAL '1 day'
      ''',
      parameters: {'userId': userId},
    );

    return {
      'total_minutes': summary?['total_minutes'] ?? 0,
      'total_hours': (((summary?['total_minutes'] as int?) ?? 0) / 60.0),
      'total_sessions': summary?['total_sessions'] ?? 0,
      'today_minutes': summary?['today_minutes'] ?? 0,
      'today_hours': (((summary?['today_minutes'] as int?) ?? 0) / 60.0),
      'week_minutes': summary?['week_minutes'] ?? 0,
      'week_hours': (((summary?['week_minutes'] as int?) ?? 0) / 60.0),
      'current_streak': streakRow?['current_streak'] ?? 0,
    };
  }

  Future<Map<String, dynamic>> getAnalytics(
    String userId, {
    int days = 7,
  }) async {
    final dailySeries = await db.query(
      '''
      SELECT TO_CHAR(d::date, 'YYYY-MM-DD') AS date,
             COALESCE(pr.study_minutes, 0)::int AS study_minutes,
             COALESCE(pr.tasks_completed, 0)::int AS tasks_completed,
             COALESCE(pr.focus_sessions_count, 0)::int AS focus_sessions_count,
             COALESCE(pr.productivity_score::float8, 0.0) AS productivity_score
      FROM generate_series(
        CURRENT_DATE - (@days - 1) * INTERVAL '1 day',
        CURRENT_DATE,
        INTERVAL '1 day'
      ) AS d
      LEFT JOIN productivity_records pr
        ON pr.user_id = @userId::uuid AND pr.record_date = d::date
      ORDER BY d ASC
      ''',
      parameters: {'userId': userId, 'days': days},
    );

    final subjectBreakdown = await db.query(
      '''
      SELECT s.id, s.name, s.color_hex,
             COALESCE(SUM(fs.completed_minutes), 0)::int AS focus_minutes,
             COUNT(DISTINCT t.id) FILTER (WHERE t.status = 'completed')::int AS completed_tasks,
             COUNT(DISTINCT t.id) FILTER (WHERE t.status != 'completed')::int AS pending_tasks
      FROM subjects s
      LEFT JOIN focus_sessions fs ON fs.subject_id = s.id AND fs.user_id = @userId::uuid
      LEFT JOIN tasks t ON t.subject_id = s.id AND t.user_id = @userId::uuid
      WHERE s.user_id = @userId::uuid
      GROUP BY s.id, s.name, s.color_hex
      ORDER BY focus_minutes DESC, s.name ASC
      ''',
      parameters: {'userId': userId},
    );

    final taskSummary = await db.queryOne(
      '''
      SELECT
        COUNT(*)::int AS total_tasks,
        COUNT(*) FILTER (WHERE status = 'completed')::int AS completed_tasks,
        COUNT(*) FILTER (WHERE status != 'completed')::int AS pending_tasks
      FROM tasks
      WHERE user_id = @userId::uuid
      ''',
      parameters: {'userId': userId},
    );

    final focusStats = await getFocusStats(userId);
    final totalTasks = (taskSummary?['total_tasks'] as int?) ?? 0;
    final completedTasks = (taskSummary?['completed_tasks'] as int?) ?? 0;
    final completionRate = totalTasks == 0 ? 0.0 : (completedTasks / totalTasks) * 100.0;

    final monthlyRow = await db.queryOne(
      '''
      SELECT COALESCE(SUM(completed_minutes), 0)::int AS month_minutes
      FROM focus_sessions
      WHERE user_id = @userId::uuid
        AND started_at >= NOW() - INTERVAL '30 days'
      ''',
      parameters: {'userId': userId},
    );

    return {
      'range_days': days,
      'daily_study_hours': (focusStats['today_minutes'] as int) / 60.0,
      'weekly_study_hours': (focusStats['week_minutes'] as int) / 60.0,
      'monthly_study_hours': ((monthlyRow?['month_minutes'] as int?) ?? 0) / 60.0,
      'total_tasks': totalTasks,
      'completed_tasks': completedTasks,
      'pending_tasks': taskSummary?['pending_tasks'] ?? 0,
      'task_completion_rate': double.parse(completionRate.toStringAsFixed(1)),
      'current_streak': focusStats['current_streak'],
      'total_focus_sessions': focusStats['total_sessions'],
      'daily_series': dailySeries,
      'subject_breakdown': subjectBreakdown,
    };
  }

  Future<Map<String, dynamic>> getDashboardSummary(String userId) async {
    final user = await db.queryOne(
      'SELECT id, full_name, email, university, major, daily_study_goal_hours::float8 AS daily_study_goal_hours FROM users WHERE id = @userId::uuid',
      parameters: {'userId': userId},
    );
    final todayPlans = await db.query(
      '''
      SELECT sp.id, sp.title, sp.topic, sp.priority, sp.start_time, sp.end_time,
             sp.allocated_minutes, sp.status, s.name AS subject_name, s.color_hex AS subject_color
      FROM study_plans sp
      LEFT JOIN subjects s ON s.id = sp.subject_id
      WHERE sp.user_id = @userId::uuid AND sp.planned_date = CURRENT_DATE
      ORDER BY sp.start_time ASC
      ''',
      parameters: {'userId': userId},
    );
    final pendingTasks = await db.query(
      '''
      SELECT t.id, t.title, t.priority, t.status, t.category, t.due_date, s.name AS subject_name
      FROM tasks t
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE t.user_id = @userId::uuid AND t.status != 'completed'
      ORDER BY CASE t.priority WHEN 'urgent' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END, t.due_date ASC NULLS LAST
      LIMIT 6
      ''',
      parameters: {'userId': userId},
    );
    final upcomingAssignments = await db.query(
      '''
      SELECT a.id, a.title, a.priority, a.status, a.due_date, s.name AS subject_name
      FROM assignments a
      LEFT JOIN subjects s ON s.id = a.subject_id
      WHERE a.user_id = @userId::uuid AND a.status IN ('pending', 'in_progress')
      ORDER BY a.due_date ASC
      LIMIT 5
      ''',
      parameters: {'userId': userId},
    );
    final upcomingExams = await db.query(
      '''
      SELECT e.id, e.title, e.exam_type, e.exam_date, e.location, s.name AS subject_name
      FROM examinations e
      LEFT JOIN subjects s ON s.id = e.subject_id
      WHERE e.user_id = @userId::uuid AND e.status = 'upcoming' AND e.exam_date >= NOW() - INTERVAL '1 day'
      ORDER BY e.exam_date ASC
      LIMIT 5
      ''',
      parameters: {'userId': userId},
    );
    final analytics = await getAnalytics(userId, days: 7);

    final recentActivity = await db.query(
      '''
      SELECT 'task' AS type, title, updated_at AS timestamp, status AS detail
      FROM tasks WHERE user_id = @userId::uuid
      UNION ALL
      SELECT 'focus' AS type, CONCAT(mode, ' session (', completed_minutes, ' min)') AS title, created_at AS timestamp, status AS detail
      FROM focus_sessions WHERE user_id = @userId::uuid
      UNION ALL
      SELECT 'assignment' AS type, title, updated_at AS timestamp, status AS detail
      FROM assignments WHERE user_id = @userId::uuid
      ORDER BY timestamp DESC
      LIMIT 8
      ''',
      parameters: {'userId': userId},
    );

    return {
      'user': user,
      'today_schedule': todayPlans,
      'pending_tasks': pendingTasks,
      'upcoming_assignments': upcomingAssignments,
      'upcoming_examinations': upcomingExams,
      'daily_study_hours': analytics['daily_study_hours'],
      'weekly_study_hours': analytics['weekly_study_hours'],
      'task_completion_rate': analytics['task_completion_rate'],
      'current_streak': analytics['current_streak'],
      'weekly_progress': analytics['daily_series'],
      'recent_activity': recentActivity,
    };
  }
}
