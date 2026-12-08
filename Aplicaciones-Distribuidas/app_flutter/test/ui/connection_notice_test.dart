import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/data/product_repository.dart';
import 'package:app_flutter/domain/product.dart';
import 'package:app_flutter/ui/inventory_controller.dart';
import 'package:app_flutter/ui/product_widgets.dart';
import 'package:app_flutter/ui/theme.dart';

class ConnectionRepository extends ProductRepository {
  ConnectionMode mode = ConnectionMode.connecting;
  @override
  ConnectionMode get connectionMode => mode;
  void transition(ConnectionMode value) {
    mode = value;
    notifyListeners();
  }

  @override
  Future<List<Product>> fetchAll() async => [];
  @override
  Future<Product> save(Product product) async => product;
  @override
  Future<void> delete(int id) async {}
}

void main() {
  testWidgets(
    'solo lectura persistente, recuperación verde durante cinco segundos',
    (tester) async {
      final repo = ConnectionRepository();
      final controller = InventoryController(repo);
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListenableBuilder(
              listenable: controller,
              builder: (_, _) => controller.connectionNotice == null
                  ? const SizedBox()
                  : Notice(
                      message: controller.connectionNotice!,
                      success: controller.connectionNoticeIsSuccess,
                    ),
            ),
          ),
        ),
      );
      repo.transition(ConnectionMode.readOnly);
      await tester.pump(const Duration(seconds: 20));
      expect(find.textContaining('modo de solo lectura'), findsOneWidget);
      controller.error = 'Error anterior';
      repo.transition(ConnectionMode.primary);
      await tester.pump();
      expect(controller.error, isNull);
      expect(find.text('Conectado'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Conectado')).style!.color,
        AppColors.green,
      );
      expect(find.textContaining('modo de solo lectura'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      repo.transition(ConnectionMode.primary);
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('Conectado'), findsNothing);
      repo.transition(ConnectionMode.readOnly);
      repo.transition(ConnectionMode.primary);
      await tester.pump(const Duration(seconds: 2));
      repo.transition(ConnectionMode.readOnly);
      await tester.pump(const Duration(seconds: 10));
      expect(find.textContaining('modo de solo lectura'), findsOneWidget);
      expect(find.text('Conectado'), findsNothing);
    },
  );
}
