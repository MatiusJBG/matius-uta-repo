import 'package:flutter/foundation.dart';
import '../models/consulta_general.dart';
import '../models/paciente.dart';
import '../models/vista_general_doctor.dart';
import '../models/dto_models.dart';
import 'api_service.dart';

class DoctorItem {
  final int id;
  final String nombre;
  final String especialidad;
  final String ciudad;
  final String? ultimaFechaCita;
  final String? pacienteAsignado;
  final bool isLocalRecentlyCreated;

  const DoctorItem({
    required this.id,
    required this.nombre,
    required this.especialidad,
    required this.ciudad,
    this.ultimaFechaCita,
    this.pacienteAsignado,
    this.isLocalRecentlyCreated = false,
  });

  DoctorItem copyWith({
    int? id,
    String? nombre,
    String? especialidad,
    String? ciudad,
    String? ultimaFechaCita,
    String? pacienteAsignado,
    bool? isLocalRecentlyCreated,
  }) {
    return DoctorItem(
      id: id ?? this.id,
      nombre: nombre ?? this.nombre,
      especialidad: especialidad ?? this.especialidad,
      ciudad: ciudad ?? this.ciudad,
      ultimaFechaCita: ultimaFechaCita ?? this.ultimaFechaCita,
      pacienteAsignado: pacienteAsignado ?? this.pacienteAsignado,
      isLocalRecentlyCreated: isLocalRecentlyCreated ?? this.isLocalRecentlyCreated,
    );
  }
}

class AppState extends ChangeNotifier {
  static final AppState _instance = AppState._internal();
  factory AppState() => _instance;
  AppState._internal();

  final ApiService _apiService = ApiService();

  // Estados de datos
  List<ConsultaGeneral> _consultas = [];
  List<Paciente> _pacientes = [];
  List<VistaGeneralDoctor> _vistaDoctores = [];
  final Map<String, DoctorItem> _doctorsMap = {};
  final Map<String, Paciente> _pacientesMap = {};

  bool _isLoading = false;
  String? _lastError;

  List<ConsultaGeneral> get consultas => List.unmodifiable(_consultas);
  List<Paciente> get pacientes => _pacientesMap.values.toList();
  List<VistaGeneralDoctor> get vistaDoctores => List.unmodifiable(_vistaDoctores);
  List<DoctorItem> get doctors => _doctorsMap.values.toList();
  bool get isLoading => _isLoading;
  String? get lastError => _lastError;

  // Catálogos base de Especialidades y Ciudades (2 especialidades y 2 ciudades)
  static const List<CatalogoItem> especialidadesCatalogo = [
    CatalogoItem(id: 1, nombre: 'Cardiología'),
    CatalogoItem(id: 2, nombre: 'Pediatría'),
  ];

  static const List<CatalogoItem> ciudadesCatalogo = [
    CatalogoItem(id: 1, nombre: 'Guayaquil'),
    CatalogoItem(id: 2, nombre: 'Quito'),
  ];

  String getEspecialidadNombre(int id) {
    final item = especialidadesCatalogo.firstWhere(
      (e) => e.id == id,
      orElse: () => CatalogoItem(id: id, nombre: 'Especialidad #$id'),
    );
    return item.nombre;
  }

  String getCiudadNombre(int id) {
    final item = ciudadesCatalogo.firstWhere(
      (c) => c.id == id,
      orElse: () => CatalogoItem(id: id, nombre: 'Ciudad #$id'),
    );
    return item.nombre;
  }

