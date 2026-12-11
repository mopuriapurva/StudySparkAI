class UserModel {
  final String id;
  final String fullName;
  final String email;
  final String university;
  final String major;
  final String academicYear;
  final double dailyStudyGoalHours;
  final String bio;

  const UserModel({
    required this.id,
    required this.fullName,
    required this.email,
    this.university = '',
    this.major = '',
    this.academicYear = 'Undergraduate',
    this.dailyStudyGoalHours = 4.0,
    this.bio = '',
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      fullName: json['full_name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      university: json['university']?.toString() ?? '',
      major: json['major']?.toString() ?? '',
      academicYear: json['academic_year']?.toString() ?? 'Undergraduate',
      dailyStudyGoalHours: (json['daily_study_goal_hours'] as num?)?.toDouble() ?? 4.0,
      bio: json['bio']?.toString() ?? '',
    );
  }
}

class SubjectModel {
  final String id;
  final String name;
  final String code;
  final String instructor;
  final String colorHex;
  final int credits;
  final double targetHoursPerWeek;

  const SubjectModel({
    required this.id,
    required this.name,
    this.code = '',
    this.instructor = '',
    this.colorHex = '#4F46E5',
    this.credits = 3,
    this.targetHoursPerWeek = 5.0,
  });

  factory SubjectModel.fromJson(Map<String, dynamic> json) => SubjectModel(
        id: json['id']?.toString() ?? '',
        name: json['name']?.toString() ?? '',
        code: json['code']?.toString() ?? '',
        instructor: json['instructor']?.toString() ?? '',
        colorHex: json['color_hex']?.toString() ?? '#4F46E5',
        credits: (json['credits'] as num?)?.toInt() ?? 3,
        targetHoursPerWeek: (json['target_hours_per_week'] as num?)?.toDouble() ?? 5.0,
      );
}

class StudyPlanModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String? subjectColor;
  final String title;
  final String topic;
  final String priority;
  final String plannedDate;
  final String startTime;
  final String endTime;
  final int allocatedMinutes;
  final double availableHours;
  final String? deadline;
  final String status;
  final String notes;

  const StudyPlanModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    this.subjectColor,
    required this.title,
    this.topic = '',
    this.priority = 'medium',
    required this.plannedDate,
    this.startTime = '09:00',
    this.endTime = '10:30',
    this.allocatedMinutes = 90,
    this.availableHours = 4.0,
    this.deadline,
    this.status = 'scheduled',
    this.notes = '',
  });

  factory StudyPlanModel.fromJson(Map<String, dynamic> json) => StudyPlanModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        subjectColor: json['subject_color']?.toString(),
        title: json['title']?.toString() ?? '',
        topic: json['topic']?.toString() ?? '',
        priority: json['priority']?.toString() ?? 'medium',
        plannedDate: json['planned_date']?.toString() ?? '',
        startTime: json['start_time']?.toString() ?? '09:00',
        endTime: json['end_time']?.toString() ?? '10:30',
        allocatedMinutes: (json['allocated_minutes'] as num?)?.toInt() ?? 90,
        availableHours: (json['available_hours'] as num?)?.toDouble() ?? 4.0,
        deadline: json['deadline']?.toString(),
        status: json['status']?.toString() ?? 'scheduled',
        notes: json['notes']?.toString() ?? '',
      );
}

class TaskModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String title;
  final String description;
  final String category;
  final String priority;
  final String status;
  final DateTime? dueDate;
  final int estimatedMinutes;

  const TaskModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    required this.title,
    this.description = '',
    this.category = 'Study',
    this.priority = 'medium',
    this.status = 'pending',
    this.dueDate,
    this.estimatedMinutes = 45,
  });

  bool get isCompleted => status == 'completed';

  factory TaskModel.fromJson(Map<String, dynamic> json) => TaskModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        category: json['category']?.toString() ?? 'Study',
        priority: json['priority']?.toString() ?? 'medium',
        status: json['status']?.toString() ?? 'pending',
        dueDate: json['due_date'] != null ? DateTime.tryParse(json['due_date'].toString()) : null,
        estimatedMinutes: (json['estimated_minutes'] as num?)?.toInt() ?? 45,
      );
}

class AssignmentModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String title;
  final String description;
  final String priority;
  final String status;
  final DateTime dueDate;
  final String submissionLink;
  final double gradeWeight;

  const AssignmentModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    required this.title,
    this.description = '',
    this.priority = 'medium',
    this.status = 'pending',
    required this.dueDate,
    this.submissionLink = '',
    this.gradeWeight = 10.0,
  });

  factory AssignmentModel.fromJson(Map<String, dynamic> json) => AssignmentModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        title: json['title']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        priority: json['priority']?.toString() ?? 'medium',
        status: json['status']?.toString() ?? 'pending',
        dueDate: DateTime.tryParse(json['due_date']?.toString() ?? '') ?? DateTime.now(),
        submissionLink: json['submission_link']?.toString() ?? '',
        gradeWeight: (json['grade_weight'] as num?)?.toDouble() ?? 10.0,
      );
}

class ExaminationModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String title;
  final String examType;
  final DateTime examDate;
  final int durationMinutes;
  final String location;
  final String syllabusTopics;
  final double targetScore;
  final bool reminderEnabled;
  final String status;

  const ExaminationModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    required this.title,
    this.examType = 'Midterm',
    required this.examDate,
    this.durationMinutes = 120,
    this.location = '',
    this.syllabusTopics = '',
    this.targetScore = 90.0,
    this.reminderEnabled = true,
    this.status = 'upcoming',
  });

  int get daysRemaining => examDate.difference(DateTime.now()).inDays;

  factory ExaminationModel.fromJson(Map<String, dynamic> json) => ExaminationModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        title: json['title']?.toString() ?? '',
        examType: json['exam_type']?.toString() ?? 'Midterm',
        examDate: DateTime.tryParse(json['exam_date']?.toString() ?? '') ?? DateTime.now(),
        durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 120,
        location: json['location']?.toString() ?? '',
        syllabusTopics: json['syllabus_topics']?.toString() ?? '',
        targetScore: (json['target_score'] as num?)?.toDouble() ?? 90.0,
        reminderEnabled: json['reminder_enabled'] as bool? ?? true,
        status: json['status']?.toString() ?? 'upcoming',
      );
}

class RevisionModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String? examinationId;
  final String? examinationTitle;
  final String topicName;
  final String scheduledDate;
  final int confidenceLevel;
  final bool isCompleted;
  final String notes;

  const RevisionModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    this.examinationId,
    this.examinationTitle,
    required this.topicName,
    required this.scheduledDate,
    this.confidenceLevel = 2,
    this.isCompleted = false,
    this.notes = '',
  });

  factory RevisionModel.fromJson(Map<String, dynamic> json) => RevisionModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        examinationId: json['examination_id']?.toString(),
        examinationTitle: json['examination_title']?.toString(),
        topicName: json['topic_name']?.toString() ?? '',
        scheduledDate: json['scheduled_date']?.toString() ?? '',
        confidenceLevel: (json['confidence_level'] as num?)?.toInt() ?? 2,
        isCompleted: json['is_completed'] as bool? ?? false,
        notes: json['notes']?.toString() ?? '',
      );
}

class FocusSessionModel {
  final String id;
  final String? subjectId;
  final String? subjectName;
  final String mode;
  final int plannedMinutes;
  final int completedMinutes;
  final int breakMinutes;
  final String status;
  final String notes;
  final DateTime startedAt;

  const FocusSessionModel({
    required this.id,
    this.subjectId,
    this.subjectName,
    required this.mode,
    required this.plannedMinutes,
    required this.completedMinutes,
    required this.breakMinutes,
    required this.status,
    this.notes = '',
    required this.startedAt,
  });

  factory FocusSessionModel.fromJson(Map<String, dynamic> json) => FocusSessionModel(
        id: json['id']?.toString() ?? '',
        subjectId: json['subject_id']?.toString(),
        subjectName: json['subject_name']?.toString(),
        mode: json['mode']?.toString() ?? 'pomodoro',
        plannedMinutes: (json['planned_minutes'] as num?)?.toInt() ?? 25,
        completedMinutes: (json['completed_minutes'] as num?)?.toInt() ?? 0,
        breakMinutes: (json['break_minutes'] as num?)?.toInt() ?? 5,
        status: json['status']?.toString() ?? 'completed',
        notes: json['notes']?.toString() ?? '',
        startedAt: DateTime.tryParse(json['started_at']?.toString() ?? '') ?? DateTime.now(),
      );
}

class UserSettingsModel {
  final String themeMode;
  final int pomodoroWorkMinutes;
  final int pomodoroBreakMinutes;
  final int longBreakMinutes;
  final bool emailNotifications;
  final bool pushNotifications;
  final bool examReminders;
  final bool assignmentReminders;
  final String dailyDigestTime;

  const UserSettingsModel({
    this.themeMode = 'system',
    this.pomodoroWorkMinutes = 25,
    this.pomodoroBreakMinutes = 5,
    this.longBreakMinutes = 15,
    this.emailNotifications = true,
    this.pushNotifications = true,
    this.examReminders = true,
    this.assignmentReminders = true,
    this.dailyDigestTime = '08:00',
  });

  factory UserSettingsModel.fromJson(Map<String, dynamic> json) => UserSettingsModel(
        themeMode: json['theme_mode']?.toString() ?? 'system',
        pomodoroWorkMinutes: (json['pomodoro_work_minutes'] as num?)?.toInt() ?? 25,
        pomodoroBreakMinutes: (json['pomodoro_break_minutes'] as num?)?.toInt() ?? 5,
        longBreakMinutes: (json['long_break_minutes'] as num?)?.toInt() ?? 15,
        emailNotifications: json['email_notifications'] as bool? ?? true,
        pushNotifications: json['push_notifications'] as bool? ?? true,
        examReminders: json['exam_reminders'] as bool? ?? true,
        assignmentReminders: json['assignment_reminders'] as bool? ?? true,
        dailyDigestTime: json['daily_digest_time']?.toString() ?? '08:00',
      );
}
