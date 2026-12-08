// Estructura principal del paciente: inicio, reservar, resultados y cuenta.
import 'package:flutter/material.dart';

import 'acceso.dart';
import 'reserva.dart';
import 'resultados.dart';
import 'tema.dart';
import 'ui.dart';

/// Citas del paciente, compartidas por varias pantallas.
class Citas extends ChangeNotifier {
  List<Map<String, dynamic>> lista = [];
  bool cargando = false, cargada = false;
  String? error;

  Future<void> cargar() async {
    cargando = true;
    error = null;
    notifyListeners();
    try {
      lista = (await api.misCitas()).map((e) => Map<String, dynamic>.from(e as Map)).toList();
      cargada = true;
    } catch (e) {
      error = mensajeDe(e);
    }
    cargando = false;
    notifyListeners();
  }

  void limpiar() {
    lista = [];
    cargada = false;
    notifyListeners();
  }

  /// Proxima cita confirmada (la mas cercana que aun no pasa).
  Map<String, dynamic>? get proxima {
    final ahora = DateTime.now().subtract(const Duration(hours: 1));
    final futuras = lista.where((c) => c['estado_cita'] == 'CONFIRMADA' && DateTime.parse(c['inicio'] as String).isAfter(ahora)).toList()
      ..sort((a, b) => (a['inicio'] as String).compareTo(b['inicio'] as String));
    return futuras.isEmpty ? null : futuras.first;
  }

  bool pagada(Map c) => c['estado_pago'] == 'APROBADO';
  bool disponible(Map c) => pagada(c) && (c['estado_solicitud'] == 'RESULTADOS_LISTOS' || c['estado_solicitud'] == 'REVISADA');
  int get cuantosDisponibles => lista.where((c) => c['estado_cita'] != 'CANCELADA' && disponible(c)).length;
}

final citas = Citas();

class Principal extends StatefulWidget {
  const Principal({super.key});
  @override
  State<Principal> createState() => _PrincipalState();
}

class _PrincipalState extends State<Principal> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    citas.cargar();
  }

  void _ir(int t) {
    setState(() => _tab = t);
    if (t != 1) citas.cargar();
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final tabs = [
      ('Inicio', Icons.home_outlined), ('Reservar', Icons.calendar_today_outlined),
      ('Resultados', Icons.description_outlined), ('Cuenta', Icons.person_outline),
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(children: [
          Expanded(
            child: IndexedStack(index: _tab, children: [
              TabInicio(alIr: _ir), TabReservar(alReservar: () => _ir(2)), const TabResultados(), const TabCuenta(),
            ]),
          ),
          Container(
            height: 68,
            decoration: BoxDecoration(border: Border(top: BorderSide(color: p.linea))),
            child: Centrado(
              child: Row(children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: InkWell(
                      onTap: () => _ir(i),
                      child: Semantics(
                        selected: i == _tab, button: true, label: tabs[i].$1,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(tabs[i].$2, size: 22, color: i == _tab ? p.tinta : p.suave),
                          const SizedBox(height: 4),
                          Text(tabs[i].$1, style: TextStyle(fontSize: 11, color: i == _tab ? p.tinta : p.suave, fontWeight: i == _tab ? FontWeight.w600 : FontWeight.w400)),
                        ]),
                      ),
                    ),
                  ),
              ]),
            ),
          ),
        ]),
      ),
    );
  }
}

