# Análisis del proyecto y del consumo de la API Flask

Documento de apoyo del cliente PHP para WordPress (`catalogo-flask-api.php`).
Resume cómo está construido el proyecto, cómo consume la API cada cliente y
qué reglas del contrato original hay que respetar.

## 1. Arquitectura del sistema

```
Flutter (móvil/web)  ─┐
                      ├─►  IP virtual 10.63.141.200:90  ──►  Nginx + Keepalived
WordPress (PHP)      ─┘            │
                                   ├─►  Flask (IP5, 10.63.141.249:5000)  ──►  SQL Server (IP7, 10.63.141.249:1433)
                                   └─►  Servicio .NET de consulta (solo lectura)
```

- **Flask** es el único servicio que escribe. Se conecta exclusivamente a SQL
  Server con `pyodbc` y ejecuta vistas (`vw_GetAllProducts`, `vw_ProductById`,
  `vw_ProductByName`) y procedimientos almacenados (`sp_CreateProduct`,
  `sp_UpdateProduct`, `sp_DeleteProduct`).
- La replicación hacia PostgreSQL/Supabase la hace SQL Server de forma nativa
  dentro de sus procedimientos; ni Flutter ni WordPress la conocen.
- **Nginx + Keepalived** publican una IP virtual que balancea entre Flask y el
  servicio .NET. Por eso el mismo endpoint puede responder con **dos formatos
  distintos** según qué backend atendió la petición.
- **Nadie consume direcciones privadas de los backends**: los clientes solo
  conocen la URL pública `http://10.63.141.200:90/api/products`.

## 2. Endpoints reales de la API Flask

| Método | Ruta | Cuerpo | Respuesta |
|---|---|---|---|
| GET | `/api/products` | — | `{"success":true,"count":N,"data":[…]}` |
| GET | `/api/products/{id}` | — | `{"success":true,"data":{…}}` / 404 |
| GET | `/api/products/search?name=` | — | `{"success":true,"query":…,"count":N,"data":[…]}` |
| POST | `/api/products` | `name, price, stock, description, image_url` | 201 `{"success":true,"data":{…}}` |
| PUT | `/api/products/{id}` | los anteriores + `is_active` | 200 `{"success":true,"data":{…}}` |
| DELETE | `/api/products/{id}` | — | 200 `{"success":true}` |
| GET | `/api/health` | — | estado de la conexión a SQL Server |

Errores: `{"success":false,"error":"…"}` con 400 (faltan `name`, `price` o
`stock`), 404 (no existe) o 500 (fallo del backend). El mensaje de error puede
contener detalles del driver ODBC y **no debe mostrarse al usuario final**.

### Cómo se codifica el dinero

Flask devuelve `price` como número JSON (`12.5`). Flutter lo convierte a
**centavos enteros** (`priceCents`) para no arrastrar errores de coma flotante
y solo lo formatea al mostrarlo. El cliente PHP replica ese criterio.

## 3. Los dos contratos que conviven tras la IP virtual

**Formato Flask** (permite escritura):

```json
{"success":true,"count":1,
 "data":[{"id":1,"name":"Producto","price":12.5,"stock":3,
          "description":null,"image_url":null,"is_active":true}]}
```

**Formato .NET** (solo consulta, lista directa en camelCase):

```json
[{"id":1,"name":"Producto","price":12.5,"stock":3,
  "imageUrl":null,"isActive":true}]
```

Reglas de identificación verificadas en el despliegue:

1. Si existe la cabecera `X-Read-Only`, **tiene prioridad** sobre el formato.
2. Si no, el objeto con `success`/`data` es Flask y la lista directa es .NET.
3. Si llega .NET, se hace **como máximo un GET adicional** al mismo endpoint
   para comprobar si Flask también está atendiendo (el VIP puede alternar).
4. Si las dos lecturas son de .NET, el catálogo queda en **solo lectura**.
5. Si la segunda lectura falla, se conserva la primera lectura válida.
6. `Version` se acepta si viene, pero no se exige; PUT no envía un token de
   versión desde el cliente.
