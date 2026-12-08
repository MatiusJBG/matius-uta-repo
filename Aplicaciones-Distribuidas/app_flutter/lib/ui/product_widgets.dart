import 'package:flutter/material.dart';

import '../domain/product.dart';
import 'theme.dart';

/// Uses only the URL returned by the API; no product-specific icon or ID mapping.
class ProductImage extends StatelessWidget {
  const ProductImage({super.key, required this.product, this.size = 64});
  final Product product;
  final double size;

  Widget _placeholder(String label) => ColoredBox(
    color: AppColors.subtle,
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 11,
            height: 1.3,
            color: AppColors.muted,
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = product.imageUrl?.trim();
    return Semantics(
      label: 'Imagen de ${product.name}',
      image: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: SizedBox(
          width: size,
          height: size,
          child: url == null || url.isEmpty
              ? _placeholder('Sin imagen')
              : Image.network(
                  url,
                  key: ValueKey(url),
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  frameBuilder: (context, child, frame, loaded) =>
                      loaded || frame != null
                      ? child
                      : _placeholder('Cargando…'),
                  errorBuilder: (_, _, _) => _placeholder('No disponible'),
                ),
        ),
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.product});
  final Product product;
  @override
  Widget build(BuildContext context) {
    final active = product.isActive == true;
    final color = active ? AppColors.green : AppColors.muted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: active ? AppColors.successSurface : AppColors.subtle,
        border: Border(
          left: BorderSide(
            color: active ? AppColors.green : AppColors.border,
            width: 3,
          ),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        product.isActive == null
            ? 'Sin definir'
            : active
            ? 'Activo'
            : 'Inactivo',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class StockLabel extends StatelessWidget {
  const StockLabel({super.key, required this.product});
  final Product product;
  @override
  Widget build(BuildContext context) => Text(
    product.stock == 0 ? 'Sin existencias' : '${product.stock} unidades',
    style: TextStyle(
      fontSize: 13,
      color: AppColors.muted,
      fontWeight: FontWeight.w400,
    ),
  );
}

class Notice extends StatelessWidget {
  const Notice({
    super.key,
    required this.message,
    this.error = false,
    this.success = false,
    this.action,
  });
  final String message;
  final bool error;
  final bool success;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: error
            ? const Color(0xFFFAEBF0)
            : success
            ? AppColors.successSurface
            : AppColors.warningSurface,
        border: Border(
          left: BorderSide(
            color: error
                ? AppColors.burgundy
                : success
                ? AppColors.green
                : AppColors.gold,
            width: 3,
          ),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            error
                ? Icons.error_outline
                : success
                ? Icons.check_circle_outline
                : Icons.info_outline,
            size: 20,
            color: error
                ? AppColors.burgundy
                : success
                ? AppColors.green
                : AppColors.bronze,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: error
                    ? AppColors.burgundy
                    : success
                    ? AppColors.green
                    : AppColors.ink,
              ),
            ),
          ),
          ?action,
        ],
      ),
    ),
  );
}
