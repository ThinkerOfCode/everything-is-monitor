// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';

import 'package:everything_is_monitor/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const MonitorApp());

    // Verify that our app loads with the bottom navigation
    expect(find.text('实时监控'), findsOneWidget);
    expect(find.text('视频录制'), findsOneWidget);
    expect(find.text('视频回看'), findsOneWidget);
  });
}
