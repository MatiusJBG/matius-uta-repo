import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../data/product_repository.dart';
import '../domain/product.dart';
import 'inventory_controller.dart';
import 'product_widgets.dart';

final _emojiPattern = RegExp(
  r'(\u00a9|\u00ae|[\u2000-\u3300]|\ud83c[\ud000-\udfff]|\ud83d[\ud000-\udfff]|\ud83e[\ud000-\udfff]|[\u{1F000}-\u{1FFFF}\u{2600}-\u{27BF}\u{FE00}-\u{FE0F}])',
  unicode: true,
);

class PriceInputFormatter extends TextInputFormatter {
  static final _regex = RegExp(r'^(0|[1-9]\d{0,7})?(,\d{0,2})?$');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    var text = newValue.text.replaceAll('.', ',');
    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }
    if (text == ',') {
      text = '0,';
    } else if (text.startsWith(',') && !text.startsWith('0,')) {
      text = '0$text';
    }

    if (_regex.hasMatch(text)) {
      final offsetDiff = text.length - newValue.text.length;
      return TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(
          offset: (newValue.selection.end + offsetDiff).clamp(0, text.length),
        ),
      );
    }
    return oldValue;
  }
}

class StockInputFormatter extends TextInputFormatter {
  static final _regex = RegExp(r'^(0|[1-9]\d{0,9})?$');
  static const int maxStock = 2147483647;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    if (_regex.hasMatch(text)) {
      final val = int.tryParse(text);
      if (val != null && val <= maxStock) {
        return newValue;
      }
    }
    return oldValue;
  }
}

class ProductEditor extends StatefulWidget {
  const ProductEditor({super.key, required this.controller, this.product});
  final InventoryController controller;
  final Product? product;
  @override
  State<ProductEditor> createState() => _ProductEditorState();
}

class _ProductEditorState extends State<ProductEditor> {
  late final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(
    text: widget.product == null
        ? ''
        : decimalPrice(widget.product!.priceCents).replaceAll('.', ','),
  );
  late final _stock = TextEditingController(
    text: widget.product?.stock.toString() ?? '0',
  );
  late final _description = TextEditingController(
    text: widget.product?.description,
  );
  late final _image = TextEditingController(text: widget.product?.imageUrl);
  late bool _isActive = widget.product?.isActive ?? true;

