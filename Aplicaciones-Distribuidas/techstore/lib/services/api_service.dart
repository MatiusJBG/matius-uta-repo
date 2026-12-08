import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/producto.dart';
import '../models/item_carrito.dart';
import '../models/factura_generada.dart';

/// Error devuelto por la API (validación 400 o conflicto 409).
class ApiException implements Exception {
  ApiException(this.mensaje, {this.codigo, this.statusCode});

  final String mensaje;
  final String? codigo;
  final int? statusCode;

  bool get esConflicto => statusCode == 409;

  @override
  String toString() => mensaje;
}

class ApiService {
  // IP de la máquina donde corre la API (servidor de la práctica).
  static const String servidorApi = "10.79.22.245";

  /// URL base de la API.
  ///
  /// Siempre apunta a la IP de la máquina del servidor; nunca a localhost.
  /// Si la IP cambia, se actualiza aquí o al compilar:
  ///   flutter run --dart-define=API_BASE_URL=http://192.168.1.50:5000
  static const String baseUrl = String.fromEnvironment(
    "API_BASE_URL",
    defaultValue: "http://10.79.22.245:5000",
  );

  final http.Client _cliente;

  // Permite inyectar un cliente HTTP (por ejemplo MockClient) en las pruebas.
  ApiService({http.Client? cliente}) : _cliente = cliente ?? http.Client();

  /// Convierte una ruta de imagen relativa (`/static/...`) en URL absoluta.
  static String urlImagen(String ruta) {
    if (ruta.isEmpty) return "";
    if (ruta.startsWith("http://") || ruta.startsWith("https://")) return ruta;
    return ruta.startsWith("/") ? "$baseUrl$ruta" : "$baseUrl/$ruta";
  }

  Future<List<Producto>> obtenerProductos() async {
    final url = Uri.parse("$baseUrl/api/productos");
    final response = await _cliente.get(url);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((item) {
        final producto = Producto.fromJson(item);
        return producto.conImagen(urlImagen(producto.imagenUrl));
      }).toList();
    } else {
      throw ApiException(
        "Error ${response.statusCode}: No se pudieron obtener los productos.",
        statusCode: response.statusCode,
      );
    }
  }

  /// Registra la compra. El backend guarda la factura en disco y devuelve el XML
  /// (con la ruta del archivo en la cabecera `X-Factura-Archivo`).
  Future<FacturaGenerada> generarFactura(List<ItemCarrito> carrito) async {
    final url = Uri.parse("$baseUrl/api/factura");

    final datosCompra = {
      "numero": "F001-000010",
      "fecha": "2026-11-04",
      "cliente": {
        "nombre": "Ana López",
        "cedula_ruc": "1804567890",
        "correo": "ana@email.com",
        "direccion": "Ambato, Ecuador",
      },
      "productos": carrito.map((item) => item.toJsonFactura()).toList(),
    };

    final response = await _cliente.post(
      url,
      headers: {
        "Content-Type": "application/json",
        "Accept": "application/xml",
      },
      body: jsonEncode(datosCompra),
    );

    if (response.statusCode == 200) {
      return FacturaGenerada(
        mensaje: response.headers["x-compra-mensaje"] ?? "Compra realizada",
        numero:
            response.headers["x-factura-numero"] ??
            datosCompra["numero"].toString(),
        archivo: response.headers["x-factura-archivo"] ?? "",
        total:
            double.tryParse(response.headers["x-factura-total"] ?? "") ?? 0.0,
        xml: utf8.decode(response.bodyBytes),
      );
    }

    final cuerpo = utf8.decode(response.bodyBytes);
    final detalle = _detallesError(cuerpo);
    throw ApiException(
      detalle.mensaje ?? "Error ${response.statusCode}: $cuerpo",
      codigo: detalle.codigo,
      statusCode: response.statusCode,
    );
  }

  /// Extrae mensaje y código del JSON de error del backend.
  ///
  /// Formato esperado: `{"mensaje": "...", "errores": [{"error", "codigo"}]}`.
  ({String? mensaje, String? codigo}) _detallesError(String cuerpo) {
    try {
      final datos = jsonDecode(cuerpo);
      if (datos is! Map) return (mensaje: null, codigo: null);

      final errores = datos["errores"];
      if (errores is List && errores.isNotEmpty && errores.first is Map) {
        final primero = errores.first as Map;
        return (
          mensaje: primero["error"]?.toString() ?? datos["mensaje"]?.toString(),
          codigo: primero["codigo"]?.toString(),
        );
      }
      return (mensaje: datos["mensaje"]?.toString(), codigo: null);
    } on FormatException {
      return (mensaje: null, codigo: null);
    }
  }
}
