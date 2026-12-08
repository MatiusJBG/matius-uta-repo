import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/app.dart';

import 'support/memory_product_repository.dart';

void main() {
  setUpAll(() async {
    await (FontLoader('InventorySans')
          ..addFont(rootBundle.load('assets/fonts/roboto-regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/roboto-bold.ttf')))
        .load();
    await (FontLoader(
      'Manrope',
    )..addFont(rootBundle.load('assets/fonts/manrope-variable.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  Future<MemoryProductRepository> launch(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = MemoryProductRepository();
    await tester.pumpWidget(InventoryApp(repository: repo));
    await tester.pumpAndSettle();
    return repo;
  }

  for (final size in [
    const Size(1440, 1100),
    const Size(768, 1024),
    const Size(390, 844),
    const Size(320, 740),
  ]) {
    testWidgets('catálogo adaptable a ${size.width}', (tester) async {
      await launch(tester, size);
      expect(find.text('Catálogo de productos'), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.byTooltip('Actualizar catálogo'), findsNothing);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -1500));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Página siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('2 de 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('buscar y limpiar', (tester) async {
    await launch(tester, const Size(1440, 1100));
    await tester.enterText(find.byType(TextField).first, 'Producto 12');
    await tester.pumpAndSettle();
    expect(find.text('1 resultados'), findsOneWidget);
    await tester.tap(find.byTooltip('Limpiar búsqueda'));
    await tester.pumpAndSettle();
    expect(find.text('12 resultados'), findsOneWidget);
  });

  testWidgets('guardar sin cambios cierra sin preguntar ni enviar', (
    tester,
  ) async {
    final repo = await launch(tester, const Size(1440, 1100));
    await tester.tap(find.byTooltip('Editar Producto 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-product')));
    await tester.pumpAndSettle();
    expect(find.text('¿Guardar cambios?'), findsNothing);
    expect(repo.writes, 0);
    expect(find.byKey(const Key('product-name')), findsNothing);
  });

  testWidgets('editar exige confirmación y notifica', (tester) async {
    final repo = await launch(tester, const Size(1440, 1100));
    await tester.tap(find.byTooltip('Editar Producto 1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('product-stock')), '3');
    await tester.tap(find.byKey(const Key('save-product')));
    await tester.pumpAndSettle();
    expect(find.text('¿Guardar cambios?'), findsOneWidget);
    expect(repo.writes, 0);
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    expect(repo.writes, 1);
    expect(find.text('3 unidades'), findsOneWidget);
    expect(find.text('Producto 1: producto actualizado.'), findsOneWidget);
  });

  testWidgets('eliminar exige confirmación y retira el producto', (
    tester,
  ) async {
    final repo = await launch(tester, const Size(1440, 1100));
    await tester.tap(find.byTooltip('Más opciones para Producto 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar producto'));
    await tester.pumpAndSettle();
    expect(find.text('¿Eliminar producto?'), findsOneWidget);
    expect(repo.writes, 0);
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(repo.writes, 1);
    expect(find.text('Producto 1: producto eliminado.'), findsOneWidget);
    expect(find.text('11 resultados'), findsOneWidget);
  });

  testWidgets('crear valida los campos y notifica', (tester) async {
    final repo = await launch(tester, const Size(1440, 1100));
    await tester.tap(find.text('Nuevo producto'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-product')));
    await tester.pumpAndSettle();
    expect(find.text('Escribe el nombre del producto.'), findsOneWidget);
    expect(repo.writes, 0);
    await tester.enterText(find.byKey(const Key('product-name')), 'Nuevo');
    await tester.enterText(find.byKey(const Key('product-price')), '24,50');
    await tester.tap(find.byKey(const Key('save-product')));
    await tester.pumpAndSettle();
    expect(find.text('Nuevo: producto creado.'), findsOneWidget);
    expect(find.text('13 resultados'), findsOneWidget);
  });
}
