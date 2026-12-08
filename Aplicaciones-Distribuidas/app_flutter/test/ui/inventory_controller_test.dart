import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/ui/inventory_controller.dart';

import '../support/memory_product_repository.dart';

void main() {
  test('buscador y paginación conservan el orden recibido', () async {
    final vm = InventoryController(MemoryProductRepository());
    addTearDown(vm.dispose);
    await vm.initialize();
    expect(vm.visible.length, 8);
    expect(vm.visible.first.id, 1);
    vm.goToPage(1);
    expect(vm.visible.length, 4);
    vm.search('Producto 12');
    expect(vm.page, 0);
    expect(vm.results.single.id, 12);
    vm.search('no existe');
    expect(vm.visible, isEmpty);
  });
  test('eliminar actualiza el catálogo local', () async {
    final vm = InventoryController(MemoryProductRepository());
    addTearDown(vm.dispose);
    await vm.initialize();
    await vm.delete(vm.products.first);
    expect(vm.products.length, 11);
    expect(vm.products.any((p) => p.id == 1), isFalse);
  });
}
