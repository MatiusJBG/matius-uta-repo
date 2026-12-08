import 'package:app_flutter/data/product_repository.dart';
import 'package:app_flutter/domain/product.dart';

/// Fixture for isolated widget tests only; never imported by the application.
class MemoryProductRepository extends ProductRepository {
  final List<Product> items = [
    for (var i = 1; i <= 12; i++)
      Product(id: i, name: 'Producto $i', priceCents: 1000, stock: 20),
  ];
  int writes = 0;
  @override
  Future<List<Product>> fetchAll() async => List.of(items);
  @override
  Future<Product> save(Product product) async {
    writes++;
    final saved = product.id == 0 ? product.copyWith(id: 13) : product;
    items.removeWhere((p) => p.id == saved.id);
    items.insert(0, saved);
    return saved;
  }

  @override
  Future<void> delete(int id) async {
    writes++;
    items.removeWhere((p) => p.id == id);
  }
}
