import 'dart:async';
import 'package:flutter/material.dart';
import 'package:practica2/models/products.dart';
import 'package:practica2/pages/products_form_page.dart';
import 'package:practica2/services/products_service.dart';

class ProductsPage extends StatefulWidget {
  final Products? product;
  const ProductsPage({super.key, this.product});

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  final ProductService productService = ProductService();
  late Future<List<Products>> futureProducts;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    futureProducts = productService.getProducts();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<void> _confirmDelete(Products product) async {
    bool isClosed = false;

    // Timer para auto-destrucción en 5 segundos
    Timer? timer;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        timer = Timer(const Duration(seconds: 5), () {
          if (!isClosed && mounted) {
            isClosed = true;
            Navigator.of(dialogContext).pop(false);
          }
        });

        return AlertDialog(
          title: const Text('Confirmar eliminación'),
          content: const Text(
            '¿Está seguro de eliminar este producto?\n'
            '(Este aviso se cerrará en 5 segundos)',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                isClosed = true;
                timer?.cancel();
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () {
                isClosed = true;
                timer?.cancel();
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Eliminar'),
            ),
          ],
        );
      },
    );

    timer?.cancel();

    if (confirm == true) {
      if (!mounted) return;
      setState(() {
        _isLoading = true;
      });

      try {
        await productService.deleteProduct(product.id);
        _showSnackBar('Producto eliminado con éxito');
        setState(() {
          futureProducts = productService.getProducts();
        });
      } catch (e) {
        _showSnackBar(e.toString(), isError: true);
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  Widget _buildProductCard(Products product) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 4.0),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
        leading: SizedBox(
          width: 40,
          height: 40,
          child: product.imagenUrl.isNotEmpty
              ? Image.network(
                  product.imagenUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) =>
                      const Icon(Icons.image_not_supported, size: 30, color: Colors.grey),
                )
              : const Icon(Icons.image, size: 30, color: Colors.grey),
        ),
        title: Text(
          product.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          '\$${product.price} | Stock: ${product.stock}',
          style: const TextStyle(fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.edit, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: _isLoading
                  ? null
                  : () async {
                      final changed = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ProductsFormPage(product: product),
                        ),
                      );
                      if (changed == true && mounted) {
                        setState(() {
                          futureProducts = productService.getProducts();
                        });
                      }
                    },
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: _isLoading ? null : () => _confirmDelete(product),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Products AM"),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _isLoading
            ? null
            : () async {
                final changed = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ProductsFormPage(),
                  ),
                );
                if (changed == true && mounted) {
                  setState(() {
                    futureProducts = productService.getProducts();
                  });
                }
              },
        child: const Icon(Icons.add),
      ),
      body: Stack(
        children: [
          FutureBuilder<List<Products>>(
            future: futureProducts,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Error: ${snapshot.error}'));
              }
              final allProducts = snapshot.data ?? [];
              final activeProducts = allProducts.where((p) => p.activo).toList();
              final inactiveProducts = allProducts.where((p) => !p.activo).toList();

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Columna Activos
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          color: Colors.green.shade100,
                          width: double.infinity,
                          child: const Text(
                            'ACTIVOS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.green),
                          ),
                        ),
                        Expanded(
                          child: activeProducts.isEmpty
                              ? const Center(child: Text('No hay activos'))
                              : ListView.builder(
                                  itemCount: activeProducts.length,
                                  itemBuilder: (context, index) {
                                    return _buildProductCard(activeProducts[index]);
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1, thickness: 1),
                  // Columna Inactivos
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          color: Colors.grey.shade300,
                          width: double.infinity,
                          child: const Text(
                            'INACTIVOS',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Colors.black54),
                          ),
                        ),
                        Expanded(
                          child: inactiveProducts.isEmpty
                              ? const Center(child: Text('No hay inactivos'))
                              : ListView.builder(
                                  itemCount: inactiveProducts.length,
                                  itemBuilder: (context, index) {
                                    return _buildProductCard(inactiveProducts[index]);
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
          if (_isLoading)
            Container(
              color: Colors.black.withOpacity(0.3),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
