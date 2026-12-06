import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mosquefinder_app/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    // Build our app and trigger a frame.
    await tester.pumpWidget(MosqueFinderApp(prefs: prefs));

    // Verify that our app builds
    expect(find.byType(MaterialApp), findsOneWidget);

    // Let animation and navigation complete
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
