import 'package:flutter/material.dart';

import 'acceso.dart';
import 'inicio.dart';
import 'tema.dart';

void main() {
  runApp(const PortalPaciente());
}

class PortalPaciente extends StatefulWidget {
  const PortalPaciente({super.key});
  @override
  State<PortalPaciente> createState() => _PortalPacienteState();
}

class _PortalPacienteState extends State<PortalPaciente> {
  @override
  void initState() {
    super.initState();
    sesion.cargar();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Laboratorio clínico',
        debugShowCheckedModeBanner: false,
        theme: construirTema(Brightness.light),
        darkTheme: construirTema(Brightness.dark),
        themeMode: ThemeMode.system,
        home: ListenableBuilder(
          listenable: sesion,
          builder: (context, _) {
            if (!sesion.lista) return const Scaffold(body: Center(child: CircularProgressIndicator(strokeWidth: 2)));
            return sesion.token == null ? const Bienvenida() : const Principal();
          },
        ),
      );
}
