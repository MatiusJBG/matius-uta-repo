// Reservar una cita: paso 1 (examenes) y paso 2 (fecha y medico). Despues se paga.
import 'package:flutter/material.dart';

import 'acceso.dart';
import 'inicio.dart';
import 'resultados.dart';
import 'tema.dart';
import 'ui.dart';

class TabReservar extends StatefulWidget {
  const TabReservar({super.key, required this.alReservar});
  final VoidCallback alReservar;
  @override
  State<TabReservar> createState() => _TabReservarState();
}

class _TabReservarState extends State<TabReservar> {
  late Future<List<dynamic>> _futuro = api.examenes();
  final Set<int> _elegidos = {};

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return FutureBuilder<List<dynamic>>(
      future: _futuro,
      builder: (context, s) {
        final lista = s.data ?? [];
        final total = lista.where((e) => _elegidos.contains(e['id_tipo_examen'])).fold<num>(0, (a, e) => a + (e['precio'] as num));
        return Pantalla(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
          pie: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [const Etiqueta('Total'), Text(dinero(total), style: serif(24))]),
            const SizedBox(width: 24),
            Expanded(
              child: Boton('Continuar', onPressed: _elegidos.isEmpty
                  ? null
                  : () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PasoHorario(examenes: lista.where((e) => _elegidos.contains(e['id_tipo_examen'])).toList(), alTerminar: widget.alReservar)))),
            ),
          ]),
          hijos: [
            const Etiqueta('Paso 1 de 2'),
            const SizedBox(height: 6),
            Text('¿Qué exámenes necesita?', style: serif(32)),
            const SizedBox(height: 8),
            Text('Puede elegir más de uno.', style: TextStyle(color: p.suave, fontSize: 14)),
            const SizedBox(height: 12),
            if (s.connectionState != ConnectionState.done)
              const Cargando()
            else if (s.hasError)
              EstadoVacio('No se pudo cargar', detalle: mensajeDe(s.error!), reintentar: () => setState(() => _futuro = api.examenes()))
            else
              for (final e in lista)
                InkWell(
                  onTap: () => setState(() => _elegidos.contains(e['id_tipo_examen']) ? _elegidos.remove(e['id_tipo_examen']) : _elegidos.add(e['id_tipo_examen'] as int)),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 64),
                    decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.linea))),
                    child: Row(children: [
                      Checkbox(value: _elegidos.contains(e['id_tipo_examen']), onChanged: (_) => setState(() => _elegidos.contains(e['id_tipo_examen']) ? _elegidos.remove(e['id_tipo_examen']) : _elegidos.add(e['id_tipo_examen'] as int))),
                      const SizedBox(width: 6),
                      Expanded(child: Text(e['nombre'] as String, style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text(dinero(e['precio'] as num), style: TextStyle(color: p.suave)),
                    ]),
                  ),
                ),
          ],
        );
      },
    );
  }
}

class PasoHorario extends StatefulWidget {
  const PasoHorario({super.key, required this.examenes, required this.alTerminar});
  final List<dynamic> examenes;
  final VoidCallback alTerminar;
  @override
  State<PasoHorario> createState() => _PasoHorarioState();
}

