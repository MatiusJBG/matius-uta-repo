# Plan de base de datos del sistema de logística

**Repositorios:** backend y frontend son independientes, con configuración, lockfile y CI propios. Persistencia y API pertenecen a backend; frontend consume HTTP y una revisión del contrato, sin imports entre clones.

> **Pruebas vigentes:** no se realizan pruebas unitarias por instrucción del equipo, aunque figuran en el Word. Sprint 1: 6 casos de integración/sistema/estático. Para los siguientes incrementos se mantienen volumen, carga y estrés, además de integración/sistema/estático; los catálogos históricos quedan sustituidos.


> **Actualización de alcance:** la instrucción posterior exige crear la base completa desde el arranque. La referencia vigente es el [Manual único de operaciones](../../instrucciones-base-datos/CREAR_Y_OPERAR_BASE_DATOS_DOCKER_POSTGRESQL.md) y las migraciones de `database/`. Este documento conserva el diseño previo por incrementos como antecedente; sus plazos de creación física de tablas quedan sustituidos.

**Versión:** 1.0 · **Fecha:** 13/10/2026 · **Estado:** diseño propuesto para implementación coordinada. No es una base desplegada ni una migración ejecutada.

## 1. Decisión de diseño y alcance

Se propone PostgreSQL, coherente con el stack candidato de los planes de pruebas. Una sola API central conecta web y móvil a una base relacional. La elección del motor y sus versiones se confirma en D1 con los Developers; no se presupone contratación de Supabase ni acceso directo de los clientes a PostgreSQL.

El modelo cubre el producto completo, pero la primera entrega física tendrá solo `zones` y `orders`, sus restricciones e índices. El resto se incorpora mediante migraciones posteriores según se desarrollen las funciones. Los nombres y tipos aquí fijados son la propuesta común para que API, UI y pruebas no inventen modelos distintos.

| Nivel | Tablas | Momento |
|---|---|---|
| Registro básico | `zones`, `orders` | Sprint 1 semanal ya planificado |
| Despacho | `couriers`, `routes`, `route_stops`, `operation_requests` | Incremento de rutas/asignación; calendario posterior por acordar |
| Seguimiento y sincronización | `order_events`, `outbox_events`; ampliar marcas temporales de entrega/salida | Incremento web/móvil y estados; versiones disponibles desde despacho |
| Identidad, si se confirma RF-13 | `app_users`, vínculo opcional con `couriers` | Antes de habilitar operación con acceso por usuario; requiere refinamiento |

Son **cinco tablas principales de dominio** (zona, pedido, repartidor, ruta y parada), una de historial, dos de soporte técnico y una condicional de identidad. No se agregan tablas de productos, pagos, inventario o licencias: no son requisitos del proyecto. El destinatario/dirección del pedido no obliga a construir un CRM ni una entidad Cliente en este alcance.

## 2. Requisitos y trazabilidad

| Requisito | Persistencia necesaria | Regla que debe preservarse | Pruebas de referencia |
|---|---|---|---|
| RF-01 Registrar entrega deseada | `orders`: dirección, fecha, hora, zona | Obligatorios válidos y persistencia completa | S1-CP-005/006/007; CP-PED-001/002 |
| RF-02 Registro distinto de entrega | `orders.created_at`, `delivery_date`, `delivery_time` | Consultar/despachar por entrega, no por creación | S1-CP-009/011; CP-PED-003 parcial en S1 |
| RF-03 Definir zonas | `zones`, FK en `orders` y `routes` | Zona existente; asignación manual inicial | S1-CP-003/004/008; CP-ZON-001; CP-ZON-002 geográfico pendiente |
| RF-04 Agrupar por día/zona | `routes.service_date`, `zone_id`; `route_stops` | Cada pedido debe coincidir con fecha y zona de ruta | CP-RUT-001 |
| RF-05 Límite de pedidos | `routes.capacity_limit`; paradas vigentes | Nunca superar cupos de la salida | CP-RUT-002/003; CP-CON-001 |
| RF-06 Repartidores disponibles | `couriers`, `routes.courier_id` | Elegible, con capacidad y sin otra salida reservada/en curso | CP-REP-001/002/003; CP-CON-001 |
| RF-07 Pedidos del mismo día | `orders`, `routes`, `route_stops` | Inserción compatible, nueva ruta o espera explícita | S1-CP-010 solo registro; CP-TAR-001/002 después |
| RF-08 Actualizar estados | `orders.status`, `version`; `order_events` | Transiciones válidas y cambio/historial atómicos | CP-EST-001/002 |
| RF-09 Ruta y orden en móvil | `routes`, `route_stops.position` | Orden estable; repartidor consulta su ruta | CP-MOV-001 |
| RF-10 Reflejar móvil en web | `order_events`, `outbox_events`, versiones | Publicar cambios confirmados y recuperar reconexiones | CP-SIN-001/002 |
| RF-11 Ajustes manuales | Paradas, versiones e historial | Mover/reordenar sin duplicación ni sobrecapacidad | CP-WEB-001 |
| RF-12 Disparar planificación | `operation_requests`, rutas/paradas | Reintentar comando sin duplicar resultado | CP-RUT-004; idempotencia es control técnico recomendado |
| RF-13 Acceso por perfil, propuesto | `app_users` y vínculo con repartidor | Autorización en API; autenticación no depende de saber un UUID | CP-AUT-001/002, pendiente de confirmación |
| Alta demanda y pruebas | Índices, fixtures, aislamiento y métricas | Medir integridad además de latencia bajo concurrencia | Volumen, carga y estrés del plan general |

