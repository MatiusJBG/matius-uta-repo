class DoctorCrearDto {
  final String nombre;
  final int idEspecialidad;
  final int idCiudad;

  DoctorCrearDto({
    required this.nombre,
    required this.idEspecialidad,
    required this.idCiudad,
  });

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'idEspecialidad': idEspecialidad,
      'idCiudad': idCiudad,
    };
  }
}

class CitaCrearDto {
  final int idPaciente;
  final int idDoctor;
  final DateTime fechaHora;

  CitaCrearDto({
    required this.idPaciente,
    required this.idDoctor,
    required this.fechaHora,
  });

  Map<String, dynamic> toJson() {
    return {
      'idPaciente': idPaciente,
      'idDoctor': idDoctor,
      'fechaHora': fechaHora.toIso8601String(),
    };
  }
}

class UpdateCitasDto {
  final int idPaciente;
  final int idDoctor;
  final DateTime fechaHora;

  UpdateCitasDto({
    required this.idPaciente,
    required this.idDoctor,
    required this.fechaHora,
  });

  Map<String, dynamic> toJson() {
    return {
      'idPaciente': idPaciente,
      'idDoctor': idDoctor,
      'fechaHora': fechaHora.toIso8601String(),
    };
  }
}

class ActualizarPacienteDto {
  final String nombre;
  final String direccion;

  ActualizarPacienteDto({
    required this.nombre,
    required this.direccion,
  });

  Map<String, dynamic> toJson() {
    return {
      'nombre': nombre,
      'direccion': direccion,
    };
  }
}

class CatalogoItem {
  final int id;
  final String nombre;

  const CatalogoItem({required this.id, required this.nombre});
}
