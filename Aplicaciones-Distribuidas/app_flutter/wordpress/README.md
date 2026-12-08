# Plugin WordPress — consumo de la API Flask

`catalogo-flask-api.php` es un plugin **autocontenido** (un solo archivo) que consume
la API Flask del proyecto y publica el catálogo dentro de WordPress.

No sustituye al cliente Flutter: replica su mismo contrato HTTP, su misma
normalización de respuestas y sus mismas reglas de escritura, pero del lado
del servidor PHP.

## Qué resuelve respecto al cliente Flutter

| Aspecto | Flutter | Plugin WordPress |
|---|---|---|
| Lugar de ejecución | Dispositivo del usuario | Servidor PHP (`wp_remote_request`) |
| CORS | Nginx debe exponer CORS | **No aplica**: la llamada es servidor→servidor |
| Contenido mixto | HTTPS bloquea la API HTTP | **No aplica**: el navegador solo habla con WordPress |
| Contrato Flask | Sobre `{success, data}` + `snake_case` | Igual, detectado por formato |
| Contrato .NET | Lista directa + `camelCase` → solo lectura | Igual, detectado por formato |
| `X-Read-Only` / `Allow` | Tiene prioridad sobre el formato | Igual, misma prioridad |
| Reintento de escrituras | Nunca | Nunca |
| Redirecciones | No se siguen | No se siguen (`redirection => 0`) |
| Precio | Centavos (enteros) | Centavos (enteros) |
| Errores SQL al usuario | Nunca | Nunca (solo a `error_log` con `WP_DEBUG`) |
| Actualización | Polling cada 5 s | Caché con transients (10 s por defecto) |
| Almacenamiento local | Caché en el dispositivo | Transients de WordPress |

## Requisitos

- WordPress 5.8+ y PHP 7.4+.
- **El servidor de WordPress debe alcanzar la IP virtual** (`10.63.141.200:90`).
  Como es una red ZeroTier/privada, el servidor web debe estar en esa red o en
  la VPN. Que el navegador del visitante no tenga acceso a la red no importa:
  quien consulta la API es el servidor PHP.
- Salida HTTP permitida desde PHP hacia esa IP (firewall local).

## Instalación

1. Copia `catalogo-flask-api.php` a `wp-content/plugins/` o, mejor, crea la
   carpeta `wp-content/plugins/catalogo-flask-api/` y coloca allí el archivo.
2. Activa **Catálogo Productos — API Flask** en *Plugins*.
3. Ve a **Ajustes → Catálogo API**, revisa la URL (por defecto
   `http://10.63.141.200:90/api/products`) y pulsa **Actualizar ahora** para
   comprobar la conexión.

También puedes fijar la URL sin tocar la base de datos, en `wp-config.php`:

```php
define( 'CPF_API_URL', 'http://10.63.141.200:90/api/products' );
```

## Uso

### Shortcodes

```
[catalogo_productos]
[catalogo_productos por_pagina="9" columnas="3" buscar="si" mostrar_imagen="si" solo_activos="si"]
[producto_detalle id="1"]
```

- `por_pagina`: 1–60 (12 por defecto).
- `columnas`: 1–4 (3 por defecto).
- `buscar`: muestra el buscador (`si`/`no`).
- `mostrar_imagen`: usa `image_url`/`imageUrl` (`si`/`no`).
- `solo_activos`: oculta `is_active = false` (`si`/`no`).

La búsqueda es **local** sobre el catálogo ya descargado (nombre, código
`PRD-0001` o descripción), igual que en Flutter. La ruta Flask
`/api/products/search` existe pero no siempre está publicada en la IP virtual,
así que no se usa como dependencia.

Para forzar una lectura sin caché, un administrador puede añadir `?cpf_refresh=1`
a la URL de la página.

### REST de WordPress (proxy de solo lectura)

```
GET /wp-json/catalogo/v1/productos
GET /wp-json/catalogo/v1/productos?buscar=disco
GET /wp-json/catalogo/v1/productos/7
```

Devuelve el catálogo normalizado más `codigo`, `precio`, `moneda`, `count`,
`writable` y `modo`. Es útil para bloques, plantillas headless o JavaScript,
sin exponer la API interna al navegador. El modo de escritura no se publica
por REST: crear, editar y borrar se hacen solo desde el panel.

### Panel de administración

**Ajustes → Catálogo API** muestra el modo (conectado / solo lectura / sin
conexión), la URL resuelta, la tabla de productos y el formulario de alta y
edición. El formulario de escritura solo aparece cuando el backend de Flask
está confirmado. Las acciones requieren `manage_options` y nonce.

## Archivos

```
wordpress/
├── catalogo-flask-api.php      Plugin completo (un solo archivo)
├── ejemplo-minimo.php          Versión corta para functions.php (~130 líneas)
├── ANALISIS-API-FLASK.md       Análisis del proyecto y del consumo de la API
├── README.md                   Este documento
└── tests/
    ├── test-client.php         Arnés del plugin (75 comprobaciones)
    └── test-minimo.php         Arnés del ejemplo mínimo (10 comprobaciones)
```

## Verificación

Los arneses simulan las funciones de WordPress y las respuestas reales de los
dos backends. No necesitan WordPress ni la red ZeroTier:

```powershell
php wordpress/tests/test-client.php   # 75 correctas, 0 fallidas
php wordpress/tests/test-minimo.php   # 10 correctas, 0 fallidas
```

El primero cubre los dos contratos, la alternancia Flask/.NET, la cabecera
`X-Read-Only`, la resolución de la URL tras el proxy, la caché (incluido el
caso `TTL = 0` y el refresco forzado), el cuerpo exacto de POST/PUT/DELETE, los
rechazos 409/503, el bloqueo de escritura en solo lectura, la validación de
datos, la búsqueda local y —como regresión— **la escritura sin lectura previa**,
que es el flujo real del panel. El segundo cubre el escape de HTML (XSS), la
normalización `imageUrl`/`image_url`, la caché y el control de permisos. Ninguno
modificó productos reales: todas las respuestas son simuladas.

La prueba de escritura sin lectura previa se validó además por mutación: al
restaurar el defecto original fallan 6 comprobaciones, así que la regresión
queda realmente cubierta.

> La IP virtual `10.63.141.200:90` no fue accesible desde esta máquina al
> preparar la entrega (red ZeroTier inactiva), por lo que no se hizo una prueba
> contra producción. Los formatos usados en las pruebas son los registrados en
> `../docs/backend-contract.md`.

## Notas de seguridad

- Las credenciales de SQL Server viven solo en el backend Flask; WordPress
  nunca las ve ni se conecta a la base de datos.
- La salida de los shortcodes se escapa con `esc_html`, `esc_attr`, `esc_url`
  y `esc_textarea`; las URLs de imagen pasan por `esc_url`.
- Las escrituras exigen capacidad `manage_options` y nonce, y solo se envían
  por POST del panel (nunca por GET).
- Los errores internos del backend no se muestran al usuario; con `WP_DEBUG`
  activo se registran en el log del servidor.
