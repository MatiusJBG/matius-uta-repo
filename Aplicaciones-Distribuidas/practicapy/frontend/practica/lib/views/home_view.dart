import 'package:flutter/material.dart';

import '../controllers/product_controller.dart';
import 'widgets/product_form.dart';
import 'widgets/product_list.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key, this.productController});

  final ProductController? productController;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  late final ProductController _productController;

  @override
  void initState() {
    super.initState();
    _productController = widget.productController ?? ProductController();
    _productController.loadProducts();
  }

  @override
  void dispose() {
    if (widget.productController == null) _productController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Productos'),
      ),
      body: Column(
        children: [
          ProductForm(controller: _productController),
          const Divider(height: 1),
          Expanded(child: ProductList(controller: _productController)),
        ],
      ),
    );
  }
}
