import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app_shell.dart';
import 'core/app_theme.dart';
import 'features/authentication/auth_screen.dart';
import 'providers/app_providers.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Enable accessibility semantics tree for Web (Selenium) and Android (Appium)
  SemanticsBinding.instance.ensureSemantics();
  runApp(const ProviderScope(child: StudySparkApp()));
}

class StudySparkApp extends ConsumerStatefulWidget {
  const StudySparkApp({super.key});

  @override
  ConsumerState<StudySparkApp> createState() => _StudySparkAppState();
}

class _StudySparkAppState extends ConsumerState<StudySparkApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(authProvider.notifier).initialize());
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);

    return MaterialApp(
      title: 'StudySpark – Smart Student Productivity',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: auth.themeMode,
      home: !auth.initialized
          ? const Scaffold(
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Loading StudySpark...'),
                  ],
                ),
              ),
            )
          : auth.isAuthenticated
              ? const AppShell()
              : const AuthScreen(),
    );
  }
}
