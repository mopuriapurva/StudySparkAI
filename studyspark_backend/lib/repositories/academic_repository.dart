import '../database/database.dart';

class AcademicRepository {
  final DatabaseService db;
  AcademicRepository(this.db);

  // ==================== SUBJECTS ====================
  Future<List<Map<String, dynamic>>> listSubjects(String userId, {String search = ''}) {
    return db.query(
      '''
      SELECT id, user_id, name, code, instructor, color_hex, credits,
             target_hours_per_week::float8 AS target_hours_per_week,
             created_at, updated_at
      FROM subjects
      WHERE user_id = @userId::uuid
        AND (@search = '' OR LOWER(name) LIKE LOWER(@likeSearch) OR LOWER(code) LIKE LOWER(@likeSearch))
      ORDER BY name ASC
      ''',
      parameters: {
        'userId': userId,
        'search': search,
        'likeSearch': '%$search%',
      },
    );
  }

  Future<Map<String, dynamic>?> getSubject(String userId, String id) {
    return db.queryOne(
      '''
      SELECT id, user_id, name, code, instructor, color_hex, credits,
             target_hours_per_week::float8 AS target_hours_per_week,
             created_at, updated_at
      FROM subjects
      WHERE id = @id::uuid AND user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createSubject(
    String userId, {
    required String name,
    required String code,
    required String instructor,
    required String colorHex,
    required int credits,
    required double targetHoursPerWeek,
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO subjects (user_id, name, code, instructor, color_hex, credits, target_hours_per_week)
      VALUES (@userId::uuid, @name, @code, @instructor, @colorHex, @credits, @targetHours)
      RETURNING id, user_id, name, code, instructor, color_hex, credits,
                target_hours_per_week::float8 AS target_hours_per_week,
                created_at, updated_at
      ''',
      parameters: {
        'userId': userId,
        'name': name,
        'code': code,
        'instructor': instructor,
        'colorHex': colorHex,
        'credits': credits,
        'targetHours': targetHoursPerWeek,
      },
    );
    return row!;
  }

