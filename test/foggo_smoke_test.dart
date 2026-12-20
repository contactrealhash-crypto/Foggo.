import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/main.dart';

void main() {
  testWidgets('FOGGO app boots and renders basic shell UI without network or auth', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const FoggoApp());
    await tester.pumpAndSettle();

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsAtLeastNWidgets(1));
  });
}