## 3. Modelo y relaciones

```mermaid
erDiagram
    ZONES ||--o{ ORDERS : clasifica
    ZONES ||--o{ ROUTES : agrupa
    COURIERS o|--o{ ROUTES : recibe
    ROUTES ||--o{ ROUTE_STOPS : contiene
    ORDERS ||--o{ ROUTE_STOPS : conserva_historia
    ORDERS ||--o{ ORDER_EVENTS : registra
    ROUTES o|--o{ ORDER_EVENTS : contextualiza
    ORDERS o|--o{ OUTBOX_EVENTS : publica
    ROUTES o|--o{ OUTBOX_EVENTS : publica
    APP_USERS o|--o| COURIERS : identifica_si_se_confirma
```

Relaciones importantes:

- Una zona clasifica muchos pedidos y rutas. Cada pedido tiene exactamente una zona en S1; se rechaza zona ausente/inexistente. No se comprueba pertenencia geográfica por guardar su ID.
- Un pedido puede aparecer en varias paradas **históricas**, pero como máximo una asignación vigente. La FK por sí sola no impide doble asignación.
- Una ruta tiene muchas paradas y como máximo un repartidor actual. Una ruta planificada aún puede no tener repartidor. Al incorporar seguimiento, las reasignaciones registran eventos de los pedidos afectados, incluyendo origen/destino o repartidor anterior/nuevo en metadatos; el outbox de ruta notifica su nueva versión.
- Un repartidor puede tener muchas rutas históricas; la propuesta MVP permite como máximo una ruta `asignada` o `en_curso` a la vez. No equivale a prohibir múltiples salidas sucesivas.
- Cada evento outbox pertenece a **un pedido o una ruta**, nunca a ambos ni a ninguno. El diagrama muestra dos relaciones opcionales; un CHECK XOR concreta esa exclusividad.
- `operation_requests` identifica comandos reintentables; no es una entidad del negocio ni necesita relacionarse uno a uno con cada ruta: una planificación puede generar varias rutas.
- `app_users` es condicional. Un usuario repartidor puede vincularse como máximo a una ficha de repartidor; un usuario de personal no necesita dicha ficha.

El archivo [diccionario](DICCIONARIO_DATOS.csv) detalla columnas, tipos, nulos, valores por defecto, reglas y responsables. El [contrato S1](../../base-datos/CONTRATO_DATOS_SPRINT_01.md) concreta lo que consumen los cuatro integrantes esta semana.

## 4. Convenciones comunes

