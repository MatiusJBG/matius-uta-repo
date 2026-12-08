class Product {
  const Product({
    this.id,
    required this.name,
    required this.price,
    required this.stock,
  });

  final int? id;
  final String name;
  final double price;
  final int stock;

  factory Product.fromJson(Map<String, dynamic> json) {
    final rawPrice = json['price'];
    final rawStock = json['stock'];
    final rawId = json['id'];

    return Product(
      id: rawId is num
          ? rawId.toInt()
          : (rawId != null ? int.tryParse(rawId.toString()) : null),
      name: json['name']?.toString() ?? '',
      price: rawPrice is num
          ? rawPrice.toDouble()
          : (rawPrice != null ? double.tryParse(rawPrice.toString()) ?? 0.0 : 0.0),
      stock: rawStock is num
          ? rawStock.toInt()
          : (rawStock != null ? int.tryParse(rawStock.toString()) ?? 0 : 0),
    );
  }

  // El id lo asigna la base de datos al crear.
  Map<String, dynamic> toJson() => {
        'name': name,
        'price': price,
        'stock': stock,
      };
}
