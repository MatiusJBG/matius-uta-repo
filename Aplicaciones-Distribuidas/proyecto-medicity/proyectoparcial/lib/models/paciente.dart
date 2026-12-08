class Paciente {
  final int id;
  final String nombre;
  final DateTime fechaNacimiento;
  final String direccion;

  Paciente({
    required this.id,
    required this.nombre,
    required this.fechaNacimiento,
    required this.direccion,
  });

  factory Paciente.fromJson(Map<String, dynamic> json) {
    return Paciente(
      id: (json['id'] ?? json['ID'] as num?)?.toInt() ?? 0,
      nombre: (json['nombre'] ?? json['NOMBRE'])?.toString() ?? '',
      fechaNacimiento: json['fechA_NACIMIENTO'] != null || json['fecha_nacimiento'] != null || json['FECHA_NACIMIENTO'] != null
          ? DateTime.tryParse((json['fechA_NACIMIENTO'] ?? json['fecha_nacimiento'] ?? json['FECHA_NACIMIENTO']).toString()) ?? DateTime(1990)
          : DateTime(1990),
      direccion: (json['direccion'] ?? json['DIRECCION'])?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'nombre': nombre,
      'fecha_nacimiento': fechaNacimiento.toIso8601String(),
      'direccion': direccion,
    };
  }

  int get edad {
    final now = DateTime.now();
    int age = now.year - fechaNacimiento.year;
    if (now.month < fechaNacimiento.month ||
        (now.month == fechaNacimiento.month && now.day < fechaNacimiento.day)) {
      age--;
    }
    return age > 0 ? age : 0;
  }
}
