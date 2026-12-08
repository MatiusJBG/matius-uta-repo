class ConsultaGeneral {
  final int num;
  final String paciente;
  final DateTime fechaNacimiento;
  final String direccion;
  final String ciudadPaciente;
  final String doctor;
  final String ciudadDoctor;
  final String especialidad;
  final DateTime fechaHora;
  final String descripcion;
  final String tratamiento;

  ConsultaGeneral({
    required this.num,
    required this.paciente,
    required this.fechaNacimiento,
    required this.direccion,
    required this.ciudadPaciente,
    required this.doctor,
    required this.ciudadDoctor,
    required this.especialidad,
    required this.fechaHora,
    required this.descripcion,
    required this.tratamiento,
  });

  factory ConsultaGeneral.fromJson(Map<String, dynamic> json) {
    return ConsultaGeneral(
      num: int.tryParse(json['num']?.toString() ?? '0') ?? 0,
      paciente: json['paciente']?.toString() ?? '',
      fechaNacimiento: json['fecha_nacimiento'] != null
          ? DateTime.tryParse(json['fecha_nacimiento'].toString()) ?? DateTime(1990)
          : DateTime(1990),
      direccion: json['direccion']?.toString() ?? '',
      ciudadPaciente: json['ciudad_paciente']?.toString() ?? '',
      doctor: json['doctor']?.toString() ?? '',
      ciudadDoctor: json['ciudad_doctor']?.toString() ?? '',
      especialidad: json['especialidad']?.toString() ?? '',
      fechaHora: json['fechahora'] != null
          ? DateTime.tryParse(json['fechahora'].toString()) ?? DateTime.now()
          : DateTime.now(),
      descripcion: json['descripcion']?.toString() ?? 'S/I',
      tratamiento: json['tratamiento']?.toString() ?? 'S/I',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'num': num,
      'paciente': paciente,
      'fecha_nacimiento': fechaNacimiento.toIso8601String(),
      'direccion': direccion,
      'ciudad_paciente': ciudadPaciente,
      'doctor': doctor,
      'ciudad_doctor': ciudadDoctor,
      'especialidad': especialidad,
      'fechahora': fechaHora.toIso8601String(),
      'descripcion': descripcion,
      'tratamiento': tratamiento,
    };
  }
}
