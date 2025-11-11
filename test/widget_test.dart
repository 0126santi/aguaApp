// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:agua_app/main.dart';
import 'package:agua_app/services/auth_service.dart' as auth_service;

class FakeAuthService extends ChangeNotifier
    implements auth_service.AuthService {
  // Minimal implementation: only the user getter is required for RootPage.
  @override
  User? get user => null;

  // The real AuthService has methods we don't need for this test.
  @override
  noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets('Counter increments smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame. Inject a FakeAuthService so the
    // widget tree doesn't try to access Firebase during tests.
    await tester.pumpWidget(MyApp(authService: FakeAuthService()));

    // Verify that the login screen is shown (no Firebase needed).
    expect(find.text('Iniciar sesión'), findsOneWidget);
    expect(find.text('Entrar'), findsOneWidget);
  });
}