7. `/api/health` no se usa para decidir disponibilidad: puede responder 404
   mientras el catálogo funciona.

## 4. Cómo consume Flutter (lo que hay que replicar)

`lib/data/api_product_repository.dart` es el corazón del consumo:

- **URL única**: `BackendConfiguration.productsUrl`
  (`--dart-define=PRODUCTS_API_URL`, por defecto la IP virtual).
- **Transporte**: `http.Request` con `Accept: application/json`,
  `Content-Type: application/json` en escrituras, **sin seguir redirecciones**,
  timeout de 8 s.
- **Resolución de prefijo**: si la URL configurada devuelve 404 o el health de
  Flask, se reintenta con `/api/products` añadido (solo con GET).
- **Máquina de estados**: `connecting → primary → readOnly → offline`.
  - `primary`: catálogo de Flask; se permite crear, editar y borrar.
  - `readOnly`: llegó .NET o el servidor rechazó la escritura (405/501).
  - `offline`: fallo de transporte o 5xx; se conserva el último catálogo en
    memoria y se bloquean los cambios.
- **Escrituras nunca se reintentan**: si un POST/PUT/DELETE no confirma,
  se lanza "no confirmado" y se pasa a solo lectura; nunca se duplica la
  operación.
- **Códigos HTTP**: 409/412 conflicto, 401/403 permisos, 404 no existe,
  400/422 datos, 429 demasiadas peticiones, 5xx/408 servicio no disponible.
- **Normalización**: `image_url` o `imageUrl`, `is_active` o `isActive`.
- **Actualización**: polling cada 5 s sin peticiones superpuestas; los cambios
  confirmados actualizan la lista de inmediato y luego se reconcilia.

## 5. Traducción al plugin PHP

| Regla de Flutter | En `CPF_Api_Client` |
|---|---|
| URL única pública | `CPF_Config::api_url()` (opción o `CPF_API_URL`) |
| `followRedirects = false` | `'redirection' => 0` |
| Timeout 8 s | `'timeout' => 8` |
| `Accept: application/json` | Misma cabecera |
| Resolver `/api/products` | `candidates()` + transient `cpf_collection_url` |
| `primary / readOnly / offline` | `get_mode()` (`primary/read_only/offline`) |
| `X-Read-Only` con prioridad | `apply_capabilities()` |
| Confirmación con un GET extra | `settle_catalog()` + filtro `cpf_confirm_flask_retry` |
| No reintentar escrituras | `write()` sin bucle; error "no confirmado" |
| Centavos enteros | `CPF_Money::to_cents()/format()` |
| Nunca mostrar errores SQL | Mensajes naturales + `error_log` con `WP_DEBUG` |
| Polling cada 5 s | Transients (10 s por defecto, filtro `cpf_cache_ttl`) |

Diferencias inevitables y deseables:

- **No hay CORS ni contenido mixto**: quien llama a la API es el servidor PHP,
  no el navegador.
- **La caché vive en el servidor** (transients) en lugar de en el dispositivo.
- Las escrituras quedan restringidas a `manage_options` con nonce: en Flutter
  eran acciones de un usuario con la interfaz en mano.

## 6. Riesgos y decisiones

- **La API es HTTP plano.** Como el plugin la consume servidor→servidor, el
  navegador nunca ve la URL interna. Si en el futuro se llama desde JavaScript
  en una página HTTPS, el bloqueo por contenido mixto vuelve a aplicar.
- **El servidor WordPress debe estar en la red ZeroTier** para alcanzar la IP
  virtual; no basta con que el visitante tenga acceso.
- **La IP virtual puede alternar de backend en cada petición**, así que la
  detección por formato no es un detalle cosmético: decide si el panel permite
  escribir.
- **No se asume protección contra ediciones simultáneas**: el backend no acepta
  un token de versión del cliente. El plugin no la promete; solo informa del
  conflicto cuando el servidor responde 409/412.
- **`/api/products/search` no se usa**: la búsqueda se resuelve en local sobre
  el catálogo descargado, como en Flutter, para no depender de una ruta que
  puede no estar publicada en cada nodo.
