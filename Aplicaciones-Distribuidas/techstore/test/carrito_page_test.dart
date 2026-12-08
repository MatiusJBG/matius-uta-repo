import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:techstore/models/factura_generada.dart';
import 'package:techstore/models/item_carrito.dart';
import 'package:techstore/models/producto.dart';
import 'package:techstore/pages/carrito_page.dart';
import 'package:techstore/services/api_service.dart';

int _secuenciaVersion = 0;

const String _xmlFactura = '''<?xml version="1.0" ?>
<Factura>
  <Detalle>
    <Producto>
      <Nombre>Laptop Lenovo</Nombre>
    </Producto>
  </Detalle>
  <Totales>
    <Total>1035.00</Total>
  </Totales>
  <Estado>Generada</Estado>
</Factura>
''';

Producto _producto({
  int id = 1,
  String nombre = 'Laptop Lenovo',
  double precio = 850.0,
  int stock = 10,
}) {
  _secuenciaVersion++;
  return Producto(
    id: id,
    nombre: nombre,
    precio: precio,
    stock: stock,
    imagenUrl: '',
    version: _secuenciaVersion.toString().padLeft(16, '0'),
  );
}

FacturaGenerada _factura({
  String archivo = 'facturas/F001-000010.xml',
  double total = 1035.0,
}) {
  return FacturaGenerada(
    mensaje: 'Compra realizada',
    numero: 'F001-000010',
    archivo: archivo,
    total: total,
    xml: _xmlFactura,
  );
}

class _ApiServiceFalso extends ApiService {
  _ApiServiceFalso({
    List<Producto>? productos,
    this.productosSiguientes,
    this.factura,
    this.errorAlGenerar,
    this.errorAlCargar,
    this.codigoError,
  }) : productos = productos ?? [];

  final List<Producto> productos;
  final List<Producto>? productosSiguientes;
  final FacturaGenerada? factura;
  final String? errorAlGenerar;
  final String? errorAlCargar;
  final String? codigoError;
  int intentosDeCarga = 0;
  int intentosDeVenta = 0;

  @override
  Future<List<Producto>> obtenerProductos() async {
    intentosDeCarga++;
    if (errorAlCargar != null) {
      throw ApiException(errorAlCargar!);
    }
    if (intentosDeCarga > 1 && productosSiguientes != null) {
      return productosSiguientes!;
    }
    return productos;
  }

  @override
  Future<FacturaGenerada> generarFactura(List<ItemCarrito> carrito) async {
    intentosDeVenta++;
    if (errorAlGenerar != null) {
      throw ApiException(
        errorAlGenerar!,
        codigo: codigoError,
        statusCode: codigoError == null ? 400 : 409,
      );
    }
    return factura ?? _factura();
  }
}