- Tablas/columnas físicas en inglés `snake_case`; conceptos, documentación y estados de negocio en español. Prisma puede usar nombres propios de clases con mapeo explícito a estas tablas.
- IDs `uuid`, generados en servidor/ORM; `gen_random_uuid()` es el default de respaldo propuesto en PostgreSQL. El cliente no decide ID, estado inicial, fecha de creación ni campos de auditoría. Las fixtures usan UUID fijos para repetibilidad.
- Direcciones y nombres `text`, no números ni IDs artificiales de catálogos de calles. No imponer límites de longitud inventados por negocio; acordarlos si se necesitan y reflejarlos igual en API y DB.
- Instantes de creación/cambio `timestamptz`; fecha de entrega `date`; hora aproximada `time(0) without time zone`. Zona horaria del negocio: `America/Guayaquil`. El `timestamptz` representa un instante, no conserva el nombre original de zona horaria.
- `created_at` nunca se modifica. El servicio fija creación con su reloj de servidor inyectable para pruebas; DB `CURRENT_TIMESTAMP` es respaldo para inserciones internas sin valor explícito. La API ignora/rechaza el campo de creación enviado por un cliente. `updated_at` se actualiza por repositorio/ORM en cada cambio; un default no lo actualiza automáticamente.
- No usar CHECK con `CURRENT_DATE` para impedir días pasados: la regla depende del momento de recepción, no de la validez futura de una fila histórica. Se valida con reloj de negocio en el servicio; las filas antiguas siguen siendo legítimas.
- Estados `text` con CHECK o catálogo aprobado en cada migración. Sprint 1 solo permite `pendiente`; ampliar al activar despacho y seguimiento. Un CHECK de pertenencia a un conjunto no valida una transición de estados.
- Sin borrado físico de pedidos, rutas ni repartidores en el flujo normal. FK `ON DELETE RESTRICT`; archivado/deshabilitación posterior para entidades operativas. Borrado de fixtures solo en test aislado, mediante reinicio controlado.
- Se favorece normalización: `orders` guarda `zone_id`, no copia el nombre; `route_stops` define asignación/orden, no una lista JSON de pedidos dentro de `routes`. JSONB se reserva para respuestas idempotentes, payload de eventos y metadatos de historial, sin ocultar las FK del dominio.

## 5. Diccionario resumido por entidad

### `zones` · Jhon implementa; Cristian revisa

S1: `id`, `name`, `created_at`, `updated_at`. PK UUID y nombre obligatorio con al menos un carácter no blanco. No se exige que el nombre sea único porque el requisito solo define identidad única; si negocio lo exige, migrar con normalización e índice único coherente con la API.

Despacho: añadir `is_active` con default true. Desactivar una zona no borra pedidos; la desactivación concurrente con altas debe usar el mismo bloqueo de zona. Una zona archivada permanece visible en consultas históricas. No incluir polígonos, latitud/longitud ni PostGIS hasta definir cómo se obtienen/validan coordenadas. Con selección manual, una heurística inicial puede ordenar por hora e ID dentro de zona sin afirmar cercanía óptima.

### `orders` · Cristian implementa; Jhon revisa y prueba

S1: `id`, `zone_id`, `delivery_address`, `delivery_date`, `delivery_time`, `status`, `created_at`, `updated_at`. FK a zona existente y CHECK de dirección no blanca. Fecha/hora válidas por tipo; además rechazar hora 24:00 y segundos distintos de cero si el contrato usa HH:mm.

Despacho: añadir `version` positiva para controlar cambios concurrentes. Seguimiento: añadir `delivered_at` para la entrega confirmada. Datos de destinatario/contacto/notas solo se agregan si se confirman; se describen como columnas condicionales en el diccionario. No inventar obligatoriedad del teléfono. No persistir `is_late`: ser del mismo día o haber llegado después de planificar se calcula con fechas/instantes y la política aprobada.

La ruta actual se obtiene por `route_stops` vigente; no guardar también `orders.route_id`, porque dos fuentes de verdad podrían discrepar. La consulta móvil puede exponer una proyección sin duplicar el dato físico.

### `couriers` · Jhon en reglas, Cristian en persistencia; Matías consume desde móvil

Ficha con `id`, `display_name`, `is_enabled`, `is_available`, `max_orders_per_trip`, marcas temporales. El máximo es positivo y confirmado por negocio; no tiene default 4. `is_available` expresa intención/disponibilidad operativa; la ocupación se deriva de rutas activas, sin un segundo flag `is_busy` que pueda quedar desincronizado. La propuesta inicial rechaza deshabilitar o reducir capacidad mientras tenga ruta activa; una política posterior distinta debe coordinar cambio de capacidad y ruta bajo bloqueo.

### `routes` · Jhon define invariantes; Cristian implementa transacciones

`id`, `zone_id`, `service_date`, `capacity_limit`, `courier_id` nullable, `status`, `algorithm_version`, `version`, marcas temporales. La capacidad es una instantánea de la política aplicada a esa salida; al asignar se limita también al máximo del repartidor. Cambiar una configuración no reescribe rutas históricas.

