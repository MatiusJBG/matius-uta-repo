import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:practica/controllers/product_controller.dart';
import 'package:practica/services/product_api.dart';
import 'package:practica/views/home_view.dart';

void main() {
  testWidgets('Muestra los productos que devuelve el backend', (
    WidgetTester tester,
  ) async {
    final mockClient = MockClient((request) async {
      if (request.url.path == '/api/products') {
        return http.Response(
          '[{"id": 1, "name": "Laptop", "price": 1200.5, "stock": 10}]',
          200,
          headers: {'content-type': 'application/json'},
        );
      }
      return http.Response('Not found', 404);
    });

    final api = ProductApi(client: mockClient);
    final productController = ProductController(api: api);

    await tester.pumpWidget(
      MaterialApp(home: HomeView(productController: productController)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('Stock: 10'), findsOneWidget);
    expect(find.text('\$1200.50'), findsOneWidget);
  });
}
