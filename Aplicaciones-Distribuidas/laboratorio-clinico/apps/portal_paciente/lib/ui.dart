// Componentes del sistema visual: una accion principal negra, tarjetas sobrias, etiquetas de estado.
import 'package:flutter/material.dart';

import 'api.dart';
import 'tema.dart';

const _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

String dos(int n) => n.toString().padLeft(2, '0');
String fechaCorta(DateTime d) => '${_dias[d.weekday - 1]} ${d.day}';
String fechaLarga(DateTime d) => '${_dias[d.weekday - 1]} ${d.day} ${_meses[d.month - 1]}';
String hora(DateTime d) => '${dos(d.hour)}:${dos(d.minute)}';
String dinero(num v) => '\$${v.toStringAsFixed(2)}';
String isoFecha(DateTime d) => '${d.year}-${dos(d.month)}-${dos(d.day)}';

/// Contenedor centrado de ancho comodo de lectura (movil y escritorio).
class Centrado extends StatelessWidget {
  const Centrado({super.key, required this.child, this.ancho = 440});
  final Widget child;
  final double ancho;
  @override
  Widget build(BuildContext context) => Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: ancho), child: child));
}

class Marca extends StatelessWidget {
  const Marca({super.key});
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, mainAxisSize: MainAxisSize.min, children: [
      Text('Laboratorio', style: serif(26, color: p.tinta)),
      const SizedBox(width: 8),
      Text('CLÍNICO', style: TextStyle(fontSize: 10, letterSpacing: 1.4, color: p.suave, fontWeight: FontWeight.w500)),
    ]);
  }
}

class Etiqueta extends StatelessWidget {
  const Etiqueta(this.texto, {super.key});
  final String texto;
  @override
  Widget build(BuildContext context) =>
      Text(texto.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 0.9, fontWeight: FontWeight.w500, color: Paleta.de(context).suave));
}

enum Tono { neutro, ok, alerta, suave }

class Insignia extends StatelessWidget {
  const Insignia(this.texto, {super.key, this.tono = Tono.suave});
  final String texto;
  final Tono tono;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final (fondo, color) = switch (tono) {
      Tono.ok => (p.okFondo, p.ok),
      Tono.alerta => (p.peligroFondo, p.peligro),
      Tono.neutro => (p.superficie, p.suave),
      Tono.suave => (p.superficie, p.tinta),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: fondo, borderRadius: BorderRadius.circular(Esq.etiqueta)),
      child: Text(texto, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
    );
  }
}

class Tarjeta extends StatelessWidget {
  const Tarjeta({super.key, required this.child, this.suave = false, this.onTap, this.padding = const EdgeInsets.all(20)});
  final Widget child;
  final bool suave;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Material(
      color: suave ? p.superficie : p.papel,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Esq.tarjeta), side: BorderSide(color: suave ? Colors.transparent : p.linea)),
      child: InkWell(onTap: onTap, borderRadius: BorderRadius.circular(Esq.tarjeta), child: Padding(padding: padding, child: child)),
    );
  }
}

/// Boton: el principal es siempre negro; el secundario es de contorno.
class Boton extends StatelessWidget {
  const Boton(this.texto, {super.key, this.onPressed, this.secundario = false, this.cargando = false, this.icono, this.compacto = false});
  final String texto;
  final VoidCallback? onPressed;
  final bool secundario, cargando, compacto;
  final IconData? icono;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    final forma = RoundedRectangleBorder(borderRadius: BorderRadius.circular(Esq.boton));
    final alto = compacto ? 40.0 : 52.0;
    final contenido = cargando
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: secundario ? p.tinta : p.papel))
        : Row(mainAxisSize: MainAxisSize.min, children: [
            if (icono != null) ...[Icon(icono, size: 18), const SizedBox(width: 8)],
            Text(texto, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          ]);
    final accion = cargando ? null : onPressed;
    return SizedBox(
      height: alto,
      child: secundario
          ? OutlinedButton(onPressed: accion, style: OutlinedButton.styleFrom(foregroundColor: p.tinta, side: BorderSide(color: p.linea), shape: forma, padding: const EdgeInsets.symmetric(horizontal: 24)), child: contenido)
          : FilledButton(onPressed: accion, style: FilledButton.styleFrom(backgroundColor: p.tinta, foregroundColor: p.papel, disabledBackgroundColor: p.tinta.withValues(alpha: 0.6), shape: forma, padding: const EdgeInsets.symmetric(horizontal: 24)), child: contenido),
    );
  }
}

