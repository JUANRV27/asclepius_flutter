import 'package:flutter_test/flutter_test.dart';
import 'package:asclepius_recupera/main.dart';

void main() {
  testWidgets('RecuperaApp builds smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const RecuperaApp());
    expect(find.byType(RecuperaApp), findsOneWidget);
  });
}
