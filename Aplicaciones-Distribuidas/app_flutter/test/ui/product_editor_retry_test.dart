import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/data/product_repository.dart';
import 'package:app_flutter/domain/product.dart';
import 'package:app_flutter/ui/inventory_controller.dart';
import 'package:app_flutter/ui/product_editor.dart';

class FakeControllableRepository extends ProductRepository {
  ConnectionMode mode = ConnectionMode.primary;
  @override
  ConnectionMode get connectionMode => mode;
  @override
  bool get monitorsConnection => true;

  bool failSaveWithConnectionError = false;
  int writes = 0;

  void setMode(ConnectionMode newMode) {
    mode = newMode;
    notifyListeners();
  }

  @override
  Future<List<Product>> fetchAll() async => [];

  @override
  Future<Product> save(Product product) async {
    if (failSaveWithConnectionError) {
      mode = ConnectionMode.readOnly;
      notifyListeners();
      throw const ServiceUnavailableException('Fallo de conexión con Flask');
    }
    writes++;
    return product.copyWith(id: product.id == 0 ? 99 : product.id);
  }

  @override
  Future<void> delete(int id) async {}
}

void main() {
  setUpAll(() async {
    await (FontLoader('MaterialIcons')
          ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf')))
        .load();
  });

  testWidgets(
    'si falla la conexión al guardar, se queda en espera y guarda automáticamente al reconectar',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeControllableRepository();
      final controller = InventoryController(repo);
      addTearDown(controller.dispose);
      Product? savedResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  savedResult = await showDialog<Product>(
                    context: context,
                    builder: (_) => ProductEditor(controller: controller),
                  );
                },
                child: const Text('Abrir editor'),
              ),
            ),
          ),
        ),
      );

      // Abrir editor
      await tester.tap(find.text('Abrir editor'));
      await tester.pumpAndSettle();

      // Llenar formulario
      await tester.enterText(find.byKey(const Key('product-name')), 'Teclado Mecanico');
      await tester.enterText(find.byKey(const Key('product-price')), '50,00');
      await tester.enterText(find.byKey(const Key('product-stock')), '10');
      await tester.pumpAndSettle();

      // Simular que Flask se cae justo al guardar
      repo.failSaveWithConnectionError = true;

      // Presionar Guardar producto
      await tester.tap(find.byKey(const Key('save-product')));
      await tester.pump(); // Inicia el guardado
      await tester.pump(const Duration(milliseconds: 100)); // Procesa el error

      // Debe quedarse en espera y mostrar el aviso
      expect(
        find.text(
          'Se perdió la conexión con el servidor (Flask). El formulario está en espera y guardará automáticamente tus datos en cuanto se restablezca la conexión.',
        ),
        findsOneWidget,
      );
      expect(find.text('Esperando conexión para guardar…'), findsOneWidget);
      expect(find.text('Cancelar espera'), findsNWidgets(2));
      expect(repo.writes, 0);

      // Simular que Flask se recupera
      repo.failSaveWithConnectionError = false;
      repo.setMode(ConnectionMode.primary);

      // El listener debe detectar la reconexión y guardar automáticamente
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      // El producto debe haberse guardado y el diálogo cerrado
      expect(repo.writes, 1);
      expect(savedResult, isNotNull);
      expect(savedResult!.name, 'Teclado Mecanico');
      expect(savedResult!.id, 99);
      expect(find.byType(ProductEditor), findsNothing);

      // Limpiar temporizadores pendientes del controller
      await tester.pump(const Duration(seconds: 6));
    },
  );

  testWidgets(
    'actualiza el botón cuando la conexión con el servidor cae y se recupera',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = FakeControllableRepository();
      final controller = InventoryController(repo);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ProductEditor(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Estado inicial conectado
      expect(find.text('Guardar producto'), findsOneWidget);

      // Cae conexión con Flask (pasa a solo lectura)
      repo.setMode(ConnectionMode.readOnly);
      await tester.pumpAndSettle();

      // El botón se actualiza indicando que guardará al reconectar
      expect(find.text('Guardar al reconectar'), findsOneWidget);

      // Flask se recupera
      repo.setMode(ConnectionMode.primary);
      await tester.pumpAndSettle();

      // El botón vuelve a actualizarse a Guardar producto
      expect(find.text('Guardar producto'), findsOneWidget);

      // Limpiar temporizadores pendientes del controller
      await tester.pump(const Duration(seconds: 6));
    },
  );
}