  Future<void> _toggleActive(bool targetValue) async {
    if (_saving) return;
    final action = targetValue ? 'activar' : 'desactivar';
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          '¿Confirmar $action producto${widget.product != null ? " (ID: ${widget.product!.id})" : ""}?',
        ),
        content: Text(
          targetValue
              ? '¿Estás seguro de que deseas ACTIVAR este producto${widget.product != null ? " (ID: ${widget.product!.id})" : ""}? Volverá a estar disponible en el catálogo del almacén.'
              : '¿Estás seguro de que deseas DESACTIVAR este producto${widget.product != null ? " (ID: ${widget.product!.id})" : ""}? Dejará de estar disponible para operaciones en el almacén.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(targetValue ? 'Activar' : 'Desactivar'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      setState(() {
        _isActive = targetValue;
      });
    }
  }

  bool get _dirty {
    final original = widget.product;
    return _name.text.trim() != (original?.name ?? '').trim() ||
        parsePrice(_price.text) != original?.priceCents ||
        int.tryParse(_stock.text.trim()) != (original?.stock ?? 0) ||
        _description.text.trim() != (original?.description ?? '').trim() ||
        _image.text.trim() != (original?.imageUrl ?? '').trim() ||
        _isActive != (original?.isActive ?? true);
  }

  bool _saving = false;
  String? _error;
  bool _waitingForConnection = false;
  Product? _pendingProduct;
  Timer? _retryTimer;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_connectionChanged);
  }

  void _connectionChanged() {
    if (!mounted) return;
    setState(() {});
    if (_waitingForConnection &&
        _pendingProduct != null &&
        widget.controller.canModify &&
        !_saving) {
      _executePendingSave();
    }
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    _retryTimer = null;
    widget.controller.removeListener(_connectionChanged);
    for (final c in [_name, _price, _stock, _description, _image]) {
      c.dispose();
    }
    super.dispose();
  }

  void _scheduleRetry() {
    _retryTimer?.cancel();
    _retryTimer = Timer.periodic(const Duration(seconds: 2), (_) {
      if (!mounted || !_waitingForConnection) {
        _retryTimer?.cancel();
        _retryTimer = null;
        return;
      }
      widget.controller.reconnect();
      if (widget.controller.canModify && !_saving && _pendingProduct != null) {
        _executePendingSave();
      }
    });
  }

  void _cancelWaiting() {
    _retryTimer?.cancel();
    _retryTimer = null;
    setState(() {
      _waitingForConnection = false;
      _pendingProduct = null;
      _saving = false;
      _error = 'Se canceló la espera para guardar. Los datos continúan en el formulario.';
    });
  }

  bool _isConnectionIssue(Object e) {
    if (e is ServiceUnavailableException || e is UnconfirmedWriteException) {
      return true;
    }
    final msg = e.toString().toLowerCase();
    return msg.contains('solo lectura') ||
        msg.contains('servidor') ||
        msg.contains('conexión') ||
        msg.contains('timeout') ||
        msg.contains('disponible');
  }

  Future<void> _executePendingSave() async {
    if (_saving || _pendingProduct == null) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final saved = await widget.controller.save(_pendingProduct!);
      _waitingForConnection = false;
      _pendingProduct = null;
      if (mounted) Navigator.pop(context, saved);
    } on RepositoryException catch (e) {
      if (!mounted) return;
      if (_isConnectionIssue(e) || !widget.controller.canModify) {
        setState(() {
          _saving = false;
          _waitingForConnection = true;
        });
        _scheduleRetry();
      } else {
        setState(() {
          _saving = false;
          _waitingForConnection = false;
          _pendingProduct = null;
          _error = e.message;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _waitingForConnection = true;
      });
      _scheduleRetry();
    }
  }

  Future<void> _close() async {
    if (_saving) return;
    if (_waitingForConnection) {
      final cancel = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Cancelar guardado pendiente?'),
          content: const Text(
            'El producto está esperando reconexión con el servidor para guardarse automáticamente. Si sales ahora, los cambios no se guardarán.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Seguir esperando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Salir sin guardar'),
            ),
          ],
        ),
      );
      if (cancel != true) return;
      _cancelWaiting();
      if (!mounted) return;
    }
    if (_dirty) {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('¿Descartar cambios?'),
          content: const Text(
            'Los cambios que hiciste todavía no se han guardado.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Seguir editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Descartar'),
            ),
          ],
        ),
      );
      if (discard != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_saving || _waitingForConnection) return;
    if (!_form.currentState!.validate()) return;
    final product = Product(
      id: widget.product?.id ?? 0,
      name: _name.text.trim(),
      priceCents: parsePrice(_price.text)!,
      stock: int.parse(_stock.text.trim()),
      description: _description.text.trim().isEmpty
          ? null
          : _description.text.trim(),
      imageUrl: _image.text.trim().isEmpty ? null : _image.text.trim(),
      isActive: _isActive,
      version: widget.product?.version,
    );
    if (widget.product != null) {
      if (product.sameValues(widget.product!)) {
        if (mounted) Navigator.pop(context);
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('¿Guardar cambios?'),
          content: Text(
            '¿Seguro que quieres actualizar “${widget.product!.name}” (ID: ${widget.product!.id})? Se guardarán los datos que modificaste.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Seguir editando'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Guardar cambios'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (confirmed != true) return;
    }

    _pendingProduct = product;

    if (!widget.controller.canModify) {
      setState(() {
        _waitingForConnection = true;
        _error = null;
      });
      _scheduleRetry();
      return;
    }

    _executePendingSave();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_dirty && !_saving && !_waitingForConnection,
    onPopInvokedWithResult: (didPop, result) {
      if (!didPop) _close();
    },
    child: Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _form,
            onChanged: () {
              setState(() {});
            },
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.product == null
                            ? 'Nuevo producto'
                            : 'Editar producto (ID: ${widget.product!.id})',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar formulario',
                      onPressed: _saving ? null : _close,
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text('Los campos con * son obligatorios.'),
                const SizedBox(height: 24),
                if (_waitingForConnection) ...[
                  Notice(
                    message:
                        'Se perdió la conexión con el servidor (Flask). El formulario está en espera y guardará automáticamente tus datos en cuanto se restablezca la conexión.',
                    action: TextButton(
                      onPressed: _cancelWaiting,
                      child: const Text('Cancelar espera'),
                    ),
                  ),
                  const SizedBox(height: 16),
                ] else if (widget.controller.connectionNotice != null) ...[
                  Notice(
                    message: widget.controller.connectionNotice!,
                    success: widget.controller.connectionNoticeIsSuccess,
                  ),
                  const SizedBox(height: 16),
                ],
                if (_error != null && !_waitingForConnection) ...[
                  Notice(message: _error!, error: true),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  key: const Key('product-name'),
                  controller: _name,
                  enabled: !_saving && !_waitingForConnection,
                  autofocus: true,
                  maxLength: 200,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(200),
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ\s,.]'),
                    ),
                    FilteringTextInputFormatter.deny(_emojiPattern),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Nombre *',
                    hintText: 'Ej. Teclado inalámbrico',
                    helperText: 'Solo letras, números, comas y punto final.',
                  ),
                  validator: ProductValidation.name,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('product-price'),
                  controller: _price,
                  enabled: !_saving && !_waitingForConnection,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(_emojiPattern),
                    PriceInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Precio unitario (USD) *',
                    prefixText: '\$ ',
                    helperText: 'Solo números y una coma decimal (máx. 2 decimales).',
                  ),
                  validator: ProductValidation.price,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  key: const Key('product-stock'),
                  controller: _stock,
                  enabled: !_saving && !_waitingForConnection,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.deny(_emojiPattern),
                    StockInputFormatter(),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Existencias *',
                    suffixText: 'unidades',
                    helperText: 'Solo números enteros (hasta 2147483647).',
                  ),
                  validator: ProductValidation.stock,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _description,
                  enabled: !_saving && !_waitingForConnection,
                  maxLength: 500,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  minLines: 2,
                  maxLines: 4,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(500),
                    FilteringTextInputFormatter.deny(_emojiPattern),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'Descripción',
                    alignLabelWithHint: true,
                  ),
                  validator: ProductValidation.description,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _image,
                  enabled: !_saving && !_waitingForConnection,
                  maxLength: 500,
                  maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  keyboardType: TextInputType.url,
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(500),
                    FilteringTextInputFormatter.deny(_emojiPattern),
                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                  ],
                  decoration: const InputDecoration(
                    labelText: 'URL de imagen',
                    hintText: 'https://...',
                    helperText:
                        'Opcional. Usa un enlace HTTP o HTTPS a la imagen.',
                  ),
                  validator: ProductValidation.imageUrl,
                ),
                const SizedBox(height: 16),
                SwitchListTile(
                  key: const Key('product-active-toggle'),
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Producto activo',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _isActive
                        ? 'El producto está activo y disponible en el catálogo.'
                        : 'El producto está inactivo o deshabilitado.',
                    style: const TextStyle(fontSize: 12),
                  ),
                  value: _isActive,
                  onChanged:
                      _saving || _waitingForConnection
                          ? null
                          : (val) => _toggleActive(val),
                ),
                const SizedBox(height: 24),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    if (_waitingForConnection)
                      OutlinedButton.icon(
                        onPressed: _cancelWaiting,
                        icon: const Icon(Icons.close, size: 18),
                        label: const Text('Cancelar espera'),
                      )
                    else
                      OutlinedButton(
                        onPressed: _saving ? null : _close,
                        child: const Text('Cancelar'),
                      ),
                    FilledButton.icon(
                      key: const Key('save-product'),
                      onPressed:
                          _saving || _waitingForConnection ? null : _save,
                      icon:
                          _saving || _waitingForConnection
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Icon(
                                  !widget.controller.canModify
                                      ? Icons.cloud_queue
                                      : Icons.check,
                                  size: 18,
                                ),
                      label: Text(
                        _saving
                            ? (_waitingForConnection
                                ? 'Reconectado. Guardando…'
                                : 'Guardando…')
                            : _waitingForConnection
                            ? 'Esperando conexión para guardar…'
                            : !widget.controller.canModify
                            ? 'Guardar al reconectar'
                            : 'Guardar producto',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
