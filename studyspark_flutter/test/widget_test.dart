import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studyspark_flutter/features/authentication/auth_screen.dart';
import 'package:studyspark_flutter/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('StudySparkApp renders AuthScreen when not authenticated', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: StudySparkApp()));
    await tester.pumpAndSettle();

    expect(find.text('StudySpark'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.byKey(const Key('auth_email_field')), findsOneWidget);
    expect(find.byKey(const Key('auth_password_field')), findsOneWidget);
  });

  testWidgets('AuthScreen toggles between Login, Register, and Forgot Password', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: AuthScreen())));
    await tester.pumpAndSettle();

    // Switch to Register
    await tester.ensureVisible(find.byKey(const Key('auth_toggle_mode_btn')));
    await tester.tap(find.byKey(const Key('auth_toggle_mode_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('register_full_name_field')), findsOneWidget);
    expect(find.byKey(const Key('register_confirm_password_field')), findsOneWidget);

    // Switch back to Login
    await tester.ensureVisible(find.byKey(const Key('auth_toggle_mode_btn')));
    await tester.tap(find.byKey(const Key('auth_toggle_mode_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('auth_forgot_password_link')), findsOneWidget);

    // Switch to Forgot Password
    await tester.ensureVisible(find.byKey(const Key('auth_forgot_password_link')));
    await tester.tap(find.byKey(const Key('auth_forgot_password_link')));
    await tester.pumpAndSettle();
    expect(find.text('Send Reset Code'), findsOneWidget);
  });

  testWidgets('AuthScreen validates empty login form', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MaterialApp(home: AuthScreen())));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('auth_submit_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });
}
