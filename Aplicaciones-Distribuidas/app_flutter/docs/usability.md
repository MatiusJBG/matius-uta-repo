# Interacción del catálogo

- **Visibilidad del estado:** conexión indicada con texto; aviso accesible de solo lectura/desconexión; progreso inicial; confirmación de creación, edición y eliminación.
- **Lenguaje natural:** nombre, precio y existencias. Los errores internos del servidor no se presentan al usuario.
- **Control:** cancelar y descartar cambios explícitamente. Las escrituras interrumpidas no se reenvían.
- **Prevención:** límites de campos, precio con dos decimales, stock entero no negativo; confirmación de edición solo si cambian valores; confirmación al eliminar.
- **Reconocimiento:** imágenes obtenidas de la API y alternativas textuales cuando faltan; formularios etiquetados; no hay íconos de sustitución para productos.
- **Eficiencia:** un único buscador, paginación, atajos de teclado; actualizaciones automáticas sin botones adicionales.
- **Simplicidad:** sin barra lateral, métricas, filtros, ordenador ni subtítulo promocional.
- **Recuperación:** los errores conservan el borrador y los últimos productos cargados. Un resultado incierto solicita revisar el catálogo antes de repetir.
- **Ayuda:** guía breve accesible desde la cabecera.
- **Diseño adaptable:** tabla en escritorio y filas apiladas en móvil; controles con etiquetas/tooltip y estados que no dependen solo del color.

La sincronización externa se realiza por consulta periódica; el servidor adjunto no ofrece SSE o WebSocket. La IP virtual y sus señales de disponibilidad deben ser accesibles desde el dispositivo.
