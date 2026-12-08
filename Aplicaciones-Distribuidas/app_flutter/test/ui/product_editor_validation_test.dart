import 'package:flutter_test/flutter_test.dart';
import 'package:app_flutter/ui/product_editor.dart';

void main() {
  group('Validaciones de formato en ProductEditor', () {
    test('PriceInputFormatter restringe estrictamente a números y coma decimal', () {
      final f = PriceInputFormatter();

      // Permitidos
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '150')).text, '150');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '150,5')).text, '150,5');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '150,50')).text, '150,50');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '150.50')).text, '150,50');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: ',')).text, '0,');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '99999999,99')).text, '99999999,99');

      // Bloqueados (conserva valor anterior)
      const prev = TextEditingValue(text: '150,50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '150,505')).text, '150,50'); // 3 decimales
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '150,50,')).text, '150,50'); // segunda coma
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '150a50')).text, '150,50'); // letras
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '150-50')).text, '150,50'); // caracteres especiales
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '150,50🔥')).text, '150,50'); // emojis
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '100000000')).text, '150,50'); // > 8 dígitos enteros
    });

    test('StockInputFormatter restringe estrictamente a enteros no negativos dentro del límite SQL int', () {
      final f = StockInputFormatter();

      // Permitidos
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '0')).text, '0');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '50')).text, '50');
      expect(f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '2147483647')).text, '2147483647');

      // Bloqueados
      const prev = TextEditingValue(text: '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '-50')).text, '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '50,5')).text, '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '50.5')).text, '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '50a')).text, '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '50🔥')).text, '50');
      expect(f.formatEditUpdate(prev, const TextEditingValue(text: '2147483648')).text, '50');
    });
  });
}
