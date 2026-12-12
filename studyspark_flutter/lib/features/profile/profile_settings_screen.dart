import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_theme.dart';
import '../../models/models.dart';
import '../../providers/app_providers.dart';
import '../../widgets/common_widgets.dart';

class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() => _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final _nameCtrl = TextEditingController();
  final _universityCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _goalCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  String _academicYear = 'Undergraduate';
  bool _savingProfile = false;
  bool _loaded = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _universityCtrl.dispose();
    _majorCtrl.dispose();
    _goalCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _syncFromUser(UserModel? user) {
    if (user == null || _loaded) return;
    _nameCtrl.text = user.fullName;
    _universityCtrl.text = user.university;
    _majorCtrl.text = user.major;
    _goalCtrl.text = user.dailyStudyGoalHours.toString();
    _bioCtrl.text = user.bio;
    _academicYear = user.academicYear.isEmpty ? 'Undergraduate' : user.academicYear;
    _loaded = true;
  }

  Future<void> _saveProfile() async {
    setState(() => _savingProfile = true);
    try {
      await ref.read(apiClientProvider).put('/api/profile', body: {
        'full_name': _nameCtrl.text.trim(),
        'university': _universityCtrl.text.trim(),
        'major': _majorCtrl.text.trim(),
        'academic_year': _academicYear,
        'daily_study_goal_hours': double.tryParse(_goalCtrl.text) ?? 4.0,
        'bio': _bioCtrl.text.trim(),
      });
      await ref.read(authProvider.notifier).refreshProfile();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Profile updated successfully!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _savingProfile = false);
    }
  }

  Future<void> _changePasswordDialog() async {
    final currentCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Change Password'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Current Password'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: newCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'New Password (min 8 chars)'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final nav = Navigator.of(ctx);
              try {
                await ref.read(apiClientProvider).post('/api/auth/change-password', body: {
                  'current_password': currentCtrl.text,
                  'new_password': newCtrl.text,
                });
                if (nav.mounted) nav.pop();
                messenger.showSnackBar(
                  const SnackBar(content: Text('Password changed successfully.')),
                );
              } catch (e) {
                messenger.showSnackBar(SnackBar(content: Text('Failed: $e')));
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    _syncFromUser(auth.user);
    final settings = auth.settings;
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Student Profile',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(auth.user?.email ?? '',
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                const SizedBox(height: 16),
                Semantics(
                  identifier: 'profile_name_field',
                  label: 'Full Name',
                  textField: true,
                  child: TextField(
                    key: const Key('profile_name_field'),
                    controller: _nameCtrl,
                    decoration: const InputDecoration(labelText: 'Full Name'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _universityCtrl,
                        decoration: const InputDecoration(labelText: 'University'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _majorCtrl,
                        decoration: const InputDecoration(labelText: 'Major / Program'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _academicYear,
                        decoration: const InputDecoration(labelText: 'Academic Level'),
                        items: const [
                          DropdownMenuItem(value: 'High School', child: Text('High School')),
                          DropdownMenuItem(value: 'Undergraduate', child: Text('Undergraduate')),
                          DropdownMenuItem(value: 'Graduate', child: Text('Graduate')),
                          DropdownMenuItem(value: 'Doctoral', child: Text('Doctoral')),
                        ],
                        onChanged: (v) => setState(() => _academicYear = v ?? 'Undergraduate'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _goalCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Daily Study Goal (hrs)'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _bioCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Academic Bio'),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  children: [
                    SemanticActionButton(
                      identifier: 'profile_save_btn',
                      label: 'Save Profile',
                      onPressed: _savingProfile ? null : _saveProfile,
                      child: const Text('Save Profile'),
                    ),
                    SemanticActionButton(
                      identifier: 'change_password_btn',
                      label: 'Change Password',
                      outlined: true,
                      onPressed: _changePasswordDialog,
                      child: const Text('Change Password'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Theme & Notification Preferences
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Appearance & Notification Settings',
                    style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'light', icon: Icon(Icons.light_mode), label: Text('Light')),
                    ButtonSegment(value: 'dark', icon: Icon(Icons.dark_mode), label: Text('Dark')),
                    ButtonSegment(
                        value: 'system', icon: Icon(Icons.brightness_auto), label: Text('System')),
                  ],
                  selected: {settings.themeMode},
                  onSelectionChanged: (sel) {
                    ref.read(authProvider.notifier).updateSettings(UserSettingsModel(
                          themeMode: sel.first,
                          pomodoroWorkMinutes: settings.pomodoroWorkMinutes,
                          pomodoroBreakMinutes: settings.pomodoroBreakMinutes,
                          longBreakMinutes: settings.longBreakMinutes,
                          emailNotifications: settings.emailNotifications,
                          pushNotifications: settings.pushNotifications,
                          examReminders: settings.examReminders,
                          assignmentReminders: settings.assignmentReminders,
                          dailyDigestTime: settings.dailyDigestTime,
                        ));
                  },
                ),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Exam Countdown Reminders'),
                  value: settings.examReminders,
                  onChanged: (v) => ref.read(authProvider.notifier).updateSettings(
                        UserSettingsModel(
                          themeMode: settings.themeMode,
                          pomodoroWorkMinutes: settings.pomodoroWorkMinutes,
                          pomodoroBreakMinutes: settings.pomodoroBreakMinutes,
                          longBreakMinutes: settings.longBreakMinutes,
                          emailNotifications: settings.emailNotifications,
                          pushNotifications: settings.pushNotifications,
                          examReminders: v,
                          assignmentReminders: settings.assignmentReminders,
                          dailyDigestTime: settings.dailyDigestTime,
                        ),
                      ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Assignment Deadline Alerts'),
                  value: settings.assignmentReminders,
                  onChanged: (v) => ref.read(authProvider.notifier).updateSettings(
                        UserSettingsModel(
                          themeMode: settings.themeMode,
                          pomodoroWorkMinutes: settings.pomodoroWorkMinutes,
                          pomodoroBreakMinutes: settings.pomodoroBreakMinutes,
                          longBreakMinutes: settings.longBreakMinutes,
                          emailNotifications: settings.emailNotifications,
                          pushNotifications: settings.pushNotifications,
                          examReminders: settings.examReminders,
                          assignmentReminders: v,
                          dailyDigestTime: settings.dailyDigestTime,
                        ),
                      ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Email Digest Notifications'),
                  value: settings.emailNotifications,
                  onChanged: (v) => ref.read(authProvider.notifier).updateSettings(
                        UserSettingsModel(
                          themeMode: settings.themeMode,
                          pomodoroWorkMinutes: settings.pomodoroWorkMinutes,
                          pomodoroBreakMinutes: settings.pomodoroBreakMinutes,
                          longBreakMinutes: settings.longBreakMinutes,
                          emailNotifications: v,
                          pushNotifications: settings.pushNotifications,
                          examReminders: settings.examReminders,
                          assignmentReminders: settings.assignmentReminders,
                          dailyDigestTime: settings.dailyDigestTime,
                        ),
                      ),
                ),
                const Divider(height: 24),
                SemanticActionButton(
                  identifier: 'logout_btn',
                  label: 'Logout',
                  style: FilledButton.styleFrom(backgroundColor: AppTheme.dangerRose),
                  onPressed: () {
                    ref.read(selectedNavIndexProvider.notifier).state = 0;
                    ref.read(authProvider.notifier).logout();
                  },
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Icon(Icons.logout), SizedBox(width: 8), Text('Sign Out')],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
