import 'package:flutter_test/flutter_test.dart';
import 'package:lavanderia/app.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const LavanderiaApp());
    expect(find.text('Lavanderia'), findsOneWidget);
  });
}
