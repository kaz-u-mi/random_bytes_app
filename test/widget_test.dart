import 'package:flutter_test/flutter_test.dart';
import 'package:random_bytes_app/main.dart';

void main() {
  testWidgets('App starts test', (WidgetTester tester) async {
    await tester.pumpWidget(const RandomBytesApp());
    expect(find.text('WELCOME!'), findsOneWidget);
  });
}
