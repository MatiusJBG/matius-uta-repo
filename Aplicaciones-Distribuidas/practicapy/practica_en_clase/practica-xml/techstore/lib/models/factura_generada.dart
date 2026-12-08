/// Resultado de una compra.
///
/// El backend guarda la factura como archivo XML en disco y además devuelve el
/// XML en el cuerpo de la respuesta; aquí se conserva para pintarlo en el panel
/// "Factura XML" junto con los metadatos enviados en las cabeceras.
class FacturaGenerada {
  final String mensaje;
  final String numero;
  final String archivo;
  final double total;
  final String xml;

  FacturaGenerada({
    required this.mensaje,
    required this.numero,
    required this.archivo,
    required this.total,
    required this.xml,
  });
}
