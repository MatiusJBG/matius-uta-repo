class ApiConfig {
  static final ApiConfig _instance = ApiConfig._internal();
  factory ApiConfig() => _instance;
  ApiConfig._internal();

  // URL exclusiva y directa del API
  static const String baseUrl = 'http://26.230.129.171:5086';

  // Endpoints del Backend Medicity
  String get viewUrl => '$baseUrl/api/medicity/distribuida/view';
  String get generalPacientesUrl => '$baseUrl/api/medicity/distribuida/general-pacientes';
  String get generalDoctoresUrl => '$baseUrl/api/medicity/distribuida/general-doctores';
  String get doctorSpUrl => '$baseUrl/api/medicity/distribuida/sp_doctor';
  String get citaSpUrl => '$baseUrl/api/medicity/distribuida/sp_cita';
  String citaUpdateUrl(int id) => '$baseUrl/api/medicity/distribuida/$id';
  String pacienteUpdateUrl(int id) => '$baseUrl/api/medicity/distribuida/paciente/$id';
}
