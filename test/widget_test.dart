// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:orbit/main.dart';
import 'package:orbit/core/dio_provider.dart';
import 'package:orbit/features/auth/data/auth_repository.dart';

void main() {
  testWidgets('App starts and redirects to Login screen', (WidgetTester tester) async {
    // Initialize SharedPreferences with mock values
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
        ],
        child: const OrbitApp(),
      ),
    );

    // Initial pump for the router to handle redirects
    await tester.pumpAndSettle();

    // Verify that we are on the login screen.
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
