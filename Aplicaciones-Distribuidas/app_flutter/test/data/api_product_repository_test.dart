import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:app_flutter/data/api_product_repository.dart';
import 'package:app_flutter/data/product_repository.dart';
import 'package:app_flutter/domain/product.dart';

const data = {
  'id': 1,
  'name': 'Producto',
  'price': 19.99,
  'stock': 2,
  'description': null,
  'image_url': null,
  'is_active': true,
};
http.Response catalog({bool readOnly = false}) => http.Response(
  jsonEncode({
    'success': true,
    'data': [data],
  }),
  200,
  headers: {'x-read-only': '$readOnly'},
);

void main() {
  test('usa la colección pública y el contrato de Flask sin Version', () async {
    final methods = <String>[];
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/productos/',
      client: MockClient((request) async {
        methods.add(request.method);
        if (request.method == 'GET') {
          expect(request.url.path, '/productos/');
          return catalog();
        }
        expect(request.url.path, '/productos/1');
        if (request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['name'], 'Producto');
          expect(body['price'], '19.99');
          expect(body.containsKey('Version'), isFalse);
          return http.Response(
            jsonEncode({'success': true, 'data': data}),
            200,
          );
        }
        return http.Response('{"success":true}', 200);
      }),
    );
    addTearDown(repo.dispose);
    final product = (await repo.fetchAll()).single;
    expect(product.priceCents, 1999);
    await repo.save(product);
    await repo.delete(product.id);
    expect(methods, ['GET', 'PUT', 'DELETE']);
  });

  test('resuelve el prefijo del proxy si su raíz devuelve health', () async {
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/productos/',
      client: MockClient((request) async {
        if (request.url.path == '/productos/') {
          return http.Response('{"status":"online"}', 200);
        }
        expect(request.url.path, '/productos/api/products');
        return catalog();
      }),
    );
    addTearDown(repo.dispose);
    expect((await repo.fetchAll()).single.id, 1);
  });

  test('solo lectura se recupera con metadatos del proxy', () async {
    var readOnly = true;
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/productos/',
      client: MockClient((_) async => catalog(readOnly: readOnly)),
    );
    addTearDown(repo.dispose);
    await repo.fetchAll();
    expect(repo.connectionMode, ConnectionMode.readOnly);
    await expectLater(repo.delete(1), throwsA(isA<RepositoryException>()));
    readOnly = false;
    await repo.fetchAll();
    expect(repo.connectionMode, ConnectionMode.primary);
  });

  test(
    'un cambio interrumpido no se repite ni expone errores internos',
    () async {
      var writes = 0;
      final repo = ApiProductRepository(
        'http://10.63.141.200:90/productos/',
        client: MockClient((request) async {
          if (request.method == 'GET') return catalog();
          writes++;
          return http.Response('{"error":"SQL connection secret"}', 503);
        }),
      );
      addTearDown(repo.dispose);
      await repo.fetchAll();
      await expectLater(
        repo.save(Product.fromJson(data)),
        throwsA(isA<UnconfirmedWriteException>()),
      );
      expect(writes, 1);
      expect(repo.connectionMode, ConnectionMode.readOnly);
    },
  );

  test('rechaza una respuesta inválida sin datos de sustitución', () async {
    final repo = ApiProductRepository(
      'http://10.63.141.200:90/productos/',
      client: MockClient((_) async => http.Response('{}', 200)),
    );
    addTearDown(repo.dispose);
    await expectLater(repo.fetchAll(), throwsA(isA<RepositoryException>()));
    expect(repo.connectionMode, ConnectionMode.offline);
  });
}
