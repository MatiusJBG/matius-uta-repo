import 'package:flutter/material.dart';

import '../../controllers/product_controller.dart';

class ProductList extends StatelessWidget {
  const ProductList({super.key, required this.controller});

  final ProductController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        if (controller.loading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (controller.error != null) {
          return _ErrorView(
            message: controller.error!,
            onRetry: controller.loadProducts,
          );
        }
        if (controller.products.isEmpty) {
          return const Center(child: Text('No hay productos. Crea el primero.'));
        }
        return RefreshIndicator(
          onRefresh: controller.loadProducts,
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: controller.products.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final product = controller.products[index];
              final initial =
                  product.name.isEmpty ? '?' : product.name[0].toUpperCase();
              return ListTile(
                leading: CircleAvatar(child: Text(initial)),
                title: Text(product.name),
                subtitle: Text('Stock: ${product.stock}'),
                trailing: Text(
                  '\$${product.price.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
