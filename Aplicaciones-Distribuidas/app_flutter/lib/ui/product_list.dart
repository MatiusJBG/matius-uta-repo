import 'package:flutter/material.dart';

import '../domain/product.dart';
import 'inventory_controller.dart';
import 'product_widgets.dart';
import 'theme.dart';

class ProductList extends StatelessWidget {
  const ProductList({
    super.key,
    required this.model,
    required this.compact,
    required this.onDetails,
    required this.onEdit,
    required this.onDelete,
  });
  final InventoryController model;
  final bool compact;
  final ValueChanged<Product> onDetails;
  final ValueChanged<Product> onEdit;
  final ValueChanged<Product> onDelete;
  @override
  Widget build(BuildContext context) => compact ? _mobileList() : _table();
  Widget _table() => Column(
    children: [
      Container(
        color: AppColors.subtle,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: const Row(
          children: [
            Expanded(flex: 5, child: Text('Producto')),
            Expanded(
              flex: 2,
              child: Padding(
                padding: EdgeInsets.only(right: 24),
                child: Text('Precio', textAlign: TextAlign.right),
              ),
            ),
            Expanded(flex: 3, child: Text('Existencias')),
            Expanded(flex: 2, child: Text('Estado')),
            SizedBox(
              width: 96,
              child: Text('Acciones', textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
      ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: model.visible.length,
        separatorBuilder: (_, _) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final p = model.visible[index];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => onDetails(p),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          ProductImage(product: p),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'ID: ${p.id}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                        ],
                      ),
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.only(right: 24),
                    child: Text(
                      p.price,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                Expanded(flex: 3, child: StockLabel(product: p)),
                Expanded(
                  flex: 2,
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: StatusBadge(product: p),
                  ),
                ),
                _actions(p),
              ],
            ),
          );
        },
      ),
    ],
  );

  Widget _actions(Product p) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      IconButton(
        tooltip: 'Editar ${p.name}',
        onPressed: model.canModify ? () => onEdit(p) : null,
        icon: const Icon(Icons.edit_outlined, size: 19),
      ),
      PopupMenuButton<String>(
        tooltip: 'Más opciones para ${p.name}',
        enabled: !model.loading,
        onSelected: (value) {
          if (value == 'details') {
            onDetails(p);
          } else {
            onDelete(p);
          }
        },
        itemBuilder: (_) => [
          const PopupMenuItem(value: 'details', child: Text('Ver detalle')),
          PopupMenuItem(
            value: 'delete',
            enabled: model.canModify,
            child: Text('Eliminar producto'),
          ),
        ],
      ),
    ],
  );

  Widget _mobileList() => ListView.separated(
    shrinkWrap: true,
    physics: const NeverScrollableScrollPhysics(),
    itemCount: model.visible.length,
    separatorBuilder: (_, _) => const Divider(height: 1),
    itemBuilder: (context, index) {
      final p = model.visible[index];
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InkWell(
              onTap: () => onDetails(p),
              child: Row(
                children: [
                  ProductImage(product: p),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'ID: ${p.id}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  p.price,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                StockLabel(product: p),
              ],
            ),
            Row(
              children: [
                StatusBadge(product: p),
                const Spacer(),
                _actions(p),
              ],
            ),
          ],
        ),
      );
    },
  );
}
