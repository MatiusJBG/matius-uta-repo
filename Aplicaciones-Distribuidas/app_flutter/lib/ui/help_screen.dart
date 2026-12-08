import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key, required this.onBack});
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(28),
    children: [
      Text('Guía de uso', style: Theme.of(context).textTheme.headlineLarge),
      const SizedBox(height: 24),
      for (final item in const [
        (
          'Buscar productos',
          'Escribe un nombre, código o parte de la descripción. Usa las flechas al final de la lista para cambiar de página.',
        ),
        (
          'Crear y editar',
          'Nombre, precio y existencias son obligatorios. Al editar, confirmas únicamente si cambiaste algún dato. Cancelar permite conservar el producto original.',
        ),
        (
          'Eliminar',
          'Abre el menú de un producto, selecciona Eliminar producto y confirma. El producto dejará de aparecer en el catálogo.',
        ),
        (
          'Actualización automática',
          'Los cambios guardados se muestran al instante. El catálogo consulta novedades cada cinco segundos. Si se pierde la conexión, conservamos los últimos datos y reconectamos automáticamente. En solo lectura puedes buscar y consultar, pero no modificar productos.',
        ),
        (
          'Si no se confirma un cambio',
          'Una interrupción puede impedir confirmar el guardado o la eliminación. Revisa el catálogo cuando vuelva la conexión antes de repetir la operación. La aplicación nunca reenvía cambios automáticamente.',
        ),
        (
          'Atajos de teclado',
          'Ctrl + K: buscar. Ctrl + Alt + N: nuevo producto. Tab y Mayús + Tab: navegar entre controles.',
        ),
      ]) ...[
        Text(item.$1, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(item.$2),
        const SizedBox(height: 24),
      ],
      Align(
        alignment: Alignment.centerLeft,
        child: OutlinedButton(
          onPressed: onBack,
          child: const Text('Volver a productos'),
        ),
      ),
    ],
  );
}
