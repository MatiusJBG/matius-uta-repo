# Almacén — catálogo Flutter

Cliente real configurado para **http://10.63.141.200:90/api/products**.
Nginx y Keepalived deciden qué servicio atiende; Flutter no usa direcciones de Flask ni .NET y no incluye un modo demo.

## Ejecutar

```powershell
flutter pub get
flutter run -d chrome
```

La dirección predeterminada está en `lib/data/backend_configuration.dart`.
Se puede cambiar al compilar con `--dart-define=PRODUCTS_API_URL=http://servidor/ruta/`.
El dispositivo debe tener acceso a la red privada de la IP virtual.

## Comportamiento

- Catálogo con imágenes de `image_url`, búsqueda por nombre, código o descripción y paginación.
- Sin filtros de estado/stock, ordenamiento, indicadores de resumen ni actualización manual.
- Consulta automática cada cinco segundos, sin solicitudes de catálogo superpuestas. El tiempo de red se suma a la actualización; no es una conexión de eventos.
- Crear y editar usan la respuesta confirmada para actualizar inmediatamente la lista. Eliminar retira el producto tras el éxito del DELETE. Después se reconcilia con el servidor.
- Editar exige confirmación cuando los valores finales difieren del original. Sin cambios se cierra sin enviar PUT. Eliminar siempre exige confirmación.
- Mensajes naturales; nunca se muestran cuerpos de error SQL o detalles internos del servidor.
- Sin conexión se conserva el último catálogo en memoria, bloqueando cambios. No hay cola de escritura ni reenvío automático de POST, PUT o DELETE.
- Datos de soporte para pruebas aisladas están exclusivamente en `test/`; no forman parte de la aplicación.

## Integración

Consultar [contrato HTTP](docs/backend-contract.md), [usabilidad](docs/usability.md) y [diseño](docs/visual-design.md).

La dirección configurada apunta directamente al catálogo. Se admiten el objeto success/data de Flask y la lista directa de .NET. No se consulta health durante la actualización periódica. No se siguen redirecciones de escritura.

Android permite HTTP únicamente a la IP indicada. iOS/macOS incluyen una excepción ATS para esa IP y descripción de acceso a la red local. Al cambiar la IP deben ajustarse las excepciones nativas.

En web, el proxy debe admitir CORS para GET, POST, PUT, DELETE y OPTIONS. Para acceder al servidor HTTP, ejecutar Flutter desde HTTP en la red local; una página HTTPS puede bloquear esta API por contenido mixto. Las imágenes deben ser accesibles desde el dispositivo y cumplir los permisos/CORS de su plataforma.

## Verificación de esta entrega

Se revisaron las respuestas reales desde la IP virtual y el comportamiento en el navegador. Los formatos de Flask y .NET se normalizan; no se modificaron productos reales durante el diagnóstico.

