class Products {
  final String id;
  final String name;
  final double price;
  final int stock;
  final String descripcion;
  final String imagenUrl;
  final bool activo;
  final String rowVersion;

  Products({
    this.id = '0',
    required this.name,
    required this.price,
    required this.stock,
    this.descripcion = '',
    this.imagenUrl = '',
    this.activo = true,
    this.rowVersion = '',
  });

  factory Products.fromJson(Map<String, dynamic> json) {
    return Products(
      id: json['id']?.toString() ?? '0',
      name: json['nombre'] ?? '',
      price: (json['precio'] ?? 0).toDouble(),
      stock: (json['stock'] ?? 0).toInt(),
      descripcion: json['descripcion'] ?? '',
      imagenUrl: json['imagenUrl'] ?? '',
      activo: json['activo'] ?? true,
      rowVersion: json['rowVersion'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': int.tryParse(id) ?? 0,
      'nombre': name,
      'precio': price,
      'stock': stock,
      'descripcion': descripcion,
      'imagenUrl': imagenUrl,
      'activo': activo,
      'rowVersion': rowVersion.isEmpty ? null : rowVersion,
    };
  }
}
