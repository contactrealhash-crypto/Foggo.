import 'package:flutter_test/flutter_test.dart';
import 'package:foggo/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('FOGGO app mounts its Material application', (tester) async {
    await tester.pumpWidget(const FoggoApp());

    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
