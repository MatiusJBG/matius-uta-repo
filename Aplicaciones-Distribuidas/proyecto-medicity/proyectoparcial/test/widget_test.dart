import 'package:flutter_test/flutter_test.dart';
import 'package:proyectoparcial/main.dart';

void main() {
  testWidgets('MedicityApp loads successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const MedicityApp());
    expect(find.text('MEDICITY'), findsOneWidget);
  });
}