  // Carga inicial y refresco general sincronizado
  Future<void> refreshAll({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      _lastError = null;
      notifyListeners();
    }

    try {
      // 1. Cargar Consulta General (Siempre funcional)
      final resConsultas = await _apiService.getConsultaGeneral();
      if (resConsultas.success && resConsultas.data != null) {
        _consultas = resConsultas.data!;

        // Extraer pacientes de consulta_general como base segura
        int autoPacId = 1;
        for (var c in _consultas) {
          if (c.paciente.isNotEmpty) {
            final key = c.paciente.trim().toLowerCase();
            if (!_pacientesMap.containsKey(key)) {
              _pacientesMap[key] = Paciente(
                id: autoPacId,
                nombre: c.paciente.trim(),
                fechaNacimiento: c.fechaNacimiento,
                direccion: c.direccion.isNotEmpty ? c.direccion : c.ciudadPaciente,
              );
            }
            autoPacId++;
          }
        }
      }

      // 2. Intentar cargar Vista General de Pacientes
      try {
        final resPacientes = await _apiService.getVistaGeneralPacientes();
        if (resPacientes.success && resPacientes.data != null && resPacientes.data!.isNotEmpty) {
          _pacientes = resPacientes.data!;
          for (var p in _pacientes) {
            final key = p.nombre.trim().toLowerCase();
            _pacientesMap[key] = p;
          }
        }
      } catch (_) {
        // Fallback silencioso usando los pacientes obtenidos de consulta_general
      }

      // 3. Cargar Vista General de Doctores
      try {
        final resDoctores = await _apiService.getVistaGeneralDoctores();
        if (resDoctores.success && resDoctores.data != null) {
          _vistaDoctores = resDoctores.data!;
          for (var vd in _vistaDoctores) {
            if (vd.doctor.isNotEmpty) {
              final key = vd.doctor.trim().toLowerCase();
              _doctorsMap[key] = DoctorItem(
                id: vd.idDoctor > 0 ? vd.idDoctor : (_doctorsMap.length + 1),
                nombre: vd.doctor.trim(),
                especialidad: vd.especialidad.isNotEmpty ? vd.especialidad : 'General',
                ciudad: 'Guayaquil',
                ultimaFechaCita: vd.fechaCita,
                pacienteAsignado: vd.paciente,
                isLocalRecentlyCreated: false,
              );
            }
          }
        }
      } catch (_) {}

      // 4. Complementar doctores con consulta_general
      for (var c in _consultas) {
        if (c.doctor.isNotEmpty) {
          final key = c.doctor.trim().toLowerCase();
          if (!_doctorsMap.containsKey(key)) {
            _doctorsMap[key] = DoctorItem(
              id: _doctorsMap.length + 1,
              nombre: c.doctor.trim(),
              especialidad: c.especialidad.isNotEmpty ? c.especialidad : 'General',
              ciudad: c.ciudadDoctor.isNotEmpty ? c.ciudadDoctor : 'Guayaquil',
              isLocalRecentlyCreated: false,
            );
          }
        }
      }

      _lastError = null;
    } catch (e) {
      _lastError = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Notificación de nuevo doctor creado
  void registerDoctorCreated({
    required String nombre,
    required int idEspecialidad,
    required int idCiudad,
  }) {
    final key = nombre.trim().toLowerCase();
    final espNombre = getEspecialidadNombre(idEspecialidad);
    final ciuNombre = getCiudadNombre(idCiudad);

    final nextId = _doctorsMap.length + 1;

    _doctorsMap[key] = DoctorItem(
      id: nextId,
      nombre: nombre.trim(),
      especialidad: espNombre,
      ciudad: ciuNombre,
      isLocalRecentlyCreated: true,
    );

    notifyListeners();
    refreshAll(silent: true);
  }

  // Notificación de paciente actualizado
  void updatePacienteLocal(int id, String nombre, String direccion) {
    final key = nombre.trim().toLowerCase();
    final current = _pacientesMap[key];

    _pacientesMap[key] = Paciente(
      id: id,
      nombre: nombre,
      fechaNacimiento: current?.fechaNacimiento ?? DateTime(1990),
      direccion: direccion,
    );

    notifyListeners();
    refreshAll(silent: true);
  }

  // Notificación de cita agendada o actualizada
  void onCitaModified() {
    refreshAll(silent: true);
  }
}
