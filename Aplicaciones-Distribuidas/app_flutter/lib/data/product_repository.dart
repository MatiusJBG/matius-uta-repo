import 'package:flutter/foundation.dart';

import '../domain/product.dart';

enum ConnectionMode { connecting, primary, readOnly, offline }

abstract class ProductRepository extends ChangeNotifier {
  ConnectionMode get connectionMode => ConnectionMode.primary;
  bool get monitorsConnection => false;
  Future<List<Product>> fetchAll();
  Future<Product> save(Product product);
  Future<void> delete(int id);
}

class RepositoryException implements Exception {
  const RepositoryException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ConflictException extends RepositoryException {
  const ConflictException()
    : super(
        'El producto cambió mientras lo editabas. Cierra el formulario y revisa sus datos antes de guardar.',
      );
}

class ServiceUnavailableException extends RepositoryException {
  const ServiceUnavailableException(super.message);
}

class UnconfirmedWriteException extends RepositoryException {
  const UnconfirmedWriteException()
    : super(
        'No pudimos confirmar el cambio. Puede haberse guardado. '
        'El catálogo se actualizará automáticamente; revísalo antes de repetir la operación.',
      );
}
