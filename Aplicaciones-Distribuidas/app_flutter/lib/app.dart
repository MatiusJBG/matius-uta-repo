import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/backend_configuration.dart';
import 'data/product_repository.dart';
import 'data/product_cache.dart';
import 'ui/inventory_controller.dart';
import 'ui/inventory_screen.dart';
import 'ui/theme.dart';

class InventoryApp extends StatefulWidget {
  const InventoryApp({super.key, this.repository});
  final ProductRepository? repository;
  @override
  State<InventoryApp> createState() => _InventoryAppState();
}

class _InventoryAppState extends State<InventoryApp> {
  late final controller = InventoryController(
    widget.repository ?? BackendConfiguration.create(),
    cache: widget.repository == null
        ? LocalProductCache(BackendConfiguration.productsUrl)
        : null,
  );
  @override
  void initState() {
    super.initState();
    controller.initialize();
    controller.startMonitoring();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Almacén · Productos',
    debugShowCheckedModeBanner: false,
    theme: inventoryTheme,
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: InventoryScreen(controller: controller),
  );
}
