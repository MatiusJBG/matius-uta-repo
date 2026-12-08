import 'package:flutter/material.dart';

import 'api.dart';
import 'tema.dart';
import 'ui.dart';

final sesion = Sesion();
final api = Api(sesion);

/// Pantalla de acceso (inicio de sesion).
class Bienvenida extends StatefulWidget {
  const Bienvenida({super.key});
  @override
  State<Bienvenida> createState() => _BienvenidaState();
}

class _BienvenidaState extends State<Bienvenida> {
  final _correo = TextEditingController(), _clave = TextEditingController();
  bool _cargando = false;
  String? _error;

  Future<void> _entrar() async {
    if (_correo.text.trim().isEmpty || _clave.text.isEmpty) {
      setState(() => _error = 'Escriba su correo y su contraseña.');
      return;
    }
    setState(() { _cargando = true; _error = null; });
    try {
      await api.login(_correo.text.trim(), _clave.text);
    } catch (e) {
      if (mounted) setState(() { _error = mensajeDe(e); _cargando = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Scaffold(
      body: SafeArea(
        child: Centrado(
          child: ListView(padding: const EdgeInsets.fromLTRB(28, 48, 28, 32), children: [
            const Marca(),
            const SizedBox(height: 72),
            Text('Sus resultados, al alcance de un clic.', style: serif(44, alto: 1.05)),
            const SizedBox(height: 14),
            Text('Reserve su cita, pague y consulte sus exámenes en un solo lugar.', style: TextStyle(color: p.suave, fontSize: 15, height: 1.45)),
            const SizedBox(height: 40),
            Campo('Correo electrónico', _correo, teclado: TextInputType.emailAddress),
            const SizedBox(height: 20),
            Campo('Contraseña', _clave, oculto: true, alSalir: _entrar),
            MensajeError(_error),
            const SizedBox(height: 28),
            SizedBox(width: double.infinity, child: Boton('Iniciar sesión', onPressed: _entrar, cargando: _cargando)),
            const SizedBox(height: 20),
            Center(
              child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
                Text('¿Primera vez aquí? ', style: TextStyle(color: p.suave, fontSize: 13)),
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Registro())),
                  child: Text('Crear una cuenta', style: TextStyle(color: p.tinta, fontWeight: FontWeight.w600, decoration: TextDecoration.underline)),
                ),
              ]),
            ),
            Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const Catalogo())),
                child: Text('Ver exámenes y precios', style: TextStyle(color: p.suave, fontSize: 13)),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Registro del paciente: crea la cuenta y entra directamente.
class Registro extends StatefulWidget {
  const Registro({super.key});
  @override
  State<Registro> createState() => _RegistroState();
}

class _RegistroState extends State<Registro> {
  final _c = {for (final k in ['cedula', 'nombres', 'apellidos', 'fecha_nacimiento', 'telefono', 'correo', 'password']) k: TextEditingController()};
  bool _cargando = false;
  String? _error;
  Map<String, dynamic> _errores = {};

  Future<void> _fecha() async {
    final hoy = DateTime.now();
    final d = await showDatePicker(
      context: context, initialDate: DateTime(hoy.year - 30), firstDate: DateTime(1900), lastDate: hoy,
      helpText: 'Fecha de nacimiento', cancelText: 'Cancelar', confirmText: 'Aceptar',
    );
    if (d != null) setState(() => _c['fecha_nacimiento']!.text = isoFecha(d));
  }

  Future<void> _crear() async {
    setState(() { _cargando = true; _error = null; _errores = {}; });
    final datos = {for (final e in _c.entries) e.key: e.value.text.trim()};
    if (datos['password']!.isEmpty) datos['password'] = _c['password']!.text;
    try {
      await api.registro(datos);
      await api.login(datos['correo']!, _c['password']!.text);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = mensajeDe(e);
        if (e is ApiException && e.errores != null) _errores = e.errores!;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    String? err(String k) => _errores[k] as String?;
    return Scaffold(
      body: SafeArea(
        child: Pantalla(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          pie: Boton('Crear cuenta', onPressed: _crear, cargando: _cargando),
          hijos: [
            const BarraAtras('Acceso'),
            const SizedBox(height: 8),
            Text('Cree su cuenta', style: serif(32)),
            const SizedBox(height: 8),
            Text('Con ella reserva citas y consulta sus resultados.', style: TextStyle(color: Paleta.de(context).suave, fontSize: 14)),
            const SizedBox(height: 24),
            Campo('Cédula', _c['cedula']!, teclado: TextInputType.number, error: err('cedula'), sugerencia: '10 dígitos'),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: Campo('Nombres', _c['nombres']!, error: err('nombres'))),
              const SizedBox(width: 12),
              Expanded(child: Campo('Apellidos', _c['apellidos']!, error: err('apellidos'))),
            ]),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _fecha,
              child: AbsorbPointer(child: Campo('Fecha de nacimiento', _c['fecha_nacimiento']!, error: err('fecha_nacimiento'), sugerencia: 'AAAA-MM-DD')),
            ),
            const SizedBox(height: 16),
            Campo('Teléfono (opcional)', _c['telefono']!, teclado: TextInputType.phone, error: err('telefono')),
            const SizedBox(height: 16),
            Campo('Correo electrónico', _c['correo']!, teclado: TextInputType.emailAddress, error: err('correo')),
            const SizedBox(height: 16),
            Campo('Contraseña', _c['password']!, oculto: true, error: err('password'), sugerencia: 'Mínimo 8 caracteres'),
            MensajeError(_error),
          ],
        ),
      ),
    );
  }
}

/// Catalogo publico de examenes (no requiere sesion).
class Catalogo extends StatefulWidget {
  const Catalogo({super.key});
  @override
  State<Catalogo> createState() => _CatalogoState();
}

class _CatalogoState extends State<Catalogo> {
  late Future<List<dynamic>> _futuro = api.examenes();

  String _rango(Map e) {
    final a = e['valor_referencia_min'], b = e['valor_referencia_max'];
    final u = e['unidad'] == null ? '' : ' ${e['unidad']}';
    if (a == null && b == null) return 'Resultado descriptivo';
    if (a != null && b != null) return 'Referencia ${_n(a)} a ${_n(b)}$u';
    return a != null ? 'Referencia desde ${_n(a)}$u' : 'Referencia hasta ${_n(b)}$u';
  }

  String _n(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<List<dynamic>>(
          future: _futuro,
          builder: (context, s) {
            final hijos = <Widget>[
              const BarraAtras('Acceso'),
              Text('Exámenes y precios', style: serif(32)),
              const SizedBox(height: 8),
              Text('Cree una cuenta para reservar su cita.', style: TextStyle(color: p.suave, fontSize: 14)),
              const SizedBox(height: 16),
            ];
            if (s.connectionState != ConnectionState.done) {
              hijos.add(const Cargando());
            } else if (s.hasError) {
              hijos.add(EstadoVacio('No se pudo cargar', detalle: mensajeDe(s.error!), reintentar: () => setState(() => _futuro = api.examenes())));
            } else {
              for (final e in s.data!) {
                hijos.add(Container(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.linea))),
                  child: Row(children: [
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(e['nombre'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(_rango(e as Map), style: TextStyle(color: p.suave, fontSize: 13)),
                    ])),
                    Text(dinero(e['precio'] as num), style: TextStyle(color: p.suave, fontFeatures: const [FontFeature.tabularFigures()])),
                  ]),
                ));
              }
            }
            return Centrado(child: ListView(padding: const EdgeInsets.fromLTRB(24, 8, 24, 24), children: hijos));
          },
        ),
      ),
    );
  }
}