class _PasoHorarioState extends State<PasoHorario> {
  late final List<DateTime> _dias = List.generate(7, (i) => DateTime.now().add(Duration(days: i)));
  int _dia = 0;
  int? _franja, _medico;
  List<dynamic> _franjas = [], _medicos = [];
  bool _cargandoFranjas = true, _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    api.medicos().then((m) { if (mounted) setState(() { _medicos = m; if (m.isNotEmpty) _medico = m.first['id_medico'] as int; }); }).catchError((e) { if (mounted) setState(() => _error = mensajeDe(e)); });
    _cargarFranjas();
  }

  Future<void> _cargarFranjas() async {
    setState(() { _cargandoFranjas = true; _franja = null; });
    try {
      final f = await api.franjas(isoFecha(_dias[_dia]));
      if (mounted) setState(() { _franjas = f; _cargandoFranjas = false; _error = null; });
    } catch (e) {
      if (mounted) setState(() { _cargandoFranjas = false; _error = mensajeDe(e); });
    }
  }

  Future<void> _confirmar() async {
    setState(() { _enviando = true; _error = null; });
    try {
      final r = await api.reservar(_franja!, _medico!, widget.examenes.map((e) => e['id_tipo_examen'] as int).toList());
      await citas.cargar();
      if (!mounted) return;
      final cita = citas.lista.firstWhere((c) => c['id_solicitud'] == r['id_solicitud'], orElse: () => Map<String, dynamic>.from(r));
      Navigator.of(context).popUntil((r) => r.isFirst);
      widget.alTerminar();
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => PagoPantalla(cita: cita, recienReservada: true)));
    } catch (e) {
      if (!mounted) return;
      setState(() { _enviando = false; _error = mensajeDe(e); });
      _cargarFranjas(); // la franja pudo ocuparse mientras tanto
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Scaffold(
      body: SafeArea(
        child: Pantalla(
          pie: Boton('Confirmar cita', onPressed: (_franja == null || _medico == null) ? null : _confirmar, cargando: _enviando),
          hijos: [
            const BarraAtras('Exámenes', derecha: Padding(padding: EdgeInsets.only(right: 8), child: Etiqueta('Paso 2 de 2'))),
            Text('¿Cuándo y con quién?', style: serif(32)),
            const SizedBox(height: 24),
            const Etiqueta('Día'),
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: ListView(scrollDirection: Axis.horizontal, children: [
                for (var i = 0; i < _dias.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: _Casilla(
                      seleccionada: i == _dia, ancho: 64, alto: 64,
                      alTocar: () { setState(() => _dia = i); _cargarFranjas(); },
                      hijo: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(fechaCorta(_dias[i]).split(' ').first, style: const TextStyle(fontSize: 12)),
                        Text('${_dias[i].day}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      ]),
                    ),
                  ),
              ]),
            ),
            const SizedBox(height: 24),
            const Etiqueta('Hora'),
            const SizedBox(height: 12),
            if (_cargandoFranjas)
              const Cargando()
            else if (_franjas.isEmpty)
              Text('No hay horarios libres este día. Pruebe con otro.', style: TextStyle(color: p.suave))
            else
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final f in _franjas)
                  _Casilla(
                    seleccionada: _franja == f['id_franja'], ancho: 88, alto: 44,
                    alTocar: () => setState(() => _franja = f['id_franja'] as int),
                    hijo: Text(hora(DateTime.parse(f['inicio'] as String)), style: const TextStyle(fontWeight: FontWeight.w500)),
                  ),
              ]),
            const SizedBox(height: 24),
            const Etiqueta('Médico'),
            const SizedBox(height: 4),
            for (final m in _medicos)
              InkWell(
                onTap: () => setState(() => _medico = m['id_medico'] as int),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 64),
                  decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.linea))),
                  child: Row(children: [
                    Padding(padding: const EdgeInsets.all(12), child: Icon(_medico == m['id_medico'] ? Icons.radio_button_checked : Icons.radio_button_unchecked, size: 22, color: _medico == m['id_medico'] ? p.tinta : p.suave)),
                    const SizedBox(width: 6),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(m['nombre'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      Text(m['especialidad'] as String, style: TextStyle(color: p.suave, fontSize: 13)),
                    ])),
                  ]),
                ),
              ),
            MensajeError(_error),
          ],
        ),
      ),
    );
  }
}

class _Casilla extends StatelessWidget {
  const _Casilla({required this.seleccionada, required this.hijo, required this.alTocar, required this.ancho, required this.alto});
  final bool seleccionada;
  final Widget hijo;
  final VoidCallback alTocar;
  final double ancho, alto;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Material(
      color: seleccionada ? p.tinta : p.papel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Esq.campo), side: BorderSide(color: seleccionada ? p.tinta : p.linea)),
      child: InkWell(
        onTap: alTocar, borderRadius: BorderRadius.circular(Esq.campo),
        child: SizedBox(width: ancho, height: alto, child: Center(child: DefaultTextStyle.merge(style: TextStyle(color: seleccionada ? p.papel : p.tinta), child: hijo))),
      ),
    );
  }
}