Propuesta de estados: `planificada → asignada → en_curso → completada`; `cancelada` solo según política confirmada. Asignada/en curso/completada requieren repartidor. Planificada no tiene repartidor. Cancelada puede conservarlo como dato histórico. No se impone una ruta única por zona/día: con M+1 pedidos hacen falta varias.

Índice único parcial de repartidor para estados `asignada`/`en_curso`: impide dos reservas activas. Esta propuesta **no permite reservar varios días futuros al mismo repartidor simultáneamente**; las rutas futuras permanecen planificadas sin repartidor hasta su despacho. Si se requiere reserva por ventanas futuras, reestimar el modelo con intervalos y exclusión de solapamiento, no sustituirlo por un índice ingenuo por día.

### `route_stops` · hijo de la ruta, sin escritura independiente desde UI

`id`, `route_id`, `order_id`, `position`, `added_at`, `released_at` nullable y `release_reason` nullable. Una fila conserva el paso de un pedido por una ruta. `released_at IS NULL` significa pertenencia vigente. Liberar la fila conserva el historial; una nueva asignación crea otra fila.

Índices únicos parciales: un pedido vigente en una sola ruta; una posición vigente por ruta. Posiciones positivas; no se requiere que sean consecutivas. Reordenar con índices parciales requiere mover primero a posiciones temporales positivas no usadas y después a posiciones finales, dentro de una sola transacción y con ruta bloqueada; un índice único parcial no es una restricción diferible.

Un pedido **entregado sigue consumiendo cupo de la misma salida hasta cerrar la ruta**. No liberar cada parada al entregarla: el límite es por salida, no por pedidos sin entregar. Solo liberar una retirada no recogida según política, o todas las pertenencias al completar/cancelar válidamente la ruta. Un pedido ya entregado no vuelve a ser candidato aunque su fila histórica se libere al cerrar.

### `order_events` · historial duradero, no sustituto del estado actual

`id`, `order_id`, `order_version`, `event_type`, `from_status` nullable para creación, `to_status`, `route_id` nullable, `actor_subject` nullable, `source`, `metadata`, `occurred_at`. Unicidad `(order_id, order_version)`: cada comando que cambia el pedido incrementa su versión y crea un evento. Una reasignación puede mantener el mismo estado y registra tipo/metadatos distintos.

El historial describe hechos confirmados y se escribe en la misma transacción que el estado. No guardar solo logs de aplicación. Al introducirlo sobre pedidos S1, crear un evento de migración identificado como instantánea, sin inventar transiciones anteriores ni afirmar que un usuario realizó una acción desconocida.

### `operation_requests` · soporte a idempotencia

`id`, `scope`, `idempotency_key`, `request_hash`, `status`, `response_code`, `response_body`, `created_at`, `expires_at`. Unicidad `(scope, idempotency_key)`. El scope incluye operación, recurso y sujeto/ámbito autorizado; no usar solo una clave global proporcionada por móvil.

La misma clave/hash devuelve el mismo resultado; la misma clave con otro cuerpo produce conflicto. Registrar operación, mutaciones de negocio y respuesta final en una transacción. Un fallo transitorio revierte la operación; no dejar un “procesando” confirmado sin mecanismo de recuperación. Las respuestas no deben incluir datos sensibles innecesarios. La retención de claves debe cubrir el horizonte de reintento aprobado; expirarlas pronto puede convertir un reintento tardío en duplicado.

La idempotencia de planificación no impide por sí sola duplicados si dos comandos traen claves diferentes: también se necesitan bloqueos y asignación única por pedido. La prevención de doble pulsación del formulario S1 no equivale a este mecanismo.

### `outbox_events` · publicación confiable propuesta

`id`, `order_id` nullable, `route_id` nullable, `aggregate_version`, `event_type`, `schema_version`, `payload`, `created_at`, `published_at` nullable, `attempts`, `next_attempt_at`, `locked_until`/`locked_by` nullable. CHECK exactamente una de las dos FK y coherencia de los dos campos de lease. Unicidad parcial por entidad/versión: un sobre con los cambios de esa versión.

