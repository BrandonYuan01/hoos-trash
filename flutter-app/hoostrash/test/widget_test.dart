import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('basic smoke test builds a widget', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Text('HoosTrash'))),
    );

    // Just check that our text is on screen.
    expect(find.text('HoosTrash'), findsOneWidget);
  });
}
