import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/app_theme.dart';
import '../../providers/app_providers.dart';

enum _AuthMode { login, register, forgotPassword, resetPassword }

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  _AuthMode _mode = _AuthMode.login;

  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmPasswordCtrl = TextEditingController();
  final _universityCtrl = TextEditingController();
  final _majorCtrl = TextEditingController();
  final _resetCodeCtrl = TextEditingController();
  String _academicYear = 'Undergraduate';
  bool _obscurePassword = true;
  String? _statusMessage;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmPasswordCtrl.dispose();
    _universityCtrl.dispose();
    _majorCtrl.dispose();
    _resetCodeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    ref.read(authProvider.notifier).clearError();
    setState(() => _statusMessage = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final auth = ref.read(authProvider.notifier);
    final api = ref.read(apiClientProvider);

    switch (_mode) {
      case _AuthMode.login:
        await auth.login(email: _emailCtrl.text, password: _passwordCtrl.text);
        break;
      case _AuthMode.register:
        await auth.register(
          fullName: _fullNameCtrl.text,
          email: _emailCtrl.text,
          password: _passwordCtrl.text,
          university: _universityCtrl.text,
          major: _majorCtrl.text,
          academicYear: _academicYear,
        );
        break;
      case _AuthMode.forgotPassword:
        try {
          final res = await api.post(
            '/api/auth/forgot-password',
            body: {'email': _emailCtrl.text.trim()},
            auth: false,
          ) as Map<String, dynamic>;
          final devCode = res['reset_code']?.toString();
          setState(() {
            _statusMessage = devCode != null
                ? 'Reset code generated: $devCode'
                : (res['message']?.toString() ?? 'Check your email for reset instructions.');
            if (devCode != null) _resetCodeCtrl.text = devCode;
            _mode = _AuthMode.resetPassword;
          });
        } catch (e) {
          setState(() => _statusMessage = 'Error: $e');
        }
        break;
      case _AuthMode.resetPassword:
        try {
          await api.post(
            '/api/auth/reset-password',
            body: {
              'email': _emailCtrl.text.trim(),
              'reset_code': _resetCodeCtrl.text.trim(),
              'new_password': _passwordCtrl.text,
            },
            auth: false,
          );
          setState(() {
            _statusMessage = 'Password reset successfully. Please sign in.';
            _passwordCtrl.clear();
            _mode = _AuthMode.login;
          });
        } catch (e) {
          setState(() => _statusMessage = 'Error: $e');
        }
        break;
    }
  }

  Future<void> _showServerConfigDialog() async {
    final api = ref.read(apiClientProvider);
    final urlCtrl = TextEditingController(text: api.baseUrl);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Backend Server URL'),
        content: TextField(
          controller: urlCtrl,
          decoration: const InputDecoration(
            labelText: 'API Base URL',
            hintText: 'http://localhost:8080',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () async {
              await api.setBaseUrl(urlCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              setState(() {});
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authProvider);
    final theme = Theme.of(context);
    final isWide = MediaQuery.of(context).size.width >= 900;

    final formCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.primaryIndigo.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.auto_awesome, color: AppTheme.primaryIndigo),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'StudySpark',
                                style:
                                    theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                _modeTitle(),
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Semantics(
                    identifier: 'auth_server_config_btn',
                    label: 'Configure Server URL',
                    button: true,
                    child: IconButton(
                      tooltip: 'Server URL',
                      onPressed: _showServerConfigDialog,
                      icon: const Icon(Icons.dns_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (authState.error != null) ...[
                Semantics(
                  identifier: 'auth_error_banner',
                  label: authState.error!,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.dangerRose.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      authState.error!,
                      style: const TextStyle(color: AppTheme.dangerRose, fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_statusMessage != null) ...[
                Semantics(
                  identifier: 'auth_status_banner',
                  label: _statusMessage!,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.secondaryTeal.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      _statusMessage!,
                      style: const TextStyle(
                        color: AppTheme.secondaryTeal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              if (_mode == _AuthMode.register) ...[
                Semantics(
                  identifier: 'register_full_name_field',
                  label: 'Full Name',
                  textField: true,
                  child: TextFormField(
                    key: const Key('register_full_name_field'),
                    controller: _fullNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().length < 2) ? 'Enter your full name' : null,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Semantics(
                identifier: 'auth_email_field',
                label: 'Email Address',
                textField: true,
                child: TextFormField(
                  key: const Key('auth_email_field'),
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email Address',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    final emailRe = RegExp(r'^[^\s@]+@[^\s@.]+\.[^\s@.]+(\.[^\s@.]+)*$');
                    if (!emailRe.hasMatch(s) || s.contains('..')) {
                      return 'Enter a valid email address';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 14),
              if (_mode == _AuthMode.resetPassword) ...[
                Semantics(
                  identifier: 'reset_code_field',
                  label: 'Reset Code',
                  textField: true,
                  child: TextFormField(
                    key: const Key('reset_code_field'),
                    controller: _resetCodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Reset Code',
                      prefixIcon: Icon(Icons.key_outlined),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter your reset code' : null,
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (_mode != _AuthMode.forgotPassword) ...[
                Semantics(
                  identifier: 'auth_password_field',
                  label: _mode == _AuthMode.resetPassword ? 'New Password' : 'Password',
                  textField: true,
                  child: TextFormField(
                    key: const Key('auth_password_field'),
                    controller: _passwordCtrl,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: _mode == _AuthMode.resetPassword ? 'New Password' : 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                      ),
                    ),
                    validator: (v) {
                      if (v == null || v.isEmpty) return 'Password is required';
                      if ((_mode == _AuthMode.register || _mode == _AuthMode.resetPassword) &&
                          v.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (_mode == _AuthMode.register) ...[
                Semantics(
                  identifier: 'register_confirm_password_field',
                  label: 'Confirm Password',
                  textField: true,
                  child: TextFormField(
                    key: const Key('register_confirm_password_field'),
                    controller: _confirmPasswordCtrl,
                    obscureText: _obscurePassword,
                    decoration: const InputDecoration(
                      labelText: 'Confirm Password',
                      prefixIcon: Icon(Icons.lock_reset_outlined),
                    ),
                    validator: (v) =>
                        v != _passwordCtrl.text ? 'Passwords do not match' : null,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Semantics(
                        identifier: 'register_university_field',
                        label: 'University',
                        textField: true,
                        child: TextFormField(
                          key: const Key('register_university_field'),
                          controller: _universityCtrl,
                          decoration: const InputDecoration(labelText: 'University (Optional)'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Semantics(
                        identifier: 'register_major_field',
                        label: 'Major',
                        textField: true,
                        child: TextFormField(
                          key: const Key('register_major_field'),
                          controller: _majorCtrl,
                          decoration: const InputDecoration(labelText: 'Major (Optional)'),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _academicYear,
                  decoration: const InputDecoration(labelText: 'Academic Level'),
                  items: const [
                    DropdownMenuItem(value: 'High School', child: Text('High School')),
                    DropdownMenuItem(value: 'Undergraduate', child: Text('Undergraduate')),
                    DropdownMenuItem(value: 'Graduate', child: Text('Graduate')),
                    DropdownMenuItem(value: 'Doctoral', child: Text('Doctoral')),
                  ],
                  onChanged: (val) => setState(() => _academicYear = val ?? 'Undergraduate'),
                ),
                const SizedBox(height: 18),
              ],
              Semantics(
                identifier: 'auth_submit_btn',
                label: _submitButtonText(),
                button: true,
                child: FilledButton(
                  key: const Key('auth_submit_btn'),
                  onPressed: authState.loading ? null : _submit,
                  child: authState.loading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(_submitButtonText()),
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  if (_mode == _AuthMode.login)
                    Semantics(
                      identifier: 'auth_forgot_password_link',
                      label: 'Forgot Password',
                      button: true,
                      child: TextButton(
                        key: const Key('auth_forgot_password_link'),
                        onPressed: () => setState(() {
                          _statusMessage = null;
                          _mode = _AuthMode.forgotPassword;
                        }),
                        child: const Text('Forgot password?'),
                      ),
                    ),
                  Semantics(
                    identifier: 'auth_toggle_mode_btn',
                    label: _mode == _AuthMode.login
                        ? 'Create Account'
                        : 'Back to Sign In',
                    button: true,
                    child: TextButton(
                      key: const Key('auth_toggle_mode_btn'),
                      onPressed: () {
                        ref.read(authProvider.notifier).clearError();
                        setState(() {
                          _statusMessage = null;
                          _mode = _mode == _AuthMode.login
                              ? _AuthMode.register
                              : _AuthMode.login;
                        });
                      },
                      child: Text(
                        _mode == _AuthMode.login
                            ? "Don't have an account? Register"
                            : 'Already have an account? Sign In',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: isWide ? 980 : 460),
              child: isWide
                  ? Row(
                      children: [
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(right: 32),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Chip(
                                  label: const Text('Smart Student Workspace'),
                                  avatar: const Icon(Icons.bolt, size: 18),
                                  backgroundColor: AppTheme.primaryIndigo.withValues(alpha: 0.1),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Master your semester with unified study planning & analytics.',
                                  style: theme.textTheme.headlineMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                const Text(
                                  'Sync schedules, assignments, exam countdowns, Pomodoro focus sessions, and AI-guided revision across Web and Android in real time.',
                                ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: 460, child: formCard),
                      ],
                    )
                  : formCard,
            ),
          ),
        ),
      ),
    );
  }

  String _modeTitle() {
    switch (_mode) {
      case _AuthMode.login:
        return 'Sign in to continue';
      case _AuthMode.register:
        return 'Create your student account';
      case _AuthMode.forgotPassword:
        return 'Request password reset';
      case _AuthMode.resetPassword:
        return 'Enter reset code & new password';
    }
  }

  String _submitButtonText() {
    switch (_mode) {
      case _AuthMode.login:
        return 'Sign In';
      case _AuthMode.register:
        return 'Create Account';
      case _AuthMode.forgotPassword:
        return 'Send Reset Code';
      case _AuthMode.resetPassword:
        return 'Reset Password';
    }
  }
}
