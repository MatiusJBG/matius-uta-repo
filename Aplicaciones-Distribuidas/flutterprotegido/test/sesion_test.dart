import 'package:flutter_test/flutter_test.dart';
import 'package:flutterprotegido/sesion.dart';

void main() {
  test('Si el token ya venció, el cierre es inmediato', () {
    final ahora = DateTime.parse("2026-10-30T15:00:00");
    final espera = esperaHastaExpiracion("2026-10-30T14:59:00", ahora);
    expect(espera, Duration.zero);
  });

  test('Si el token aún es válido, espera el tiempo restante', () {
    final ahora = DateTime.parse("2026-10-30T15:00:00");
    final espera = esperaHastaExpiracion("2026-10-30T15:05:00", ahora);
    expect(espera, const Duration(minutes: 5));
  });

  test('Lee la fecha de expiración que envía el API de .NET', () {
    final fecha = parsearExpiracion("2026-10-29T21:49:15.1791208-05:00");
    expect(fecha, isNotNull);
  });
}
