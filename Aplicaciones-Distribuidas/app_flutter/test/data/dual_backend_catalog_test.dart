import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:app_flutter/data/api_product_repository.dart';
import 'package:app_flutter/data/product_repository.dart';

const dotnetProduct = {
  'id': 1,
  'name': 'Producto',
  'price': 12.50,
  'stock': 3,
  'imageUrl': 'https://example.com/product.jpg',
  'isActive': false,
};
http.Response dotnet() => http.Response(jsonEncode([dotnetProduct]), 200);
http.Response flask() => http.Response(
  jsonEncode({
    'success': true,
    'data': [
      {
        'id': 1,
        'name': 'Producto',
        'price': 12.50,
        'stock': 3,
        'image_url': 'https://example.com/product.jpg',
        'is_active': true,
      },
    ],
  }),
  200,
);

void main() {
  test(
    'dos respuestas .NET conservan catálogo y sus campos en solo lectura',
    () async {
      var calls = 0;
      final repo = ApiProductRepository(
        'http://10.63.141.200:90/api/products',
        client: MockClient((request) async {
          expect(request.url.path, '/api/products');
          expect(request.method, 'GET');
          calls++;
          return dotnet();
        }),
      );
      addTearDown(repo.dispose);
      final products = await repo.fetchAll();
      expect(products.single.imageUrl, dotnetProduct['imageUrl']);
      expect(products.single.isActive, false);
      expect(repo.connectionMode, ConnectionMode.readOnly);
      expect(calls, 2);
    },
  );
  test(
    'alternancia .NET/Flask no produce desconexión ni pide health',
    () async {
      var calls = 0;
      final repo = ApiProductRepository(
        'http://10.63.141.200:90/api/products',
        client: MockClient((request) async {
          expect(request.url.path, '/api/products');
          expect(request.method, 'GET');
          return ++calls % 2 == 1 ? dotnet() : flask();
        }),
      );
      addTearDown(repo.dispose);
      for (var i = 0; i < 3; i++) {
        expect((await repo.fetchAll()).single.isActive, true);
        expect(repo.connectionMode, ConnectionMode.primary);
      }
      expect(calls, 6);
    },
  );
  test('caída y recuperación actualizan modo con formatos reales', () async {
    var online = false;
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/api/products',
      client: MockClient((_) async => online ? flask() : dotnet()),
    );
    addTearDown(repo.dispose);
    await repo.fetchAll();
    expect(repo.connectionMode, ConnectionMode.readOnly);
    online = true;
    await repo.fetchAll();
    expect(repo.connectionMode, ConnectionMode.primary);
    online = false;
    await repo.fetchAll();
    expect(repo.connectionMode, ConnectionMode.readOnly);
  });
  test('fallo secundario conserva una lectura válida', () async {
    var calls = 0;
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/api/products',
      client: MockClient(
        (_) async => ++calls == 1 ? dotnet() : http.Response('', 503),
      ),
    );
    addTearDown(repo.dispose);
    expect((await repo.fetchAll()).length, 1);
    expect(repo.connectionMode, ConnectionMode.readOnly);
  });
  test('fallo inicial de Flask (502) conmuta a .NET sin pasar por offline', () async {
    var calls = 0;
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/api/products',
      client: MockClient((_) async {
        calls++;
        // 1er intento da 502 (Flask caído)
        if (calls == 1) return http.Response('Bad Gateway', 502);
        // 2do intento responde .NET (activo)
        return dotnet();
      }),
    );
    addTearDown(repo.dispose);
    final products = await repo.fetchAll();
    expect(products.single.name, 'Producto');
    expect(repo.connectionMode, ConnectionMode.readOnly);
  });
  test('caída de ambos backends (Flask y .NET) activa ConnectionMode.offline', () async {
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/api/products',
      client: MockClient((_) async => http.Response('Service Unavailable', 503)),
    );
    addTearDown(repo.dispose);
    await expectLater(repo.fetchAll(), throwsA(isA<RepositoryException>()));
    expect(repo.connectionMode, ConnectionMode.offline);
  });
}
