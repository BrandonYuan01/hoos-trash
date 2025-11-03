import 'package:flutter_test/flutter_test.dart';
import 'package:hoostrash/main.dart';
import 'package:hoostrash/screens/navbar.dart';

void main() {
  testWidgets('App builds HomeScreen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.byType(HomeScreen), findsOneWidget);
  });
}
