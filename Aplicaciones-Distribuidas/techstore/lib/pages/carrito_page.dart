import 'package:flutter/material.dart';
import '../models/producto.dart';
import '../models/item_carrito.dart';
import '../models/factura_generada.dart';
import '../services/api_service.dart';

class CarritoPage extends StatefulWidget {
  // Permite inyectar el servicio en las pruebas; en producción se usa ApiService().
  final ApiService? apiService;

  const CarritoPage({super.key, this.apiService});

  @override
  State<CarritoPage> createState() => _CarritoPageState();
}

class _CarritoPageState extends State<CarritoPage> {
  late final ApiService apiService = widget.apiService ?? ApiService();
  List<Producto> productos = [];
  List<ItemCarrito> carrito = [];
  FacturaGenerada? ultimaFactura;
  bool cargandoProductos = true;
  bool generandoFactura = false;
  String mensajeError = "";

  @override
  void initState() {
    super.initState();
    cargarProductos();
  }

  Future<void> cargarProductos({bool conservarMensaje = false}) async {
    setState(() {
      cargandoProductos = true;
      if (!conservarMensaje) {
        mensajeError = "";
      }
    });

    try {
      final data = await apiService.obtenerProductos();
      if (!mounted) return;
      setState(() {
        productos = data;
        // Los precios/stock/version cambiaron en la BD: se reasocian los ítems
        // del carrito al producto vigente para no enviar versiones obsoletas.
        if (carrito.isNotEmpty) {
          final porId = {for (final p in data) p.id: p};
          carrito = [
            for (final item in carrito)
              if (porId.containsKey(item.producto.id) &&
                  porId[item.producto.id]!.stock > 0)
                ItemCarrito(
                  producto: porId[item.producto.id]!,
                  cantidad: item.cantidad > porId[item.producto.id]!.stock
                      ? porId[item.producto.id]!.stock
                      : item.cantidad,
                ),
          ];
        }
        cargandoProductos = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        mensajeError = e.toString();
        cargandoProductos = false;
      });
    }
  }