Insertar el sobre en la misma transacción de negocio. Un worker lee pendientes, publica y marca; una caída después de enviar y antes de marcar puede duplicar el envío. Los consumidores descartan eventos ya vistos por ID/versión y se reconcilian consultando la API. `published_at` confirma publicación del servidor, no que cada dispositivo haya recibido/mostrado el cambio. No promete por sí mismo un SLA en tiempo real; se medirá al integrar web/móvil.

Si hay varios workers, reclamar lotes pequeños en transacción corta con bloqueo de filas y lease/token de claim; confirmar el claim, publicar fuera de la transacción y marcar solo si el token sigue coincidiendo. Un lease vencido se puede recuperar y reenviar; por eso los consumidores deben deduplicar igualmente. No sostener locks de negocio durante llamadas de red. Ante salto de versión o reconexión, consultar snapshot actual por API.

### `app_users` · identidad condicional

`id`, `auth_subject` único, `role`, `is_active`, marcas temporales. La ficha de repartidor incorpora `user_id` nullable y único cuando se activa este alcance. `auth_subject` identifica una cuenta de un mecanismo de autenticación elegido; no implica usar Supabase ni otro proveedor concreto. No guardar contraseñas en claro. Si se elige autenticación propia, el diseño de credenciales se refina aparte; no agregar aquí un campo password sin política.

## 6. Integridad: qué impide cada capa

| Invariante | En PostgreSQL | En dominio/API y transacción |
|---|---|---|
| No referencias huérfanas | FK obligatorias + RESTRICT | Traducir conflicto a error seguro |
| Nombre/dirección no blancos | NOT NULL + CHECK no blanco | Validación equivalente con mensaje por campo |
| Estados permitidos | CHECK del conjunto habilitado | Comando específico valida transición y actor |
| Un pedido en dos rutas vigentes | UNIQUE parcial `order_id WHERE released_at IS NULL` | Bloquear pedido y validar estado elegible |
| Posición duplicada en ruta vigente | UNIQUE parcial `(route_id, position)` | Reordenamiento bajo bloqueo con posiciones temporales |
| Un repartidor reservado dos veces | UNIQUE parcial `courier_id WHERE status IN ('asignada','en_curso')` | Bloquear repartidor; validar disponibilidad/capacidad |
| Ruta llena | CHECK capacidad positiva; no CHECK que cuente otras filas | Bloquear fila de ruta, volver a contar vigentes y admitir solo si caben |
| Fecha/zona de pedido igual a ruta | FK simples solo aseguran existencia | Bloquear ruta y pedido; comparar; no editar fecha/zona asignadas fuera del comando de replanificación |
| Cambio e historial coherentes | Transacción y UNIQUE pedido/versión | Actualizar estado/versión, evento y outbox juntos |
| Reintento del mismo comando | UNIQUE scope/clave | Comparar hash y devolver respuesta guardada |
| Hora/futuro válido | Tipos, CHECK hora inferior a 24:00 y precisión acordada | Reloj de negocio controla día pasado al registrar |
| Autorizar repartidor | Roles DB de servicio y permisos mínimos | Identidad y propiedad de ruta verificadas en cada comando |

No atribuir capacidad o coincidencia fecha/zona a un CHECK de fila: dependen de otras filas. La garantía propuesta depende de que **todas las escrituras operativas pasen por el comando transaccional de la API**. La cuenta de runtime no se usa en clientes, consola manual ni jobs que salten las reglas. Si se incorporan otros escritores, se debe reforzar con procedimientos de escritura/permisos o triggers con bloqueo y pruebas antes de habilitarlos. No afirmar que las FK solas blindan asignaciones.

## 7. Comandos y concurrencia

### Generar rutas

1. Comprobar autorización y validar parámetros fuera de la transacción; calcular heurística costosa sin mantener bloqueos ni llamar mapas dentro de ella.
2. Abrir transacción corta. Serializar planificación por día/zona usando una clave advisory de transacción común a **todos** los comandos de planificación e inserción que compitan en ese ámbito. Adquirir ámbitos múltiples en orden estable.
3. Registrar/verificar clave idempotente si aplica; volver a leer pedidos pendientes sin parada vigente, bloqueando sus filas en orden de ID.
4. Armar/validar lotes que no superen M. Se pueden crear varias rutas para zona/día. No marcar al repartidor ocupado todavía si la ruta solo queda planificada.
5. Insertar rutas/paradas, marcar pedidos `asignado_a_ruta`, incrementar versiones y escribir eventos cuando ese módulo exista. Confirmar todo o nada.
6. Segunda ejecución con otra clave solo considera pendientes sin asignación: no clona las rutas ya válidas. Pedidos nuevos después del snapshot se procesan en una siguiente ejecución o comando tardío.

