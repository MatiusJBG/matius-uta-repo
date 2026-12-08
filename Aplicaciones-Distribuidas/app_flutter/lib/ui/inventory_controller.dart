import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/product_repository.dart';
import '../data/product_cache.dart';
import '../domain/product.dart';

class InventoryController extends ChangeNotifier {
  InventoryController(
    this.repository, {
    this.cache,
    this.monitorInterval = const Duration(seconds: 5),
  }) {
    _lastConnectionMode = repository.connectionMode;
    repository.addListener(_connectionChanged);
  }

  final ProductRepository repository;
  final ProductCache? cache;
  bool _restoring = false;
  Future<void> _cacheWrites = Future.value();
  DateTime? lastUpdatedAt;
  String? cacheWarning;
  bool get canReconnect => !loading && !checking && !saving && !_restoring;
  String? get cachedDataNotice {
    if (lastUpdatedAt == null || connectionMode == ConnectionMode.primary) return null;
    final date = lastUpdatedAt!.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Última actualización: ${two(date.day)}/${two(date.month)}/${date.year} '
        '${two(date.hour)}:${two(date.minute)}. Los datos pueden estar desactualizados.';
  }
  final Duration monitorInterval;
  Timer? _monitor;
  Timer? _connectedTimer;
  late ConnectionMode _lastConnectionMode;
  bool _showConnected = false;
  bool get connectionNoticeIsSuccess =>
      connectionMode == ConnectionMode.primary && _showConnected;

  void _connectionChanged() {
    final current = connectionMode;
    if (current != _lastConnectionMode) {
      _connectedTimer?.cancel();
      _showConnected = current == ConnectionMode.primary;
      if (_showConnected) {
        error = null;
        _connectedTimer = Timer(const Duration(seconds: 5), () {
          _showConnected = false;
          _notify();
        });
      }
      _lastConnectionMode = current;
    }
    _notify();
  }

  bool _disposed = false;
  bool checking = false;
  bool loading = false;
  bool saving = false;
  int _revision = 0;
  String? error;
  String query = '';
  int page = 0;
  static const pageSize = 8;
  List<Product> _products = [];
  List<Product> get products => List.unmodifiable(_products);
  ConnectionMode get connectionMode => repository.connectionMode;
  bool get canWrite => connectionMode == ConnectionMode.primary;
  bool get canModify => canWrite && !loading && !saving;
  String? get connectionNotice => switch (connectionMode) {
    ConnectionMode.connecting => 'Conectando con el catálogo…',
    ConnectionMode.primary => _showConnected ? 'Conectado' : null,
    ConnectionMode.readOnly => 'Se perdió la conexión con el servicio de edición. Temporalmente estás en modo de solo lectura. La conexión se comprobará automáticamente.',
    ConnectionMode.offline => 'El servidor está teniendo problemas. Gracias por tu paciencia. '
        'Intentaremos conectarnos automáticamente; también puedes pulsar Reintentar conexión. '
        '${lastUpdatedAt != null ? 'Conservamos el último catálogo disponible para que puedas consultarlo.' : 'Aún no hay un catálogo guardado en este dispositivo.'}',
  };

  void startMonitoring() {
    if (!repository.monitorsConnection || _monitor != null || _disposed) return;
    _monitor = Timer.periodic(monitorInterval, (_) => _load(background: true));
  }

  List<Product> get results {
    final text = query.trim().toLowerCase();
    return _products
        .where(
          (p) => '${p.id} id:${p.id} #${p.id} ${p.name} ${p.code} ${p.description ?? ''}'
              .toLowerCase()
              .contains(text),
        )
        .toList();
  }

  List<Product> get visible =>
      results.skip(page * pageSize).take(pageSize).toList();
  int get pageCount => (results.length / pageSize).ceil().clamp(1, 1000000000);

  void search(String value) {
    query = value;
    page = 0;
    _notify();
  }

  void goToPage(int value) {
    page = value.clamp(0, pageCount - 1);
    _notify();
  }

  Future<void> initialize() async {
    if (_restoring || _disposed) return;
    _restoring = true;
    try {
      final snapshot = await cache?.read();
      if (_disposed) return;
      if (snapshot != null) {
        _products = snapshot.products;
        lastUpdatedAt = snapshot.updatedAt;
      }
    } catch (_) {
      cacheWarning = 'No pudimos recuperar la copia local. Intentaremos cargar el catálogo desde el servidor.';
    } finally {
      _restoring = false;
      _notify();
    }
    await _load();
  }

  Future<void> reconnect() => _load(background: true);

  Future<void> _persist() {
    if (cache == null || lastUpdatedAt == null) return Future.value();
    final snapshot = CatalogSnapshot(products: _products, updatedAt: lastUpdatedAt!);
    _cacheWrites = _cacheWrites.then((_) async {
      try {
        await cache!.write(snapshot);
        cacheWarning = null;
      } catch (_) {
        cacheWarning = 'Conservamos los productos en esta sesión, pero no pudimos guardar la copia local. Evita recargar o cerrar la aplicación mientras no haya conexión.';
      }
    });
    return _cacheWrites;
  }

  Future<void> _load({bool background = false}) async {
    if (loading || saving || checking || _restoring || _disposed) return;
    checking = background;
    loading = !background;
    final revision = _revision;
    _notify();
    try {
      final products = await repository.fetchAll();
      // A background read started before a mutation must not overwrite its result.
      if (_disposed || revision != _revision) return;
      _products = products;
      lastUpdatedAt = DateTime.now();
      error = null;
      page = page.clamp(0, pageCount - 1);
      await _persist();
    } on RepositoryException catch (e) {
      if (!_disposed && revision == _revision) error = e.message;
    } catch (_) {
      if (!_disposed && revision == _revision) {
        error = 'No se pudo actualizar el catálogo. Lo intentaremos automáticamente.';
      }
    } finally {
      loading = false;
      checking = false;
      _notify();
    }
  }

  void _beginMutation() {
    if (!canModify) {
      throw const RepositoryException(
        'No es posible modificar el catálogo en este momento. Espera a que se restablezca la conexión.',
      );
    }
    saving = true;
    _revision++;
    _notify();
  }

  Future<Product> save(Product product) async {
    _beginMutation();
    try {
      final result = await repository.save(product);
      final index = _products.indexWhere((p) => p.id == result.id);
      if (index < 0) {
        _products = [result, ..._products];
      } else {
        _products = [..._products]..[index] = result;
      }
      error = null;
      page = page.clamp(0, pageCount - 1);
      lastUpdatedAt = DateTime.now();
      await _persist();
      return result;
    } finally {
      saving = false;
      _notify();
      // Do not await a secondary read before reporting a confirmed write.
      unawaited(_load(background: true));
    }
  }

  Future<void> delete(Product product) async {
    _beginMutation();
    try {
      await repository.delete(product.id);
      _products = _products.where((p) => p.id != product.id).toList();
      error = null;
      page = page.clamp(0, pageCount - 1);
      lastUpdatedAt = DateTime.now();
      await _persist();
    } finally {
      saving = false;
      _notify();
      unawaited(_load(background: true));
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _monitor?.cancel();
    _connectedTimer?.cancel();
    repository.removeListener(_connectionChanged);
    repository.dispose();
    super.dispose();
  }
}
