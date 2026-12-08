import 'producto.dart';

class ItemCarrito {
  final Producto producto;
  int cantidad;

  ItemCarrito({
    required this.producto,
    this.cantidad = 1,
  });

  double get subtotal => producto.precio * cantidad;

  /// Contrato enviado a `POST /api/factura`. Incluye `id` y `version` para que
  /// el backend pueda descontar stock con control de concurrencia optimista.
  Map<String, dynamic> toJsonFactura() {
    return {
      "id": producto.id,
      "nombre": producto.nombre,
      "cantidad": cantidad,
      "precio_unitario": producto.precio,
      if (producto.version != null) "version": producto.version,
    };
  }
}