Future<void> _montar(WidgetTester tester, ApiService servicio) async {
  tester.view.physicalSize = const Size(1920, 1080);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(home: CarritoPage(apiService: servicio)),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('muestra los productos que devuelve la API', (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(productos: [
        _producto(),
        _producto(id: 2, nombre: 'Mouse Logitech', precio: 25.0),
      ]),
    );

    expect(find.text('Laptop Lenovo'), findsOneWidget);
    expect(find.text('Mouse Logitech'), findsOneWidget);
    expect(find.text('Precio: \$850.00 | Stock: 10'), findsOneWidget);
    expect(find.text('No hay productos en el carrito.'), findsOneWidget);
  });

  testWidgets('muestra error y permite reintentar si falla la carga',
      (tester) async {
    final servicio = _ApiServiceFalso(errorAlCargar: 'Sin conexión con la API');
    await _montar(tester, servicio);

    expect(find.textContaining('Sin conexión con la API'), findsWidgets);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(servicio.intentosDeCarga, 1);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(servicio.intentosDeCarga, 2);
  });

  testWidgets('agregar productos actualiza subtotal, IVA y total',
      (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(productos: [
        _producto(),
        _producto(id: 2, nombre: 'Mouse Logitech', precio: 25.0),
      ]),
    );

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).last);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).last);
    await tester.pump();

    expect(find.text('Subtotal: \$900.00'), findsOneWidget);
    expect(find.text('IVA 15%: \$135.00'), findsOneWidget);
    expect(find.text('Total: \$1035.00'), findsOneWidget);
  });

  testWidgets('no permite superar el stock disponible', (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(productos: [_producto(stock: 1)]),
    );

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();

    expect(find.text('No existe stock suficiente'), findsOneWidget);
    expect(find.text('Subtotal: \$850.00'), findsOneWidget);
  });

  testWidgets('quitar y limpiar el carrito reinician los totales',
      (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(productos: [_producto()]),
    );

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    expect(find.text('Subtotal: \$1700.00'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.remove_circle_outline));
    await tester.pump();
    expect(find.text('Subtotal: \$850.00'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.delete));
    await tester.pump();
    expect(find.text('Subtotal: \$0.00'), findsOneWidget);
    expect(find.text('No hay productos en el carrito.'), findsOneWidget);
  });

  testWidgets('comprar muestra "Compra realizada" y la factura XML',
      (tester) async {
    final servicio = _ApiServiceFalso(
      productos: [_producto()],
      factura: _factura(archivo: 'facturas/F001-000010.xml', total: 1035.0),
    );
    await _montar(tester, servicio);

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();

    // Tercer panel: título y XML generado visible.
    expect(find.text('Factura XML'), findsOneWidget);
    expect(find.textContaining('<Factura>'), findsOneWidget);
    expect(find.textContaining('<Total>1035.00</Total>'), findsOneWidget);
    // Confirmación de compra (SnackBar) con la ruta del archivo.
    expect(find.textContaining('Compra realizada'), findsWidgets);
    expect(find.textContaining('facturas/F001-000010.xml'), findsWidgets);
    // Carrito vacío y catálogo recargado
    expect(find.text('No hay productos en el carrito.'), findsOneWidget);
    expect(servicio.intentosDeCarga, 2);
  });

  testWidgets('comprar sin productos muestra un mensaje de error',
      (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(productos: [_producto()]),
    );

    await tester.tap(find.text('Comprar'));
    await tester.pump();

    expect(
      find.text('Debe agregar al menos un producto al carrito.'),
      findsOneWidget,
    );
  });

  testWidgets('un 409 de concurrencia refresca el catálogo y avisa',
      (tester) async {
    final servicio = _ApiServiceFalso(
      productos: [_producto()],
      errorAlGenerar: 'El producto cambió desde que se agregó al carrito.',
      codigoError: 'CONFLICTO_VERSION',
    );
    await _montar(tester, servicio);

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('El producto cambió desde que se agregó'),
      findsOneWidget,
    );
    expect(servicio.intentosDeCarga, 2);
  });

  testWidgets('al refrescar reasocia el carrito al stock/version vigente',
      (tester) async {
    final servicio = _ApiServiceFalso(
      productos: [
        _producto(stock: 10),
        _producto(id: 2, nombre: 'Mouse Logitech', precio: 25.0, stock: 10),
      ],
      // Tras el conflicto: el producto 1 queda con stock 1 y el 2 desaparece.
      productosSiguientes: [_producto(id: 1, stock: 1)],
      errorAlGenerar: 'El producto cambió desde que se agregó al carrito.',
      codigoError: 'CONFLICTO_VERSION',
    );
    await _montar(tester, servicio);

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_shopping_cart).last);
    await tester.pump();
    expect(find.text('Subtotal: \$1725.00'), findsOneWidget);

    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();

    // Cantidad recortada al stock nuevo (1) y el producto agotado se descarta.
    expect(find.text('Subtotal: \$850.00'), findsOneWidget);
    expect(find.text('Mouse Logitech'), findsNothing);
    expect(servicio.intentosDeCarga, 2);
  });

  testWidgets('muestra el error del backend al comprar', (tester) async {
    await _montar(
      tester,
      _ApiServiceFalso(
        productos: [_producto()],
        errorAlGenerar: 'Error 400: Datos inválidos',
      ),
    );

    await tester.tap(find.byIcon(Icons.add_shopping_cart).first);
    await tester.pump();
    await tester.tap(find.text('Comprar'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Datos inválidos'), findsOneWidget);
  });
}