class TabInicio extends StatelessWidget {
  const TabInicio({super.key, required this.alIr});
  final void Function(int) alIr;

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final nombre = ((sesion.usuario?['nombre'] as String?) ?? '').split(' ').first;
    final hoy = DateTime.now();
    return ListenableBuilder(
      listenable: citas,
      builder: (context, _) {
        final c = citas.proxima;
        return Pantalla(
          alRefrescar: citas.cargar,
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          hijos: [
            Etiqueta(fechaLarga(hoy)),
            const SizedBox(height: 6),
            Text(nombre.isEmpty ? 'Hola' : 'Hola, $nombre', style: serif(32)),
            const SizedBox(height: 28),
            if (!citas.cargada && citas.cargando)
              const Cargando()
            else if (citas.error != null && !citas.cargada)
              EstadoVacio('No se pudo cargar', detalle: citas.error, reintentar: citas.cargar)
            else if (c == null)
              Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Etiqueta('Próxima cita'),
                const SizedBox(height: 10),
                Text('Aún no tiene una cita', style: serif(24)),
                const SizedBox(height: 6),
                Text('Elija sus exámenes, la fecha y su médico en un par de pasos.', style: TextStyle(color: p.suave, fontSize: 14)),
                const SizedBox(height: 18),
                SizedBox(width: double.infinity, child: Boton('Reservar una cita', onPressed: () => alIr(1))),
              ]))
            else
              _ProximaCita(c),
            const SizedBox(height: 28),
            const Etiqueta('¿Qué desea hacer?'),
            const SizedBox(height: 12),
            _Atajo('Reservar una cita', 'Elija exámenes, fecha y médico', () => alIr(1)),
            const SizedBox(height: 12),
            _Atajo('Ver mis resultados', citas.cuantosDisponibles == 0 ? 'Aún no hay resultados disponibles' : '${citas.cuantosDisponibles} disponible${citas.cuantosDisponibles == 1 ? '' : 's'}', () => alIr(2)),
          ],
        );
      },
    );
  }
}

class _ProximaCita extends StatelessWidget {
  const _ProximaCita(this.c);
  final Map<String, dynamic> c;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final inicio = DateTime.parse(c['inicio'] as String);
    final pagada = citas.pagada(c);
    return Tarjeta(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Etiqueta('Próxima cita'),
          Insignia(pagada ? 'Pagada' : 'Pago pendiente', tono: pagada ? Tono.ok : Tono.suave),
        ]),
        const SizedBox(height: 14),
        Text('${fechaCorta(inicio)}, ${hora(inicio)}', style: serif(32)),
        const SizedBox(height: 4),
        Text('${c['examenes'] ?? c['codigo']} · ${c['medico']}', style: TextStyle(color: p.suave, fontSize: 14)),
        if (!pagada) ...[
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: Boton('Pagar ${dinero(c['total'] as num)}', onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PagoPantalla(cita: c)))),
          ),
        ],
      ]),
    );
  }
}

class _Atajo extends StatelessWidget {
  const _Atajo(this.titulo, this.detalle, this.alTocar);
  final String titulo, detalle;
  final VoidCallback alTocar;
  @override
  Widget build(BuildContext context) => Tarjeta(
        suave: true, onTap: alTocar, padding: const EdgeInsets.all(20),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(detalle, style: TextStyle(color: Paleta.de(context).suave, fontSize: 13)),
          ])),
          const Icon(Icons.chevron_right, size: 22),
        ]),
      );
}

class TabCuenta extends StatelessWidget {
  const TabCuenta({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final u = sesion.usuario ?? {};
    return Pantalla(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
      hijos: [
        const Etiqueta('Cuenta'),
        const SizedBox(height: 6),
        Text((u['nombre'] as String?) ?? 'Mi cuenta', style: serif(32)),
        const SizedBox(height: 4),
        Text((u['correo'] as String?) ?? '', style: TextStyle(color: p.suave)),
        const SizedBox(height: 32),
        Tarjeta(suave: true, onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const CatalogoPublico())),
            child: const Row(children: [Expanded(child: Text('Exámenes y precios', style: TextStyle(fontWeight: FontWeight.w600))), Icon(Icons.chevron_right)])),
        const SizedBox(height: 32),
        Boton('Cerrar sesión', secundario: true, onPressed: () async {
          Navigator.of(context).popUntil((r) => r.isFirst);
          citas.limpiar();
          await sesion.cerrar();
        }),
      ],
    );
  }
}
