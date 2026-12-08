import 'api_product_repository.dart';
import 'product_repository.dart';

abstract final class BackendConfiguration {
  /// Complete public collection URL. Nginx owns backend selection and rewriting.
  static const productsUrl = String.fromEnvironment(
    'PRODUCTS_API_URL',
    defaultValue: 'http://10.63.141.200:90/api/products',
  );

  static ProductRepository create() => ApiProductRepository(productsUrl);
}
