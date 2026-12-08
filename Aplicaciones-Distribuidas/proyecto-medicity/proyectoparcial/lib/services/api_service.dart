import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/consulta_general.dart';
import '../models/paciente.dart';
import '../models/vista_general_doctor.dart';
import '../models/dto_models.dart';

class ApiResponse<T> {
  final bool success;
  final T? data;
  final String message;

  ApiResponse({
    required this.success,
    this.data,
    required this.message,
  });
}

class ApiService {
  final ApiConfig _config = ApiConfig();
  final Duration _timeout = const Duration(seconds: 12);

  Map<String, String> get _headers => {
        'Content-Type': 'application/json; charset=UTF-8',
        'Accept': 'application/json',
      };

  // Test de Conectividad con el Backend
  Future<bool> testConnection() async {
    try {
      final response = await http
          .get(Uri.parse(_config.viewUrl), headers: _headers)
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // 1. GET: Vista General (api/medicity/distribuida/view)
  Future<ApiResponse<List<ConsultaGeneral>>> getConsultaGeneral() async {
    try {
      final url = Uri.parse(_config.viewUrl);
      final response = await http.get(url, headers: _headers).timeout(_timeout);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        final list = jsonList.map((item) => ConsultaGeneral.fromJson(item)).toList();
        return ApiResponse(success: true, data: list, message: 'Consultas cargadas correctamente');
      } else {
        return ApiResponse(
          success: false,
          message: 'Error al consultar datos (${response.statusCode})',
        );
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'No se pudo conectar con el servidor central. Verifique que el servicio esté activo.',
      );
    } on TimeoutException {
      return ApiResponse(
        success: false,
        message: 'Tiempo de espera agotado al consultar el servidor central.',
      );
    } catch (e) {
      return ApiResponse(success: false, message: 'Error de comunicación: $e');
    }
  }

  // 2. GET: Vista General de Pacientes (api/medicity/distribuida/general-pacientes)
  Future<ApiResponse<List<Paciente>>> getVistaGeneralPacientes() async {
    try {
      final url = Uri.parse(_config.generalPacientesUrl);
      final response = await http.get(url, headers: _headers).timeout(_timeout);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        final list = jsonList.map((item) => Paciente.fromJson(item)).toList();
        return ApiResponse(success: true, data: list, message: 'Pacientes cargados con éxito');
      } else {
        return ApiResponse(
          success: false,
          message: 'Error al consultar pacientes (${response.statusCode})',
        );
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Sin conexión con el servidor central.',
      );
    } on TimeoutException {
      return ApiResponse(success: false, message: 'Tiempo de espera agotado.');
    } catch (e) {
      return ApiResponse(success: false, message: 'Error de conexión: $e');
    }
  }

  // 3. GET: Vista General de Doctores (api/medicity/distribuida/general-doctores)
  Future<ApiResponse<List<VistaGeneralDoctor>>> getVistaGeneralDoctores() async {
    try {
      final url = Uri.parse(_config.generalDoctoresUrl);
      final response = await http.get(url, headers: _headers).timeout(_timeout);

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = json.decode(response.body);
        final list = jsonList.map((item) => VistaGeneralDoctor.fromJson(item)).toList();
        return ApiResponse(success: true, data: list, message: 'Doctores cargados con éxito');
      } else {
        return ApiResponse(
          success: false,
          message: 'Error al consultar especialistas (${response.statusCode})',
        );
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'Sin conexión con el servidor central.',
      );
    } on TimeoutException {
      return ApiResponse(success: false, message: 'Tiempo de espera agotado.');
    } catch (e) {
      return ApiResponse(success: false, message: 'Error de conexión: $e');
    }
  }

  // 4. POST: Insertar Doctor (api/medicity/distribuida/sp_doctor)
  Future<ApiResponse<String>> insertarDoctor(DoctorCrearDto dto) async {
    try {
      final url = Uri.parse(_config.doctorSpUrl);
      final response = await http
          .post(url, headers: _headers, body: json.encode(dto.toJson()))
          .timeout(_timeout);

      final dynamic resJson = json.decode(response.body);
      final msg = resJson is Map ? (resJson['mensaje'] ?? response.body) : response.body;

      if (response.statusCode == 200) {
        return ApiResponse(success: true, data: msg.toString(), message: msg.toString());
      } else {
        return ApiResponse(success: false, message: msg.toString());
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'No se pudo conectar con el servidor central.',
      );
    } catch (e) {
      return ApiResponse(success: false, message: 'Error al registrar médico: $e');
    }
  }

  // 5. POST: Insertar Cita Médica (api/medicity/distribuida/sp_cita)
  Future<ApiResponse<String>> insertarCita(CitaCrearDto dto) async {
    try {
      final url = Uri.parse(_config.citaSpUrl);
      final response = await http
          .post(url, headers: _headers, body: json.encode(dto.toJson()))
          .timeout(_timeout);

      final dynamic resJson = json.decode(response.body);
      final msg = resJson is Map ? (resJson['mensaje'] ?? response.body) : response.body;

      if (response.statusCode == 200) {
        return ApiResponse(success: true, data: msg.toString(), message: msg.toString());
      } else {
        return ApiResponse(success: false, message: msg.toString());
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'No se pudo conectar con el servidor central.',
      );
    } catch (e) {
      return ApiResponse(success: false, message: 'Error al agendar cita: $e');
    }
  }

  // 6. PUT: Actualizar Cita Médica (api/medicity/distribuida/{id})
  Future<ApiResponse<String>> actualizarCita(int id, UpdateCitasDto dto) async {
    try {
      final url = Uri.parse(_config.citaUpdateUrl(id));
      final response = await http
          .put(url, headers: _headers, body: json.encode(dto.toJson()))
          .timeout(_timeout);

      final dynamic resJson = json.decode(response.body);
      final msg = resJson is Map ? (resJson['mensaje'] ?? response.body) : response.body;

      if (response.statusCode == 200) {
        return ApiResponse(success: true, data: msg.toString(), message: msg.toString());
      } else {
        return ApiResponse(success: false, message: msg.toString());
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'No se pudo conectar con el servidor central.',
      );
    } catch (e) {
      return ApiResponse(success: false, message: 'Error al actualizar cita: $e');
    }
  }

  // 7. PUT: Actualizar Paciente (api/medicity/distribuida/paciente/{id})
  Future<ApiResponse<String>> actualizarPaciente(int id, ActualizarPacienteDto dto) async {
    try {
      final url = Uri.parse(_config.pacienteUpdateUrl(id));
      final response = await http
          .put(url, headers: _headers, body: json.encode(dto.toJson()))
          .timeout(_timeout);

      final dynamic resJson = json.decode(response.body);
      final msg = resJson is Map ? (resJson['mensaje'] ?? response.body) : response.body;

      if (response.statusCode == 200) {
        return ApiResponse(success: true, data: msg.toString(), message: msg.toString());
      } else {
        return ApiResponse(success: false, message: msg.toString());
      }
    } on SocketException {
      return ApiResponse(
        success: false,
        message: 'No se pudo conectar con el servidor central.',
      );
    } catch (e) {
      return ApiResponse(success: false, message: 'Error al actualizar paciente: $e');
    }
  }
}
