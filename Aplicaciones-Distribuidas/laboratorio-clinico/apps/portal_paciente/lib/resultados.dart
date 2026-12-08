// Pago, lista de resultados, detalle e informe PDF.
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'acceso.dart';
import 'inicio.dart';
import 'stripe_web.dart';
import 'tema.dart';
import 'ui.dart';

/// Descarga un archivo en el navegador (el PDF se pide con el token, por eso no es un simple enlace).
void descargar(Uint8List bytes, String nombre, String tipo) {
  final blob = web.Blob([bytes.toJS].toJS, web.BlobPropertyBag(type: tipo));
  final url = web.URL.createObjectURL(blob);
  final a = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = nombre;
  a.click();
  web.URL.revokeObjectURL(url);
}

class CatalogoPublico extends StatelessWidget {
  const CatalogoPublico({super.key});
  @override
  Widget build(BuildContext context) => const Catalogo();
}

class PagoPantalla extends StatefulWidget {
  const PagoPantalla({super.key, required this.cita, this.recienReservada = false});
  final Map<String, dynamic> cita;
  final bool recienReservada;
  @override
  State<PagoPantalla> createState() => _PagoPantallaState();
}

class _PagoPantallaState extends State<PagoPantalla> {
  final _tarjeta = TextEditingController(text: '4242 4242 4242 4242'), _vence = TextEditingController(text: '12 / 30'), _cvc = TextEditingController(text: '123');
  bool _cargando = false;
  String? _error;
  String? _resultado; // APROBADO | RECHAZADO
  String? _motivo;
  // Pasarela: se pregunta al servidor. 'simulada' (desarrollo) o 'stripe' (formulario de tarjeta de Stripe).
  String? _pasarela, _clave, _errorConfig;
  StripeJs? _stripe;
  ElementoTarjeta? _campoStripe;
  bool _tarjetaCompleta = false;
  String? _errorTarjeta;

  @override
  void initState() {
    super.initState();
    _cargarConfiguracion();
  }

  Future<void> _cargarConfiguracion() async {
    try {
      final c = await api.configuracionPagos();
      if (!mounted) return;
      if (c['pasarela'] == 'stripe' && !stripeDisponible) {
        setState(() => _errorConfig = 'No se pudo cargar el formulario de pago seguro. Revise su conexión o desactive el bloqueador de contenido.');
        return;
      }
      setState(() { _pasarela = c['pasarela'] as String; _clave = c['clave_publicable'] as String?; });
    } catch (e) {
      if (mounted) setState(() => _errorConfig = mensajeDe(e));
    }
  }

