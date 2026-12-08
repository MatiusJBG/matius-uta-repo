import 'login_page.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../sesion.dart';

class ProductosPage extends StatefulWidget {
  const ProductosPage({super.key});

  @override
  State<ProductosPage> createState() => _ProductosPageState();
}

class _ProductosPageState extends State<ProductosPage> {
  String resultado = "";

  void cerrarSesion() {
    limpiarSesion();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Sesión expirada"),
      ),
    );
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const LoginPage(),
      ),
      (route) => false,
    );
  }

  Future<void> obtenerProductos() async {
    final url = Uri.parse(
      "http://localhost:5000/api/productos"
    );
    final response = await http.get(
      url,
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $tokenGlobal",
      },
    );

    if(response.statusCode == 401){
      cerrarSesion();
      return;
    }
    if(response.statusCode == 200){
      setState(() {
        resultado = response.body;
      });
    } else {
      setState(() {
        resultado = "Error al obtener productos";
      });
    }
  }

  @override
  void initState() {
    super.initState();
    programarCierreAutomatico(cerrarSesion);
    obtenerProductos();
  }

  @override
  void dispose() {
    cancelarCierreAutomatico();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Productos Protegidos"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            ElevatedButton(
              onPressed: obtenerProductos,
              child: const Text("OBTENER PRODUCTOS"),
            ),
            const SizedBox(height: 20),
            Text(resultado),
          ],
        ),
      ),
    );
  }
}
