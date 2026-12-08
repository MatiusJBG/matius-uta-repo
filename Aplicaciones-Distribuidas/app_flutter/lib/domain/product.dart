/// Money is stored as cents to avoid binary floating-point arithmetic.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.priceCents,
    required this.stock,
    this.description,
    this.imageUrl,
    this.isActive = true,
    this.version,
  });
  final int id;
  final String name;
  final int priceCents;
  final int stock;
  final String? description;
  final String? imageUrl;
  final bool? isActive;
  final String? version;

  /// En la base de datos SQL Server, el identificador es un entero autoincremental (1, 2, 3...).
  String get idDisplay => 'ID: $id';
  String get code => 'ID: $id';

  String get price => formatMoney(priceCents);
  Product copyWith({int? id, bool? isActive, String? version}) => Product(
    id: id ?? this.id,
    name: name,
    priceCents: priceCents,
    stock: stock,
    description: description,
    imageUrl: imageUrl,
    isActive: isActive ?? this.isActive,
    version: version ?? this.version,
  );
  Map<String, Object?> toJson({bool creating = false}) => {
    'name': name,
    'price': decimalPrice(priceCents),
    'stock': stock,
    'description': description ?? '',
    'image_url': imageUrl ?? '',
    'is_active': isActive ?? true,
    if (!creating && version != null) 'version': version,
  };
  bool sameValues(Product other) =>
      name.trim() == other.name.trim() &&
      priceCents == other.priceCents &&
      stock == other.stock &&
      (description ?? '').trim() == (other.description ?? '').trim() &&
      (imageUrl ?? '').trim() == (other.imageUrl ?? '').trim() &&
      isActive == other.isActive;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: _parseId(json['id'] ?? json['ID'] ?? json['Id']),
    name: (json['name'] ?? json['Name'] ?? '') as String,
    priceCents:
        parsePrice('${json['price'] ?? json['Price']}') ??
        (throw const FormatException('Precio inválido')),
    stock: _parseStock(json['stock'] ?? json['Stock']),
    description: (json['description'] ?? json['Description']) as String?,
    imageUrl: (json['image_url'] ?? json['imageUrl'] ?? json['ImageUrl']) as String?,
    isActive: (json['is_active'] ?? json['isActive'] ?? json['IsActive']) as bool?,
    version: (json['version'] ?? json['Version']) as String?,
  );
}

int _parseId(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

int _parseStock(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value.trim()) ?? 0;
  return 0;
}

String decimalPrice(int cents) =>
    '${cents ~/ 100}.${(cents % 100).toString().padLeft(2, '0')}';
String formatMoney(int cents) => '\$${decimalPrice(cents)}';
int? parsePrice(String raw) {
  final value = raw.trim().replaceAll(',', '.');
  if (!RegExp(r'^\d{1,8}(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  return int.parse(parts[0]) * 100 +
      (parts.length == 2 ? int.parse(parts[1].padRight(2, '0')) : 0);
}

abstract final class ProductValidation {
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Escribe el nombre del producto.';
    }
    if (value.trim().length > 200) return 'Usa hasta 200 caracteres.';
    if (!RegExp(r'^[a-zA-Z0-9áéíóúÁÉÍÓÚñÑüÜ\s,.]+$').hasMatch(value)) {
      return 'Solo se aceptan letras, números, comas y puntos.';
    }
    return null;
  }

  static String? price(String? value) => parsePrice(value ?? '') == null
      ? 'Ingresa de 0 a 99999999,99, con máximo 2 decimales.'
      : null;

  static String? stock(String? value) {
    final stock = int.tryParse(value?.trim() ?? '');
    return stock == null || stock < 0 || stock > 2147483647
        ? 'Ingresa un entero entre 0 y 2147483647.'
        : null;
  }

  static String? description(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    if (value.length > 500) return 'Usa hasta 500 caracteres.';
    return null;
  }

  static String? imageUrl(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final uri = Uri.tryParse(value.trim());
    return value.length > 500 ||
            uri == null ||
            !['http', 'https'].contains(uri.scheme) ||
            uri.host.isEmpty
        ? 'Usa una URL HTTP o HTTPS válida de hasta 500 caracteres.'
        : null;
  }
}
