import 'package:flutter/foundation.dart';

import '../models/product.dart';
import '../services/product_api.dart';

class ProductController extends ChangeNotifier {
  ProductController({ProductApi? api}) : _api = api ?? ProductApi();

  final ProductApi _api;

  List<Product> _products = [];
  bool _loading = false;
  String? _error;

  List<Product> get products => List.unmodifiable(_products);
  bool get loading => _loading;
  String? get error => _error;

  String _cleanErrorMessage(Object error) {
    final msg = error.toString();
    if (msg.startsWith('Exception: ')) {
      return msg.substring(11);
    }
    return msg;
  }

  Future<void> loadProducts() async {
    _loading = true;
    _error = null;
    notifyListeners();

    try {
      _products = await _api.fetchProducts();
    } catch (e) {
      _error = _cleanErrorMessage(e);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<String?> createProduct({
    required String name,
    required double price,
    required int stock,
  }) async {
    try {
      await _api.createProduct(Product(name: name, price: price, stock: stock));
      await loadProducts();
      return null;
    } catch (e) {
      return _cleanErrorMessage(e);
    }
  }
}