La propuesta conserva `pendiente → asignado_a_ruta` al armar una ruta aunque aún no tenga repartidor; en web debe distinguirse de “asignada a repartidor”. El PO confirma este significado al activar despacho.

### Insertar tardío, mover pedido y asignar repartidor

- Orden global para comandos que requieran estas filas: ámbito día/zona, zonas por ID cuando se valida activación, repartidores por ID, rutas por ID, pedidos por ID. Cada comando toma los tipos que necesita y nunca los invierte. Si descubre que necesita un recurso anterior o un ámbito nuevo después, revierte y reinicia adquiriendo el conjunto completo en ese orden.
- Insertar: bloquear ruta y pedido; releer fecha/zona/estado, contar pertenencias vigentes (incluidas entregadas), comparar capacidad; insertar o decidir ruta nueva/espera. Una consulta previa de cupo sin bloqueo no es suficiente.
- Dos solicitudes al último cupo: una confirma; la otra reevalúa y recibe ruta alternativa/espera/conflicto según política, sin desbordar. Si compiten dos pedidos distintos, bloquear solo cada pedido no protege la capacidad de la ruta.
- Asignar: bloquear repartidor y ruta; comprobar habilitado, disponibilidad, ausencia de otra ruta reservada/en curso y cantidad compatible con el límite del repartidor. Fijar límite efectivo de la ruta a `min(capacity_limit actual, max_orders_per_trip)` solo si sus paradas caben; así futuras inserciones no podrán superar la capacidad del repartidor. Reasignaciones repiten esa validación y no elevan capacidad silenciosamente. Confirmar todo en la misma transacción; rechazar reducción del límite del repartidor con ruta activa bajo la política inicial.
- Mover: bloquear origen y destino en orden estable y pedido; comprobar ambas rutas, liberar pertenencia anterior e insertar nueva, actualizar estado/versión e historial; un fallo revierte ambas acciones. No mover recogidos/entregados sin política explícita.
- Ajustar estado: validar identidad y propiedad de la ruta, versión esperada y transición; una petición sobre versión obsoleta se rechaza/reconcilia, sin sobrescribir cambios posteriores. Se propone `pendiente → asignado_a_ruta → recogido → en_camino → entregado`; resolver estados de fallo/cancelación con PO.
- Cancelar/completar ruta: mantener mismas reglas de bloqueo; liberar pertenencias y reserva de repartidor de forma atómica. Completar requiere todos los pedidos aplicables entregados. Cancelar antes de recogida puede devolverlos a pendiente; cancelación en curso se rechaza hasta definir política segura.
- Colisiones únicas se traducen en conflicto controlado. Deadlock/serialización admiten reintento acotado del comando completo e idempotente, nunca de una mitad del cambio. Configurar límites de espera/tiempo al implementar; medir antes de fijar valores definitivos.

No se declara este protocolo implementado: es criterio de diseño y de pruebas concurrentes para el incremento de despacho.

## 8. Índices propuestos y consultas

S1, además de las PK:

| Índice | Consulta que justifica su existencia |
|---|---|
| `orders(zone_id, delivery_date, id)` | Listar por zona o por zona+fecha; cubre la FK por prefijo |
| `orders(delivery_date, id)` | Consulta de entrega por día y orden estable por ID |

No imponer unicidad a fecha/zona, ni a dirección/hora: varios pedidos legítimos pueden compartirlas. Un `created_at` no es clave de orden única; si se pagina, usar desempate por ID y contrato de cursor estable. El listado base S1 usa `ORDER BY id` coherente con estos índices.

Despacho/seguimiento:

- `routes(zone_id, service_date, id)` y `routes(service_date, status, id)` para planificación/operación; índices de FK que no queden cubiertas por prefijos.
- Único parcial de `routes(courier_id)` en estados activos, más índice completo `routes(courier_id, service_date, id)` para historial y comprobación FK.
- Índices de paradas: único parcial pedido vigente; único parcial ruta/posición vigente; completos `route_stops(order_id)` y `route_stops(route_id, position)` para historia/FK. Medir la redundancia antes de acumular índices.
- `order_events(order_id, order_version)` único y `order_events(route_id)`; se consulta historia por pedido/versión.
- `operation_requests(scope, idempotency_key)` único y expiración para limpieza controlada.
- `outbox_events(next_attempt_at, id) WHERE published_at IS NULL`; únicos parciales de entidad/versión; índices completos en FK no cubiertas por los parciales cuando se necesite historia/limpieza.

