import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:techstore/models/factura_generada.dart';
import 'package:techstore/models/item_carrito.dart';
import 'package:techstore/models/producto.dart';
import 'package:techstore/services/api_service.dart';

const String _xmlFactura = '''<?xml version="1.0" ?>
<Factura>
  <Cabecera>
    <Numero>F001-000010</Numero>
  </Cabecera>
  <Totales>
    <Subtotal>50.00</Subtotal>
    <IVA>7.50</IVA>
    <Total>57.50</Total>
  </Totales>
  <Estado>Generada</Estado>
</Factura>
''';

void main() {
  group('ApiService.urlImagen', () {
    test('resuelve rutas relativas contra baseUrl', () {
      expect(
        ApiService.urlImagen("/static/imagenes/mouse.jpg"),
        "${ApiService.baseUrl}/static/imagenes/mouse.jpg",
      );
    });

    test('deja intactas las URLs absolutas y las vacías', () {
      expect(
        ApiService.urlImagen("https://ejemplo.com/mouse.jpg"),
        "https://ejemplo.com/mouse.jpg",
      );
      expect(ApiService.urlImagen(""), "");
    });

    test('apunta siempre a la IP de la máquina del servidor (nunca localhost)',
        () {
      expect(ApiService.baseUrl, "http://10.79.22.245:5000");
      expect(ApiService.baseUrl, contains(ApiService.servidorApi));
      expect(ApiService.baseUrl, isNot(contains("localhost")));
      expect(ApiService.baseUrl, isNot(contains("127.0.0.1")));
    });
  });

  group('ApiService.obtenerProductos', () {
    test('devuelve la lista parseada con la imagen resuelta', () async {
      final cliente = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url.path, '/api/productos');
        return http.Response(
          jsonEncode([
            {
              "id": 1,
              "nombre": "Mouse Inalámbrico",
              "precio": 250.0,
              "stock": 50,
              "imagen_url": "/static/imagenes/mouse.jpg",
              "version": "0000000000002711",
            },
          ]),
          200,
          headers: {"content-type": "application/json"},
        );
      });

      final productos = await ApiService(cliente: cliente).obtenerProductos();

      expect(productos, hasLength(1));
      expect(productos.first.nombre, 'Mouse Inalámbrico');
      expect(productos.first.precio, 250.0);
      expect(productos.first.version, '0000000000002711');
      expect(
        productos.first.imagenUrl,
        "${ApiService.baseUrl}/static/imagenes/mouse.jpg",
      );
    });

    test('lanza ApiException cuando el status no es 200', () async {
      final cliente = MockClient((_) async => http.Response('boom', 500));

      expect(
        ApiService(cliente: cliente).obtenerProductos(),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('ApiService.generarFactura', () {
    final producto = Producto(
      id: 2,
      nombre: 'Mouse Logitech',
      precio: 25.0,
      stock: 20,
      imagenUrl: '',
      version: '0000000000002712',
    );

    test('envía id y version y parsea el XML + cabeceras de la factura',
        () async {
      late Map<String, dynamic> cuerpo;
      final cliente = MockClient((request) async {
        expect(request.method, 'POST');
        expect(request.url.path, '/api/factura');
        expect(request.headers['Accept'], 'application/xml');
        cuerpo = jsonDecode(request.body) as Map<String, dynamic>;
        return http.Response.bytes(
          utf8.encode(_xmlFactura),
          200,
          headers: {
            "content-type": "application/xml; charset=utf-8",
            "x-factura-archivo": "facturas/F001-000010.xml",
            "x-factura-numero": "F001-000010",
            "x-factura-total": "57.50",
            "x-compra-mensaje": "Compra realizada",
          },
        );
      });

      final factura = await ApiService(cliente: cliente).generarFactura([
        ItemCarrito(producto: producto, cantidad: 2),
      ]);

      expect(factura, isA<FacturaGenerada>());
      expect(factura.mensaje, 'Compra realizada');
      expect(factura.numero, 'F001-000010');
      expect(factura.archivo, 'facturas/F001-000010.xml');
      expect(factura.total, 57.5);
      expect(factura.xml, contains('<Total>57.50</Total>'));
      expect(cuerpo['numero'], 'F001-000010');
      expect((cuerpo['cliente'] as Map)['cedula_ruc'], '1804567890');
      expect((cuerpo['productos'] as List).first, {
        "id": 2,
        "nombre": "Mouse Logitech",
        "cantidad": 2,
        "precio_unitario": 25.0,
        "version": "0000000000002712",
      });
    });

    test('propaga el código y mensaje del conflicto 409', () async {
      final cliente = MockClient(
        (_) async => http.Response(
          jsonEncode({
            "estado": "conflicto",
            "mensaje": "El producto cambió.",
            "errores": [
              {
                "campo": "productos",
                "error": "El producto cambió desde que se agregó al carrito.",
                "codigo": "CONFLICTO_VERSION",
              }
            ],
          }),
          409,
          headers: {"content-type": "application/json"},
        ),
      );

      expect(
        ApiService(cliente: cliente).generarFactura([
          ItemCarrito(producto: producto),
        ]),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 409)
              .having((e) => e.codigo, 'codigo', 'CONFLICTO_VERSION')
              .having(
                (e) => e.mensaje,
                'mensaje',
                contains('El producto cambió desde que se agregó'),
              ),
        ),
      );
    });

    test('usa el mensaje genérico si el cuerpo del error no es JSON', () async {
      final cliente = MockClient((_) async => http.Response('boom', 500));

      expect(
        ApiService(cliente: cliente).generarFactura([
          ItemCarrito(producto: producto),
        ]),
        throwsA(
          isA<ApiException>().having(
            (e) => e.mensaje,
            'mensaje',
            contains('Error 500'),
          ),
        ),
      );
    });
  });
}
