import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/models.dart';
import '../services/api_client.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class AuthState {
  final bool initialized;
  final bool loading;
  final UserModel? user;
  final UserSettingsModel settings;
  final String? error;

  const AuthState({
    this.initialized = false,
    this.loading = false,
    this.user,
    this.settings = const UserSettingsModel(),
    this.error,
  });

  bool get isAuthenticated => user != null;

  ThemeMode get themeMode {
    switch (settings.themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  AuthState copyWith({
    bool? initialized,
    bool? loading,
    UserModel? user,
    bool clearUser = false,
    UserSettingsModel? settings,
    String? error,
    bool clearError = false,
  }) {
    return AuthState(
      initialized: initialized ?? this.initialized,
      loading: loading ?? this.loading,
      user: clearUser ? null : (user ?? this.user),
      settings: settings ?? this.settings,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final ApiClient api;

  AuthNotifier(this.api) : super(const AuthState()) {
    api.onSessionExpired = () async {
      state = state.copyWith(clearUser: true, clearError: true);
      return true;
    };
  }

  Future<void> initialize() async {
    await api.initFromStorage();
    if (!api.isAuthenticated) {
      state = state.copyWith(initialized: true);
      return;
    }
    try {
      final profileJson = await api.get('/api/auth/me') as Map<String, dynamic>;
      final settingsJson = await api.get('/api/settings') as Map<String, dynamic>;
      state = state.copyWith(
        initialized: true,
        user: UserModel.fromJson(profileJson),
        settings: UserSettingsModel.fromJson(settingsJson),
      );
    } catch (_) {
      await api.clearTokens();
      state = state.copyWith(initialized: true, clearUser: true);
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await api.post(
        '/api/auth/login',
        body: {'email': email.trim(), 'password': password},
        auth: false,
      ) as Map<String, dynamic>;
      await api.setTokens(
        accessToken: res['access_token'] as String,
        refreshToken: res['refresh_token'] as String,
      );
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
      UserSettingsModel settings = const UserSettingsModel();
      try {
        final sJson = await api.get('/api/settings') as Map<String, dynamic>;
        settings = UserSettingsModel.fromJson(sJson);
      } catch (_) {}
      state = state.copyWith(loading: false, user: user, settings: settings);
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<bool> register({
    required String fullName,
    required String email,
    required String password,
    String university = '',
    String major = '',
    String academicYear = 'Undergraduate',
  }) async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final res = await api.post(
        '/api/auth/register',
        body: {
          'full_name': fullName.trim(),
          'email': email.trim(),
          'password': password,
          'university': university.trim(),
          'major': major.trim(),
          'academic_year': academicYear,
        },
        auth: false,
      ) as Map<String, dynamic>;
      await api.setTokens(
        accessToken: res['access_token'] as String,
        refreshToken: res['refresh_token'] as String,
      );
      final user = UserModel.fromJson(res['user'] as Map<String, dynamic>);
      state = state.copyWith(loading: false, user: user);
      return true;
    } catch (e) {
      state = state.copyWith(loading: false, error: e.toString());
      return false;
    }
  }

  Future<void> logout() async {
    try {
      await api.post('/api/auth/logout', body: {'refresh_token': api.refreshToken ?? ''});
    } catch (_) {}
    await api.clearTokens();
    state = state.copyWith(clearUser: true, clearError: true);
  }

  Future<void> refreshProfile() async {
    final json = await api.get('/api/profile') as Map<String, dynamic>;
    state = state.copyWith(user: UserModel.fromJson(json));
  }

  Future<void> updateSettings(UserSettingsModel updated) async {
    final res = await api.put('/api/settings', body: {
      'theme_mode': updated.themeMode,
      'pomodoro_work_minutes': updated.pomodoroWorkMinutes,
      'pomodoro_break_minutes': updated.pomodoroBreakMinutes,
      'long_break_minutes': updated.longBreakMinutes,
      'email_notifications': updated.emailNotifications,
      'push_notifications': updated.pushNotifications,
      'exam_reminders': updated.examReminders,
      'assignment_reminders': updated.assignmentReminders,
      'daily_digest_time': updated.dailyDigestTime,
    }) as Map<String, dynamic>;
    state = state.copyWith(settings: UserSettingsModel.fromJson(res));
  }

  void clearError() => state = state.copyWith(clearError: true);
}

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>(
  (ref) => AuthNotifier(ref.watch(apiClientProvider)),
);

final selectedNavIndexProvider = StateProvider<int>((ref) => 0);

// Shared live data providers so every module updates consistently from the single PostgreSQL backend
final dashboardProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return (await api.get('/api/dashboard')) as Map<String, dynamic>;
});

final subjectsProvider = FutureProvider.autoDispose<List<SubjectModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/subjects')) as List<dynamic>;
  return list.map((e) => SubjectModel.fromJson(e as Map<String, dynamic>)).toList();
});

final tasksProvider = FutureProvider.autoDispose<List<TaskModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/tasks?limit=100')) as List<dynamic>;
  return list.map((e) => TaskModel.fromJson(e as Map<String, dynamic>)).toList();
});

final studyPlansProvider = FutureProvider.autoDispose<List<StudyPlanModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/study-plans')) as List<dynamic>;
  return list.map((e) => StudyPlanModel.fromJson(e as Map<String, dynamic>)).toList();
});

final assignmentsProvider = FutureProvider.autoDispose<List<AssignmentModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/assignments')) as List<dynamic>;
  return list.map((e) => AssignmentModel.fromJson(e as Map<String, dynamic>)).toList();
});

final examinationsProvider = FutureProvider.autoDispose<List<ExaminationModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/examinations')) as List<dynamic>;
  return list.map((e) => ExaminationModel.fromJson(e as Map<String, dynamic>)).toList();
});

final revisionsProvider = FutureProvider.autoDispose<List<RevisionModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/revisions')) as List<dynamic>;
  return list.map((e) => RevisionModel.fromJson(e as Map<String, dynamic>)).toList();
});

final focusSessionsProvider = FutureProvider.autoDispose<List<FocusSessionModel>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/focus-sessions')) as List<dynamic>;
  return list.map((e) => FocusSessionModel.fromJson(e as Map<String, dynamic>)).toList();
});

final focusStatsProvider = FutureProvider.autoDispose<Map<String, dynamic>>((ref) async {
  final api = ref.watch(apiClientProvider);
  return (await api.get('/api/focus-sessions/stats')) as Map<String, dynamic>;
});

final notificationsProvider = FutureProvider.autoDispose<List<Map<String, dynamic>>>((ref) async {
  final api = ref.watch(apiClientProvider);
  final list = (await api.get('/api/notifications')) as List<dynamic>;
  return list.cast<Map<String, dynamic>>();
});
