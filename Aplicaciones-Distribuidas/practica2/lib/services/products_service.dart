import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:practica2/models/products.dart';

class ConflictException implements Exception {
  final String message;
  ConflictException(this.message);

  @override
  String toString() => message;
}

class ProductService {
  final String url = "http://10.79.31.232:5015/api/Productos";

  Future<List<Products>> getProducts() async {
    try {
      final response = await http.get(Uri.parse(url));

      if (response.statusCode == 200) {
        List datos = jsonDecode(response.body);
        return datos.map((item) => Products.fromJson(item)).toList();
      } else {
        throw Exception(_parseErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Error de red al cargar productos: $e');
    }
  }

  Future<Products> getProductById(String id) async {
    try {
      final response = await http.get(Uri.parse('$url/$id'));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return Products.fromJson(data);
      } else {
        throw Exception(_parseErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Error de red al cargar el producto: $e');
    }
  }

  Future<void> createProduct(Products product) async {
    try {
      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(product.toJson()),
      );
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception(_parseErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Error de red al crear el producto: $e');
    }
  }

  Future<void> updateProduct(Products product) async {
    try {
      final response = await http.put(
        Uri.parse('$url/${product.id}'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(product.toJson()),
      );

      if (response.statusCode == 409) {
        throw ConflictException(_parseErrorMessage(response));
      } else if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        throw Exception(_parseErrorMessage(response));
      }
    } on ConflictException {
      rethrow;
    } catch (e) {
      throw Exception('Error al actualizar producto: $e');
    }
  }

  Future<void> deleteProduct(String id) async {
    try {
      final response = await http.delete(Uri.parse('$url/$id'));

      if (response.statusCode != 200 &&
          response.statusCode != 201 &&
          response.statusCode != 204) {
        throw Exception(_parseErrorMessage(response));
      }
    } catch (e) {
      throw Exception('Error al eliminar producto: $e');
    }
  }

  String _parseErrorMessage(http.Response response) {
    if (response.statusCode == 500) {
      return 'Ocurrió un error inesperado en el servidor. Por favor, intente más tarde.';
    }

    try {
      final decoded = jsonDecode(response.body);

      // Controlar errores de validación de ASP.NET (BadRequest 400)
      if (response.statusCode == 400 &&
          decoded is Map &&
          decoded.containsKey('errors')) {
        return 'Los datos enviados son inválidos. Por favor, verifique el formulario.';
      }

      if (decoded is Map && decoded.containsKey('message')) {
        return decoded['message'];
      }

      return 'Error ${response.statusCode}: No se pudo procesar la solicitud.';
    } catch (_) {
      // Si no es JSON pero hay texto (ej. 409 text/plain)
      if (response.body.isNotEmpty && response.body.length < 200) {
        return response.body;
      }
      return 'Error ${response.statusCode}: Ocurrió un problema de comunicación.';
    }
  }
}
