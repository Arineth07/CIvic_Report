// This is a basic Flutter widget test.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:civic_report_app/main.dart';
import 'package:civic_report_app/auth/mock_phone_auth_screen.dart';

void main() {
  testWidgets('Phone Auth Screen Smoke Test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MyApp());

    // Assuming the app starts at the phone authentication screen when not logged in.
    // Verify that the MockPhoneAuthScreen is present.
    expect(find.byType(MockPhoneAuthScreen), findsOneWidget);

    // Verify that the "Send OTP" button is present.
    expect(find.text('Send OTP'), findsOneWidget);
    // Verify that the phone number input field is present.
    // IntlPhoneField renders a TextField.
    expect(find.byType(TextField), findsOneWidget);
  });
}
