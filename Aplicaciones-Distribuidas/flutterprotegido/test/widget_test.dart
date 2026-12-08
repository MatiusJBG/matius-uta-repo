import 'package:flutter_test/flutter_test.dart';

import 'package:flutterprotegido/main.dart';

void main() {
  testWidgets('Muestra la pantalla de login', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Login con Token'), findsOneWidget);
    expect(find.text('INICIAR SESIÓN'), findsOneWidget);
  });
}