  void agregarAlCarrito(Producto producto) {
    final index = carrito.indexWhere(
      (item) => item.producto.id == producto.id,
    );

    final cantidadActual = index >= 0 ? carrito[index].cantidad : 0;

    if (cantidadActual >= producto.stock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("No existe stock suficiente"),
        ),
      );
      return;
    }

    setState(() {
      if (index >= 0) {
        carrito[index].cantidad++;
      } else {
        carrito.add(ItemCarrito(producto: producto));
      }
      mensajeError = "";
      ultimaFactura = null;
    });
  }

  void quitarDelCarrito(ItemCarrito item) {
    final index = carrito.indexWhere(
      (elemento) => elemento.producto.id == item.producto.id,
    );

    if (index == -1) return;

    setState(() {
      if (carrito[index].cantidad > 1) {
        carrito[index].cantidad--;
      } else {
        carrito.removeAt(index);
      }
      mensajeError = "";
    });
  }

  void limpiarCarrito() {
    setState(() {
      carrito.clear();
      mensajeError = "";
      ultimaFactura = null;
    });
  }

  double get subtotal {
    return carrito.fold<double>(
      0.0,
      (total, item) => total + item.subtotal,
    );
  }

  double get iva {
    return subtotal * 0.15;
  }

  double get total {
    return subtotal + iva;
  }

  Future<void> generarFactura() async {
    if (carrito.isEmpty) {
      setState(() {
        mensajeError = "Debe agregar al menos un producto al carrito.";
      });
      return;
    }

    setState(() {
      generandoFactura = true;
      mensajeError = "";
    });

    try {
      final factura = await apiService.generarFactura(carrito);
      if (!mounted) return;
      setState(() {
        ultimaFactura = factura;
        carrito.clear();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${factura.mensaje} — ${factura.archivo}"),
          backgroundColor: Colors.green.shade700,
        ),
      );
      // El stock y las versiones cambiaron en la BD: refrescar el catálogo.
      await cargarProductos();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        mensajeError = e.mensaje;
      });
      if (e.esConflicto) {
        // 409: otro proceso modificó el stock/precio. Se recarga el catálogo
        // y se reasocian los ítems del carrito a la versión vigente.
        await cargarProductos(conservarMensaje: true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        mensajeError = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          generandoFactura = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("TechStore 360 - Carrito SOA"),
        centerTitle: true,
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 850) {
            return _vistaMovil();
          }
          return Row(
            children: [
              Expanded(flex: 2, child: _panelProductos()),
              Expanded(flex: 2, child: _panelCarrito()),
              Expanded(flex: 3, child: _panelFactura()),
            ],
          );
        },
      ),
    );
  }

  Widget _vistaMovil() {
    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(height: 380, child: _panelProductos()),
          SizedBox(height: 380, child: _panelCarrito()),
          SizedBox(height: 420, child: _panelFactura()),
        ],
      ),
    );
  }

  Widget _panelProductos() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.grey.shade100,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Productos desde API REST",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (cargandoProductos)
            const Expanded(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (mensajeError.isNotEmpty && productos.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(mensajeError, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: cargarProductos,
                      child: const Text("Reintentar"),
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                itemCount: productos.length,
                itemBuilder: (context, index) {
                  final producto = productos[index];
                  return Card(
                    child: ListTile(
                      leading: _imagenProducto(producto),
                      title: Text(producto.nombre),
                      subtitle: Text(
                        "Precio: \$${producto.precio.toStringAsFixed(2)} | Stock: ${producto.stock}",
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.add_shopping_cart),
                        onPressed: producto.stock > 0
                            ? () => agregarAlCarrito(producto)
                            : null,
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _imagenProducto(Producto producto) {
    if (producto.imagenUrl.isEmpty) {
      return const Icon(Icons.devices, size: 40);
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: Image.network(
        producto.imagenUrl,
        width: 56,
        height: 56,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stack) =>
            const Icon(Icons.image_not_supported, size: 40),
      ),
    );
  }

  Widget _panelCarrito() {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.white,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Carrito de compras",
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: carrito.isEmpty
                ? const Center(child: Text("No hay productos en el carrito."))
                : ListView.builder(
                    itemCount: carrito.length,
                    itemBuilder: (context, index) {
                      final item = carrito[index];
                      return Card(
                        child: ListTile(
                          title: Text(item.producto.nombre),
                          subtitle: Text(
                            "Cantidad: ${item.cantidad} | Precio: \$${item.producto.precio.toStringAsFixed(2)}",
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text("\$${item.subtotal.toStringAsFixed(2)}"),
                              IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => quitarDelCarrito(item),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
          const Divider(),
          Text("Subtotal: \$${subtotal.toStringAsFixed(2)}"),
          Text("IVA 15%: \$${iva.toStringAsFixed(2)}"),
          Text(
            "Total: \$${total.toStringAsFixed(2)}",
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: generandoFactura ? null : generarFactura,
                  icon: const Icon(Icons.receipt_long),
                  label: Text(
                    generandoFactura ? "Procesando..." : "Comprar",
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: generandoFactura ? null : limpiarCarrito,
                icon: const Icon(Icons.delete),
                tooltip: "Limpiar carrito",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _panelFactura() {
    final factura = ultimaFactura;
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.black87,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Factura XML",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          if (factura != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.greenAccent, size: 16),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      "${factura.mensaje} · ${factura.archivo}",
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (mensajeError.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                mensajeError,
                style: const TextStyle(color: Colors.orangeAccent),
              ),
            ),
          Expanded(
            child: SingleChildScrollView(
              child: SelectableText(
                factura == null
                    ? "Aquí aparecerá la factura XML generada por el servicio REST..."
                    : factura.xml,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: "monospace",
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