Analizar planes con datos representativos, estadísticas actualizadas y `EXPLAIN (ANALYZE, BUFFERS)` en consultas de lectura del ambiente de pruebas. Un escaneo secuencial con doce pedidos no demuestra un problema; no forzar índices ni publicar cifras de mejora no medidas. No particionar ni replicar por anticipación: el enunciado menciona cientos/miles, no una escala que por sí misma lo exija.

## 9. Trabajo de los cuatro integrantes

| Integrante | Responsabilidad de datos | Subtareas existentes | Entrega y consumidor |
|---|---|---|---|
| Cristian Ango | Contrato, modelo Pedido, validación temporal y consultas; custodiar orden de migraciones compartidas | S1-T06, T11, T12, T13, T17, T23, T27 | Modelo/DTO a Alexis; cambios de pedidos a Jhon; migraciones compatibles a Matías |
| Alexis López | Consumir contrato de datos vía API, mantener fecha/hora/UUID correctos en formularios/filtros | S1-T09, T10, T14, T15, T18, T19, T26 | UI y pruebas de componentes; no credenciales DB ni migraciones paralelas por pantalla |
| Matías Morales | Instancias aisladas, ejecución de migraciones, seeds, CI y E2E; luego consumo móvil/outbox | S1-T01, T02, T03, T04, T22, T24, T25, T29 | Entorno reproducible a los cuatro; reporte de migración, seed y ejecución por build |

Esto concreta tareas ya presupuestadas; no añade horas al Sprint 1. El diseño completo de rutas/seguimiento se usa en HT-02 y futuros Sprints, no se intenta implementar todo dentro de las 60 h de esta semana.

**Handoff D1:** acordar UUID, campos, estado inicial, fechas, reglas y zona manual. Jhon prepara migración de zonas; Cristian revisa e incorpora pedido después. Matías ejecuta el mismo historial en local/CI; Alexis consume ejemplos idénticos en UI.

**Handoff D2:** zonas persistidas y FK de pedidos disponibles; Matías entrega seed e integración; Jhon prueba rechazos de FK/obligatorios y fechas con Cristian.

**Handoff D3-D5:** filtros API/web, dos ejecuciones limpias de integración y E2E real. Review demuestra separación de creación/entrega y ausencia de escrituras parciales. Referencias detalladas añadidas a las cuatro guías individuales.

## 10. Migraciones y ambientes

1. Acordar stack y aprobar contrato S1 en Planning. Adoptar **una sola** cadena de migraciones versionadas en el repositorio; si se adopta Prisma, sus migraciones son la fuente física, con SQL personalizado cuando sea necesario. No mantener otra cadena SQL independiente que describa algo distinto.
2. Primera migración: `zones`; segunda: `orders`, FK, CHECK e índices S1. Revisar/aplicar juntas cuando el repositorio lo permita; no editar una migración aplicada por otro integrante. Los nombres de archivos definitivos se fijan al crear el repositorio.
3. Matías prepara cuatro bases locales independientes, una base efímera por job de CI y una de integración/demo privada. Los cuatro comparten modelo/historial de migraciones, **no una única base mutable para todos los tests**.
4. Semillas solo ficticias y repetibles con IDs fijos en test; no cargar datos de test automáticamente en producción. Limpieza protegida por destino permitido; nunca confiar únicamente en que el nombre contiene “test”.
5. Incremento despacho: ampliar estados de pedidos, añadir sus versiones, incorporar repartidores/rutas/paradas/idempotencia y probar transacciones antes de habilitar generación. Si aún no existe historial, dejar su activación coordinada antes de exponer seguimiento móvil.
6. Incremento seguimiento: añadir versiones, eventos/outbox y publicación; backfill de pedidos antiguos como instantánea identificada; no reproducir hechos históricos inexistentes. Incorporar auth antes de exposición multiusuario fuera de demo controlada.
7. Migraciones futuras con datos: agregar columnas nullable/default compatible, poblar, validar y luego endurecer restricciones. Ejecutar prueba de migración desde el esquema anterior y restauración de una copia sintética. Una reversión de código no equivale a recuperar datos; respaldar antes de migrar datos persistentes y probar restauración.

