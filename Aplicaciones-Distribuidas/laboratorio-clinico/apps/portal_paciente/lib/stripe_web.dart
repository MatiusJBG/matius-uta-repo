// Integracion con Stripe.js (se carga desde js.stripe.com en index.html; Stripe exige no copiarlo localmente).
// El numero de tarjeta se escribe dentro de un iframe de Stripe: NUNCA pasa por Flutter ni por nuestra API.
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

import 'tema.dart';

@JS('Stripe')
external StripeJs _crearStripe(String clavePublicable);

extension type StripeJs._(JSObject _) implements JSObject {
  external StripeElements elements();
  external JSPromise<ResultadoStripe> confirmCardPayment(String clientSecret, JSObject datos);
}

extension type StripeElements._(JSObject _) implements JSObject {
  external ElementoTarjeta create(String tipo, JSObject opciones);
}

extension type ElementoTarjeta._(JSObject _) implements JSObject {
  external void mount(web.Element contenedor);
  external void destroy();
  external void on(String evento, JSFunction manejador);
}

extension type ResultadoStripe._(JSObject _) implements JSObject {
  external ErrorStripe? get error;
  external IntentoStripe? get paymentIntent;
}

extension type ErrorStripe._(JSObject _) implements JSObject {
  external String? get type;
  external String? get code;
  external String? get message;
}

extension type IntentoStripe._(JSObject _) implements JSObject {
  external String? get status;
}

/// True si Stripe.js se cargo (puede fallar sin internet o si un bloqueador lo impide).
bool get stripeDisponible => globalContext.has('Stripe');

/// Confirma el pago con la tarjeta escrita en el formulario de Stripe.
Future<ResultadoStripe> confirmarPago(StripeJs stripe, ElementoTarjeta tarjeta, String clientSecret) {
  final metodo = JSObject()..['card'] = tarjeta;
  final datos = JSObject()..['payment_method'] = metodo;
  return stripe.confirmCardPayment(clientSecret, datos).toDart;
}

/// Campo de tarjeta de Stripe (iframe) con el aspecto de los demas campos del portal.
class CampoTarjetaStripe extends StatefulWidget {
  const CampoTarjetaStripe({super.key, required this.clavePublicable, required this.alListo, this.alCambiar});
  final String clavePublicable;
  final void Function(StripeJs stripe, ElementoTarjeta tarjeta) alListo;
  final void Function(bool completo, String? error)? alCambiar;

  @override
  State<CampoTarjetaStripe> createState() => _CampoTarjetaStripeState();
}

class _CampoTarjetaStripeState extends State<CampoTarjetaStripe> {
  ElementoTarjeta? _tarjeta;

  void _montar(web.Element contenedor) {
    final p = Paleta.de(context);
    String hex(Color c) => '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    final stripe = _crearStripe(widget.clavePublicable);
    final opciones = {
      'hidePostalCode': true,
      'disableLink': true,       // sin "Guardar con Link": el portal no lo usa
      'style': {
        'base': {
          'fontSize': '16px',
          'fontFamily': 'Inter, system-ui, sans-serif',
          'color': hex(p.tinta),
          '::placeholder': {'color': hex(p.suave)},
        },
        'invalid': {'color': hex(p.peligro)},
      },
    }.jsify() as JSObject;
    final tarjeta = stripe.elements().create('card', opciones);
    tarjeta.mount(contenedor);
    tarjeta.on('change', ((JSObject evento) {
      final completo = (evento['complete'] as JSBoolean?)?.toDart ?? false;
      final error = evento['error'] as JSObject?;
      widget.alCambiar?.call(completo, error == null ? null : (error['message'] as JSString?)?.toDart);
    }).toJS);
    _tarjeta = tarjeta;
    widget.alListo(stripe, tarjeta);
  }

  @override
  void dispose() {
    _tarjeta?.destroy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Paleta.de(context);
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.papel,
        borderRadius: BorderRadius.circular(Esq.campo),
        border: Border.all(color: p.linea),
      ),
      child: HtmlElementView.fromTagName(
        tagName: 'div',
        onElementCreated: (Object elemento) {
          final div = elemento as web.HTMLElement;
          div.style.width = '100%';
          div.style.height = '100%';
          // Bloque normal (no flex): en un contenedor flex el iframe de Stripe se encoge a 1 px de ancho.
          div.style.boxSizing = 'border-box';
          div.style.paddingTop = '15px';
          // Se monta cuando el elemento ya esta en el documento
          Future.microtask(() => _montar(div));
        },
      ),
    );
  }
}