class Campo extends StatelessWidget {
  const Campo(this.etiqueta, this.controlador, {super.key, this.oculto = false, this.teclado, this.error, this.alSalir, this.sugerencia});
  final String etiqueta;
  final TextEditingController controlador;
  final bool oculto;
  final TextInputType? teclado;
  final String? error, sugerencia;
  final VoidCallback? alSalir;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(etiqueta, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.suave)),
      const SizedBox(height: 8),
      TextField(
        controller: controlador, obscureText: oculto, keyboardType: teclado, onSubmitted: (_) => alSalir?.call(),
        decoration: InputDecoration(errorText: error, hintText: sugerencia),
      ),
    ]);
  }
}

class MensajeError extends StatelessWidget {
  const MensajeError(this.texto, {super.key});
  final String? texto;
  @override
  Widget build(BuildContext context) => texto == null
      ? const SizedBox.shrink()
      : Padding(padding: const EdgeInsets.only(top: 4), child: Text(texto!, style: TextStyle(color: Paleta.de(context).peligro, fontSize: 13, fontWeight: FontWeight.w500)));
}

class BarraAtras extends StatelessWidget {
  const BarraAtras(this.texto, {super.key, this.derecha});
  final String texto;
  final Widget? derecha;
  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      TextButton.icon(
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.chevron_left, size: 22),
        label: Text(texto, style: const TextStyle(fontSize: 13)),
        style: TextButton.styleFrom(foregroundColor: p.suave, minimumSize: const Size(44, 44), padding: const EdgeInsets.only(right: 8)),
      ),
      if (derecha != null) derecha!,
    ]);
  }
}

/// Pantalla base: columna centrada con desplazamiento y pie fijo opcional.
class Pantalla extends StatelessWidget {
  const Pantalla({super.key, required this.hijos, this.pie, this.padding = const EdgeInsets.fromLTRB(24, 8, 24, 24), this.alRefrescar});
  final List<Widget> hijos;
  final Widget? pie;
  final EdgeInsets padding;
  final Future<void> Function()? alRefrescar;
  @override
  Widget build(BuildContext context) {
    final lista = ListView(padding: padding, children: hijos);
    final cuerpo = alRefrescar == null ? lista : RefreshIndicator(onRefresh: alRefrescar!, child: lista);
    return Column(children: [
      Expanded(child: Centrado(child: cuerpo)),
      if (pie != null)
        Container(
          decoration: BoxDecoration(border: Border(top: BorderSide(color: Paleta.de(context).linea))),
          child: Centrado(child: Padding(padding: const EdgeInsets.fromLTRB(24, 16, 24, 24), child: pie)),
        ),
    ]);
  }
}

class Cargando extends StatelessWidget {
  const Cargando({super.key});
  @override
  Widget build(BuildContext context) => const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
}

class EstadoVacio extends StatelessWidget {
  const EstadoVacio(this.titulo, {super.key, this.detalle, this.reintentar});
  final String titulo;
  final String? detalle;
  final VoidCallback? reintentar;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(children: [
          Text(titulo, style: serif(24), textAlign: TextAlign.center),
          if (detalle != null) ...[const SizedBox(height: 8), Text(detalle!, textAlign: TextAlign.center, style: TextStyle(color: Paleta.de(context).suave))],
          if (reintentar != null) ...[const SizedBox(height: 16), Boton('Reintentar', onPressed: reintentar, secundario: true, compacto: true)],
        ]),
      );
}

void aviso(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));

String mensajeDe(Object e) => e is ApiException ? e.mensaje : 'Ocurrió un error inesperado.';