  Future<Map<String, dynamic>?> updateSubject(
    String userId,
    String id, {
    required String name,
    required String code,
    required String instructor,
    required String colorHex,
    required int credits,
    required double targetHoursPerWeek,
  }) {
    return db.queryOne(
      '''
      UPDATE subjects
      SET name = @name,
          code = @code,
          instructor = @instructor,
          color_hex = @colorHex,
          credits = @credits,
          target_hours_per_week = @targetHours,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id, user_id, name, code, instructor, color_hex, credits,
                target_hours_per_week::float8 AS target_hours_per_week,
                created_at, updated_at
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'name': name,
        'code': code,
        'instructor': instructor,
        'colorHex': colorHex,
        'credits': credits,
        'targetHours': targetHoursPerWeek,
      },
    );
  }

  Future<bool> deleteSubject(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM subjects WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== STUDY PLANS ====================
  Future<List<Map<String, dynamic>>> listStudyPlans(
    String userId, {
    String? date,
    String? status,
  }) {
    return db.query(
      '''
      SELECT sp.id, sp.user_id, sp.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             sp.title, sp.topic, sp.priority, TO_CHAR(sp.planned_date, 'YYYY-MM-DD') AS planned_date,
             sp.start_time, sp.end_time, sp.allocated_minutes,
             sp.available_hours::float8 AS available_hours,
             CASE WHEN sp.deadline IS NOT NULL THEN TO_CHAR(sp.deadline, 'YYYY-MM-DD') ELSE NULL END AS deadline,
             sp.status, sp.notes, sp.created_at, sp.updated_at
      FROM study_plans sp
      LEFT JOIN subjects s ON s.id = sp.subject_id
      WHERE sp.user_id = @userId::uuid
        AND (@dateFilter = '' OR sp.planned_date = @dateFilter::date)
        AND (@statusFilter = '' OR sp.status = @statusFilter)
      ORDER BY sp.planned_date ASC, sp.start_time ASC
      ''',
      parameters: {
        'userId': userId,
        'dateFilter': date ?? '',
        'statusFilter': status ?? '',
      },
    );
  }

  Future<Map<String, dynamic>?> getStudyPlan(String userId, String id) {
    return db.queryOne(
      '''
      SELECT sp.id, sp.user_id, sp.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             sp.title, sp.topic, sp.priority, TO_CHAR(sp.planned_date, 'YYYY-MM-DD') AS planned_date,
             sp.start_time, sp.end_time, sp.allocated_minutes,
             sp.available_hours::float8 AS available_hours,
             CASE WHEN sp.deadline IS NOT NULL THEN TO_CHAR(sp.deadline, 'YYYY-MM-DD') ELSE NULL END AS deadline,
             sp.status, sp.notes, sp.created_at, sp.updated_at
      FROM study_plans sp
      LEFT JOIN subjects s ON s.id = sp.subject_id
      WHERE sp.id = @id::uuid AND sp.user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createStudyPlan(
    String userId, {
    String? subjectId,
    required String title,
    required String topic,
    required String priority,
    required String plannedDate,
    required String startTime,
    required String endTime,
    required int allocatedMinutes,
    required double availableHours,
    String? deadline,
    required String status,
    required String notes,
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO study_plans (
        user_id, subject_id, title, topic, priority, planned_date,
        start_time, end_time, allocated_minutes, available_hours,
        deadline, status, notes
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @title, @topic, @priority, @plannedDate::date,
        @startTime, @endTime, @allocatedMinutes, @availableHours,
        @deadline::date, @status, @notes
      )
      RETURNING id
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'topic': topic,
        'priority': priority,
        'plannedDate': plannedDate,
        'startTime': startTime,
        'endTime': endTime,
        'allocatedMinutes': allocatedMinutes,
        'availableHours': availableHours,
        'deadline': deadline,
        'status': status,
        'notes': notes,
      },
    );
    return (await getStudyPlan(userId, row!['id'] as String))!;
  }

  Future<Map<String, dynamic>?> updateStudyPlan(
    String userId,
    String id, {
    String? subjectId,
    required String title,
    required String topic,
    required String priority,
    required String plannedDate,
    required String startTime,
    required String endTime,
    required int allocatedMinutes,
    required double availableHours,
    String? deadline,
    required String status,
    required String notes,
  }) async {
    final updated = await db.queryOne(
      '''
      UPDATE study_plans
      SET subject_id = @subjectId::uuid,
          title = @title,
          topic = @topic,
          priority = @priority,
          planned_date = @plannedDate::date,
          start_time = @startTime,
          end_time = @endTime,
          allocated_minutes = @allocatedMinutes,
          available_hours = @availableHours,
          deadline = @deadline::date,
          status = @status,
          notes = @notes,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'topic': topic,
        'priority': priority,
        'plannedDate': plannedDate,
        'startTime': startTime,
        'endTime': endTime,
        'allocatedMinutes': allocatedMinutes,
        'availableHours': availableHours,
        'deadline': deadline,
        'status': status,
        'notes': notes,
      },
    );
    if (updated == null) return null;
    return getStudyPlan(userId, id);
  }

  Future<bool> deleteStudyPlan(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM study_plans WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== TASKS ====================
  Future<({List<Map<String, dynamic>> items, int total})> listTasks(
    String userId, {
    String search = '',
    String status = '',
    String priority = '',
    String category = '',
    int limit = 25,
    int offset = 0,
  }) async {
    final countRow = await db.queryOne(
      '''
      SELECT COUNT(*)::int AS total
      FROM tasks
      WHERE user_id = @userId::uuid
        AND (@search = '' OR LOWER(title) LIKE LOWER(@likeSearch) OR LOWER(description) LIKE LOWER(@likeSearch))
        AND (@status = '' OR status = @status)
        AND (@priority = '' OR priority = @priority)
        AND (@category = '' OR LOWER(category) = LOWER(@category))
      ''',
      parameters: {
        'userId': userId,
        'search': search,
        'likeSearch': '%$search%',
        'status': status,
        'priority': priority,
        'category': category,
      },
    );
    final rows = await db.query(
      '''
      SELECT t.*, s.name AS subject_name, s.color_hex AS subject_color
      FROM tasks t
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE t.user_id = @userId::uuid
        AND (@search = '' OR LOWER(t.title) LIKE LOWER(@likeSearch) OR LOWER(t.description) LIKE LOWER(@likeSearch))
        AND (@status = '' OR t.status = @status)
        AND (@priority = '' OR t.priority = @priority)
        AND (@category = '' OR LOWER(t.category) = LOWER(@category))
      ORDER BY
        CASE t.status WHEN 'completed' THEN 1 ELSE 0 END ASC,
        CASE t.priority WHEN 'urgent' THEN 0 WHEN 'high' THEN 1 WHEN 'medium' THEN 2 ELSE 3 END ASC,
        t.due_date ASC NULLS LAST,
        t.created_at DESC
      LIMIT @limit OFFSET @offset
      ''',
      parameters: {
        'userId': userId,
        'search': search,
        'likeSearch': '%$search%',
        'status': status,
        'priority': priority,
        'category': category,
        'limit': limit,
        'offset': offset,
      },
    );
    return (items: rows, total: (countRow?['total'] as int?) ?? 0);
  }

  Future<Map<String, dynamic>?> getTask(String userId, String id) {
    return db.queryOne(
      '''
      SELECT t.*, s.name AS subject_name, s.color_hex AS subject_color
      FROM tasks t
      LEFT JOIN subjects s ON s.id = t.subject_id
      WHERE t.id = @id::uuid AND t.user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createTask(
    String userId, {
    String? subjectId,
    required String title,
    required String description,
    required String category,
    required String priority,
    required String status,
    DateTime? dueDate,
    required int estimatedMinutes,
  }) async {
    final completedAt = status == 'completed' ? DateTime.now().toUtc() : null;
    final row = await db.queryOne(
      '''
      INSERT INTO tasks (
        user_id, subject_id, title, description, category, priority,
        status, due_date, estimated_minutes, completed_at
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @title::text, @description::text, @category::text, @priority::text,
        @status::text, @dueDate::timestamptz, @estimatedMinutes::int, @completedAt::timestamptz
      )
      RETURNING id
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'category': category,
        'priority': priority,
        'status': status,
        'dueDate': dueDate,
        'estimatedMinutes': estimatedMinutes,
        'completedAt': completedAt,
      },
    );
    return (await getTask(userId, row!['id'] as String))!;
  }

  Future<Map<String, dynamic>?> updateTask(
    String userId,
    String id, {
    String? subjectId,
    required String title,
    required String description,
    required String category,
    required String priority,
    required String status,
    DateTime? dueDate,
    required int estimatedMinutes,
  }) async {
    final existing = await getTask(userId, id);
    if (existing == null) return null;
    final DateTime? completedAt = status == 'completed'
        ? (existing['completed_at'] != null
            ? DateTime.tryParse(existing['completed_at'].toString())?.toUtc() ?? DateTime.now().toUtc()
            : DateTime.now().toUtc())
        : null;
    await db.execute(
      '''
      UPDATE tasks
      SET subject_id = @subjectId::uuid,
          title = @title::text,
          description = @description::text,
          category = @category::text,
          priority = @priority::text,
          status = @status::text,
          due_date = @dueDate::timestamptz,
          estimated_minutes = @estimatedMinutes::int,
          completed_at = @completedAt::timestamptz,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'category': category,
        'priority': priority,
        'status': status,
        'dueDate': dueDate,
        'estimatedMinutes': estimatedMinutes,
        'completedAt': completedAt,
      },
    );
    return getTask(userId, id);
  }

  Future<Map<String, dynamic>?> toggleTaskComplete(String userId, String id, bool completed) async {
    final status = completed ? 'completed' : 'pending';
    final completedAt = completed ? DateTime.now().toUtc() : null;
    final row = await db.queryOne(
      '''
      UPDATE tasks
      SET status = @status::text,
          completed_at = @completedAt::timestamptz,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'status': status,
        'completedAt': completedAt,
      },
    );
    if (row == null) return null;
    return getTask(userId, id);
  }

  Future<bool> deleteTask(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM tasks WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== ASSIGNMENTS ====================
  Future<List<Map<String, dynamic>>> listAssignments(
    String userId, {
    String status = '',
    String search = '',
  }) {
    return db.query(
      '''
      SELECT a.id, a.user_id, a.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             a.title, a.description, a.priority, a.status, a.due_date, a.submission_link,
             a.grade_weight::float8 AS grade_weight, a.submitted_at, a.created_at, a.updated_at
      FROM assignments a
      LEFT JOIN subjects s ON s.id = a.subject_id
      WHERE a.user_id = @userId::uuid
        AND (@status = '' OR a.status = @status)
        AND (@search = '' OR LOWER(a.title) LIKE LOWER(@likeSearch))
      ORDER BY a.due_date ASC
      ''',
      parameters: {
        'userId': userId,
        'status': status,
        'search': search,
        'likeSearch': '%$search%',
      },
    );
  }

  Future<Map<String, dynamic>?> getAssignment(String userId, String id) {
    return db.queryOne(
      '''
      SELECT a.id, a.user_id, a.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             a.title, a.description, a.priority, a.status, a.due_date, a.submission_link,
             a.grade_weight::float8 AS grade_weight, a.submitted_at, a.created_at, a.updated_at
      FROM assignments a
      LEFT JOIN subjects s ON s.id = a.subject_id
      WHERE a.id = @id::uuid AND a.user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createAssignment(
    String userId, {
    String? subjectId,
    required String title,
    required String description,
    required String priority,
    required String status,
    required DateTime dueDate,
    required String submissionLink,
    required double gradeWeight,
  }) async {
    final submittedAt = (status == 'submitted' || status == 'completed') ? DateTime.now().toUtc() : null;
    final row = await db.queryOne(
      '''
      INSERT INTO assignments (
        user_id, subject_id, title, description, priority, status,
        due_date, submission_link, grade_weight, submitted_at
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @title::text, @description::text, @priority::text, @status::text,
        @dueDate::timestamptz, @submissionLink::text, @gradeWeight::float8, @submittedAt::timestamptz
      )
      RETURNING id
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'priority': priority,
        'status': status,
        'dueDate': dueDate,
        'submissionLink': submissionLink,
        'gradeWeight': gradeWeight,
        'submittedAt': submittedAt,
      },
    );
    return (await getAssignment(userId, row!['id'] as String))!;
  }

  Future<Map<String, dynamic>?> updateAssignment(
    String userId,
    String id, {
    String? subjectId,
    required String title,
    required String description,
    required String priority,
    required String status,
    required DateTime dueDate,
    required String submissionLink,
    required double gradeWeight,
  }) async {
    final existing = await getAssignment(userId, id);
    if (existing == null) return null;
    final isDone = status == 'submitted' || status == 'completed';
    final DateTime? submittedAt = isDone
        ? (existing['submitted_at'] != null
            ? DateTime.tryParse(existing['submitted_at'].toString())?.toUtc() ?? DateTime.now().toUtc()
            : DateTime.now().toUtc())
        : null;
    final row = await db.queryOne(
      '''
      UPDATE assignments
      SET subject_id = @subjectId::uuid,
          title = @title::text,
          description = @description::text,
          priority = @priority::text,
          status = @status::text,
          due_date = @dueDate::timestamptz,
          submission_link = @submissionLink::text,
          grade_weight = @gradeWeight::float8,
          submitted_at = @submittedAt::timestamptz,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'description': description,
        'priority': priority,
        'status': status,
        'dueDate': dueDate,
        'submissionLink': submissionLink,
        'gradeWeight': gradeWeight,
        'submittedAt': submittedAt,
      },
    );
    if (row == null) return null;
    return getAssignment(userId, id);
  }

  Future<Map<String, dynamic>?> submitAssignment(
    String userId,
    String id, {
    String submissionLink = '',
  }) async {
    final row = await db.queryOne(
      '''
      UPDATE assignments
      SET status = 'completed',
          submission_link = CASE WHEN @link != '' THEN @link ELSE submission_link END,
          submitted_at = NOW(),
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {'id': id, 'userId': userId, 'link': submissionLink},
    );
    if (row == null) return null;
    return getAssignment(userId, id);
  }

  Future<bool> deleteAssignment(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM assignments WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== EXAMINATIONS ====================
  Future<List<Map<String, dynamic>>> listExaminations(String userId) {
    return db.query(
      '''
      SELECT e.id, e.user_id, e.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             e.title, e.exam_type, e.exam_date, e.duration_minutes, e.location,
             e.syllabus_topics, e.target_score::float8 AS target_score,
             e.reminder_enabled, e.status, e.created_at, e.updated_at
      FROM examinations e
      LEFT JOIN subjects s ON s.id = e.subject_id
      WHERE e.user_id = @userId::uuid
      ORDER BY e.exam_date ASC
      ''',
      parameters: {'userId': userId},
    );
  }

  Future<Map<String, dynamic>?> getExamination(String userId, String id) {
    return db.queryOne(
      '''
      SELECT e.id, e.user_id, e.subject_id, s.name AS subject_name, s.color_hex AS subject_color,
             e.title, e.exam_type, e.exam_date, e.duration_minutes, e.location,
             e.syllabus_topics, e.target_score::float8 AS target_score,
             e.reminder_enabled, e.status, e.created_at, e.updated_at
      FROM examinations e
      LEFT JOIN subjects s ON s.id = e.subject_id
      WHERE e.id = @id::uuid AND e.user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createExamination(
    String userId, {
    String? subjectId,
    required String title,
    required String examType,
    required DateTime examDate,
    required int durationMinutes,
    required String location,
    required String syllabusTopics,
    required double targetScore,
    required bool reminderEnabled,
    required String status,
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO examinations (
        user_id, subject_id, title, exam_type, exam_date, duration_minutes,
        location, syllabus_topics, target_score, reminder_enabled, status
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @title, @examType, @examDate, @durationMinutes,
        @location, @syllabusTopics, @targetScore, @reminderEnabled, @status
      )
      RETURNING id
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'examType': examType,
        'examDate': examDate,
        'durationMinutes': durationMinutes,
        'location': location,
        'syllabusTopics': syllabusTopics,
        'targetScore': targetScore,
        'reminderEnabled': reminderEnabled,
        'status': status,
      },
    );
    return (await getExamination(userId, row!['id'] as String))!;
  }

  Future<Map<String, dynamic>?> updateExamination(
    String userId,
    String id, {
    String? subjectId,
    required String title,
    required String examType,
    required DateTime examDate,
    required int durationMinutes,
    required String location,
    required String syllabusTopics,
    required double targetScore,
    required bool reminderEnabled,
    required String status,
  }) async {
    final row = await db.queryOne(
      '''
      UPDATE examinations
      SET subject_id = @subjectId::uuid,
          title = @title,
          exam_type = @examType,
          exam_date = @examDate,
          duration_minutes = @durationMinutes,
          location = @location,
          syllabus_topics = @syllabusTopics,
          target_score = @targetScore,
          reminder_enabled = @reminderEnabled,
          status = @status,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'subjectId': subjectId,
        'title': title,
        'examType': examType,
        'examDate': examDate,
        'durationMinutes': durationMinutes,
        'location': location,
        'syllabusTopics': syllabusTopics,
        'targetScore': targetScore,
        'reminderEnabled': reminderEnabled,
        'status': status,
      },
    );
    if (row == null) return null;
    return getExamination(userId, id);
  }

  Future<bool> deleteExamination(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM examinations WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== REVISION SCHEDULES ====================
  Future<List<Map<String, dynamic>>> listRevisions(String userId, {String? examinationId}) {
    return db.query(
      '''
      SELECT r.id, r.user_id, r.subject_id, s.name AS subject_name,
             r.examination_id, e.title AS examination_title,
             r.topic_name, TO_CHAR(r.scheduled_date, 'YYYY-MM-DD') AS scheduled_date,
             r.confidence_level, r.is_completed, r.completed_at, r.notes,
             r.created_at, r.updated_at
      FROM revision_schedules r
      LEFT JOIN subjects s ON s.id = r.subject_id
      LEFT JOIN examinations e ON e.id = r.examination_id
      WHERE r.user_id = @userId::uuid
        AND (@examId = '' OR r.examination_id::text = @examId)
      ORDER BY r.is_completed ASC, r.scheduled_date ASC
      ''',
      parameters: {'userId': userId, 'examId': examinationId ?? ''},
    );
  }

  Future<Map<String, dynamic>?> getRevision(String userId, String id) {
    return db.queryOne(
      '''
      SELECT r.id, r.user_id, r.subject_id, s.name AS subject_name,
             r.examination_id, e.title AS examination_title,
             r.topic_name, TO_CHAR(r.scheduled_date, 'YYYY-MM-DD') AS scheduled_date,
             r.confidence_level, r.is_completed, r.completed_at, r.notes,
             r.created_at, r.updated_at
      FROM revision_schedules r
      LEFT JOIN subjects s ON s.id = r.subject_id
      LEFT JOIN examinations e ON e.id = r.examination_id
      WHERE r.id = @id::uuid AND r.user_id = @userId::uuid
      ''',
      parameters: {'id': id, 'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createRevision(
    String userId, {
    String? subjectId,
    String? examinationId,
    required String topicName,
    required String scheduledDate,
    required int confidenceLevel,
    required bool isCompleted,
    required String notes,
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO revision_schedules (
        user_id, subject_id, examination_id, topic_name, scheduled_date,
        confidence_level, is_completed, completed_at, notes
      )
      VALUES (
        @userId::uuid, @subjectId::uuid, @examinationId::uuid, @topicName, @scheduledDate::date,
        @confidenceLevel, @isCompleted,
        CASE WHEN @isCompleted THEN NOW() ELSE NULL END,
        @notes
      )
      RETURNING id
      ''',
      parameters: {
        'userId': userId,
        'subjectId': subjectId,
        'examinationId': examinationId,
        'topicName': topicName,
        'scheduledDate': scheduledDate,
        'confidenceLevel': confidenceLevel,
        'isCompleted': isCompleted,
        'notes': notes,
      },
    );
    return (await getRevision(userId, row!['id'] as String))!;
  }

  Future<Map<String, dynamic>?> updateRevision(
    String userId,
    String id, {
    String? subjectId,
    String? examinationId,
    required String topicName,
    required String scheduledDate,
    required int confidenceLevel,
    required bool isCompleted,
    required String notes,
  }) async {
    final row = await db.queryOne(
      '''
      UPDATE revision_schedules
      SET subject_id = @subjectId::uuid,
          examination_id = @examinationId::uuid,
          topic_name = @topicName,
          scheduled_date = @scheduledDate::date,
          confidence_level = @confidenceLevel,
          is_completed = @isCompleted,
          completed_at = CASE WHEN @isCompleted AND completed_at IS NULL THEN NOW()
                              WHEN NOT @isCompleted THEN NULL
                              ELSE completed_at END,
          notes = @notes,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {
        'id': id,
        'userId': userId,
        'subjectId': subjectId,
        'examinationId': examinationId,
        'topicName': topicName,
        'scheduledDate': scheduledDate,
        'confidenceLevel': confidenceLevel,
        'isCompleted': isCompleted,
        'notes': notes,
      },
    );
    if (row == null) return null;
    return getRevision(userId, id);
  }

  Future<Map<String, dynamic>?> toggleRevision(String userId, String id, bool isCompleted) async {
    final row = await db.queryOne(
      '''
      UPDATE revision_schedules
      SET is_completed = @isCompleted,
          completed_at = CASE WHEN @isCompleted THEN NOW() ELSE NULL END,
          updated_at = NOW()
      WHERE id = @id::uuid AND user_id = @userId::uuid
      RETURNING id
      ''',
      parameters: {'id': id, 'userId': userId, 'isCompleted': isCompleted},
    );
    if (row == null) return null;
    return getRevision(userId, id);
  }

  Future<bool> deleteRevision(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM revision_schedules WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  // ==================== NOTIFICATIONS ====================
  Future<List<Map<String, dynamic>>> listNotifications(String userId) {
    return db.query(
      '''
      SELECT * FROM notifications
      WHERE user_id = @userId::uuid
      ORDER BY created_at DESC
      LIMIT 50
      ''',
      parameters: {'userId': userId},
    );
  }

  Future<Map<String, dynamic>> createNotification(
    String userId, {
    required String title,
    required String message,
    String category = 'general',
  }) async {
    final row = await db.queryOne(
      '''
      INSERT INTO notifications (user_id, title, message, category)
      VALUES (@userId::uuid, @title, @message, @category)
      RETURNING *
      ''',
      parameters: {
        'userId': userId,
        'title': title,
        'message': message,
        'category': category,
      },
    );
    return row!;
  }

  Future<bool> markNotificationRead(String userId, String id) async {
    final res = await db.execute(
      'UPDATE notifications SET is_read = TRUE WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }

  Future<void> markAllNotificationsRead(String userId) async {
    await db.execute(
      'UPDATE notifications SET is_read = TRUE WHERE user_id = @userId::uuid',
      parameters: {'userId': userId},
    );
  }

  Future<bool> deleteNotification(String userId, String id) async {
    final res = await db.execute(
      'DELETE FROM notifications WHERE id = @id::uuid AND user_id = @userId::uuid',
      parameters: {'id': id, 'userId': userId},
    );
    return res.affectedRows > 0;
  }
}
