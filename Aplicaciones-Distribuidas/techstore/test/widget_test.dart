import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techstore/main.dart';
import 'package:techstore/models/item_carrito.dart';
import 'package:techstore/models/producto.dart';

void main() {
  group('Modelo Producto', () {
    test('fromJson parsea el JSON de la API (con version de concurrencia)', () {
      final producto = Producto.fromJson({
        "id": 1,
        "nombre": "Mouse Inalámbrico",
        "precio": 250.0,
        "stock": 50,
        "imagen_url": "",
        "version": "0000000000002711",
      });

      expect(producto.id, 1);
      expect(producto.nombre, "Mouse Inalámbrico");
      expect(producto.precio, 250.0);
      expect(producto.stock, 50);
      expect(producto.version, "0000000000002711");
    });

    test('fromJson usa cadena vacía si imagen_url es null', () {
      final producto = Producto.fromJson({
        "id": 2,
        "nombre": "Teclado Mecánico",
        "precio": 750,
        "stock": 30,
        "imagen_url": null,
      });

      expect(producto.imagenUrl, "");
      expect(producto.precio, 750.0);
      expect(producto.version, isNull);
    });
  });

  group('Modelo ItemCarrito', () {
    final producto = Producto(
      id: 3,
      nombre: "Auriculares Gamer",
      precio: 550.0,
      stock: 25,
      imagenUrl: '',
      version: "0000000000002713",
    );

    test('subtotal multiplica precio por cantidad', () {
      final item = ItemCarrito(producto: producto, cantidad: 2);
      expect(item.subtotal, 1100.0);
    });

    test('toJsonFactura incluye id y version para el control de concurrencia',
        () {
      final item = ItemCarrito(producto: producto, cantidad: 2);
      expect(item.toJsonFactura(), {
        "id": 3,
        "nombre": "Auriculares Gamer",
        "cantidad": 2,
        "precio_unitario": 550.0,
        "version": "0000000000002713",
      });
    });

    test('toJsonFactura omite version si el producto no la tiene', () {
      final sinVersion = Producto(
        id: 4,
        nombre: "In-ears KZ Pro",
        precio: 150.0,
        stock: 20,
        imagenUrl: '',
      );
      expect(ItemCarrito(producto: sinVersion).toJsonFactura(),
          isNot(contains("version")));
    });
  });

  testWidgets('La app arranca en la pantalla del carrito',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const TechStoreApp());
    await tester.pump();

    expect(find.text('TechStore 360 - Carrito SOA'), findsOneWidget);
    expect(find.text('Carrito de compras'), findsOneWidget);
    // Sin backend accesible, la UI muestra el estado de error, no un crash.
    expect(find.byType(TechStoreApp), findsOneWidget);
  });
}
