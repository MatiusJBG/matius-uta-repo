class VistaGeneralDoctor {
  final int idDoctor;
  final String doctor;
  final String especialidad;
  final String fechaCita;
  final String paciente;

  VistaGeneralDoctor({
    required this.idDoctor,
    required this.doctor,
    required this.especialidad,
    required this.fechaCita,
    required this.paciente,
  });

  factory VistaGeneralDoctor.fromJson(Map<String, dynamic> json) {
    return VistaGeneralDoctor(
      idDoctor: (json['idDoctor'] ?? json['id_doctor'] ?? json['IdDoctor'] as num?)?.toInt() ?? 0,
      doctor: (json['doctor'] ?? json['Doctor'])?.toString() ?? '',
      especialidad: (json['especialidad'] ?? json['Especialidad'])?.toString() ?? '',
      fechaCita: (json['fechaCita'] ?? json['fecha_cita'] ?? json['FechaCita'])?.toString() ?? '',
      paciente: (json['paciente'] ?? json['Paciente'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'idDoctor': idDoctor,
      'doctor': doctor,
      'especialidad': especialidad,
      'fechaCita': fechaCita,
      'paciente': paciente,
    };
  }
}
