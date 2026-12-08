import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:practica2/models/products.dart';
import 'package:practica2/services/products_service.dart';

class ProductsFormPage extends StatefulWidget {
  const ProductsFormPage({super.key, this.product});

  final Products? product;

  @override
  State<ProductsFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductsFormPage> {
  final _formKey = GlobalKey<FormState>();
  final nameController = TextEditingController();
  final priceController = TextEditingController();
  final stockController = TextEditingController();
  final descripcionController = TextEditingController();
  final imagenUrlController = TextEditingController();
  bool _activo = true;
  String _currentVersion = '';

  final ProductService productService = ProductService();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    if (widget.product != null) {
      _loadProductData(widget.product!);
    }
  }

  void _loadProductData(Products product) {
    nameController.text = product.name;
    priceController.text = product.price.toString();
    stockController.text = product.stock.toString();
    descripcionController.text = product.descripcion;
    imagenUrlController.text = product.imagenUrl;
    _activo = product.activo;
    _currentVersion = product.rowVersion;
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (_isLoading) return false;
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Descartar cambios?'),
        content: const Text('¿Estás seguro de que deseas salir sin guardar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
    return confirm ?? false;
  }

  Future<void> _handleConflict() async {
    bool isClosed = false;
    Timer? timer;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        timer = Timer(const Duration(seconds: 5), () {
          if (!isClosed && mounted) {
            isClosed = true;
            Navigator.of(dialogContext).pop();
          }
        });

        return AlertDialog(
          title: const Text('Conflicto de actualización'),
          content: const Text(
            'Otra persona acaba de modificar este registro y tu actualización fue denegada.\n\n'
            'Al cerrar este mensaje, se refrescarán los datos con la información más reciente para que decidas si volver a guardarlo.\n'
            '(Este aviso se cerrará en 5 segundos)',
          ),
          actions: <Widget>[
            TextButton(
              child: const Text('Entendido'),
              onPressed: () {
                isClosed = true;
                timer?.cancel();
                Navigator.of(dialogContext).pop();
              },
            ),
          ],
        );
      },
    );

    timer?.cancel();

    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final latestProduct = await productService.getProductById(widget.product!.id);
      setState(() {
        _loadProductData(latestProduct);
      });
      _showSnackBar('Datos refrescados con la versión del servidor.');
    } catch (e) {
      _showSnackBar('Error al obtener la información más reciente: $e', isError: true);
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> saveUpdateProduct() async {
    if (!_formKey.currentState!.validate()) {
      _showSnackBar('Corrige las advertencias del formulario antes de guardar', isError: true);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    final product = Products(
      id: widget.product?.id ?? '0',
      name: nameController.text,
      price: double.parse(priceController.text),
      stock: int.parse(stockController.text),
      descripcion: descripcionController.text,
      imagenUrl: imagenUrlController.text,
      activo: _activo,
      rowVersion: _currentVersion,
    );

    try {
      if (widget.product != null) {
        await productService.updateProduct(product);
        _showSnackBar('Producto actualizado con éxito');
      } else {
        await productService.createProduct(product);
        _showSnackBar('Producto creado con éxito');
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } on ConflictException catch (_) {
      setState(() {
        _isLoading = false;
      });
      await _handleConflict();
    } catch (e) {
      _showSnackBar(e.toString(), isError: true);
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          Navigator.of(context).pop(result);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: widget.product != null
              ? const Text('Edit Product')
              : const Text('New Product'),
        ),
        body: Stack(
          children: [
            Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  TextFormField(
                    controller: nameController,
                    maxLength: 20,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-ZáéíóúÁÉÍÓÚñÑ0-9 .,;:]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El nombre no puede estar vacío';
                      }
                      if (value.startsWith(' ') || value.endsWith(' ')) {
                        return 'No se permiten espacios al inicio o al final';
                      }
                      if (value.contains('  ')) {
                        return 'Solo se permite un espacio entre palabras';
                      }
                      if (!RegExp(r'^[a-zA-ZáéíóúÁÉÍÓÚñÑ0-9.,;:]+(?: [a-zA-ZáéíóúÁÉÍÓÚñÑ0-9.,;:]+)*$').hasMatch(value)) {
                        return 'Caracteres no permitidos detectados.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descripcionController,
                    maxLength: 50,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'La descripción no puede estar vacía';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    maxLength: 5,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Price',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El precio no puede estar vacío';
                      }
                      if (value.contains(RegExp(r'\s'))) {
                        return 'No se permiten espacios en blanco';
                      }
                      if (!RegExp(r'^\d+(\.\d+)?$').hasMatch(value)) {
                        return 'Solo números y punto decimal.';
                      }
                      if (double.tryParse(value) == null) {
                        return 'Número inválido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: stockController,
                    keyboardType: TextInputType.number,
                    maxLength: 5,
                    inputFormatters: [
                      FilteringTextInputFormatter.deny(RegExp(r'\s')),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Stock',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'El stock no puede estar vacío';
                      }
                      if (value.contains(RegExp(r'\s'))) {
                        return 'No se permiten espacios en blanco';
                      }
                      if (!RegExp(r'^\d+$').hasMatch(value)) {
                        return 'Solo números enteros.';
                      }
                      if (int.tryParse(value) == null) {
                        return 'Número inválido';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: imagenUrlController,
                    decoration: const InputDecoration(
                      labelText: 'Image URL',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'La URL de la imagen no puede estar vacía';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Activo'),
                    value: _activo,
                    onChanged: (bool value) {
                      setState(() {
                        _activo = value;
                      });
                    },
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: _isLoading ? null : saveUpdateProduct,
                    child: Text(widget.product != null ? 'Update' : 'Save'),
                  ),
                ],
              ),
            ),
            if (_isLoading)
              Container(
                color: Colors.black.withOpacity(0.3),
                child: const Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}
