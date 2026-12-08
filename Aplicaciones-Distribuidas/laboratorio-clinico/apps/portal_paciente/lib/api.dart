// Cliente de la API del laboratorio. Misma origen que la pagina (Nginx sirve la app y la API).
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiException implements Exception {
  ApiException(this.status, this.mensaje, [this.errores]);
  final int status;
  final String mensaje;
  final Map<String, dynamic>? errores;
  @override
  String toString() => mensaje;
}

/// Sesion del paciente: token JWT y datos del usuario. Se guarda en el navegador.
class Sesion extends ChangeNotifier {
  String? token;
  Map<String, dynamic>? usuario; // correo, nombre, rol, permisos
  bool lista = false;

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    final t = p.getString('token');
    if (t != null && !_vencido(t)) {
      token = t;
      usuario = jsonDecode(p.getString('usuario') ?? '{}') as Map<String, dynamic>;
    } else {
      await p.remove('token');
      await p.remove('usuario');
    }
    lista = true;
    notifyListeners();
  }

  Future<void> iniciar(String t, Map<String, dynamic> u) async {
    token = t;
    usuario = u;
    final p = await SharedPreferences.getInstance();
    await p.setString('token', t);
    await p.setString('usuario', jsonEncode(u));
    notifyListeners();
  }

  Future<void> cerrar() async {
    token = null;
    usuario = null;
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('usuario');
    notifyListeners();
  }

  static bool _vencido(String t) {
    try {
      final carga = jsonDecode(utf8.decode(base64Url.decode(base64Url.normalize(t.split('.')[1])))) as Map<String, dynamic>;
      return DateTime.fromMillisecondsSinceEpoch((carga['exp'] as int) * 1000).isBefore(DateTime.now());
    } catch (_) {
      return true;
    }
  }
}

class Api {
  Api(this.sesion);
  final Sesion sesion;
  static const _urlConfigurada = String.fromEnvironment('API_URL');
  String get base => _urlConfigurada.isEmpty ? Uri.base.origin : _urlConfigurada;

  Future<http.Response> _enviar(String metodo, String ruta, {Object? cuerpo, bool auth = true}) async {
    final cabeceras = <String, String>{'Content-Type': 'application/json', 'Accept': 'application/json, application/pdf'};
    if (auth && sesion.token != null) cabeceras['Authorization'] = 'Bearer ${sesion.token}';
    final uri = Uri.parse('$base$ruta');
    try {
      final c = cuerpo == null ? null : jsonEncode(cuerpo);
      final futuro = switch (metodo) {
        'GET' => http.get(uri, headers: cabeceras),
        'POST' => http.post(uri, headers: cabeceras, body: c),
        'PUT' => http.put(uri, headers: cabeceras, body: c),
        _ => throw ArgumentError(metodo),
      };
      final r = await futuro.timeout(const Duration(seconds: 20));
      if (r.statusCode == 401 && auth && sesion.token != null) {
        await sesion.cerrar(); // la sesion vencio
        throw ApiException(401, 'Su sesión expiró. Inicie sesión nuevamente.');
      }
      if (r.statusCode >= 400) {
        String mensaje = 'No se pudo completar la operación.';
        Map<String, dynamic>? errores;
        try {
          final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
          mensaje = (j['mensaje'] ?? mensaje) as String;
          errores = j['errores'] as Map<String, dynamic>?;
        } catch (_) {}
        throw ApiException(r.statusCode, mensaje, errores);
      }
      return r;
    } on ApiException {
      rethrow;
    } catch (_) {
      throw ApiException(0, 'No hay conexión con el servidor. Intente de nuevo en unos segundos.');
    }
  }

  dynamic _json(http.Response r) => jsonDecode(utf8.decode(r.bodyBytes));

  Future<void> login(String correo, String clave) async {
    final j = _json(await _enviar('POST', '/api/auth/login', cuerpo: {'correo': correo, 'password': clave}, auth: false)) as Map<String, dynamic>;
    final u = Map<String, dynamic>.from(j['usuario'] as Map);
    if (u['rol'] != 'PACIENTE') {
      throw ApiException(403, 'Esta aplicación es solo para pacientes. El personal usa el panel interno.');
    }
    await sesion.iniciar(j['token'] as String, u);
    try {
      final yo = _json(await _enviar('GET', '/api/auth/yo')) as Map<String, dynamic>;
      u['nombre'] = yo['nombre'];
      await sesion.iniciar(j['token'] as String, u);
    } catch (_) {}
  }

  Future<void> registro(Map<String, dynamic> datos) => _enviar('POST', '/api/auth/registro', cuerpo: datos, auth: false);

  Future<List<dynamic>> examenes() async => _json(await _enviar('GET', '/api/examenes', auth: false)) as List<dynamic>;
  Future<List<dynamic>> medicos() async => _json(await _enviar('GET', '/api/medicos')) as List<dynamic>;
  Future<List<dynamic>> franjas(String fecha) async => _json(await _enviar('GET', '/api/franjas?fecha=$fecha')) as List<dynamic>;

  Future<Map<String, dynamic>> reservar(int franja, int medico, List<int> examenes) async => _json(
      await _enviar('POST', '/api/citas', cuerpo: {'id_franja': franja, 'id_medico': medico, 'examenes': examenes})) as Map<String, dynamic>;

  Future<List<dynamic>> misCitas() async => _json(await _enviar('GET', '/api/citas/mias')) as List<dynamic>;
  Future<void> cancelarCita(int id) => _enviar('POST', '/api/citas/$id/cancelar');

  Future<Map<String, dynamic>> crearPago(int solicitud) async =>
      _json(await _enviar('POST', '/api/pagos', cuerpo: {'id_solicitud': solicitud})) as Map<String, dynamic>;
  /// Que pasarela usa el servidor y, con Stripe, la clave publicable (publica por diseno).
  Future<Map<String, dynamic>> configuracionPagos() async =>
      _json(await _enviar('GET', '/api/pagos/configuracion', auth: false)) as Map<String, dynamic>;
  /// Estado del pago; si sigue pendiente el servidor lo consulta a Stripe (no depende de que llegue el webhook).
  Future<String> estadoPago(int pago) async =>
      (_json(await _enviar('GET', '/api/pagos/$pago/estado')) as Map<String, dynamic>)['estado'] as String;
  Future<void> simularPago(int pago, String resultado) =>
      _enviar('POST', '/api/pagos/$pago/simular', cuerpo: {'resultado': resultado});

  Future<Map<String, dynamic>> resultados(int solicitud) async =>
      _json(await _enviar('GET', '/api/solicitudes/$solicitud/resultados')) as Map<String, dynamic>;

  Future<Uint8List> informePdf(int solicitud) async => (await _enviar('GET', '/api/solicitudes/$solicitud/informe.pdf')).bodyBytes;
}
