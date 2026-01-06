import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Import required for mocking
import 'package:unifix_prototype/main.dart';

void main() {
  testWidgets('UniFix app loads and displays dashboard', (WidgetTester tester) async {
    // 1. MOCK STORAGE
    // Since your app tries to load data on startup, we must mock the storage 
    // so the test doesn't crash trying to access a real phone's hard drive.
    SharedPreferences.setMockInitialValues({}); 

    // 2. BUILD THE APP
    // Changed 'MyApp' to 'UniFixApp' to match your main.dart class name
    await tester.pumpWidget(const UniFixApp());

    // 3. WAIT FOR ASYNC DATA
    // The app takes a moment to "load" dummy data. pumpAndSettle waits for that.
    await tester.pumpAndSettle();

    // 4. VERIFY
    // Check if the Dashboard title appears. 
    // This confirms the app launched successfully.
    expect(find.text('UniFix Dashboard'), findsOneWidget);
    
    // Check if the floating action button exists
    expect(find.byIcon(Icons.add), findsOneWidget);
  });
}