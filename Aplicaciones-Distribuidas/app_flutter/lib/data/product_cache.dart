import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/product.dart';

class CatalogSnapshot {
  CatalogSnapshot({required List<Product> products, required this.updatedAt})
      : products = List.unmodifiable(products);
  final List<Product> products;
  final DateTime updatedAt;

  String encode() => jsonEncode({
    'schema': 1,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
    'products': [
      for (final p in products)
        {'id': p.id, ...p.toJson(), 'is_active': p.isActive, 'version': p.version},
    ],
  });

  factory CatalogSnapshot.decode(String text) {
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (json['schema'] != 1) throw const FormatException('Invalid cache schema');
    return CatalogSnapshot(
      updatedAt: DateTime.parse(json['updatedAt'] as String),
      products: (json['products'] as List<dynamic>)
          .map((item) => Product.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

abstract class ProductCache {
  Future<CatalogSnapshot?> read();
  Future<void> write(CatalogSnapshot snapshot);
}

/// Separate cache per endpoint; never replaces a successful server response.
class LocalProductCache implements ProductCache {
  LocalProductCache(String endpoint) : _key = 'catalog.v1.$endpoint';
  final String _key;
  late final _preferences = SharedPreferencesAsync();

  @override
  Future<CatalogSnapshot?> read() async {
    final value = await _preferences.getString(_key);
    return value == null ? null : CatalogSnapshot.decode(value);
  }

  @override
  Future<void> write(CatalogSnapshot snapshot) =>
      _preferences.setString(_key, snapshot.encode());
}
