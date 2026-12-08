class Producto {
  final int id;
  final String nombre;
  final double precio;
  final int stock;
  final String imagenUrl;

  /// Rowversion de SQL Server (hex). Se usa como testigo de concurrencia
  /// optimista: si cambia entre la lectura y la venta, la API responde 409.
  final String? version;

  Producto({
    required this.id,
    required this.nombre,
    required this.precio,
    required this.stock,
    required this.imagenUrl,
    this.version,
  });

  factory Producto.fromJson(Map<String, dynamic> json) {
    return Producto(
      id: json["id"],
      nombre: json["nombre"],
      precio: (json["precio"] as num).toDouble(),
      stock: json["stock"],
      imagenUrl: json["imagen_url"] ?? "",
      version: json["version"] as String?,
    );
  }

  /// Copia del producto con otra URL de imagen (para resolver rutas relativas).
  Producto conImagen(String url) {
    return Producto(
      id: id,
      nombre: nombre,
      precio: precio,
      stock: stock,
      imagenUrl: url,
      version: version,
    );
  }
}
