class Tarea {
  final int? id;
  final String titulo;
  final String descripcion;
  final String prioridad;

  Tarea({
    this.id,
    required this.titulo,
    required this.descripcion,
    required this.prioridad,
  });

  factory Tarea.fromJson(Map<String, dynamic> json) {
    return Tarea(
      id: json['id'],
      titulo: json['titulo'] ?? '',
      descripcion: json['descripcion'] ?? '',
      prioridad: json['prioridad']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    dynamic parsedPrioridad = int.tryParse(prioridad);
    parsedPrioridad ??= prioridad;
    
    return {
      if (id != null) 'id': id,
      'titulo': titulo,
      'descripcion': descripcion,
      'prioridad': parsedPrioridad,
    };
  }
}
