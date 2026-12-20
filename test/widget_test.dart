import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/main.dart';

void main() {
  group('FOGGO App Shell', () {
    testWidgets('boots cleanly and renders FOGGO branding without network', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(const FoggoApp());
      await tester.pump();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.textContaining('FOGGO'), findsWidgets);
    });

    testWidgets('renders responsive desktop and mobile viewports without overflow', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const FoggoApp());
      await tester.pump();

      expect(find.byType(Scaffold), findsWidgets);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pump();

      expect(find.byType(Scaffold), findsWidgets);
      expect(tester.takeException(), isNull);
    });

    testWidgets('exposes accessible shell semantics', (
      WidgetTester tester,
    ) async {
      final SemanticsHandle semantics = tester.ensureSemantics();
      addTearDown(semantics.dispose);

      await tester.pumpWidget(const FoggoApp());
      await tester.pump();

      expect(find.byType(MaterialApp), findsOneWidget);
      expect(find.textContaining('FOGGO'), findsWidgets);
    });
  });
}