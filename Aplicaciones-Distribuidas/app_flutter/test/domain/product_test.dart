import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/domain/product.dart';

void main() {
  test('precio exacto en centavos, coma y límites de decimal(10,2)', () {
    expect(parsePrice('12,35'), 1235);
    expect(parsePrice('0.10'), 10);
    expect(parsePrice('99999999.99'), 9999999999);
    for (final invalid in ['-1', '1.234', '100000000', 'NaN', '', '1e2']) {
      expect(parsePrice(invalid), isNull, reason: invalid);
    }
  });
  test('valida campos obligatorios y límites de SQL', () {
    expect(ProductValidation.name('  '), isNotNull);
    expect(ProductValidation.name('x' * 201), isNotNull);
    expect(ProductValidation.stock('-1'), isNotNull);
    expect(ProductValidation.stock('1.5'), isNotNull);
    expect(ProductValidation.stock('2147483648'), isNotNull);
    expect(ProductValidation.stock('0'), isNull);
    expect(ProductValidation.imageUrl('https://example.com/image.png'), isNull);
    expect(ProductValidation.imageUrl('javascript:alert(1)'), isNotNull);
  });
  test('acepta campos opcionales nulos sin token de versión', () {
    final p = Product.fromJson({
      'id': 1,
      'name': 'Producto',
      'price': '12.30',
      'stock': 0,
      'description': null,
      'image_url': null,
      'is_active': null,
    });
    expect(p.isActive, isNull);
    expect(p.toJson()['price'], '12.30');
    expect(p.toJson(creating: true).containsKey('id'), isFalse);
  });
  test('valida caracteres permitidos en el nombre: solo letras, numeros, comas y puntos', () {
    expect(ProductValidation.name('Laptop Dell XPS 15, i7 16GB. Edición 2026'), isNull);
    expect(ProductValidation.name('Mouse Óptico, USB.'), isNull);
    expect(ProductValidation.name('Teclado @ Gamer'), isNotNull);
    expect(ProductValidation.name('Producto #1!'), isNotNull);
    expect(ProductValidation.name('Laptop 🔥 💻'), isNotNull);
    expect(ProductValidation.description('a' * 500), isNull);
    expect(ProductValidation.description('a' * 501), isNotNull);
  });
}