  /// Espera a que el pago deje de estar pendiente (el servidor consulta a Stripe y no depende del webhook).
  Future<String> _esperarEstado(int idPago) async {
    for (var i = 0; i < 12; i++) {
      final estado = await api.estadoPago(idPago);
      if (estado != 'PENDIENTE') return estado;
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    return 'PENDIENTE';
  }

  Future<void> _pagarConStripe(Map<String, dynamic> pago) async {
    final secreto = pago['client_secret'] as String?;
    if (secreto == null || _stripe == null || _campoStripe == null) {
      setState(() { _cargando = false; _error = 'El formulario de tarjeta aún no está listo. Intente de nuevo.'; });
      return;
    }
    final resultado = await confirmarPago(_stripe!, _campoStripe!, secreto);
    final err = resultado.error;
    final idPago = pago['id_pago'] as int;
    if (err != null) {
      if (err.type == 'card_error') {
        // Tarjeta rechazada: el servidor lo confirma con Stripe y deja el pago como RECHAZADO (asi se puede reintentar).
        try { await _esperarEstado(idPago); } catch (_) {}
        await citas.cargar();
        if (mounted) setState(() { _resultado = 'RECHAZADO'; _motivo = err.message; _cargando = false; });
      } else if (mounted) {
        setState(() { _cargando = false; _error = err.message ?? 'Revise los datos de la tarjeta e intente de nuevo.'; });
      }
      return;
    }
    final estado = await _esperarEstado(idPago);
    await citas.cargar();
    if (!mounted) return;
    if (estado == 'APROBADO') {
      setState(() { _resultado = 'APROBADO'; _cargando = false; });
    } else {
      setState(() { _cargando = false; _error = 'Su pago está en proceso. Revise su inicio en unos segundos.'; });
    }
  }

  Future<void> _pagar() async {
    if (_pasarela == 'stripe' && !_tarjetaCompleta) {
      setState(() => _error = 'Complete los datos de la tarjeta.');
      return;
    }
    setState(() { _cargando = true; _error = null; });
    try {
      final pago = await api.crearPago(widget.cita['id_solicitud'] as int);
      if (pago['pasarela'] == 'stripe') {
        await _pagarConStripe(pago);
      } else if (pago['pasarela'] == 'simulada') {
        // Pasarela simulada (desarrollo): la tarjeta de prueba 4000 0000 0000 0002 se rechaza, como en Stripe.
        // Los datos de la tarjeta NUNCA se envian a nuestra API.
        final rechazada = _tarjeta.text.replaceAll(RegExp(r'\D'), '') == '4000000000000002';
        await api.simularPago(pago['id_pago'] as int, rechazada ? 'RECHAZADO' : 'APROBADO');
        await citas.cargar();
        if (mounted) setState(() { _resultado = rechazada ? 'RECHAZADO' : 'APROBADO'; _cargando = false; });
      }
    } catch (e) {
      if (mounted) setState(() { _cargando = false; _error = mensajeDe(e); });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final c = widget.cita;
    final total = (c['total'] as num?) ?? 0;
    if (_resultado != null) return _Resultado(aprobado: _resultado == 'APROBADO', total: total, motivo: _motivo, reintentar: () => setState(() { _resultado = null; _motivo = null; }), cita: c);
    return Scaffold(
      body: SafeArea(
        child: Pantalla(
          pie: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(width: double.infinity, child: Boton('Pagar ${dinero(total)}', onPressed: _pagar, cargando: _cargando)),
            const SizedBox(height: 12),
            Row(mainAxisSize: MainAxisSize.min, children: [Icon(Icons.lock_outline, size: 16, color: p.suave), const SizedBox(width: 6), Text('Pago seguro', style: TextStyle(color: p.suave, fontSize: 13))]),
          ]),
          hijos: [
            BarraAtras(widget.recienReservada ? 'Inicio' : 'Atrás'),
            Text('Pago', style: serif(32)),
            const SizedBox(height: 8),
            Text(widget.recienReservada ? 'Su cita quedó confirmada. Pague para que sus resultados se liberen apenas estén listos.' : 'Pague para que sus resultados se liberen apenas estén listos.', style: TextStyle(color: p.suave, fontSize: 14)),
            const SizedBox(height: 24),
            Tarjeta(suave: true, child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Etiqueta('Solicitud'), Text('${c['codigo']}', style: const TextStyle(fontWeight: FontWeight.w600))]),
              if (c['examenes'] != null) ...[const SizedBox(height: 12), Align(alignment: Alignment.centerLeft, child: Text('${c['examenes']}', style: TextStyle(color: p.suave, fontSize: 14)))],
              const SizedBox(height: 14),
              Divider(color: p.linea, height: 1),
              const SizedBox(height: 14),
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Total', style: TextStyle(fontWeight: FontWeight.w600)), Text(dinero(total), style: serif(24))]),
            ])),
            const SizedBox(height: 24),
            if (_errorConfig != null)
              MensajeError(_errorConfig)
            else if (_pasarela == null)
              const Padding(padding: EdgeInsets.symmetric(vertical: 24), child: Center(child: SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))))
            else if (_pasarela == 'stripe') ...[
              const Etiqueta('Tarjeta'),
              const SizedBox(height: 8),
              CampoTarjetaStripe(
                clavePublicable: _clave!,
                alListo: (stripe, tarjeta) { _stripe = stripe; _campoStripe = tarjeta; },
                alCambiar: (completo, error) => setState(() { _tarjetaCompleta = completo; _errorTarjeta = error; if (completo) _error = null; }),
              ),
              if (_errorTarjeta != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errorTarjeta!, style: TextStyle(color: p.peligro, fontSize: 13))),
              const SizedBox(height: 8),
              Text('Modo de prueba: use 4242 4242 4242 4242, cualquier fecha futura y cualquier CVC. Con 4000 0000 0000 0002 el pago se rechaza.', style: TextStyle(color: p.suave, fontSize: 12)),
            ] else ...[
              Campo('Número de tarjeta', _tarjeta, teclado: TextInputType.number),
              const SizedBox(height: 16),
              Row(children: [Expanded(child: Campo('Vence', _vence)), const SizedBox(width: 12), Expanded(child: Campo('CVC', _cvc, teclado: TextInputType.number))]),
              const SizedBox(height: 8),
              Text('Tarjeta de prueba. Con 4000 0000 0000 0002 el pago se rechaza.', style: TextStyle(color: p.suave, fontSize: 12)),
            ],
            MensajeError(_error),
          ],
        ),
      ),
    );
  }
}

