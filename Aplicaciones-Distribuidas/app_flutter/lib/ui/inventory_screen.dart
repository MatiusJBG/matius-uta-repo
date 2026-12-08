import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/product_repository.dart';
import '../domain/product.dart';
import 'inventory_controller.dart';
import 'product_editor.dart';
import 'product_widgets.dart';
import 'product_list.dart';
import 'server_down_screen.dart';
import 'theme.dart';
import 'help_screen.dart';

class InventoryScreen extends StatefulWidget {
  const InventoryScreen({super.key, required this.controller});
  final InventoryController controller;
  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  InventoryController get model => widget.controller;

  /// Previene navegar dos veces al ServerDownScreen si notifyListeners se
  /// dispara varias veces antes de que la ruta termine de animarse.
  bool _serverDownShown = false;

  @override
  void initState() {
    super.initState();
    model.addListener(_handleConnectionChange);
    // Si la app arranca ya en modo offline, espera al primer frame para navegar.
    if (model.connectionMode == ConnectionMode.offline) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showServerDown();
      });
    }
  }

  /// Se invoca cada vez que el repositorio llama a notifyListeners().
  /// Solo actúa cuando la conexión pasa a offline y la pantalla no está ya abierta.
  void _handleConnectionChange() {
    if (!mounted) return;
    if (model.connectionMode == ConnectionMode.offline && !_serverDownShown) {
      _showServerDown();
    }
  }

  /// Navega al [ServerDownScreen] con una transición de fundido.
  /// Al volver (el servidor se recuperó) muestra el aviso de reconexión exitosa.
  void _showServerDown() {
    if (_serverDownShown || !mounted) return;
    _serverDownShown = true;
    Navigator.of(context).push<void>(
      PageRouteBuilder<void>(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, _, _) => ServerDownScreen(controller: model),
        transitionsBuilder: (_, animation, _, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeIn),
          child: child,
        ),
      ),
    ).then((_) {
      _serverDownShown = false;
      if (!mounted) return;
      // El pop ocurre cuando el servidor se recupera: mostrar confirmación.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Row(
            children: [
              Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  '¡Estamos de vuelta! El servicio se ha restablecido correctamente.',
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF1B5E20),
          duration: const Duration(seconds: 6),
          behavior: SnackBarBehavior.floating,
        ),
      );
    });
  }

  @override
  void dispose() {
    model.removeListener(_handleConnectionChange);
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }


  void _message(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit([Product? product]) async {
    if (!model.canModify) return;
    final result = await showDialog<Product>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProductEditor(controller: model, product: product),
    );
    if (result != null && mounted) {
      _message(
        '${result.name}: producto ${product == null ? 'creado' : 'actualizado'}.',
      );
    }
  }

  Future<void> _delete(Product product) async {
    if (!model.canModify) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Eliminar producto?'),
        content: Text(
          '¿Seguro que quieres eliminar “${product.name}”? Dejará de aparecer en el catálogo.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.burgundy),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await model.delete(product);
      if (mounted) _message('${product.name}: producto eliminado.');
    } on RepositoryException catch (e) {
      if (mounted) _message(e.message);
    } catch (_) {
      if (mounted) {
        _message(
          'No se pudo eliminar el producto. El catálogo se actualizará automáticamente.',
        );
      }
    }
  }

  void _details(Product product) => showDialog<void>(
    context: context,
    builder: (context) => ListenableBuilder(
      listenable: model,
      builder: (context, _) {
        final matches = model.products.where((p) => p.id == product.id);
        final current = matches.isEmpty ? null : matches.first;
        return AlertDialog(
          title: Text(current?.name ?? 'Producto no disponible'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: current == null
                  ? const Text('Este producto ya no aparece en el catálogo.')
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Center(
                          child: ProductImage(product: current, size: 220),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'ID: ${current.id}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          current.price,
                          style: Theme.of(context).textTheme.headlineLarge,
                        ),
                        const Text('Precio unitario en USD'),
                        const SizedBox(height: 16),
                        StockLabel(product: current),
                        const Divider(height: 32),
                        Text(
                          current.description?.isNotEmpty == true
                              ? current.description!
                              : 'Sin descripción.',
                        ),
                      ],
                    ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cerrar'),
            ),
            FilledButton(
              onPressed: !model.canModify || current == null
                  ? null
                  : () {
                      Navigator.pop(context);
                      _edit(current);
                    },
              child: const Text('Editar producto'),
            ),
          ],
        );
      },
    ),
  );

  void _showHelp() => showDialog<void>(
    context: context,
    builder: (context) => Dialog(
      child: SizedBox(
        width: 640,
        height: 600,
        child: HelpScreen(onBack: () => Navigator.pop(context)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.keyK, control: true): () =>
          _searchFocus.requestFocus(),
      const SingleActivator(
        LogicalKeyboardKey.keyN,
        control: true,
        alt: true,
      ): () =>
          _edit(),
    },
    child: Focus(
      autofocus: true,
      child: ListenableBuilder(
        listenable: model,
        builder: (context, _) => Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'almacén',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontWeight: FontWeight.w800,
                            fontSize: 22,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      Flexible(
                        child: Semantics(
                          liveRegion: true,
                          child: Text(switch (model.connectionMode) {
                            ConnectionMode.primary => 'Conectado',
                            ConnectionMode.readOnly => 'Solo lectura',
                            ConnectionMode.offline => 'Sin conexión',
                            ConnectionMode.connecting => 'Conectando…',
                          }, style: const TextStyle(fontSize: 12)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      IconButton(
                        tooltip: 'Guía de uso',
                        onPressed: _showHelp,
                        icon: const Icon(Icons.help_outline),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1280),
                      child: _catalog(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  Widget _catalog() => LayoutBuilder(
    builder: (context, constraints) {
      final compact = constraints.maxWidth < 700;
      return ListView(
        padding: EdgeInsets.all(compact ? 18 : 32),
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 24,
            runSpacing: 16,
            children: [
              Text(
                'Catálogo de productos',
                style: Theme.of(context).textTheme.headlineLarge,
              ),
              FilledButton.icon(
                onPressed: model.canModify ? () => _edit() : null,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('Nuevo producto'),
              ),
            ],
          ),
          const SizedBox(height: 28),
          if (model.connectionNotice != null) ...[
            Notice(
              message: model.connectionNotice!,
              success: model.connectionNoticeIsSuccess,
            ),
            const SizedBox(height: 16),
          ] else if (model.error != null) ...[
            Notice(message: model.error!, error: true),
            const SizedBox(height: 16),
          ],
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: TextField(
                    controller: _search,
                    focusNode: _searchFocus,
                    onChanged: model.search,
                    decoration: InputDecoration(
                      labelText: 'Buscar productos',
                      hintText: 'Nombre, código o descripción',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: model.query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Limpiar búsqueda',
                              onPressed: () {
                                _search.clear();
                                model.search('');
                              },
                              icon: const Icon(Icons.close),
                            ),
                    ),
                  ),
                ),
                if (model.loading)
                  const LinearProgressIndicator(
                    minHeight: 3,
                    semanticsLabel: 'Cargando productos',
                  ),
                if (!model.loading && model.results.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        model.error != null
                            ? 'Esperando conexión para cargar los productos…'
                            : model.query.isNotEmpty
                            ? 'No hay productos que coincidan con tu búsqueda.'
                            : 'Todavía no hay productos en el catálogo.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                if (model.visible.isNotEmpty)
                  ProductList(
                    model: model,
                    compact: compact,
                    onDetails: _details,
                    onEdit: _edit,
                    onDelete: _delete,
                  ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      Text(
                        '${model.results.length} resultados',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (model.pageCount > 1)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Página anterior',
                              onPressed: model.page > 0
                                  ? () => model.goToPage(model.page - 1)
                                  : null,
                              icon: const Icon(Icons.chevron_left),
                            ),
                            Text('${model.page + 1} de ${model.pageCount}'),
                            IconButton(
                              tooltip: 'Página siguiente',
                              onPressed: model.page + 1 < model.pageCount
                                  ? () => model.goToPage(model.page + 1)
                                  : null,
                              icon: const Icon(Icons.chevron_right),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    },
  );
}
