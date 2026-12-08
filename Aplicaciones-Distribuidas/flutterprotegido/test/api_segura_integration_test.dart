import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutterprotegido/models/login_request.dart';
import 'package:flutterprotegido/services/auth_service.dart';

void main() {
  final productosUrl = Uri.parse("http://localhost:5000/api/productos");

  test('Login correcto y token da acceso a productos', () async {
    final auth = AuthService();
    final login = await auth.login(
      LoginRequest(usuario: "admin", password: "12345"),
    );

    expect(login.token, isNotEmpty);
    expect(login.usuario, "admin");

    final conToken = await http.get(
      productosUrl,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer ${login.token}",
      },
    );

    expect(conToken.statusCode, 200);
    expect(conToken.body, isNotEmpty);
  });

  test('Sin token o token inválido la API responde 401', () async {
    final sinToken = await http.get(
      productosUrl,
      headers: {"Content-Type": "application/json"},
    );
    expect(sinToken.statusCode, 401);

    final tokenMalo = await http.get(
      productosUrl,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer token-invalido",
      },
    );
    expect(tokenMalo.statusCode, 401);
  });

  test('Credenciales incorrectas no entregan token', () async {
    final auth = AuthService();
    expect(
      () => auth.login(
        LoginRequest(usuario: "admin", password: "clave-incorrecta"),
      ),
      throwsA(isA<Exception>()),
    );
  });
}