**Roles propuestos:** dueño/migrador para DDL; runtime de API con permisos mínimos DML; worker outbox solo con los permisos necesarios; observación de solo lectura. Los clientes nunca obtienen conexión ni rol DB. RLS no se declara implementado: si se elige una plataforma que expone tablas directamente, debe diseñarse/probarse expresamente antes de usar ese acceso.

Los secretos van en configuración del entorno, no en CSV, fixtures ni frontends. Historial no almacena tokens/contraseñas; logs y reportes evitan datos personales reales. La política de retención de pedidos/historial/outbox se confirma con negocio y curso, sin borrado automático inventado.

## 11. Datos y pruebas

La [matriz de pruebas de base de datos](../../base-datos/MATRIZ_PRUEBAS_BASE_DATOS.md) define los escenarios de aceptación y distingue cuáles son del Sprint 1 y cuáles requieren despacho/seguimiento. Complementa los 16 casos semanales y conserva sus IDs; no se suman como nuevas horas ni se marcan ejecutados.

S1: tres zonas y doce pedidos, dos por combinación de dos fechas y tres zonas. Reloj de servidor **inyectado** en test a 19/10/2026 09:00 Ecuador; esto no cambia el reloj de PostgreSQL. El repositorio recibe el instante del reloj de servidor y las semillas explícitas incluyen sus timestamps; congelar `Date.now()` no congela `CURRENT_TIMESTAMP` de la DB. Comprobar instantes equivalentes en UTC y el día de negocio correctamente.

Después: datasets con 0, 1, M-1, M, M+1 pedidos, varios días/zonas y repartidores disponibles/no disponibles; carreras con conexiones independientes; pedidos tardíos y reconexión móvil. El informe de volumen/carga/estrés registra semilla, cantidades por tabla, cardinalidades, distribución, concurrencia, commit, hardware y métricas de integridad/latencia. M, pico y SLA siguen pendientes de confirmación.

**Criterios de datos S1:** migraciones desde vacío reproducibles; cero pedidos huérfanos; cero escrituras tras rechazo; separación de fechas; filtros exactos; datos aislados; CI y reporte reales. No se entrega una afirmación de rendimiento ni de concurrencia de rutas hasta implementar y ejecutar esas pruebas.

## 12. Decisiones pendientes y efectos

| Decisión | Propuesta de trabajo | Quién la cierra | Efecto |
|---|---|---|---|
| Motor, ORM y versiones | PostgreSQL + Prisma si equipo confirma | Developers, D1 | Cadena de migraciones, tipos y scripts |
| Zona geográfica | Selección manual inicial | PO + Jhon | Si exige geocercas, diseñar geometría/validación aparte |
| Pasado y hora aproximada | Hoy/futuro; sin ventana estricta | PO + Cristian, D1 | Validación temporal, no CHECK dinámico |
| Contacto obligatorio | Solo si negocio lo requiere | PO | Columnas y criterios de formulario |
| Capacidad M y unidad | Cantidad de pedidos por salida, M sin fijar | PO + Jhon | Si cambia a peso/volumen, añadir demanda y unidades; no reutilizar int sin rediseño |
| Reserva de repartidores | Una reserva/salida activa a la vez | PO + Jhon | Si necesita ventanas futuras, modelo de intervalos/exclusión |
| Tardíos en ruta en curso | Inicialmente rutas compatibles antes de recogida/salida; en curso requiere viabilidad confirmada | PO | No prometer inserción que el repartidor no pueda recoger |
| Cancelación, fallo y reintento | No inferir transiciones ni liberar pedidos recogidos | PO | Estados, eventos y cupos |
| Identidad y dispositivos | Acceso por usuario antes de operación expuesta; Android/iOS por acordar | PO + Developers | Tabla opcional, permisos y pruebas móviles |
| “En tiempo real”, pico y retención | Umbrales/periodos por acordar | PO + equipo | Pruebas de sincronización, carga y limpieza |

Estas decisiones no impiden construir zonas y pedidos con el alcance semanal ya propuesto, salvo las reglas mínimas de campos/fechas que D1 debe confirmar. Si se amplían, actualizar contrato y estimaciones antes de implementarlas.