class _Resultado extends StatelessWidget {
  const _Resultado({required this.aprobado, required this.total, required this.reintentar, required this.cita, this.motivo});
  final String? motivo;
  final bool aprobado;
  final num total;
  final VoidCallback reintentar;
  final Map<String, dynamic> cita;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Scaffold(
      body: SafeArea(
        child: Pantalla(
          pie: aprobado
              ? SizedBox(width: double.infinity, child: Boton('Ir a mis resultados', onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst)))
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: double.infinity, child: Boton('Intentar de nuevo', onPressed: reintentar)),
                  const SizedBox(height: 8),
                  TextButton(onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst), child: Text('Pagar más tarde', style: TextStyle(color: p.suave))),
                ]),
          hijos: [
            const SizedBox(height: 72),
            Icon(aprobado ? Icons.check_circle_outline : Icons.error_outline, size: 40, color: aprobado ? p.ok : p.peligro),
            const SizedBox(height: 20),
            Text(aprobado ? 'Pago aprobado' : 'No pudimos procesar el pago', style: serif(32)),
            const SizedBox(height: 8),
            Text(aprobado ? 'Recibimos ${dinero(total)}. Le avisaremos por correo cuando sus resultados estén listos.' : '${motivo ?? 'La tarjeta fue rechazada.'} Puede intentarlo con otra tarjeta.', style: TextStyle(color: p.suave, fontSize: 15, height: 1.45)),
          ],
        ),
      ),
    );
  }
}

class TabResultados extends StatelessWidget {
  const TabResultados({super.key});

  Future<void> _cancelar(BuildContext context, Map c) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('¿Cancelar la cita?'),
        content: const Text('El horario quedará libre para otro paciente.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Volver')), TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancelar cita'))],
      ),
    );
    if (si != true) return;
    try {
      await api.cancelarCita(c['id_cita'] as int);
      await citas.cargar();
      if (context.mounted) aviso(context, 'Cita cancelada.');
    } catch (e) {
      if (context.mounted) aviso(context, mensajeDe(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return ListenableBuilder(
      listenable: citas,
      builder: (context, _) => Pantalla(
        alRefrescar: citas.cargar,
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        hijos: [
          Text('Mis resultados', style: serif(32)),
          const SizedBox(height: 20),
          if (!citas.cargada && citas.cargando)
            const Cargando()
          else if (citas.error != null && !citas.cargada)
            EstadoVacio('No se pudo cargar', detalle: citas.error, reintentar: citas.cargar)
          else if (citas.lista.isEmpty)
            const EstadoVacio('Todavía no hay nada aquí', detalle: 'Cuando reserve una cita, aparecerá en esta lista.')
          else
            for (final c in citas.lista) ...[_Fila(c: c, alCancelar: () => _cancelar(context, c), colorSuave: p.suave), const SizedBox(height: 12)],
        ],
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.c, required this.alCancelar, required this.colorSuave});
  final Map<String, dynamic> c;
  final VoidCallback alCancelar;
  final Color colorSuave;
  @override
  Widget build(BuildContext context) {
    final inicio = DateTime.parse(c['inicio'] as String);
    final titulo = (c['examenes'] as String?) ?? 'Solicitud ${c['codigo']}';
    final subtitulo = '${c['codigo']} · ${fechaLarga(inicio)}';
    final cancelada = c['estado_cita'] == 'CANCELADA';
    final pagada = citas.pagada(c);
    final lista = citas.disponible(c);

    if (cancelada) {
      return Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 4), Text(subtitulo, style: TextStyle(color: colorSuave, fontSize: 13)),
        const SizedBox(height: 8), const Insignia('Cancelada', tono: Tono.neutro),
      ]));
    }
    if (!pagada) {
      return Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4), Text(subtitulo, style: TextStyle(color: colorSuave, fontSize: 13)),
            const SizedBox(height: 8), const Insignia('Pago pendiente'),
          ])),
          Icon(Icons.lock_outline, size: 22, color: colorSuave),
        ]),
        const SizedBox(height: 12),
        Text('Sus resultados se liberan en cuanto el pago esté aprobado.', style: TextStyle(color: colorSuave, fontSize: 13)),
        const SizedBox(height: 14),
        Row(children: [
          Boton('Pagar ${dinero(c['total'] as num)}', compacto: true, onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PagoPantalla(cita: c)))),
          const SizedBox(width: 8),
          if (c['estado_cita'] == 'CONFIRMADA') TextButton(onPressed: alCancelar, child: Text('Cancelar cita', style: TextStyle(color: colorSuave))),
        ]),
      ]));
    }
    return Tarjeta(
      onTap: lista ? () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => DetallePantalla(cita: c))) : null,
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titulo, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 4), Text(subtitulo, style: TextStyle(color: colorSuave, fontSize: 13)),
          const SizedBox(height: 8), lista ? const Insignia('Disponible', tono: Tono.ok) : const Insignia('En análisis', tono: Tono.neutro),
        ])),
        if (lista) const Icon(Icons.chevron_right, size: 22),
      ]),
    );
  }
}

