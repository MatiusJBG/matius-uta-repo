import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/product.dart';

class ProductApi {
  ProductApi({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static const Duration _timeout = Duration(seconds: 10);

  // GET /api/products
  Future<List<Product>> fetchProducts() async {
    try {
      final response = await _client
          .get(_uri(ApiConfig.productsPath))
          .timeout(_timeout);

      _ensureOk(response);

      final decoded = jsonDecode(response.body);
      if (decoded is! List) {
        throw const FormatException('Formato de datos no reconocido por el cliente.');
      }

      return decoded
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList();
    } on SocketException {
      throw Exception('No se pudo conectar con el servidor. Verifica que el backend esté en ejecución.');
    } on TimeoutException {
      throw Exception('El servidor tardó demasiado en responder. Intenta de nuevo.');
    } on http.ClientException catch (e) {
      throw Exception('Error de conexión con el backend: ${e.message}');
    }
  }

  // POST /api/products
  Future<void> createProduct(Product product) async {
    try {
      final response = await _client
          .post(
            _uri(ApiConfig.productsPath),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(product.toJson()),
          )
          .timeout(_timeout);

      _ensureOk(response);
    } on SocketException {
      throw Exception('No se pudo conectar con el servidor. Verifica que el backend esté en ejecución.');
    } on TimeoutException {
      throw Exception('Tiempo de espera agotado al intentar crear el producto.');
    } on http.ClientException catch (e) {
      throw Exception('Error de conexión con el backend: ${e.message}');
    }
  }

  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  void _ensureOk(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    // Intentar extraer el mensaje de error estructurado del backend
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic>) {
        final serverMessage = data['mensaje'] ?? data['error'];
        if (serverMessage != null && serverMessage.toString().trim().isNotEmpty) {
          throw Exception(serverMessage.toString());
        }
      }
    } on FormatException {
      // Si no es JSON, se usa el código de estado HTTP
    }

    if (response.statusCode == 503) {
      throw Exception('El servicio de base de datos no está disponible temporalmente.');
    } else if (response.statusCode == 404) {
      throw Exception('Recurso no encontrado.');
    } else if (response.statusCode == 400) {
      throw Exception('Los datos enviados no son válidos.');
    } else {
      throw Exception('Error en el servidor (${response.statusCode}).');
    }
  }
}
