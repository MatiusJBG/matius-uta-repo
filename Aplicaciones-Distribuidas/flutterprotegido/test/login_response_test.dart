import 'package:flutter_test/flutter_test.dart';
import 'package:flutterprotegido/models/login_response.dart';

void main() {
  test('Parsea el login del ApiSegura con usuario anidado', () {
    final response = LoginResponse.fromJson({
      "mensaje": "Login correcto",
      "usuario": {
        "id": 1,
        "usuarioNombre": "admin",
        "nombreCompleto": "Administrador",
        "rol": "ADMIN",
      },
      "token": "abc123",
      "expiracion": "2026-10-30T02:00:00",
    });

    expect(response.token, "abc123");
    expect(response.usuario, "admin");
    expect(response.expiracion, "2026-10-30T02:00:00");
  });
}
