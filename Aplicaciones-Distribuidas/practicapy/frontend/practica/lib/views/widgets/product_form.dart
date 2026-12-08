import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../controllers/product_controller.dart';

class ProductForm extends StatefulWidget {
  const ProductForm({super.key, required this.controller});

  final ProductController controller;

  @override
  State<ProductForm> createState() => _ProductFormState();
}

class _ProductFormState extends State<ProductForm> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _stockController = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _stockController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final error = await widget.controller.createProduct(
      name: _nameController.text.trim(),
      price: double.parse(_priceController.text.trim()),
      stock: int.parse(_stockController.text.trim()),
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    final messenger = ScaffoldMessenger.of(context);
    if (error == null) {
      _formKey.currentState!.reset();
      _nameController.clear();
      _priceController.clear();
      _stockController.clear();
      messenger.showSnackBar(
        const SnackBar(content: Text('Producto creado correctamente')),
      );
    } else {
      messenger.showSnackBar(SnackBar(content: Text('Error al crear: $error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            TextFormField(
              controller: _nameController,
              maxLength: 50,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Nombre',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.label_outline),
                helperText: 'Solo letras, números, espacios y comas.',
              ),
              inputFormatters: [
                LengthLimitingTextInputFormatter(50),
                FilteringTextInputFormatter.allow(
                  RegExp(r'[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ\s,]'),
                ),
              ],
              validator: (value) {
                final v = value?.trim() ?? '';
                if (v.isEmpty) {
                  return 'Ingresa el nombre';
                }
                if (v.length > 50) {
                  return 'El nombre no puede exceder los 50 caracteres';
                }
                if (v.contains('.')) {
                  return 'No se permiten puntos en el nombre';
                }
                if (v.contains(',,')) {
                  return 'No se permiten comas consecutivas';
                }
                if (v.startsWith(',') || v.endsWith(',')) {
                  return 'No puede comenzar ni terminar con coma';
                }
                if (!RegExp(r'[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ]').hasMatch(v)) {
                  return 'Debe incluir al menos una letra o número';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _priceController,
                    maxLength: 20,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Precio',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.attach_money),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(20),
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Ingresa el precio';
                      if (v.length > 20) return 'Máximo 20 caracteres';
                      final parsed = double.tryParse(v);
                      if (parsed == null) return 'Precio inválido';
                      if (parsed <= 0) return 'Debe ser mayor a 0';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _stockController,
                    maxLength: 10,
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Stock',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.inventory_2_outlined),
                    ),
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(10),
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (v.isEmpty) return 'Ingresa el stock';
                      if (v.length > 10) return 'Máximo 10 caracteres';
                      final parsed = int.tryParse(v);
                      if (parsed == null) return 'Stock inválido';
                      if (parsed < 0) return 'No puede ser negativo';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add),
                label: Text(_submitting ? 'Creando…' : 'Crear producto'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
