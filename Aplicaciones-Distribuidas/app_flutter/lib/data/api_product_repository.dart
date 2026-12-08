import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/product.dart';
import 'product_repository.dart';

/// All operations go through the virtual IP. Writes are never retried.
class ApiProductRepository extends ProductRepository {
  ApiProductRepository(
    String collectionUrl, {
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 8),
  }) : _collection = Uri.parse(collectionUrl),
       _client = client ?? http.Client() {
    if (!_collection.hasAuthority ||
        !['https', 'http'].contains(_collection.scheme) ||
        _collection.hasQuery ||
        _collection.hasFragment) {
      throw ArgumentError(
        'PRODUCTS_API_URL debe ser una URL HTTP o HTTPS de la colección.',
      );
    }
  }

  Uri _collection;
  bool _resolved = false;
  int _writeEpoch = 0;
  final http.Client _client;
  final Duration requestTimeout;
  ConnectionMode _mode = ConnectionMode.connecting;
  bool _disposed = false;
  bool _readOnly = false;

  @override
  ConnectionMode get connectionMode => _mode;
  @override
  bool get monitorsConnection => true;

  void _setMode(ConnectionMode value) {
    if (_disposed || _mode == value) return;
    _mode = value;
    notifyListeners();
  }

  Uri _item(int id) => _collection.replace(
    path: '${_collection.path.replaceFirst(RegExp(r'/+$'), '')}/$id',
  );

  Future<http.Response> _send(
    String method,
    Uri uri, [
    Product? product,
  ]) async {
    final request = http.Request(method, uri)
      ..followRedirects = false
      ..headers['Accept'] = 'application/json';
    if (product != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(product.toJson(creating: product.id == 0));
    }
    try {
      return await (() async {
        final stream = await _client.send(request);
        return http.Response.fromStream(stream);
      })().timeout(requestTimeout);
    } on TimeoutException {
      throw const ServiceUnavailableException(
        'El servidor tarda en responder. Intentaremos reconectar automáticamente.',
      );
    } on http.ClientException {
      throw const ServiceUnavailableException(
        'No se pudo conectar con el servidor. Intentaremos reconectar automáticamente.',
      );
    }
  }

  // A successful GET alone cannot distinguish Flask from the read-only service.
  // Nginx may expose X-Read-Only; standard Allow metadata is also supported.
  bool _readCapabilities(http.Response response) {
    final flag = response.headers['x-read-only']?.trim().toLowerCase();
    if (flag == 'true' || flag == '1' || flag == 'false' || flag == '0') {
      _readOnly = flag == 'true' || flag == '1';
      return true;
    }
    final allow = response.headers['allow'];
    if (allow != null && allow.isNotEmpty) {
      final methods = allow
          .toUpperCase()
          .split(',')
          .map((s) => s.trim())
          .toSet();
      if (methods.contains('GET')) {
        _readOnly = !methods.contains('POST');
        return true;
      }
    }
    return false;
  }

  Map<String, dynamic> _body(http.Response response) {
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map<String, dynamic> || body['success'] != true) {
      throw const FormatException('Invalid envelope');
    }
    return body;
  }

  void _checkStatus(http.Response response, {bool writing = false}) {
    final status = response.statusCode;
    if (writing && (status == 405 || status == 501)) {
      _readOnly = true;
      _setMode(ConnectionMode.readOnly);
      throw const RepositoryException(
        'El servidor está temporalmente en modo de solo lectura. Puedes consultar el catálogo, pero no modificarlo.',
      );
    }
    if (status == 409 || status == 412) throw const ConflictException();
    if (status == 401 || status == 403) {
      throw const RepositoryException(
        'No tienes permiso para realizar esta acción. Solicita acceso al administrador.',
      );
    }
    if (status == 404) {
      throw RepositoryException(
        writing
            ? 'El producto ya no está disponible. El catálogo se actualizará automáticamente.'
            : 'No se encontró el catálogo en la dirección configurada. Contacta al administrador.',
      );
    }
    if (status == 400 || status == 422) {
      throw const RepositoryException(
        'No se pudieron aceptar los datos. Revisa el nombre, el precio y las existencias.',
      );
    }
    if (status == 429) {
      throw const RepositoryException(
        'Hay demasiadas solicitudes. Espera unos segundos antes de continuar.',
      );
    }
    if (status >= 500 || status == 408) {
      throw const ServiceUnavailableException(
        'El servidor no está disponible. Intentaremos reconectar automáticamente.',
      );
    }
    if (status < 200 || status >= 300) {
      throw const RepositoryException(
        'No se pudo completar la solicitud. Contacta al administrador si el problema continúa.',
      );
    }
  }

  @override
  Future<List<Product>> fetchAll() async {
    final epoch = _writeEpoch;
    try {
      var target = _collection;
      http.Response? response;
      Object? lastError;

      // Cuando Flask cae, Nginx puede devolver 502/503 en los intentos que se
      // enrutan a Flask. Reintentamos hasta 3 veces para permitir que el proxy
      // enrute al backend de contingencia (.NET) antes de declarar caída total.
      for (var attempt = 0; attempt < 3; attempt++) {
        try {
          var res = await _send('GET', target);
          if (!_resolved && (res.statusCode == 404 || _isHealth(res))) {
            target = Uri.parse(
              '${_collection.toString().replaceFirst(RegExp(r'/+$'), '')}/api/products',
            );
            res = await _send('GET', target);
          }
          if (res.statusCode >= 500 || res.statusCode == 408) {
            lastError = ServiceUnavailableException(
              'El servidor no está disponible (${res.statusCode}). Intentaremos reconectar automáticamente.',
            );
            if (attempt < 2) {
              await Future<void>.delayed(const Duration(milliseconds: 150));
              continue;
            }
          }
          _checkStatus(res);
          response = res;
          break;
        } on ServiceUnavailableException catch (e) {
          lastError = e;
          if (attempt < 2) {
            await Future<void>.delayed(const Duration(milliseconds: 150));
            continue;
          }
        }
      }

      if (response == null) {
        if (lastError is RepositoryException) throw lastError;
        throw const ServiceUnavailableException(
          'No se pudo conectar con el servidor. Intentaremos reconectar automáticamente.',
        );
      }

      var catalog = _decodeCatalog(response);
      _collection = target;
      _resolved = true;
      if (epoch != _writeEpoch) return catalog.products;
      if (!_readCapabilities(response)) {
        _readOnly = !catalog.writable;
        // The VIP can alternate between the two backends even with Flask up.
        // Confirm a .NET-only result with one additional GET to the same VIP.
        // Never retry a mutation or use another server address.
        if (_readOnly) {
          try {
            final secondResponse = await _send('GET', _collection);
            _checkStatus(secondResponse);
            final second = _decodeCatalog(secondResponse);
            if (epoch != _writeEpoch) return catalog.products;
            catalog = second;
            if (!_readCapabilities(secondResponse)) {
              _readOnly = !second.writable;
            }
          } on RepositoryException {
            // Preserve the valid first catalog in read-only mode.
          } on FormatException {
            // A bad secondary reply must not discard a valid first read.
          } on TypeError {
            // A malformed product in the secondary reply is not a disconnection.
          }
        }
      }
      if (epoch == _writeEpoch) {
        _setMode(_readOnly ? ConnectionMode.readOnly : ConnectionMode.primary);
      }
      return catalog.products;
    } on RepositoryException {
      if (epoch == _writeEpoch) _setMode(ConnectionMode.offline);
      rethrow;
    } catch (_) {
      if (epoch == _writeEpoch) _setMode(ConnectionMode.offline);
      throw const RepositoryException(
        'No pudimos leer los productos recibidos. Volveremos a intentarlo automáticamente.',
      );
    }
  }

  bool _isHealth(http.Response response) {
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      return body is Map<String, dynamic> &&
          (body['status'] == 'online' || body['status'] == 'error') &&
          !body.containsKey('data');
    } catch (_) {
      return false;
    }
  }

  /// Flask uses an envelope and snake_case; .NET returns a camelCase array.
  /// These are the two contracts verified on this deployment, not a general
  /// assumption about arbitrary APIs. Explicit gateway capabilities take priority.
  ({List<Product> products, bool writable}) _decodeCatalog(
    http.Response response,
  ) {
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    final bool writable;
    final List<dynamic> data;
    if (json is List<dynamic>) {
      writable = false;
      data = json;
    } else if (json is Map<String, dynamic> &&
        json['success'] == true &&
        json['data'] is List<dynamic>) {
      writable = true;
      data = json['data'] as List<dynamic>;
    } else {
      throw const FormatException('Invalid catalog');
    }
    return (
      products: data
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList(),
      writable: writable,
    );
  }

  Future<http.Response> _write(
    String method,
    Uri uri, [
    Product? product,
  ]) async {
    if (_mode != ConnectionMode.primary) {
      throw const RepositoryException(
        'El catálogo está temporalmente en modo de solo lectura.',
      );
    }
    _writeEpoch++;
    try {
      final response = await _send(method, uri, product);
      _readCapabilities(response);
      _checkStatus(response, writing: true);
      return response;
    } on ServiceUnavailableException {
      _readOnly = true;
      _setMode(ConnectionMode.readOnly);
      throw const UnconfirmedWriteException();
    }
  }

  @override
  Future<Product> save(Product product) async {
    final response = await _write(
      product.id == 0 ? 'POST' : 'PUT',
      product.id == 0 ? _collection : _item(product.id),
      product,
    );
    try {
      return Product.fromJson(_body(response)['data'] as Map<String, dynamic>);
    } catch (_) {
      throw const UnconfirmedWriteException();
    }
  }

  @override
  Future<void> delete(int id) async {
    final response = await _write('DELETE', _item(id));
    try {
      _body(response);
    } catch (_) {
      throw const UnconfirmedWriteException();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _client.close();
    super.dispose();
  }
}