class DetallePantalla extends StatefulWidget {
  const DetallePantalla({super.key, required this.cita});
  final Map<String, dynamic> cita;
  @override
  State<DetallePantalla> createState() => _DetalleState();
}

class _DetalleState extends State<DetallePantalla> {
  late Future<Map<String, dynamic>> _futuro = api.resultados(widget.cita['id_solicitud'] as int);
  bool _descargando = false;

  Future<void> _pdf(String codigo) async {
    setState(() => _descargando = true);
    try {
      descargar(await api.informePdf(widget.cita['id_solicitud'] as int), 'informe-$codigo.pdf', 'application/pdf');
    } catch (e) {
      if (mounted) aviso(context, mensajeDe(e));
    }
    if (mounted) setState(() => _descargando = false);
  }

  String _n(num v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

  String _ref(Map r) {
    final a = r['valor_referencia_min'], b = r['valor_referencia_max'];
    if (a == null && b == null) return '';
    if (a != null && b != null) return 'Referencia ${_n(a)} a ${_n(b)} ${r['unidad'] ?? ''}'.trim();
    return a != null ? 'Referencia desde ${_n(a)} ${r['unidad'] ?? ''}'.trim() : 'Referencia hasta ${_n(b)} ${r['unidad'] ?? ''}'.trim();
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Scaffold(
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: _futuro,
          builder: (context, s) {
            final d = s.data;
            return Pantalla(
              pie: d == null ? null : SizedBox(width: double.infinity, child: Boton('Descargar informe PDF', icono: Icons.download_outlined, cargando: _descargando, onPressed: () => _pdf(d['codigo'] as String))),
              hijos: [
                const BarraAtras('Resultados'),
                if (s.connectionState != ConnectionState.done)
                  const Cargando()
                else if (s.hasError)
                  EstadoVacio('No se pudo cargar', detalle: mensajeDe(s.error!), reintentar: () => setState(() => _futuro = api.resultados(widget.cita['id_solicitud'] as int)))
                else ...[
                  Etiqueta('${d!['codigo']} · ${fechaLarga(DateTime.parse(widget.cita['inicio'] as String))}'),
                  const SizedBox(height: 6),
                  Text((widget.cita['examenes'] as String?) ?? 'Resultados', style: serif(32)),
                  const SizedBox(height: 16),
                  for (final r in d['resultados'] as List)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: p.linea))),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(r['examen'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text(_ref(r as Map), style: TextStyle(color: p.suave, fontSize: 13)),
                        ])),
                        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(
                            r['valor_numerico'] != null ? '${_n(r['valor_numerico'] as num)} ${r['unidad'] ?? ''}'.trim() : ((r['valor_texto'] as String?) ?? 'Pendiente'),
                            textAlign: TextAlign.right,
                            style: serif(22, color: r['fuera_de_rango'] == true ? p.peligro : p.tinta).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                          ),
                          if (r['fuera_de_rango'] == true) ...[const SizedBox(height: 6), const Insignia('Fuera de rango', tono: Tono.alerta)],
                        ]),
                      ]),
                    ),
                  for (final o in d['observaciones'] as List) ...[
                    const SizedBox(height: 20),
                    Tarjeta(suave: true, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Etiqueta('Nota de ${d['medico']}'),
                      const SizedBox(height: 8),
                      Text(o['texto'] as String, style: const TextStyle(fontSize: 14, height: 1.45)),
                    ])),
                  ],
                  for (final t in d['tratamientos'] as List) ...[
                    const SizedBox(height: 20),
                    Tarjeta(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Etiqueta('Tratamiento'),
                      const SizedBox(height: 8),
                      Text(t['diagnostico'] as String, style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(t['indicaciones'] as String, style: TextStyle(color: p.suave, fontSize: 14, height: 1.45)),
                    ])),
                  ],
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
