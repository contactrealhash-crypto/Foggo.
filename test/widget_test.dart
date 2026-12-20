import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/main.dart';

void main() {
  group('FOGGO Web Shell Smoke Tests', () {
    testWidgets('boots app and renders basic shell UI without network or auth',
        (WidgetTester tester) async {
      await tester.pumpWidget(const FoggoApp());
      await tester.pump();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('renders top-level navigation or app bar shell',
        (WidgetTester tester) async {
      await tester.pumpWidget(const FoggoApp());
      await tester.pump();

      final hasAppBar = find.byType(AppBar).evaluate().isNotEmpty;
      final hasNavigationRail =
          find.byType(NavigationRail).evaluate().isNotEmpty;
      final hasNavigationBar = find.byType(NavigationBar).evaluate().isNotEmpty;
      final hasDrawer = find.byType(Drawer).evaluate().isNotEmpty;

      expect(
        hasAppBar || hasNavigationRail || hasNavigationBar || hasDrawer,
        isTrue,
        reason: 'Expected at least one basic shell navigation element.',
      );
    });
  });
}
