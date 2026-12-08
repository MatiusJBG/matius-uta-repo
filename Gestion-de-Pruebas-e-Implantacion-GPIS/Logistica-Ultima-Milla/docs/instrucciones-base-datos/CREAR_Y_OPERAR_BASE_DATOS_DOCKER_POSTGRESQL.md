# Construir y operar la base de datos desde cero

**PostgreSQL en Docker · Logística de última milla**  
**Responsable:** Matías Morales. **Versión:** 5.0 · 15/10/2026.

## Qué contiene este único manual

Todo lo necesario para crear la base completa desde una carpeta vacía: archivos Docker, configuración, generación de credenciales, cuatro migraciones SQL, roles/permisos, funciones, datos de demostración, validaciones, diccionario físico, respaldo y restauración. El Anexo C incluye el contenido completo de cada archivo; no se necesitan archivos adjuntos, otro manual, un repositorio existente ni enlaces de consulta.

Los nombres relativos que aparecen en los comandos identifican archivos y carpetas que crearás con este manual. No son rutas de otra computadora ni dependen de la ubicación de este documento. `/workspace/database` es únicamente el destino interno del montaje Docker definido aquí.

La base se podrá incorporar después al repositorio backend. El frontend se mantiene separado y solo consume HTTP: no recibe Prisma, migraciones ni credenciales PostgreSQL. No se necesita Node, React ni Prisma para construir y operar PostgreSQL con este procedimiento. La conexión Prisma de la sección 4.5 es posterior y opcional para el arranque de la base.

Este documento contiene instrucciones para ejecutar manualmente. Su edición o lectura no inicia servicios. Las operaciones se realizan solo ante una solicitud explícita para el entorno correspondiente. No se acredita aquí una base levantada ni pruebas aprobadas.

## Preparación desde una carpeta vacía

1. Instalar Docker con motor Linux y Compose v2. En Windows, disponer de PowerShell y habilitar los requisitos de Docker Desktop indicados por su instalador.
2. Crear una carpeta vacía en cualquier ubicación y abrir PowerShell dentro de ella. Esa será la carpeta de trabajo de todos los comandos; no hay que clonar un repositorio.
3. Crear dentro de ella los archivos y subcarpetas indicados por cada encabezado del Anexo C y copiar su contenido completo. Si ya existe una instalación con datos, no sobrescribir migraciones ni reinicializarla; seguir las secciones de operación y cambios.
4. Guardar los archivos en UTF-8 sin BOM. Shell, SQL y YAML usan finales LF; `.gitattributes`, incluido aquí, registra esas convenciones si después se usa Git. Los scripts se llaman mediante `sh` y no requieren permisos ejecutables del host Windows.
5. Seguir la sección 3 para comprobar Docker y después la sección 4 para generar `.env`, validar Compose y levantar el esquema completo. La semilla se aplica por separado según la sección 9.

Las contraseñas se generan localmente; no copiar secretos de otra persona. La plantilla `.env.example`, el generador y `.gitignore` están incluidos en este documento. No publicar `.env`, respaldos ni reportes con datos sensibles.

## Contenido

1. Alcance y decisiones operativas.
2. Arquitectura, componentes y archivos.
3. Requisitos previos.
4. Instalación y primer arranque.
5. Modelo completo y diccionario.
6. Usuarios técnicos, conexiones y permisos.
7. Contrato para web, API y móvil.
8. Migraciones y cambios de estructura.
9. Datos de demostración y semillas.
10. Operaciones de negocio y SQL de ejemplo.
11. Transacciones, integridad y concurrencia.
12. Historial y sincronización de aplicaciones.
13. Operación cotidiana y observación.
14. Respaldo y restauración.
15. Reinicio y eliminación controlada.
16. Trabajo de cada integrante.
17. Pruebas, evidencia y aceptación.
18. Diagnóstico de problemas.
19. Límites, decisiones pendientes y puesta en producción.

## 1. Alcance y decisiones operativas

La base central conserva zonas, pedidos, repartidores, rutas, paradas, identidad de aplicación, historial de pedidos, historial de rutas, solicitudes idempotentes y eventos pendientes de publicación. Una tabla adicional interna registra las migraciones.

Se incluyen los siguientes comportamientos de persistencia:

- Registro de pedidos con dirección, zona y fecha/hora aproximada de entrega.
- Separación entre fecha de registro, día programado y salida/entrega reales.
- Armado por zona y fecha, varias rutas por grupo y capacidad limitada por salida.
- Reserva de un repartidor elegible y prevención de reservas simultáneas.
- Inserción de pedidos tardíos antes de iniciar la ruta, o espera explícita si no hay alternativa.
- Orden de paradas, movimiento de pedidos y conservación de historial.
- Estados de entrega, versiones y rechazo de transiciones inválidas.
- Registro atómico de cambios y eventos para la sincronización web/móvil.
- Entornos reproducibles, aislamiento de pruebas y recuperación mediante respaldos.

**Decisiones iniciales de implementación:** zona elegida manualmente; capacidad medida en número de pedidos por salida; pedidos de hoy o futuros; hora aproximada sin ventana estricta; una ruta reservada/en curso por repartidor; cancelación solo antes de recogida; pedidos tardíos solo en rutas que todavía no han salido. Son políticas iniciales explícitas: si negocio cambia alguna, actualizar funciones, migración y pruebas antes de habilitarla.

La capacidad se entrega como parámetro y se limita al máximo del repartidor al asignar. El valor 4 de la semilla es solo un dato ficticio de demostración, no una regla global del negocio.

Las tablas de identidad y contacto ya existen. Los datos de contacto son opcionales. `auth_subject` permite asociar una identidad externa o del futuro servicio de autenticación; la base no entrega contraseñas de personas ni un servidor de inicio de sesión. Web y móvil siguen necesitando una API que autentique y autorice cada acción.

No hay módulos comerciales de pagos, productos o inventario en este enunciado. Tampoco se afirma que seleccionar una zona valide geográficamente una dirección ni que ordenar por hora optimice distancias.

## 2. Componentes de infraestructura de datos y archivos

```mermaid
flowchart LR
    W[Web del negocio] --> API[API central]
    M[Aplicación móvil] --> API
    API -->|logistica_app| DB[(PostgreSQL en Docker)]
    WK[Worker de publicación] -->|logistica_worker| DB
    WK --> RT[Canal de eventos web/móvil]
    AD[Operación y migraciones] -->|logistica_admin| DB
    DB --> V[Volumen persistente]
```

El paquete contiene la infraestructura de base de datos. La API, los clientes y el worker de red se desarrollan aparte; las tablas y funciones necesarias para integrarlos quedan creadas desde el arranque.

```text
compose.yaml                              PostgreSQL de desarrollo, volumen y puerto local
compose.test.yaml                         PostgreSQL efímero y runner de pruebas
.env.example                              Plantilla, sin credenciales reales
.env                                      Configuración local generada, fuera de Git
.gitattributes                            Finales LF para shell/SQL/YAML
database/
  init/00-bootstrap.sh                    Roles técnicos y ejecución inicial de migraciones
  migrations/001_schema.sql               Tablas, restricciones, índices y vistas
  migrations/002_integrity.sql            Triggers de integridad, auditoría y consistencia
  migrations/003_commands.sql             Funciones transaccionales de escritura
  migrations/004_permissions.sql          Permisos y límites de sesiones
  scripts/New-DatabaseEnvironment.ps1     Generación local de contraseñas
  scripts/migrate.sh                      Historial y comprobación de checksum
  seeds/demo.sql                          Datos sintéticos repetibles
  tests/integration.sql                   Escenarios SQL de integración
  tests/run.sh                            Runner y carrera con dos conexiones
```

Configuración inicial: imagen `postgres:18.6-alpine`, base `logistica`, esquema `logistica`, puerto interno 5432, puerto del host 5432 por defecto y conexión publicada únicamente en `127.0.0.1`. El volumen se monta en `/var/lib/postgresql`, de acuerdo con la estructura de la imagen PostgreSQL 18.

La etiqueta de versión evita usar `latest`; puede recibir una reconstrucción del mismo parche. Para una entrega que exija reproducibilidad exacta, registrar el digest de la imagen realmente descargada y fijarlo en `POSTGRES_IMAGE` tras validarlo.

## 3. Requisitos previos

Cada integrante necesita Docker Desktop con motor Linux funcionando y Docker Compose v2. Los ejemplos usan PowerShell desde Windows. PostgreSQL y `psql` se ejecutan dentro de contenedores; no es necesario instalar un servidor PostgreSQL en Windows.

Desde la carpeta de trabajo:

```powershell
# Abrir PowerShell en la carpeta de trabajo creada para esta base.
# Todos los comandos siguientes se ejecutan desde esa raiz.
Get-Location
docker version
docker compose version
docker info
```

Cada integrante que ejecute esta base usa su propia carpeta de trabajo y su propio archivo .env; no se comparte el volumen ni las credenciales de otra computadora. `docker version` debe mostrar cliente **y servidor**; `docker info` debe responder. Si aparece un error de conexión al pipe `dockerDesktopLinuxEngine`, abrir Docker Desktop, seleccionar contenedores Linux y esperar a que el motor esté listo. Resolver WSL 2/virtualización si Docker Desktop lo solicita antes de continuar.

Comprobar que el puerto local elegido no esté ocupado. Cada integrante puede usar el mismo puerto en su propia computadora; dos copias en una misma computadora necesitan proyectos y puertos distintos.

## 4. Instalación y primer arranque

### 4.1 Crear configuración local

```powershell
& .\database\scripts\New-DatabaseEnvironment.ps1
```

El script crea `.env` con cuatro contraseñas aleatorias independientes. No imprime los secretos y no sobrescribe un `.env` existente. No reemplazarlo por `.env.example` para trabajar: esa plantilla contiene marcadores, no credenciales de uso.

Variables que se pueden ajustar localmente:

| Variable | Uso |
|---|---|
| COMPOSE_PROJECT_NAME | Prefijo de recursos Docker; inicial `logistica` |
| POSTGRES_IMAGE | Imagen validada; inicial `postgres:18.6-alpine` |
| POSTGRES_PORT | Puerto del host; inicial 5432 |
| POSTGRES_PASSWORD | Contraseña del administrador técnico |
| APP_PASSWORD | Contraseña de la API |
| WORKER_PASSWORD | Contraseña del publicador outbox |
| READONLY_PASSWORD | Contraseña de consulta técnica |

Conservar `.env` fuera de Git y compartir solo `.env.example`. Si el script no puede ejecutarse por una política institucional de PowerShell, resolver el permiso de ejecución de ese archivo local con el responsable del equipo; no desactivar políticas globales.

### 4.2 Validar y levantar

```powershell
docker compose config --quiet
docker compose pull postgres
docker compose up -d --wait postgres
docker compose ps
docker compose logs --tail 100 postgres
```

`--wait` espera el healthcheck; no usar solo “contenedor creado” como evidencia de disponibilidad. El healthcheck comprueba que PostgreSQL responde, no sustituye la revisión de migraciones.

En un volumen vacío, el entrypoint oficial crea la base/administrador y ejecuta `00-bootstrap.sh`. Este crea los otros roles y aplica las cuatro migraciones en orden. La creación de cada migración es transaccional y su checksum queda registrado.

No se carga la semilla automáticamente: arrancar estructura completa y cargar datos de demostración son operaciones distintas para evitar datos ficticios en un entorno que no los necesita.

### 4.3 Confirmar estructura y migraciones

```powershell
docker compose exec -T postgres psql -X -U logistica_admin -d logistica -c 'SELECT version, applied_at FROM logistica.schema_migrations ORDER BY version;'
docker compose exec -T postgres psql -X -U logistica_admin -d logistica -c '\dt logistica.*'
docker compose exec -T postgres psql -X -U logistica_admin -d logistica -c '\dv logistica.*'
```

Se esperan cuatro migraciones aplicadas, diez tablas funcionales/técnicas, `schema_migrations` y dos vistas. Ante error de inicialización, revisar logs antes de intentar usar la aplicación; la sección 18 explica la recuperación.

### 4.4 Parar y volver a iniciar conservando datos

```powershell
docker compose stop postgres
docker compose start postgres
docker compose ps
```

El volumen conserva datos al detener, reiniciar, recrear el contenedor o ejecutar `docker compose down` sin `--volumes`. Conservar un volumen no equivale a tener un respaldo.

### 4.5 Entregar esta base al backend Express/Prisma

Esta sección solo se realiza después, si ya existe una aplicación Node/Express que deba consumir la base. La creación del motor y el esquema de las secciones anteriores no depende de Prisma. Matías mantiene una sola ubicación `prisma/schema.prisma` en la raíz del repositorio backend, su configuración según la versión fijada y la fábrica/lifecycle de PrismaClient. Cristian mantiene la integración de cambios SQL; Jhon no genera otra migración o schema para el módulo Zona.

Secuencia posterior de conexión: usar el esquema creado aquí → configurar Prisma en la aplicación backend → introspectar y generar cliente → conectar mediante el rol de aplicación y verificar integración real. La introspección y generación (`prisma db pull` y `prisma generate`) se ejecutan con configuración de mantenimiento local; la API en ejecución siempre usa `logistica_app`, no credenciales de administrador.

La aplicación backend puede definir scripts locales de introspección/generación usando su versión instalada de Prisma. No son requisitos para ejecutar este manual ni comandos disponibles en una carpeta vacía. No usar una segunda cadena de migraciones que sustituya el SQL aquí incluido.

El schema Prisma refleja SQL; no representa por sí solo triggers, funciones o todos los controles de negocio. No ejecutar Prisma Migrate/db push como una segunda cadena que sustituya el SQL. El frontend/móvil consumen API, no Prisma ni PostgreSQL. No copiar modelos generados a Domain o paquetes de contrato HTTP.

## 5. Modelo completo y diccionario

```mermaid
erDiagram
    ZONES ||--o{ ORDERS : clasifica
    ZONES ||--o{ ROUTES : agrupa
    APP_USERS o|--o| COURIERS : identifica
    COURIERS o|--o{ ROUTES : realiza
    ROUTES ||--o{ ROUTE_STOPS : contiene
    ORDERS ||--o{ ROUTE_STOPS : conserva_asignaciones
    ORDERS ||--o{ ORDER_EVENTS : registra_historia
    ROUTES ||--o{ ORDER_EVENTS : contextualiza
    ROUTES ||--o{ ROUTE_EVENTS : registra_historia
    ORDERS o|--o{ OUTBOX_EVENTS : publica
    ROUTES o|--o{ OUTBOX_EVENTS : publica
```

`order_events.route_id` es opcional; un evento puede no referirse a una ruta. Un outbox pertenece a pedido **o** ruta mediante un CHECK exclusivo. `operation_requests` representa comandos reintentables y no necesita una FK única a una ruta, pues un comando puede generar varias.

| Tabla | Responsabilidad |
|---|---|
| app_users | Identidad asociada y perfil `personal` o `repartidor` |
| zones | Clasificación manual de zonas y activación |
| orders | Entrega solicitada, estado actual, versión y tiempos |
| couriers | Repartidor, disponibilidad, cuenta opcional y capacidad |
| routes | Salida programada, capacidad efectiva, repartidor y estado |
| route_stops | Pertenencia y posición de pedidos; conserva filas liberadas |
| order_events | Historial permanente y versionado del pedido |
| route_events | Historial permanente y versionado de la ruta |
| operation_requests | Respuesta de un comando idempotente por ámbito/clave |
| outbox_events | Publicación pendiente, reintentos y leases de worker |
| schema_migrations | Metadatos internos: versión, checksum y aplicación |

**Diccionario físico completo:** se incluye al final del manual en el anexo A, con tipos, nulos, defaults y claves extraídos del esquema de las migraciones. Los nombres físicos usan snake_case.

### 5.1 Reglas que relacionan entidades

- Todo pedido tiene una zona existente. La baja física de zonas referenciadas se impide por FK; se usan estados de activación para operación futura.
- Cada pedido puede tener muchas filas históricas en paradas, pero solo una con `released_at IS NULL`.
- Una ruta puede tener varias paradas y, cuando se asigna, un repartidor. Hay varias rutas legítimas para el mismo día/zona; no se aplica unicidad a esa combinación.
- El índice parcial de repartidor impide más de una ruta `asignada`/`en_curso`. Las rutas futuras pueden permanecer planificadas sin reservarlo. Reservar varias ventanas futuras requiere otro modelo de intervalos.
- Las paradas vigentes deben coincidir con fecha/zona de ruta. Su cantidad no supera `capacity_limit`, incluyendo pedidos entregados mientras siga abierta la salida.
- Al entregar un pedido no se libera su cupo. Al completar ruta se liberan sus pertenencias vigentes; las filas históricas permanecen.
- Las posiciones vigentes de una ruta son positivas y únicas; se permiten espacios entre valores. Reordenar usa posiciones temporales sin colisión dentro de una transacción.
- El pedido entregado y las rutas cerradas son inmutables en las operaciones actuales. No se habilitan “deshacer entrega”, cancelación en curso ni fallos de entrega sin una política adicional.

### 5.2 Estados habilitados

Pedidos: `pendiente → asignado_a_ruta → recogido → en_camino → entregado`. Cancelar una ruta antes de recogida permite `asignado_a_ruta → pendiente`. Asignado a ruta no significa necesariamente asignado a un repartidor: puede pertenecer a una ruta todavía planificada.

Rutas: `planificada → asignada → en_curso → completada`. `planificada` o `asignada` pueden pasar a `cancelada` si ningún pedido fue recogido. La primera transición de un pedido recogido a en camino inicia la ruta.

## 6. Usuarios técnicos, conexiones y permisos

| Rol PostgreSQL | Credencial | Permisos y uso |
|---|---|---|
| logistica_admin | POSTGRES_PASSWORD | Administrador del entorno, migraciones, respaldo, restauración y provisión de identidades. Es superusuario creado por la imagen; no usarlo en la API. |
| logistica_app | APP_PASSWORD | SELECT de tablas/vistas operativas y EXECUTE de comandos de negocio. Sin INSERT/UPDATE/DELETE directos ni DDL. |
| logistica_worker | WORKER_PASSWORD | EXECUTE de claim/ack/retry outbox; sin escritura libre de dominio. |
| logistica_readonly | READONLY_PASSWORD | Consulta técnica de tablas/vistas operativas; sin funciones de escritura. |

Todas las tablas se crean dentro del esquema `logistica`. El rol de aplicación tiene `search_path` configurado. Para consultas y funciones del código usar nombres calificados explícitos.

Desde una API ejecutada en el host:

```text
postgresql://logistica_app:<APP_PASSWORD>@127.0.0.1:5432/logistica
```

Desde una API añadida al mismo proyecto/red de Compose:

```text
postgresql://logistica_app:<APP_PASSWORD>@postgres:5432/logistica
```

Dentro de un contenedor, `localhost` designa ese contenedor. El puerto publicado del host no cambia el puerto interno de PostgreSQL. Si se elige 5433 para el host, solo la URL del host cambia a 5433.

Los placeholders anteriores se sustituyen con secretos locales, nunca se copian literalmente ni se incorporan al frontend. Las contraseñas generadas son hexadecimales y no requieren escapes especiales en URL; si se eligen otras, codificar caracteres reservados correctamente.

Para abrir una consola administrativa dentro del contenedor:

```powershell
docker compose exec postgres psql -X -U logistica_admin -d logistica
```

Dentro de `psql`: `\conninfo`, `\dt logistica.*`, `\df logistica.*` y `\q` para salir. La conexión por socket dentro del contenedor usa la política local de la imagen; no acredita por sí sola autenticación por contraseña TCP. Verificar la conexión TCP con las credenciales de cada rol desde el cliente/API.

**Límite de confianza:** `logistica_app` es una cuenta del backend. La API valida el token real y los permisos antes de llamar una función; el UUID `p_actor` no es una prueba de identidad. No entregar esta cuenta a un usuario final ni conectar móvil/navegador directamente. El motor no tiene RLS por persona configurado.

### 6.1 Rotar una contraseña técnica sin recrear datos

Coordinar una ventana breve para actualizar también la configuración de los servicios que usan ese rol. Abrir la consola administrativa indicada arriba y usar el comando interactivo de psql, que pide la contraseña sin escribirla dentro de una sentencia SQL del manual:

```text
\password logistica_app
```

Actualizar APP_PASSWORD en el .env local y el secreto de conexión de la API, reiniciar su pool/conexiones y probar autenticación TCP con la nueva credencial. Para worker/readonly/admin, elegir el rol correspondiente y actualizar su variable. No borrar el volumen ni volver a ejecutar el generador, que justamente protege un .env existente. La recreación del contenedor no modifica por sí misma contraseñas persistidas.

## 7. Representación de datos entre SQL y HTTP

Esta sección fija únicamente el mapeo de tipos y reglas persistentes que la API debe respetar. No sustituye el OpenAPI ni decide rutas, códigos HTTP o formato general de errores; esos contratos pertenecen a la arquitectura/API.

| Dato | DB | Contrato JSON recomendado |
|---|---|---|
| ID | uuid | String UUID, no número |
| Dirección | delivery_address | deliveryAddress |
| Zona | zone_id | zoneId |
| Fecha deseada | date | deliveryDate: YYYY-MM-DD |
| Hora aproximada | time(0), sin zona | deliveryTime: HH:mm |
| Creación/cambio | timestamptz | createdAt/updatedAt: ISO-8601 UTC |
| Versión | bigint | version: número solo si está en rango seguro de JS; fuera de él, string decimal explícito |

La fecha deseada representa un día del negocio en `America/Guayaquil`, no un instante UTC. No aplicar `toISOString()` a una fecha local para después recortarla. `timestamptz` guarda instantes; no conserva el nombre de la zona horaria que se usó al introducirlos.

El backend transforma date/time del driver/ORM y prueba la ida/vuelta, también cerca de medianoche. Los campos ID, creación, estado inicial y versión no provienen de un objeto de cliente asignado masivamente a la entidad.

Crear un pedido desde API requiere dirección, zona y fecha/hora. Destinatario, teléfono y notas ya tienen columnas opcionales. La hora válida va de 00:00 a 23:59 sin segundos. La función de alta rechaza fechas anteriores al día de negocio del servidor.

**Prisma, ORM confirmado:** introspectar el esquema existente mediante `prisma db pull`; las migraciones SQL del paquete son la única cadena de creación. No ejecutar `prisma db push` ni otra cadena de migraciones que sobrescriba índices parciales, triggers o permisos. Consultas de lectura pueden usar ORM; las escrituras operativas deben invocar funciones SQL parametrizadas, por ejemplo mediante `$queryRaw`. Los métodos CRUD directos de Prisma fallarán con el rol de aplicación por diseño.

### 7.1 Responsabilidades del límite API/base de datos

- Solo la API backend usa `logistica_app` para conectarse a PostgreSQL. Navegador y móvil hablan HTTP con la API; no reciben credenciales ni una URL de base de datos.
- El rol API tiene `SELECT` y `EXECUTE` en las operaciones autorizadas, pero no DML general ni DDL. Las escrituras usan funciones SQL parametrizadas; no se amplían permisos para habilitar CRUD directo del ORM.
- La cadena SQL de `database/migrations/` es la autoridad física. Prisma la introspecta y genera un cliente en la ubicación única del backend; no se usa `db push`/Prisma Migrate como segunda cadena.
- El cambio entre filas de base y tipos HTTP (UUID, fecha, hora, instantes) se adapta en el límite backend. La API debe mantener sus contratos y composición fuera de los adaptadores de persistencia; este manual fija el comportamiento persistente y de conexión.
- La API autentica y autoriza a las personas antes de invocar operaciones SQL: el UUID actor enviado a una función no acredita identidad. PostgreSQL no configura RLS por persona.

## 8. Migraciones y cambios de estructura

Reaplicar la cadena sobre un entorno existente:

```powershell
docker compose exec -T postgres sh /workspace/database/scripts/migrate.sh
```

El runner crea el registro interno si falta, toma un advisory lock para cada migración y comprueba su checksum. Una migración ya aplicada no se ejecuta de nuevo. Si cambia su contenido, la ejecución se detiene; no se corrige alterando manualmente la fila del checksum.

Para evolucionar: crear `005_nombre_del_cambio.sql`, revisar con otro Developer, probar desde vacío y desde la versión previa, respaldar los datos que se conservarán y aplicar. Cada archivo se ejecuta dentro de una transacción del runner; no incluir su propio BEGIN/COMMIT ni operaciones incompatibles con transacción como CREATE INDEX CONCURRENTLY en esa cadena sin preparar un procedimiento específico.

Una migración aplicada es inmutable; las correcciones se hacen en un archivo posterior. No editar migraciones aplicadas en computadoras de compañeros. Usar expansión compatible, backfill y endurecimiento posterior para columnas que afecten datos existentes.

**Permisos de funciones nuevas:** los defaults revocan EXECUTE público. Una función nueva que la API deba usar necesita GRANT explícito a su rol. Revisar `SECURITY DEFINER`, `search_path` fijo y ausencia de SQL dinámico con entradas no confiables. La cuenta de aplicación no ejecuta migraciones.

En un volumen existente, modificar un archivo bajo `database/init` o cambiar las variables POSTGRES_* no reinicializa PostgreSQL. El entrypoint solo aplica inicialización sobre directorio de datos vacío. Las actualizaciones normales se realizan con el runner y comandos administrativos controlados.

## 9. Datos de demostración y semillas

```powershell
docker compose exec -T postgres psql -X -v ON_ERROR_STOP=1 -U logistica_admin -d logistica -f /workspace/database/seeds/demo.sql
```

La semilla contiene tres zonas (Centro/Norte/Sur), doce pedidos, dos repartidores disponibles con capacidad ficticia de cuatro y tres identidades ficticias. No contiene contraseñas de personas. Los pedidos se distribuyen dos por combinación de tres zonas y dos fechas de entrega: 20 y 26/10/2026. Su creación es una fecha de fixture explícita: 19/10/2026 14:00 UTC.

Se insertan IDs fijos con `ON CONFLICT(id) DO NOTHING`: repetir no duplica esas filas y tampoco restaura datos que ya se hayan modificado. Para tests independientes se usa la base efímera, no un supuesto “reset” de demo por volver a ejecutar esta semilla.

Sobre fixture intacta: sin filtros hay 12 pedidos; por fecha hay 6; por zona hay 4; por fecha y zona hay 2. Filtrar por entrega, no por created_at. El script no genera rutas automáticamente para permitir demostrar ese paso.

Las fechas fijas de la fixture siguen siendo datos históricos válidos cuando el calendario avance. Para probar altas nuevas usar días relativos al reloj real o preparar fixtures explícitas en la base de test. La función pública de alta no acepta una fecha pasada para crear un pedido nuevo.

## 10. Operaciones de negocio y SQL de ejemplo

Los bloques SQL siguientes se ejecutan dentro de `psql` o mediante consultas parametrizadas del backend. Los UUID entre `<...>` son referencias a sustituir; las consultas sin placeholders pueden ejecutarse directamente. El rol operativo es `logistica_app`; se usa admin solo para provisión/configuración/mantenimiento.

### 10.1 Crear zona y pedido

```sql
SELECT logistica.create_zone('Zona de demostración');

SELECT logistica.create_order(
  '10000000-0000-4000-8000-000000000001'::uuid,
  'Calle Ficticia 25',
  (clock_timestamp() AT TIME ZONE 'America/Guayaquil')::date + 1,
  time '10:30'
);
```

La zona de ejemplo requiere haber cargado la semilla. La función retorna el UUID del nuevo pedido. El servidor establece estado pendiente, versión, creación y auditoría. Para enviar contacto usar los argumentos opcionales destinatario/teléfono/notas en ese orden.

### 10.2 Consultar por fecha y zona

```sql
SELECT id, zone_id, delivery_address, delivery_date, delivery_time,
       status, version, created_at
FROM logistica.orders
WHERE delivery_date = date '2026-10-20'
  AND zone_id = '10000000-0000-4000-8000-000000000001'::uuid
ORDER BY id;

SELECT * FROM logistica.route_summary ORDER BY service_date, id;
```

El backend compone filtros opcionales con parámetros. Una consulta válida sin coincidencias devuelve colección vacía; no interpolar SQL con valores de formularios.

### 10.3 Generar rutas por día y capacidad

```sql
SELECT logistica.generate_routes(
  date '2026-10-20',
  4,
  '50000000-0000-4000-8000-000000000001'::uuid
);
```

El último argumento es la clave idempotente del comando. Repetir esa misma clave para ese ámbito con el mismo cuerpo devuelve la respuesta guardada; cambiar capacidad con esa misma clave produce conflicto. Otra clave considera únicamente pedidos todavía pendientes.

El algoritmo inicial agrupa por día/zona y ordena por hora/ID, dividiendo en lotes. `algorithm_version` identifica `zona_hora_v1`. No es una optimización por distancia ni implementa ventanas de tiempo estrictas. El resultado contiene `routeIds`; las rutas quedan planificadas, sin asignación automática de todos los repartidores.

### 10.4 Crear repartidor, habilitar disponibilidad y asignar

```sql
SELECT logistica.create_courier('Repartidor nuevo', 4);
SELECT logistica.set_courier_availability('<courier_id>'::uuid, true);
SELECT logistica.assign_route('<route_id>'::uuid, '<courier_id>'::uuid);
```

Una ficha sin cuenta puede usarse para planificación, pero el flujo móvil necesita una identidad activa con rol repartidor y su vínculo `couriers.user_id`.

La provisión inicial de personas la realiza el administrador o el servicio de identidad que se desarrolle; no se expone una inserción libre de perfiles desde el cliente. Ejemplo administrativo:

```sql
BEGIN;
INSERT INTO logistica.app_users(auth_subject, role)
VALUES ('identidad-validada-del-servicio-auth', 'repartidor') RETURNING id;
-- Asociar el UUID retornado en una ficha nueva mediante create_courier(..., user_id).
COMMIT;
```

Asignar exige disponibilidad, capacidad suficiente, ruta no vacía y ausencia de otra salida reservada/en curso. La capacidad efectiva queda limitada por el repartidor y no aumenta automáticamente al reasignar. Deshabilitar o reducir capacidad con ruta activa se rechaza bajo la política inicial.

### 10.5 Ruta manual, inserción tardía y espera

```sql
SELECT logistica.create_route('<zone_id>'::uuid, date '2026-10-20', 4);
SELECT logistica.add_order_to_route('<route_id>'::uuid, '<order_id>'::uuid);

SELECT logistica.place_late_order(
  '<order_id>'::uuid, 4, '<idempotency_key>'::uuid
);
```

`place_late_order` busca una ruta compatible todavía planificada/asignada y con cupo. Si no hay, busca un repartidor disponible para una ruta nueva. Si tampoco existe, devuelve pedido pendiente con razón `NO_AVAILABLE_COURIER`; la API debe mostrar esa condición y permitir otra planificación posterior. Un reintento del mismo comando devuelve su respuesta guardada; para una decisión nueva tras cambiar disponibilidad se usa una nueva clave.

Una ruta ya en curso no admite inserción bajo la política actual: falta definir cómo recoger físicamente el pedido nuevo y conservar viabilidad horaria.

### 10.6 Mover y reordenar

```sql
SELECT logistica.move_order('<order_id>'::uuid, '<destination_route_id>'::uuid);
SELECT logistica.reorder_route(
  '<route_id>'::uuid,
  ARRAY['<first_order_id>'::uuid, '<second_order_id>'::uuid]
);
```

Mover verifica fecha/zona, cupo y estado; si falla, el pedido conserva la asignación original. Solo antes de salida/recogida. Si se vacía una ruta asignada, se cierra como cancelada para liberar la reserva. Reordenar recibe exactamente los IDs de pedidos vigentes, sin faltantes ni duplicados; no los IDs de las filas route_stops.

### 10.7 Avanzar estados y reintentar desde móvil

```sql
SELECT logistica.change_status_once(
  '<order_id>'::uuid,
  'recogido',
  2,
  '<authenticated_app_user_id>'::uuid,
  '<idempotency_key>'::uuid
);
```

El valor 2 es solo ejemplo de versión esperada: obtener la versión vigente de la consulta y enviarla con el comando. El usuario debe estar activo y, si es repartidor, ser dueño de la ruta. El backend deriva ese UUID de la autenticación real, no de una elección del cliente.

Para continuar, usar la versión devuelta y nuevas claves con `en_camino` y después `entregado`. Un reintento conserva la clave y el mismo cuerpo original. Una versión obsoleta se rechaza; no aplicar sobrescritura silenciosa.

`change_order_status` ofrece el comando con control de versión sin envoltorio idempotente; para reintentos móviles se prefiere `change_status_once`.

### 10.8 Completar o cancelar ruta

```sql
SELECT logistica.complete_route('<route_id>'::uuid);
SELECT logistica.cancel_route('<route_id>'::uuid);
```

Son alternativas según estado. Completar requiere ruta en curso y todos sus pedidos entregados. Libera pertenencias y reserva del repartidor, conservando historial. Cancelar solo antes de recogida libera paradas y devuelve pedidos a pendiente. No ejecutar ambos indiscriminadamente sobre la misma ruta.

## 11. Transacciones, integridad y concurrencia

Las escrituras operativas requieren aislamiento **READ COMMITTED**. Los triggers rechazan otro aislamiento para evitar aplicar un protocolo de conteo/bloqueo bajo snapshots incompatibles. El backend debe mantener transacciones cortas y no llamar mapas, servicios de red ni esperar interacción humana dentro de ellas.

Cada invocación de función es atómica aun en autocommit. Para componer varios comandos relacionados puede usarse BEGIN/COMMIT bajo ese aislamiento; no declarar éxito al usuario hasta que COMMIT haya confirmado también las restricciones diferidas.

Las restricciones combinan PK/FK/NOT NULL/CHECK, índices únicos parciales, locks y triggers de consistencia diferidos. Los índices impiden pedido vigente duplicado, posición vigente duplicada y repartidor reservado dos veces. Los triggers validan el estado final de ruta/pedidos al confirmar; permiten cambios intermedios coherentes dentro de una operación atómica.

Dos inserciones al último cupo se serializan bloqueando la fila de ruta y vuelven a comprobar capacidad. No es suficiente consultar un conteo desde la web y luego insertar. Un CHECK de fila no expresa por sí solo un límite que depende de otras filas.

Al mover/reordenar, las funciones bloquean rutas antes de pedidos y ordenan recursos cuando corresponde. Generar rutas serializa planificación por día con advisory lock y usa filas bloqueadas. Aun así, operaciones compuestas/admin pueden producir deadlocks: capturar SQLSTATE 40P01/40001, revertir y reintentar de forma acotada **la transacción completa** cuando sea seguro, conservando la clave idempotente. No reintentar a ciegas conflictos de regla o entradas inválidas.

La API no tiene DML directo sobre dominio: utiliza los comandos otorgados. Un administrador puede eludir controles con privilegios de superusuario o modificar triggers; sus credenciales no forman parte del funcionamiento normal del programa.

Límites iniciales del rol app: `statement_timeout=15s`, `lock_timeout=5s`, `idle_in_transaction_session_timeout=30s`. Son valores técnicos iniciales, no SLA. Revisarlos con medición del flujo real antes de campañas de rendimiento.

## 12. Historial y sincronización de aplicaciones

Cada alta/cambio de pedido genera una fila de `order_events` y un sobre outbox dentro de la misma transacción. Lo mismo ocurre para rutas mediante `route_events`. El historial permanente no se usa como una cola descartable. Las operaciones actuales bloquean actualizar/eliminar sus eventos.

La tabla outbox conserva publicación, contador de intentos y lease. El futuro worker usa la cuenta `logistica_worker`:

```sql
SELECT * FROM logistica.claim_outbox('<unique_claim_token>'::uuid, 25);
SELECT logistica.acknowledge_outbox('<event_id>'::uuid, '<claim_token>'::uuid);
SELECT logistica.retry_outbox('<event_id>'::uuid, '<claim_token>'::uuid);
```

Claim admite lotes de 1 a 100 y lease inicial de 30 segundos. El worker reclama/ confirma la transacción, envía fuera de ella y después ejecuta ack; ante fallo llama retry. El token es nuevo por claim, no un identificador compartido para todos los workers. Reintentos usan backoff acotado.

Una caída después de enviar y antes de ack puede duplicar la publicación. Los consumidores deduplican por ID/versión y reconsultan snapshot de API ante saltos, eventos antiguos o reconexión. `published_at` no demuestra que el dispositivo haya recibido/mostrado el evento.

La base ya tiene este soporte, pero el paquete no ejecuta un websocket, broker ni worker de aplicación. Para acreditar “en tiempo real” deben desarrollarse esos consumidores y medirse el SLA acordado. No confundir disponibilidad de una tabla con sincronización implementada de toda la aplicación.

Las claves idempotentes tienen `expires_at` técnico a siete días al crearse; no hay limpieza automática. El comando sigue consultando filas conservadas aunque hayan llegado a esa fecha. Aprobar el horizonte de reintento/retención antes de borrar claves; eliminarlas permite que una clave antigua vuelva a ejecutar una acción.

## 13. Operación cotidiana y observación

Comandos desde PowerShell:

```powershell
docker compose ps
docker compose logs --tail 100 postgres
docker compose restart postgres
docker compose exec -T postgres pg_isready -U logistica_admin -d logistica
```

Consultas administrativas/de lectura según permisos:

```sql
SELECT status, count(*) FROM logistica.orders GROUP BY status;
SELECT * FROM logistica.route_summary ORDER BY service_date, id;

SELECT count(*) AS pending_events,
       min(created_at) AS oldest_pending,
       max(attempts) AS maximum_attempts
FROM logistica.outbox_events WHERE published_at IS NULL;

SELECT version, applied_at FROM logistica.schema_migrations ORDER BY version;

SELECT pid, state, wait_event_type, wait_event,
       clock_timestamp()-xact_start AS transaction_age
FROM pg_stat_activity
WHERE datname=current_database() AND pid<>pg_backend_pid();
```

Los roles operativos no consultan outbox ni migraciones directamente: usar admin para diagnóstico o un rol de observación específico si se amplía. `pg_stat_activity` tiene visibilidad limitada según privilegios. No mostrar SQL con datos personales en reportes compartidos.

Autovacuum permanece habilitado. Vigilar disco del volumen, conexiones, transacciones abiertas, locks y edad de eventos pendientes. Después de cargar volúmenes sintéticos representativos puede ejecutarse ANALYZE y revisar consultas de lectura con EXPLAIN (ANALYZE, BUFFERS) en el ambiente de pruebas. Un scan secuencial con doce filas no prueba una mala indexación.

Usar un pool acotado de conexiones en la API; el tamaño depende de los procesos concurrentes y recursos del host. No aumentar conexiones sin medición ni mantener una transacción por sesión de usuario. El paquete no instala PgBouncer ni replica la base.

## 14. Respaldo y restauración

### 14.1 Crear respaldo lógico sin corromper binarios en PowerShell

Desde la carpeta de trabajo:

```powershell
New-Item -ItemType Directory -Force -Path .\database\backups | Out-Null
$backupName = 'logistica_' + (Get-Date -Format 'yyyyMMdd_HHmmss') + '.dump'
$backupPath = Join-Path (Join-Path (Get-Location) 'database/backups') $backupName
if (Test-Path -LiteralPath $backupPath) { throw 'El archivo de respaldo ya existe.' }

docker compose exec -T postgres pg_dump -U logistica_admin -d logistica -Fc -f /tmp/logistica_backup.dump
if ($LASTEXITCODE -ne 0) { throw 'Falló pg_dump.' }
docker compose cp postgres:/tmp/logistica_backup.dump $backupPath
if ($LASTEXITCODE -ne 0) { throw 'Falló la copia del respaldo.' }
Get-Item -LiteralPath $backupPath | Select-Object Name, Length
```

El archivo temporal dentro del contenedor se reserva para una operación de respaldo a la vez. Para automatización concurrente, usar nombre temporal único por tarea. No usar redirección de texto `>` para una salida binaria de pg_dump en Windows PowerShell 5.1; la copia anterior conserva bytes.

El respaldo de una base no incluye contraseñas/roles globales del clúster. Conservar configuración de roles y secretos por canal seguro. Los respaldos pueden contener datos personales: no versionarlos ni compartirlos como evidencia pública. Guardar copias fuera del mismo disco/volumen de la base según la política acordada.

### 14.2 Comprobar contenido

```powershell
docker compose exec -T postgres pg_restore -l /tmp/logistica_backup.dump
```

Para comprobar un respaldo antiguo, copiar primero el archivo elegido al contenedor. Listar contenido detecta algunos fallos; la comprobación real es restaurar y verificar consultas/relaciones.

### 14.3 Restaurar en una base nueva de comprobación

```powershell
# $backupPath debe apuntar al archivo .dump que se desea verificar.
docker compose cp $backupPath postgres:/tmp/logistica_restore.dump
if ($LASTEXITCODE -ne 0) { throw 'Falló copia del respaldo.' }
docker compose exec -T postgres createdb -U logistica_admin -T template0 logistica_restore_check
if ($LASTEXITCODE -ne 0) { throw 'No se creó una base nueva; revisar si el nombre ya existe.' }
docker compose exec -T postgres pg_restore -U logistica_admin --exit-on-error --no-owner -d logistica_restore_check /tmp/logistica_restore.dump
if ($LASTEXITCODE -ne 0) { throw 'Falló restauración; no usar la copia como validada.' }
docker compose exec -T postgres psql -X -U logistica_admin -d logistica_restore_check -c '\dt logistica.*'
docker compose exec -T postgres psql -X -U logistica_admin -d logistica_restore_check -c 'SELECT count(*) FROM logistica.orders;'
```

Esto no reemplaza `logistica`. Verificar también migraciones, conteos por tabla, eventos por versión y consistencia de rutas. En otro clúster deben existir previamente los roles técnicos referenciados por GRANT; ejecutar la provisión de roles de ese entorno, no restaurar secretos de ejemplo.

Para recuperación real: detener escrituras de API/worker, respaldar el estado actual si es recuperable, restaurar una base nueva con el motor compatible, validar, actualizar conexión de servicios y recién entonces reabrir escrituras. Definir RPO/RTO con el equipo; este paquete no ofrece recuperación continua/PITR. No sobrescribir una base activa con `--clean` como primer intento de reparación.

## 15. Reinicio y eliminación controlada

| Necesidad | Acción |
|---|---|
| Reiniciar proceso conservando datos | docker compose restart postgres |
| Detener todo conservando volumen | docker compose down |
| Crear estructura nueva para tests | Proyecto independiente compose.test.yaml |
| Recrear el entorno local desde cero | Respaldar; verificar proyecto; down --volumes solo sobre ese proyecto |

La operación siguiente **elimina los datos del volumen de este proyecto**. No forma parte del arranque normal ni se ejecuta para aplicar migraciones nuevas:

```powershell
docker compose ls
docker compose ps
# Continuar únicamente después de identificar el proyecto correcto y respaldar.
docker compose down --volumes
docker compose up -d --wait postgres
```

No usar `docker system prune --volumes` para reiniciar el proyecto: afecta recursos ajenos. Cambiar COMPOSE_PROJECT_NAME crea/selecciona otro conjunto de recursos; no borra automáticamente el anterior.

La base efímera de pruebas usa tmpfs y no comparte el volumen de desarrollo ni publica puerto. Detenerla elimina sus datos temporales; los reportes que se quieran conservar deben guardarse antes o capturarse desde la ejecución del runner.

## 16. Responsabilidad sobre recursos de base de datos

| Integrante | Responsabilidad DB y límites | Subtareas Sprint 1 |
|---|---|---|
| Cristian Ango | Integrador de cambios SQL revisados; no crea un schema Prisma ni migraciones paralelas. | T11, T12, T13, T17, T23, T27 |
| Jhon Jumbo | Consume la DB real desde la suite API y los fixtures de Matías; no aplica otra cadena SQL. | T08, T21 |
| Alexis López | No recibe credenciales ni conexión DB; consume la API por HTTP. | T09, T14, T18 |
| Matías Morales | Responsable de PostgreSQL/Compose, Prisma del backend, migraciones iniciales, seed y ciclo de vida de DB de prueba. | T02, T22 |

El prefijo es S1-. Esta tabla asigna los recursos de base de datos y su integración. Los demás integrantes consumen los recursos que prepara el responsable; no repiten la creación del esquema. Revisores y colaboradores no generan una segunda cadena SQL, schema Prisma, seed ni conexión.

Cada persona tiene su base local; se comparten migraciones y semillas, no una base mutable de tests. Las aplicaciones acceden con las credenciales de su rol, nunca con las del administrador técnico.

## 17. Pruebas, evidencia y aceptación

Los scripts SQL de esta sección son apoyo de integración del motor y no añaden categorías de prueba de aplicación. No se realizan pruebas unitarias. Las campañas de volumen, carga y estrés requieren un entorno y datos representativos del producto completo.

### 17.1 Ejecutar suite aislada

Desde la carpeta de trabajo, con Docker funcionando:

```powershell
docker compose -f compose.test.yaml up --abort-on-container-exit --exit-code-from tests
$testExitCode = $LASTEXITCODE
docker compose -f compose.test.yaml logs --no-color tests
docker compose -f compose.test.yaml down
if ($testExitCode -ne 0) { throw 'La suite de base de datos falló; revisar logs.' }
```

La ejecución usa el proyecto independiente `logistica_db_tests`. Verificar que no haya otro compañero/ejecución usando ese nombre en la misma máquina. Para CI concurrente, añadir `-p nombre_unico` a **todos** los comandos del ciclo. No ejecutar down sobre un proyecto distinto del que se acaba de crear.

El runner solo admite PGDATABASE=logistica_test y espera el healthcheck del servicio. La base vive en tmpfs. Volver a ejecutar después de down crea un ambiente limpio; ejecutar up otra vez sobre el mismo contenedor no reinicia las filas de la carrera.

### 17.2 Qué verifica la suite preparada

La suite contiene rechazo de entradas inválidas y fechas pasadas, zona inexistente, hora/segundos inválidos, persistencia, capacidad exacta y excedida, incompatibilidad fecha/zona, rollback de movimiento fallido, reserva duplicada de repartidor, transiciones/versión de estados, idempotencia móvil y planificación, conservación de cupos al entregar, cierre/cancelación, historial atómico y permisos que impiden DML/DDL directo del rol app.

También incluye una carrera real con dos conexiones: la primera retiene la ruta hasta confirmar; la segunda intenta ocupar su último cupo y debe ser rechazada sin perder el pedido. No es un test con mocks ni una campaña de carga.

Hasta completar la ejecución no marcar estos escenarios Aprobados. Un PASS esperado en el script es una expectativa, no un resultado observado.

### 17.3 Evidencia mínima

Identificar el commit backend y, cuando la prueba incluya la web, también el commit frontend y revisión del contrato. Los repositorios tienen historiales distintos. CP-016 conserva un reporte estático por repositorio dentro del mismo caso.

Registrar fecha/hora, commit, versión/digest de imagen, Docker/Compose, migraciones/checksums, entorno, semilla, casos/variantes, salida, exit code y defecto asociado. Repetir desde un contenedor limpio para comprobar reproducibilidad. Conservar stdout/stderr de migraciones y runner sin publicar secretos.

Antes de aprobar la integración de la base: arranque nuevo, cuatro migraciones registradas, diez tablas más metadatos, funciones con permisos correctos, suite verde, carrera reproducida, seed repetible sin duplicados, backup restaurado en copia y consulta real desde la API con su rol restringido.

Después completar las pruebas de endpoints/UI, identidad y operación móvil. Volumen/carga/estrés requieren dataset mayor con rutas/paradas/eventos y parámetros aprobados. Registrar distribución por zona/fecha/estado, concurrencia, p50/p95, errores, locks, recuperación y cero violaciones de integridad. No declarar una capacidad de producción a partir de la fixture de doce pedidos.

### 17.4 Integración con las herramientas de pruebas seleccionadas

| Herramienta | Relación con esta base | Responsable y alcance |
|---|---|---|
| Jest + Supertest | API Express configurada por factory sin listen; adapters Prisma/PG reales y DB aislada por job | Jhon escribe la suite HTTP integrada; Cristian revisa/corrige Orders; Matías provee lifecycle/fixtures |
| Cypress | Flujo web/API/PG real, datos reiniciables por harness común | Matías posee una suite central; Alexis verifica/corrige UI |
| ESLint + SonarQube | Analizan aplicación/adapters y conservan hallazgos/correcciones | Jhon configura; Matías servidor/job y Gate; no usar su DB como dataset de producto |
| Detox | Móvil React Native con API y DB de prueba al existir módulo móvil | Matías coordina entorno/emulador; posterior a S1 |
| k6 | Tráfico HTTP hacia API con PG poblado; medir integridad además de latencias | Matías automatiza después de acordar volumen/pico; Jhon aporta invariantes |

Los scripts SQL de la sección 17.1 complementan Jest/Supertest: no equivalen a una petición HTTP ni sustituyen esa suite seleccionada. Las pruebas de aislamiento/locks deben incluir conexiones reales; los mocks no demuestran concurrencia.

Fuente única de seed: `database/seeds/`; Matías conserva reset y lifecycle. Jhon/Cypress no copian SQL en sus pruebas; llaman el harness común. `ON CONFLICT DO NOTHING` no restaura filas modificadas: usar bases efímeras/limpieza explícita por escenario.

Crear reportes de integración, sistema y análisis estático del mismo commit; no exigir cobertura de suites excluidas. El Quality Gate debe tener resultado real; la falta de servidor/token es bloqueo documentado. SonarQube, si necesita PostgreSQL propio, usa otra base/usuario/volumen; no crear tablas de Sonar dentro de `logistica` ni `logistica_test`.

Para pruebas API desde el host: puerto publicado local; desde contenedores de misma red: hostname postgres. Un servicio GitHub Actions debe adaptar hostname según su red; no copiar sin revisar una URL localhost de otra topología. Cada ejecución CI usa recursos identificados/aislados y no limpia el proyecto de desarrollo.

Las herramientas de aplicación de esta sección requieren sus aplicaciones implementadas y no son necesarias para levantar PostgreSQL. El arranque y la suite SQL pueden realizarse solo con los archivos incluidos en el Anexo C.

## 18. Diagnóstico de problemas

| Síntoma | Revisión y solución |
|---|---|
| Pipe dockerDesktopLinuxEngine inexistente | Motor detenido/no disponible. Abrir Docker Desktop, verificar motor Linux y WSL/virtualización; repetir docker info. No es un error de credenciales SQL. |
| Compose pide contraseñas | Falta .env o variables. Ejecutar generador local una vez y desde la raíz. No imprimir config completa con secretos en reportes. |
| Puerto 5432 ocupado | Elegir otro POSTGRES_PORT en .env y recrear el servicio. Actualizar URL del host; dentro de Compose sigue postgres:5432. |
| Healthcheck no se vuelve healthy | Revisar logs, espacio, inicialización y configuración. No seguir con API hasta revisar migraciones. |
| Migración inicial falla | Entry point puede haber dejado un volumen inicializado parcialmente; al reiniciar no vuelve a ejecutar init automáticamente. Corregir SQL/roles según log y aplicar runner si procede. Si es un volumen nuevo descartable sin datos útiles, recrearlo conscientemente; si contiene datos, respaldar y reparar sin borrarlo. |
| Checksum de migración distinto | Recuperar el archivo original aplicado y crear otra migración de corrección. No editar el registro de checksum para ocultarlo. |
| Cambiar .env no cambia contraseña existente | Las variables de inicialización solo actúan en volumen vacío. Rotar credencial con administrador de forma controlada y actualizar servicio; no recrear datos para cambiar una contraseña. |
| permission denied al usar Prisma create/update | El rol app no tiene DML directo. Invocar funciones autorizadas y mantener consultas de lectura por ORM. |
| Función no encontrada | Usar esquema logistica, revisar tipos/casts UUID/date/time, aridad y migraciones. No crear funciones duplicadas para cada pantalla. |
| ROUTE_CAPACITY_EXCEEDED | Conflicto de negocio; reconsultar cupos/rutas. No desactivar restricción ni hacer un INSERT manual para forzar el pedido. |
| Pedido/fecha/zona incompatible | Comparar delivery_date/zone_id con ruta. Corregir mediante operación válida antes de despacho; guardar una FK existente no prueba que geográficamente sea correcta. |
| Unique violation en repartidor/pedido vigente | Operación competidora ya reservó el recurso. Reconsultar y elegir alternativa; una segunda reserva no es un dato a duplicar. |
| 40P01 o 40001 | Revertir transacción completa, reconsultar/reintentar con límite si procede y con clave idempotente. Investigar patrón si se repite. |
| Hora/fecha cambia al pasar por web | Revisar mapeo date/time e interpretación local; no convertir día deseado a UTC como instante. |
| Evento pendiente crece | Worker de aplicación no está implementado/activo o falla publicación. Revisar cola, attempts/lease y servicio de red; la DB por sí sola no publica a clientes. |
| Repetir seed no restablece demo | ON CONFLICT no sobrescribe. Usar entorno de test limpio o un procedimiento de reset de demo explícito y respaldado. |
| Shell informa caracteres CRLF | Usar .gitattributes incluido en el Anexo C y finales LF en .sh/.sql; revisar editor y permisos de montaje. |

No enviar contraseñas, cadenas de conexión completas ni dumps con datos reales al registrar un incidente. Incluir errores, versiones, migración, comando sin secretos y alcance del problema.

## 19. Límites, decisiones pendientes y puesta en producción

La estructura cubre el producto, pero antes de una entrega pública deben confirmarse: capacidad M, reglas de horarios/espera, autenticación real, dispositivos móviles, SLA de sincronización, volumen pico, retención de claves/eventos/datos y recuperación esperada. Si se requieren geocercas, peso/volumen o reservas por ventanas futuras, preparar migración y reglas específicas; no reinterpretar silenciosamente los campos existentes.

El Compose incluido es para desarrollo/pruebas: publica solo localhost, conserva datos en un volumen local y no configura TLS de transporte, alta disponibilidad, backup externo automático ni PITR. Para un servidor real, elegir gestión de secretos, acceso de red limitado, cifrado/certificados, recursos, monitoreo y respaldos restaurables. No cambiar el binding a 0.0.0.0 como sustituto de ese trabajo.

Los procedimientos privilegiados confían en el backend y no sustituyen autenticación/autorización de negocio. La cuenta admin puede eludir controles y se reserva a mantenimiento. No afirmar seguridad completa, rendimiento ni sincronización del producto hasta ejecutar la evidencia correspondiente.

Este manual es la referencia de operación. Si se cambia una función, tabla, imagen, permiso, semilla o comando, actualizarlo en el mismo cambio y registrar la prueba realizada. El esquema se crea completo; no limitar su creación a las tablas consumidas por el Sprint 1.

## Anexo A. Diccionario físico completo

### app_users
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| auth_subject | text | No | `NOT NULL UNIQUE CHECK (auth_subject ~ '[^[:space:]]')` |
| role | text | No | `NOT NULL CHECK (role IN ('personal','repartidor'))` |
| is_active | boolean | No | `NOT NULL DEFAULT true` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| updated_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### zones
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| name | text | No | `NOT NULL CHECK (name ~ '[^[:space:]]')` |
| is_active | boolean | No | `NOT NULL DEFAULT true` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| updated_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### orders
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| zone_id | uuid | No | `NOT NULL REFERENCES zones(id) ON DELETE RESTRICT` |
| delivery_address | text | No | `NOT NULL CHECK (delivery_address ~ '[^[:space:]]')` |
| delivery_date | date | No | `NOT NULL` |
| delivery_time | time(0) | No | `NOT NULL CHECK (delivery_time < time '24:00' AND extract(second FROM delivery_time) = 0)` |
| recipient_name | text | Sí | `Sin default; ver reglas de entidad.` |
| recipient_phone | text | Sí | `Sin default; ver reglas de entidad.` |
| notes | text | Sí | `Sin default; ver reglas de entidad.` |
| status | text | No | `NOT NULL DEFAULT 'pendiente' CHECK (status IN ('pendiente','asignado_a_ruta','recogido','en_camino','entregado'))` |
| version | bigint | No | `NOT NULL DEFAULT 1 CHECK (version > 0)` |
| delivered_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| updated_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### couriers
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| user_id | uuid | Sí | `UNIQUE REFERENCES app_users(id) ON DELETE RESTRICT` |
| display_name | text | No | `NOT NULL CHECK (display_name ~ '[^[:space:]]')` |
| is_enabled | boolean | No | `NOT NULL DEFAULT true` |
| is_available | boolean | No | `NOT NULL DEFAULT false` |
| max_orders_per_trip | integer | No | `NOT NULL CHECK (max_orders_per_trip > 0)` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| updated_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### routes
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| zone_id | uuid | No | `NOT NULL REFERENCES zones(id) ON DELETE RESTRICT` |
| service_date | date | No | `NOT NULL` |
| capacity_limit | integer | No | `NOT NULL CHECK (capacity_limit > 0)` |
| courier_id | uuid | Sí | `REFERENCES couriers(id) ON DELETE RESTRICT` |
| status | text | No | `NOT NULL DEFAULT 'planificada' CHECK (status IN ('planificada','asignada','en_curso','completada','cancelada'))` |
| algorithm_version | text | No | `NOT NULL CHECK (algorithm_version ~ '[^[:space:]]')` |
| version | bigint | No | `NOT NULL DEFAULT 1 CHECK (version > 0)` |
| assigned_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| started_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| completed_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| updated_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### route_stops
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| route_id | uuid | No | `NOT NULL REFERENCES routes(id) ON DELETE RESTRICT` |
| order_id | uuid | No | `NOT NULL REFERENCES orders(id) ON DELETE RESTRICT` |
| position | bigint | No | `NOT NULL CHECK (position > 0)` |
| added_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| released_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| release_reason | text | Sí | `Sin default; ver reglas de entidad.` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### order_events
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| order_id | uuid | No | `NOT NULL REFERENCES orders(id) ON DELETE RESTRICT` |
| order_version | bigint | No | `NOT NULL CHECK (order_version > 0)` |
| event_type | text | No | `NOT NULL` |
| from_status | text | Sí | `Sin default; ver reglas de entidad.` |
| to_status | text | No | `NOT NULL` |
| route_id | uuid | Sí | `REFERENCES routes(id) ON DELETE RESTRICT` |
| actor_subject | text | Sí | `Sin default; ver reglas de entidad.` |
| source | text | No | `NOT NULL CHECK (source IN ('web','mobile','system','migration'))` |
| metadata | jsonb | No | `NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(metadata) = 'object')` |
| occurred_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### operation_requests
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| scope | text | No | `NOT NULL` |
| idempotency_key | uuid | No | `NOT NULL` |
| request_hash | text | No | `NOT NULL` |
| status | text | No | `NOT NULL DEFAULT 'procesando' CHECK (status IN ('procesando','completada'))` |
| response_code | integer | Sí | `CHECK (response_code BETWEEN 100 AND 599)` |
| response_body | jsonb | Sí | `Sin default; ver reglas de entidad.` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| expires_at | timestamptz | No | `NOT NULL` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### route_events
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| route_id | uuid | No | `NOT NULL REFERENCES routes(id) ON DELETE RESTRICT` |
| route_version | bigint | No | `NOT NULL CHECK (route_version > 0)` |
| event_type | text | No | `NOT NULL` |
| from_status | text | Sí | `Sin default; ver reglas de entidad.` |
| to_status | text | No | `NOT NULL` |
| actor_subject | text | Sí | `Sin default; ver reglas de entidad.` |
| metadata | jsonb | No | `NOT NULL` |
| occurred_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### outbox_events
| Campo | Tipo | NULL | Default / clave / validación local |
|---|---|---|---|
| id | uuid | No | `PRIMARY KEY DEFAULT gen_random_uuid()` |
| order_id | uuid | Sí | `REFERENCES orders(id) ON DELETE RESTRICT` |
| route_id | uuid | Sí | `REFERENCES routes(id) ON DELETE RESTRICT` |
| aggregate_version | bigint | No | `NOT NULL CHECK (aggregate_version > 0)` |
| event_type | text | No | `NOT NULL` |
| schema_version | integer | No | `NOT NULL DEFAULT 1 CHECK (schema_version > 0)` |
| payload | jsonb | No | `NOT NULL` |
| created_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| published_at | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| attempts | integer | No | `NOT NULL DEFAULT 0 CHECK (attempts >= 0)` |
| next_attempt_at | timestamptz | No | `NOT NULL DEFAULT clock_timestamp()` |
| locked_until | timestamptz | Sí | `Sin default; ver reglas de entidad.` |
| locked_by | uuid | Sí | `Sin default; ver reglas de entidad.` |

Las validaciones entre filas/tablas se completan con los triggers y comandos descritos en las secciones 10 y 11; no se reducen a lo mostrado en esta fila.

### schema_migrations (metadatos internos)

| Campo | Tipo | Regla |
|---|---|---|
| version | text | PK; nombre del archivo SQL aplicado |
| checksum | text | NOT NULL; hash SHA-256 del archivo |
| applied_at | timestamptz | NOT NULL; instante de aplicación, default clock_timestamp() |

### Índices declarados

Las PK y restricciones UNIQUE crean sus índices correspondientes. Los índices explícitos adicionales del paquete son:

- `orders_zone_date_id_idx`: `orders(zone_id, delivery_date, id)`.
- `orders_date_id_idx`: `orders(delivery_date, id)`.
- `routes_zone_date_id_idx`: `routes(zone_id, service_date, id)`.
- `routes_date_status_idx`: `routes(service_date, status, id)`.
- `routes_courier_date_idx`: `routes(courier_id, service_date, id)`.
- `routes_one_active_courier_idx`: único; `routes(courier_id) WHERE status IN ('asignada','en_curso')`.
- `stops_one_active_order_idx`: único; `route_stops(order_id) WHERE released_at IS NULL`.
- `stops_active_position_idx`: único; `route_stops(route_id, position) WHERE released_at IS NULL`.
- `stops_order_idx`: `route_stops(order_id)`.
- `stops_route_idx`: `route_stops(route_id, position)`.
- `events_route_idx`: `order_events(route_id)`.
- `operations_expiry_idx`: `operation_requests(expires_at)`.
- `outbox_order_version_idx`: único; `outbox_events(order_id, aggregate_version) WHERE order_id IS NOT NULL`.
- `outbox_route_version_idx`: único; `outbox_events(route_id, aggregate_version) WHERE route_id IS NOT NULL`.
- `outbox_order_idx`: `outbox_events(order_id)`.
- `outbox_route_idx`: `outbox_events(route_id)`.
- `outbox_pending_idx`: `outbox_events(next_attempt_at, id) WHERE published_at IS NULL`.

### Vistas operativas

- `current_route_stops`: paradas vigentes con dirección/fecha/hora y estado/versión del pedido.
- `route_summary`: rutas con cupos ocupados y remanentes, contando pertenencias vigentes, incluidas entregadas antes de cierre.

### Reglas de lectura del diccionario

Los tipos y validaciones locales de este anexo proceden del SQL versionado. Las restricciones compuestas, exclusividad de FK outbox, checks de estado/tiempos y las FK/índices de tablas se revisan junto con las reglas narradas en este manual. Las filas opcionales de contacto no son obligatorias por estar presentes en el esquema.
Las diez tablas se crean desde el primer arranque; no son migraciones pendientes por Sprint. `schema_migrations` se crea por el runner y es la undécima tabla física de infraestructura.

## Anexo B. Reglas de base de datos y entrega

- Matías prepara el entorno y mantiene un schema Prisma y una fábrica por proceso en backend. Cristian integra cambios SQL revisados; Jhon consume fixtures para pruebas API; frontend solo consume HTTP.
- Mantener `database/migrations/` como única historia de esquema. No modificar archivos ya aplicados ni crear una segunda cadena Prisma Migrate. Aplicar cambios mediante una nueva migración.
- Mantener el rol de aplicación con privilegios mínimos: lecturas y comandos autorizados. No ampliar permisos para permitir CRUD directo desde Prisma.
- La API es el único consumidor de credenciales DB. Navegador y móvil llaman HTTP; los secretos no aparecen en variables `VITE_*`, bundles ni reportes.
- Las escrituras autorizadas encapsulan SQL, filas y SQLSTATE en adapters backend; las funciones transaccionales mantienen atómicos entidad, historial y outbox.
- UUID como string; entrega como día local `YYYY-MM-DD` y hora `HH:mm`; auditoría como instantes UTC. Probar mapeos de fecha/hora sin desplazamientos.
- Crear secretos independientes por entorno, parametrizar consultas y no registrar credenciales/datos reales. Separar desarrollo, pruebas y demo.
- Mantener una única fuente de seed/reset; el harness protege el destino de test y aísla ejecuciones. Las pruebas SQL complementan Jest/Supertest, no los sustituyen.
- Entregar evidencia de migraciones, restricciones/permisos, pruebas aisladas y recuperación, con commit, versión de imagen, seed y resultado. Un contenedor creado no acredita estructura válida ni pruebas aprobadas.

## Anexo C. Archivos completos para construir el entorno desde una carpeta vacía

Crear cada archivo en la ruta del encabezado. Estos bloques son la plantilla inicial, no instrucciones de sobrescribir instalaciones existentes. La semilla solo se aplica cuando lo indica la sección 9. Los dos archivos de pruebas solo se ejecutan sobre el entorno aislado de la sección 17.

### Archivo `compose.yaml`

```yaml
name: ${COMPOSE_PROJECT_NAME:-logistica}
services:
  postgres:
    image: ${POSTGRES_IMAGE:-postgres:18.6-alpine}
    restart: unless-stopped
    environment:
      POSTGRES_DB: logistica
      POSTGRES_USER: logistica_admin
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?Ejecute database/scripts/New-DatabaseEnvironment.ps1}
      APP_PASSWORD: ${APP_PASSWORD:?Falta APP_PASSWORD}
      WORKER_PASSWORD: ${WORKER_PASSWORD:?Falta WORKER_PASSWORD}
      READONLY_PASSWORD: ${READONLY_PASSWORD:?Falta READONLY_PASSWORD}
      TZ: UTC
      PGTZ: UTC
    ports:
      - "127.0.0.1:${POSTGRES_PORT:-5432}:5432"
    volumes:
      - postgres_data:/var/lib/postgresql
      - ./database/init:/docker-entrypoint-initdb.d:ro
      - ./database:/workspace/database:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U logistica_admin -d logistica"]
      interval: 5s
      timeout: 3s
      retries: 20
      start_period: 10s
    shm_size: 128mb
    command: ["postgres", "-c", "timezone=UTC", "-c", "log_lock_waits=on"]
volumes:
  postgres_data:
```

### Archivo `compose.test.yaml`

```yaml
name: logistica_db_tests
services:
  postgres:
    image: ${POSTGRES_IMAGE:-postgres:18.6-alpine}
    environment:
      POSTGRES_DB: logistica_test
      POSTGRES_USER: logistica_admin
      POSTGRES_PASSWORD: local_test_only
      APP_PASSWORD: app_test_only
      WORKER_PASSWORD: worker_test_only
      READONLY_PASSWORD: readonly_test_only
      TZ: UTC
    tmpfs:
      - /var/lib/postgresql
    volumes:
      - ./database/init:/docker-entrypoint-initdb.d:ro
      - ./database:/workspace/database:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U logistica_admin -d logistica_test"]
      interval: 2s
      timeout: 2s
      retries: 30
  tests:
    image: ${POSTGRES_IMAGE:-postgres:18.6-alpine}
    depends_on:
      postgres:
        condition: service_healthy
    environment:
      PGHOST: postgres
      PGPORT: 5432
      PGDATABASE: logistica_test
      PGUSER: logistica_admin
      PGPASSWORD: local_test_only
    volumes:
      - ./database:/workspace/database:ro
    entrypoint: ["sh", "/workspace/database/tests/run.sh"]
```

### Archivo `.env.example`

```dotenv
COMPOSE_PROJECT_NAME=logistica
POSTGRES_IMAGE=postgres:18.6-alpine
POSTGRES_PORT=5432
POSTGRES_PASSWORD=GENERAR_CON_SCRIPT
APP_PASSWORD=GENERAR_CON_SCRIPT
WORKER_PASSWORD=GENERAR_CON_SCRIPT
READONLY_PASSWORD=GENERAR_CON_SCRIPT
```

### Archivo `database/scripts/New-DatabaseEnvironment.ps1`

```powershell
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$envPath = Join-Path $projectRoot '.env'
if (Test-Path -LiteralPath $envPath) { throw '.env ya existe; se conserva. No sobrescribir credenciales de un volumen existente.' }
function New-RandomSecret {
    $bytes = New-Object byte[] 32
    $rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try { $rng.GetBytes($bytes) } finally { $rng.Dispose() }
    return ([BitConverter]::ToString($bytes)).Replace('-', '').ToLowerInvariant()
}
$content = @(
    'COMPOSE_PROJECT_NAME=logistica'
    'POSTGRES_IMAGE=postgres:18.6-alpine'
    'POSTGRES_PORT=5432'
    ('POSTGRES_PASSWORD=' + (New-RandomSecret))
    ('APP_PASSWORD=' + (New-RandomSecret))
    ('WORKER_PASSWORD=' + (New-RandomSecret))
    ('READONLY_PASSWORD=' + (New-RandomSecret))
) -join "`n"
[System.IO.File]::WriteAllText($envPath, $content + "`n", (New-Object System.Text.UTF8Encoding $false))
Write-Host 'Creado .env con credenciales aleatorias. No compartir ni versionar este archivo.'
```

### Archivo `database/init/00-bootstrap.sh`

```sh
#!/bin/sh
set -eu
psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" \
  -v app_password="$APP_PASSWORD" -v worker_password="$WORKER_PASSWORD" \
  -v readonly_password="$READONLY_PASSWORD" <<'SQL'
CREATE ROLE logistica_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'app_password';
CREATE ROLE logistica_worker LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'worker_password';
CREATE ROLE logistica_readonly LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE PASSWORD :'readonly_password';
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
SQL
PGUSER="$POSTGRES_USER" PGDATABASE="$POSTGRES_DB" sh /workspace/database/scripts/migrate.sh
```

### Archivo `database/scripts/migrate.sh`

```sh
#!/bin/sh
set -eu
: "${PGDATABASE:=${POSTGRES_DB:-logistica}}"
: "${PGUSER:=${POSTGRES_USER:-logistica_admin}}"
export PGDATABASE PGUSER
psql -X -v ON_ERROR_STOP=1 <<'SQL'
CREATE SCHEMA IF NOT EXISTS logistica;
CREATE TABLE IF NOT EXISTS logistica.schema_migrations (
  version text PRIMARY KEY,
  checksum text NOT NULL,
  applied_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
SQL
for file in /workspace/database/migrations/*.sql; do
  version=$(basename "$file")
  checksum=$(sha256sum "$file" | cut -d ' ' -f 1)
  psql -X -v ON_ERROR_STOP=1 -v version="$version" -v checksum="$checksum" <<SQL
BEGIN;
SELECT pg_advisory_xact_lock(19401013, 1);
SELECT EXISTS (SELECT 1 FROM logistica.schema_migrations WHERE version = :'version') AS applied \gset
\if :applied
  SELECT checksum = :'checksum' AS unchanged FROM logistica.schema_migrations WHERE version = :'version' \gset
  \if :unchanged
    \echo Migracion ya aplicada: :version
  \else
    \echo ERROR: no editar una migracion aplicada: :version
    \quit 1
  \endif
\else
  \ir $file
  INSERT INTO logistica.schema_migrations(version, checksum) VALUES (:'version', :'checksum');
\endif
COMMIT;
SQL
done
```

### Archivo `database/migrations/001_schema.sql`

```sql
SET search_path = logistica, pg_catalog;
CREATE TABLE app_users (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  auth_subject text NOT NULL UNIQUE CHECK (auth_subject ~ '[^[:space:]]'),
  role text NOT NULL CHECK (role IN ('personal','repartidor')),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE zones (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL CHECK (name ~ '[^[:space:]]'),
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE orders (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  zone_id uuid NOT NULL REFERENCES zones(id) ON DELETE RESTRICT,
  delivery_address text NOT NULL CHECK (delivery_address ~ '[^[:space:]]'),
  delivery_date date NOT NULL,
  delivery_time time(0) NOT NULL CHECK (delivery_time < time '24:00' AND extract(second FROM delivery_time) = 0),
  recipient_name text,
  recipient_phone text,
  notes text,
  status text NOT NULL DEFAULT 'pendiente' CHECK (status IN ('pendiente','asignado_a_ruta','recogido','en_camino','entregado')),
  version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
  delivered_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK ((status = 'entregado') = (delivered_at IS NOT NULL))
);
CREATE TABLE couriers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid UNIQUE REFERENCES app_users(id) ON DELETE RESTRICT,
  display_name text NOT NULL CHECK (display_name ~ '[^[:space:]]'),
  is_enabled boolean NOT NULL DEFAULT true,
  is_available boolean NOT NULL DEFAULT false,
  max_orders_per_trip integer NOT NULL CHECK (max_orders_per_trip > 0),
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp()
);
CREATE TABLE routes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  zone_id uuid NOT NULL REFERENCES zones(id) ON DELETE RESTRICT,
  service_date date NOT NULL,
  capacity_limit integer NOT NULL CHECK (capacity_limit > 0),
  courier_id uuid REFERENCES couriers(id) ON DELETE RESTRICT,
  status text NOT NULL DEFAULT 'planificada' CHECK (status IN ('planificada','asignada','en_curso','completada','cancelada')),
  algorithm_version text NOT NULL CHECK (algorithm_version ~ '[^[:space:]]'),
  version bigint NOT NULL DEFAULT 1 CHECK (version > 0),
  assigned_at timestamptz,
  started_at timestamptz,
  completed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  updated_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  CHECK (status <> 'planificada' OR courier_id IS NULL),
  CHECK (status NOT IN ('asignada','en_curso','completada') OR courier_id IS NOT NULL),
  CHECK (status NOT IN ('en_curso','completada') OR started_at IS NOT NULL),
  CHECK ((status = 'completada') = (completed_at IS NOT NULL))
);
CREATE TABLE route_stops (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  route_id uuid NOT NULL REFERENCES routes(id) ON DELETE RESTRICT,
  order_id uuid NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
  position bigint NOT NULL CHECK (position > 0),
  added_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  released_at timestamptz,
  release_reason text,
  CHECK ((released_at IS NULL AND release_reason IS NULL) OR
         (released_at IS NOT NULL AND released_at >= added_at AND release_reason IS NOT NULL AND release_reason ~ '[^[:space:]]'))
);
CREATE TABLE order_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid NOT NULL REFERENCES orders(id) ON DELETE RESTRICT,
  order_version bigint NOT NULL CHECK (order_version > 0),
  event_type text NOT NULL,
  from_status text,
  to_status text NOT NULL,
  route_id uuid REFERENCES routes(id) ON DELETE RESTRICT,
  actor_subject text,
  source text NOT NULL CHECK (source IN ('web','mobile','system','migration')),
  metadata jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(metadata) = 'object'),
  occurred_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (order_id, order_version)
);
CREATE TABLE operation_requests (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  scope text NOT NULL,
  idempotency_key uuid NOT NULL,
  request_hash text NOT NULL,
  status text NOT NULL DEFAULT 'procesando' CHECK (status IN ('procesando','completada')),
  response_code integer CHECK (response_code BETWEEN 100 AND 599),
  response_body jsonb,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  expires_at timestamptz NOT NULL,
  UNIQUE (scope, idempotency_key),
  CHECK (expires_at > created_at),
  CHECK ((status = 'completada') = (response_code IS NOT NULL AND response_body IS NOT NULL))
);
CREATE TABLE route_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  route_id uuid NOT NULL REFERENCES routes(id) ON DELETE RESTRICT,
  route_version bigint NOT NULL CHECK (route_version > 0),
  event_type text NOT NULL,
  from_status text,
  to_status text NOT NULL,
  actor_subject text,
  metadata jsonb NOT NULL,
  occurred_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  UNIQUE (route_id, route_version)
);
CREATE TABLE outbox_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id uuid REFERENCES orders(id) ON DELETE RESTRICT,
  route_id uuid REFERENCES routes(id) ON DELETE RESTRICT,
  aggregate_version bigint NOT NULL CHECK (aggregate_version > 0),
  event_type text NOT NULL,
  schema_version integer NOT NULL DEFAULT 1 CHECK (schema_version > 0),
  payload jsonb NOT NULL,
  created_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  published_at timestamptz,
  attempts integer NOT NULL DEFAULT 0 CHECK (attempts >= 0),
  next_attempt_at timestamptz NOT NULL DEFAULT clock_timestamp(),
  locked_until timestamptz,
  locked_by uuid,
  CHECK (num_nonnulls(order_id, route_id) = 1),
  CHECK ((locked_until IS NULL) = (locked_by IS NULL))
);
CREATE INDEX orders_zone_date_id_idx ON orders(zone_id, delivery_date, id);
CREATE INDEX orders_date_id_idx ON orders(delivery_date, id);
CREATE INDEX routes_zone_date_id_idx ON routes(zone_id, service_date, id);
CREATE INDEX routes_date_status_idx ON routes(service_date, status, id);
CREATE INDEX routes_courier_date_idx ON routes(courier_id, service_date, id);
CREATE UNIQUE INDEX routes_one_active_courier_idx ON routes(courier_id) WHERE status IN ('asignada','en_curso');
CREATE UNIQUE INDEX stops_one_active_order_idx ON route_stops(order_id) WHERE released_at IS NULL;
CREATE UNIQUE INDEX stops_active_position_idx ON route_stops(route_id, position) WHERE released_at IS NULL;
CREATE INDEX stops_order_idx ON route_stops(order_id);
CREATE INDEX stops_route_idx ON route_stops(route_id, position);
CREATE INDEX events_route_idx ON order_events(route_id);
CREATE INDEX operations_expiry_idx ON operation_requests(expires_at);
CREATE UNIQUE INDEX outbox_order_version_idx ON outbox_events(order_id, aggregate_version) WHERE order_id IS NOT NULL;
CREATE UNIQUE INDEX outbox_route_version_idx ON outbox_events(route_id, aggregate_version) WHERE route_id IS NOT NULL;
CREATE INDEX outbox_order_idx ON outbox_events(order_id);
CREATE INDEX outbox_route_idx ON outbox_events(route_id);
CREATE INDEX outbox_pending_idx ON outbox_events(next_attempt_at, id) WHERE published_at IS NULL;

CREATE VIEW current_route_stops AS
 SELECT s.*, o.delivery_address, o.delivery_date, o.delivery_time, o.status AS order_status,
        o.version AS order_version
 FROM route_stops s JOIN orders o ON o.id=s.order_id WHERE s.released_at IS NULL;
CREATE VIEW route_summary AS
 SELECT r.*, count(s.id)::integer AS occupied_slots,
        r.capacity_limit-count(s.id)::integer AS remaining_slots
 FROM routes r LEFT JOIN route_stops s ON s.route_id=r.id AND s.released_at IS NULL GROUP BY r.id;
```

### Archivo `database/migrations/002_integrity.sql`

```sql
SET search_path = logistica, pg_catalog;

CREATE FUNCTION require_read_committed() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_setting('transaction_isolation') <> 'read committed' THEN
    RAISE EXCEPTION 'Las escrituras operativas requieren READ COMMITTED' USING ERRCODE='25000';
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER orders_isolation BEFORE INSERT OR UPDATE OR DELETE ON orders FOR EACH STATEMENT EXECUTE FUNCTION require_read_committed();
CREATE TRIGGER routes_isolation BEFORE INSERT OR UPDATE OR DELETE ON routes FOR EACH STATEMENT EXECUTE FUNCTION require_read_committed();
CREATE TRIGGER stops_isolation BEFORE INSERT OR UPDATE OR DELETE ON route_stops FOR EACH STATEMENT EXECUTE FUNCTION require_read_committed();
CREATE TRIGGER couriers_isolation BEFORE INSERT OR UPDATE OR DELETE ON couriers FOR EACH STATEMENT EXECUTE FUNCTION require_read_committed();

CREATE FUNCTION guard_order() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Conservar historial del pedido' USING ERRCODE='23514'; END IF;
  IF TG_OP='INSERT' OR NEW.zone_id IS DISTINCT FROM OLD.zone_id THEN
    PERFORM id FROM zones WHERE id=NEW.zone_id AND is_active FOR SHARE;
    IF NOT FOUND THEN RAISE EXCEPTION 'ZONE_NOT_FOUND_OR_INACTIVE' USING ERRCODE='23503'; END IF;
  END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.status <> 'pendiente' OR NEW.version <> 1 THEN
      RAISE EXCEPTION 'El pedido debe iniciar pendiente/version 1' USING ERRCODE='23514';
    END IF;
  ELSE
    IF NEW.id<>OLD.id OR NEW.created_at<>OLD.created_at THEN
      RAISE EXCEPTION 'Identidad/creacion inmutables' USING ERRCODE='23514';
    END IF;
    IF NEW.status <> OLD.status AND NOT (
      (OLD.status='pendiente' AND NEW.status='asignado_a_ruta') OR
      (OLD.status='asignado_a_ruta' AND NEW.status IN ('pendiente','recogido')) OR
      (OLD.status='recogido' AND NEW.status='en_camino') OR
      (OLD.status='en_camino' AND NEW.status='entregado')) THEN
      RAISE EXCEPTION 'INVALID_ORDER_TRANSITION: % -> %', OLD.status,NEW.status USING ERRCODE='23514';
    END IF;
    IF OLD.status='entregado' THEN RAISE EXCEPTION 'Pedido entregado inmutable' USING ERRCODE='23514'; END IF;
    NEW.version=OLD.version+1;
    NEW.updated_at=clock_timestamp();
    IF NEW.status='entregado' THEN NEW.delivered_at=clock_timestamp(); END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER orders_guard BEFORE INSERT OR UPDATE OR DELETE ON orders FOR EACH ROW EXECUTE FUNCTION guard_order();

CREATE FUNCTION guard_route() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Conservar historial de ruta' USING ERRCODE='23514'; END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.status<>'planificada' OR NEW.version<>1 THEN RAISE EXCEPTION 'Ruta debe iniciar planificada/version 1' USING ERRCODE='23514'; END IF;
  ELSE
    IF NEW.id<>OLD.id OR NEW.created_at<>OLD.created_at THEN RAISE EXCEPTION 'Identidad/creacion inmutables' USING ERRCODE='23514'; END IF;
    IF OLD.status IN ('completada','cancelada') THEN RAISE EXCEPTION 'Ruta cerrada inmutable' USING ERRCODE='23514'; END IF;
    IF NEW.status<>OLD.status AND NOT (
      (OLD.status='planificada' AND NEW.status IN ('asignada','cancelada')) OR
      (OLD.status='asignada' AND NEW.status IN ('en_curso','cancelada')) OR
      (OLD.status='en_curso' AND NEW.status='completada')) THEN
      RAISE EXCEPTION 'INVALID_ROUTE_TRANSITION' USING ERRCODE='23514';
    END IF;
    NEW.version=OLD.version+1;
    NEW.updated_at=clock_timestamp();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER routes_guard BEFORE INSERT OR UPDATE OR DELETE ON routes FOR EACH ROW EXECUTE FUNCTION guard_route();

CREATE FUNCTION guard_stop() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r routes; o orders;
BEGIN
  IF TG_OP='DELETE' THEN RAISE EXCEPTION 'Liberar parada, no eliminar historial' USING ERRCODE='23514'; END IF;
  SELECT * INTO r FROM routes WHERE id=NEW.route_id FOR UPDATE;
  SELECT * INTO o FROM orders WHERE id=NEW.order_id FOR UPDATE;
  IF r.id IS NULL OR o.id IS NULL THEN RAISE EXCEPTION 'Ruta/pedido inexistente' USING ERRCODE='23503'; END IF;
  IF TG_OP='INSERT' THEN
    IF NEW.released_at IS NOT NULL OR r.status NOT IN ('planificada','asignada') OR o.status NOT IN ('pendiente','asignado_a_ruta') THEN
      RAISE EXCEPTION 'Parada no elegible: solo antes de salida/recogida' USING ERRCODE='23514';
    END IF;
    IF r.zone_id<>o.zone_id OR r.service_date<>o.delivery_date THEN RAISE EXCEPTION 'DATE_ZONE_MISMATCH' USING ERRCODE='23514'; END IF;
    IF (SELECT count(*) FROM route_stops WHERE route_id=r.id AND released_at IS NULL)>=r.capacity_limit THEN
      RAISE EXCEPTION 'ROUTE_CAPACITY_EXCEEDED' USING ERRCODE='23514';
    END IF;
  ELSE
    IF NEW.id<>OLD.id OR NEW.route_id<>OLD.route_id OR NEW.order_id<>OLD.order_id OR NEW.added_at<>OLD.added_at OR OLD.released_at IS NOT NULL THEN
      RAISE EXCEPTION 'Parada historica/identidad inmutable' USING ERRCODE='23514';
    END IF;
    IF NEW.position<>OLD.position AND (o.status<>'asignado_a_ruta' OR r.status NOT IN ('planificada','asignada')) THEN
      RAISE EXCEPTION 'Reordenamiento solo antes de recogida/salida' USING ERRCODE='23514';
    END IF;
    IF NEW.released_at IS NOT NULL AND (o.status IN ('recogido','en_camino') OR (o.status='entregado' AND r.status<>'completada')) THEN
      RAISE EXCEPTION 'No liberar cupo recogido/en camino/entregado antes del cierre' USING ERRCODE='23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER stops_guard BEFORE INSERT OR UPDATE OR DELETE ON route_stops FOR EACH ROW EXECUTE FUNCTION guard_stop();

CREATE FUNCTION guard_master() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.id<>OLD.id OR NEW.created_at<>OLD.created_at THEN RAISE EXCEPTION 'Identidad/creacion inmutables' USING ERRCODE='23514'; END IF;
  NEW.updated_at=clock_timestamp();
  IF TG_TABLE_NAME='couriers' THEN
    IF EXISTS (SELECT 1 FROM routes WHERE courier_id=NEW.id AND status IN ('asignada','en_curso')) AND
       (NOT NEW.is_enabled OR NEW.max_orders_per_trip<OLD.max_orders_per_trip OR NEW.user_id IS DISTINCT FROM OLD.user_id) THEN
      RAISE EXCEPTION 'No reducir/deshabilitar/reidentificar repartidor con ruta activa' USING ERRCODE='23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER zones_touch BEFORE UPDATE ON zones FOR EACH ROW EXECUTE FUNCTION guard_master();
CREATE TRIGGER couriers_touch BEFORE UPDATE ON couriers FOR EACH ROW EXECUTE FUNCTION guard_master();
CREATE TRIGGER users_touch BEFORE UPDATE ON app_users FOR EACH ROW EXECUTE FUNCTION guard_master();

CREATE FUNCTION assert_route(p_id uuid) RETURNS void LANGUAGE plpgsql AS $$
DECLARE r routes; c couriers; n integer;
BEGIN
  SELECT * INTO r FROM routes WHERE id=p_id FOR UPDATE;
  IF NOT FOUND THEN RETURN; END IF;
  SELECT count(*) INTO n FROM route_stops WHERE route_id=r.id AND released_at IS NULL;
  IF n>r.capacity_limit THEN RAISE EXCEPTION 'ROUTE_CAPACITY_EXCEEDED' USING ERRCODE='23514'; END IF;
  IF r.status IN ('completada','cancelada') AND n<>0 THEN RAISE EXCEPTION 'Ruta cerrada conserva pertenencias vigentes' USING ERRCODE='23514'; END IF;
  IF EXISTS (
    SELECT 1 FROM route_stops s JOIN orders o ON o.id=s.order_id
    WHERE s.route_id=r.id AND s.released_at IS NULL AND
      (o.zone_id<>r.zone_id OR o.delivery_date<>r.service_date OR o.status='pendiente')
  ) THEN RAISE EXCEPTION 'Ruta/pedido incompatible' USING ERRCODE='23514'; END IF;
  IF r.status IN ('asignada','en_curso') THEN
    SELECT * INTO c FROM couriers WHERE id=r.courier_id FOR SHARE;
    IF NOT c.is_enabled OR r.capacity_limit>c.max_orders_per_trip OR n=0 THEN
      RAISE EXCEPTION 'Repartidor/capacidad no elegible' USING ERRCODE='23514';
    END IF;
  END IF;
END $$;
CREATE FUNCTION assert_order(p_id uuid) RETURNS void LANGUAGE plpgsql AS $$
DECLARE o orders; n integer; r routes;
BEGIN
  SELECT * INTO o FROM orders WHERE id=p_id;
  SELECT count(*) INTO n FROM route_stops WHERE order_id=p_id AND released_at IS NULL;
  IF (o.status='pendiente' AND n<>0) OR (o.status IN ('asignado_a_ruta','recogido','en_camino') AND n<>1) THEN
    RAISE EXCEPTION 'Estado de pedido inconsistente con su asignacion' USING ERRCODE='23514';
  END IF;
  IF n=1 THEN
    SELECT x.* INTO r FROM routes x JOIN route_stops s ON s.route_id=x.id WHERE s.order_id=p_id AND s.released_at IS NULL;
    PERFORM assert_route(r.id);
    IF (o.status='recogido' AND r.status NOT IN ('asignada','en_curso')) OR
       (o.status IN ('en_camino','entregado') AND r.status<>'en_curso') THEN
      RAISE EXCEPTION 'Estado de ruta incompatible con entrega' USING ERRCODE='23514';
    END IF;
  END IF;
END $$;
CREATE FUNCTION dispatch_consistency() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE x record;
BEGIN
  IF TG_TABLE_NAME='route_stops' THEN
    PERFORM assert_route(NEW.route_id); PERFORM assert_order(NEW.order_id);
  ELSIF TG_TABLE_NAME='orders' THEN PERFORM assert_order(NEW.id);
  ELSIF TG_TABLE_NAME='routes' THEN PERFORM assert_route(NEW.id);
  ELSIF TG_TABLE_NAME='couriers' THEN
    FOR x IN SELECT id FROM routes WHERE courier_id=NEW.id AND status IN ('asignada','en_curso') ORDER BY id LOOP PERFORM assert_route(x.id); END LOOP;
  END IF;
  IF TG_TABLE_NAME IN ('couriers','app_users') AND EXISTS (
    SELECT 1 FROM couriers c JOIN app_users u ON u.id=c.user_id WHERE u.role<>'repartidor'
  ) THEN RAISE EXCEPTION 'Perfil del repartidor incompatible' USING ERRCODE='23514'; END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER stops_consistency AFTER INSERT OR UPDATE ON route_stops DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION dispatch_consistency();
CREATE CONSTRAINT TRIGGER orders_consistency AFTER INSERT OR UPDATE ON orders DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION dispatch_consistency();
CREATE CONSTRAINT TRIGGER routes_consistency AFTER INSERT OR UPDATE ON routes DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION dispatch_consistency();
CREATE CONSTRAINT TRIGGER couriers_consistency AFTER INSERT OR UPDATE ON couriers DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION dispatch_consistency();
CREATE CONSTRAINT TRIGGER users_consistency AFTER INSERT OR UPDATE ON app_users DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION dispatch_consistency();

CREATE FUNCTION record_change() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE previous_status text; event_kind text; r_id uuid; actor text;
BEGIN
  actor=nullif(current_setting('logistica.actor_subject',true),'');
  IF TG_OP='UPDATE' THEN previous_status=OLD.status; END IF;
  event_kind=CASE WHEN TG_OP='INSERT' THEN 'creado' WHEN previous_status<>NEW.status THEN 'estado_cambiado' ELSE 'datos_actualizados' END;
  IF TG_TABLE_NAME='orders' THEN
    SELECT route_id INTO r_id FROM route_stops WHERE order_id=NEW.id AND released_at IS NULL;
    INSERT INTO order_events(order_id,order_version,event_type,from_status,to_status,route_id,actor_subject,source,metadata)
      VALUES(NEW.id,NEW.version,event_kind,previous_status,NEW.status,r_id,actor,
             coalesce(nullif(current_setting('logistica.source',true),''),'system'),
             jsonb_build_object('zoneId',NEW.zone_id,'deliveryDate',NEW.delivery_date));
    INSERT INTO outbox_events(order_id,aggregate_version,event_type,payload)
      VALUES(NEW.id,NEW.version,'pedido.'||event_kind,jsonb_build_object('orderId',NEW.id,'version',NEW.version,'status',NEW.status,'routeId',r_id));
  ELSE
    INSERT INTO route_events(route_id,route_version,event_type,from_status,to_status,actor_subject,metadata)
      VALUES(NEW.id,NEW.version,event_kind,previous_status,NEW.status,actor,
             jsonb_build_object('courierId',NEW.courier_id,'capacityLimit',NEW.capacity_limit,'zoneId',NEW.zone_id,'serviceDate',NEW.service_date));
    INSERT INTO outbox_events(route_id,aggregate_version,event_type,payload)
      VALUES(NEW.id,NEW.version,'ruta.'||event_kind,jsonb_build_object('routeId',NEW.id,'version',NEW.version,'status',NEW.status));
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER orders_audit AFTER INSERT OR UPDATE ON orders FOR EACH ROW EXECUTE FUNCTION record_change();
CREATE TRIGGER routes_audit AFTER INSERT OR UPDATE ON routes FOR EACH ROW EXECUTE FUNCTION record_change();
CREATE FUNCTION immutable_history() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN RAISE EXCEPTION 'Historial inmutable' USING ERRCODE='23514'; END $$;
CREATE TRIGGER order_history_guard BEFORE UPDATE OR DELETE ON order_events FOR EACH ROW EXECUTE FUNCTION immutable_history();
CREATE TRIGGER route_history_guard BEFORE UPDATE OR DELETE ON route_events FOR EACH ROW EXECUTE FUNCTION immutable_history();
```

### Archivo `database/migrations/003_commands.sql`

```sql
SET search_path = logistica, pg_catalog;

CREATE FUNCTION create_zone(p_name text) RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE result uuid;
BEGIN INSERT INTO zones(name) VALUES (btrim(p_name)) RETURNING id INTO result; RETURN result; END $$;

CREATE FUNCTION create_order(p_zone uuid,p_address text,p_date date,p_time time,
  p_recipient text DEFAULT NULL,p_phone text DEFAULT NULL,p_notes text DEFAULT NULL)
RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE result uuid;
BEGIN
  IF p_time IS NOT NULL AND extract(second FROM p_time)<>0 THEN RAISE EXCEPTION 'INVALID_DELIVERY_TIME' USING ERRCODE='22007'; END IF;
  IF p_date<(clock_timestamp() AT TIME ZONE 'America/Guayaquil')::date THEN
    RAISE EXCEPTION 'DELIVERY_DATE_IN_PAST' USING ERRCODE='22007';
  END IF;
  PERFORM set_config('logistica.source','web',true);
  PERFORM set_config('logistica.actor_subject','',true);
  INSERT INTO orders(zone_id,delivery_address,delivery_date,delivery_time,recipient_name,recipient_phone,notes)
    VALUES(p_zone,btrim(p_address),p_date,p_time,p_recipient,p_phone,p_notes) RETURNING id INTO result;
  RETURN result;
END $$;

CREATE FUNCTION create_courier(p_name text,p_capacity integer,p_user uuid DEFAULT NULL) RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE result uuid;
BEGIN INSERT INTO couriers(display_name,max_orders_per_trip,user_id) VALUES(p_name,p_capacity,p_user) RETURNING id INTO result; RETURN result; END $$;

CREATE FUNCTION set_courier_availability(p_id uuid,p_available boolean) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
BEGIN UPDATE couriers SET is_available=p_available WHERE id=p_id; IF NOT FOUND THEN RAISE EXCEPTION 'COURIER_NOT_FOUND' USING ERRCODE='P0002'; END IF; END $$;

CREATE FUNCTION create_route(p_zone uuid,p_date date,p_capacity integer,p_algorithm text DEFAULT 'zona_hora_v1') RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE result uuid;
BEGIN
  PERFORM id FROM zones WHERE id=p_zone AND is_active FOR SHARE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ZONE_NOT_FOUND_OR_INACTIVE' USING ERRCODE='23503'; END IF;
  INSERT INTO routes(zone_id,service_date,capacity_limit,algorithm_version) VALUES(p_zone,p_date,p_capacity,p_algorithm) RETURNING id INTO result;
  RETURN result;
END $$;

CREATE FUNCTION add_order_to_route(p_route uuid,p_order uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE r routes; o orders; pos bigint;
BEGIN
  SELECT * INTO r FROM routes WHERE id=p_route FOR UPDATE;
  SELECT * INTO o FROM orders WHERE id=p_order FOR UPDATE;
  IF r.id IS NULL OR o.id IS NULL THEN RAISE EXCEPTION 'ORDER_OR_ROUTE_NOT_FOUND' USING ERRCODE='P0002'; END IF;
  IF o.status<>'pendiente' THEN RAISE EXCEPTION 'ORDER_ALREADY_ASSIGNED' USING ERRCODE='23514'; END IF;
  SELECT coalesce(max(position),0)+1 INTO pos FROM route_stops WHERE route_id=p_route AND released_at IS NULL;
  INSERT INTO route_stops(route_id,order_id,position) VALUES(p_route,p_order,pos);
  UPDATE orders SET status='asignado_a_ruta' WHERE id=p_order;
  UPDATE routes SET updated_at=clock_timestamp() WHERE id=p_route;
END $$;

CREATE FUNCTION assign_route(p_route uuid,p_courier uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE c couriers; r routes; n integer;
BEGIN
  SELECT * INTO c FROM couriers WHERE id=p_courier FOR UPDATE;
  SELECT * INTO r FROM routes WHERE id=p_route FOR UPDATE;
  IF c.id IS NULL OR r.id IS NULL THEN RAISE EXCEPTION 'COURIER_OR_ROUTE_NOT_FOUND' USING ERRCODE='P0002'; END IF;
  IF r.status NOT IN ('planificada','asignada') OR NOT c.is_enabled OR NOT c.is_available THEN RAISE EXCEPTION 'COURIER_OR_ROUTE_NOT_ELIGIBLE' USING ERRCODE='23514'; END IF;
  IF c.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM app_users WHERE id=c.user_id AND is_active AND role='repartidor') THEN
    RAISE EXCEPTION 'INACTIVE_COURIER_USER' USING ERRCODE='23514';
  END IF;
  SELECT count(*) INTO n FROM route_stops WHERE route_id=r.id AND released_at IS NULL;
  IF n=0 OR n>least(r.capacity_limit,c.max_orders_per_trip) THEN RAISE EXCEPTION 'COURIER_CAPACITY_EXCEEDED_OR_EMPTY_ROUTE' USING ERRCODE='23514'; END IF;
  UPDATE routes SET courier_id=c.id,capacity_limit=least(capacity_limit,c.max_orders_per_trip),status='asignada',assigned_at=clock_timestamp() WHERE id=r.id;
END $$;

CREATE FUNCTION move_order(p_order uuid,p_destination uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE original uuid; o orders; pos bigint;
BEGIN
  SELECT route_id INTO original FROM route_stops WHERE order_id=p_order AND released_at IS NULL;
  IF original IS NULL OR original=p_destination THEN RAISE EXCEPTION 'INVALID_ROUTE_MOVE' USING ERRCODE='23514'; END IF;
  PERFORM id FROM routes WHERE id IN (original,p_destination) ORDER BY id FOR UPDATE;
  IF NOT EXISTS (SELECT 1 FROM routes WHERE id=original AND status IN ('planificada','asignada')) THEN
    RAISE EXCEPTION 'SOURCE_ROUTE_ALREADY_STARTED' USING ERRCODE='23514';
  END IF;
  SELECT * INTO o FROM orders WHERE id=p_order FOR UPDATE;
  IF o.status<>'asignado_a_ruta' OR NOT EXISTS (SELECT 1 FROM route_stops WHERE order_id=p_order AND route_id=original AND released_at IS NULL) THEN
    RAISE EXCEPTION 'STALE_OR_PICKED_UP_ORDER' USING ERRCODE='40001';
  END IF;
  UPDATE route_stops SET released_at=clock_timestamp(),release_reason='reasignacion' WHERE order_id=p_order AND released_at IS NULL;
  SELECT coalesce(max(position),0)+1 INTO pos FROM route_stops WHERE route_id=p_destination AND released_at IS NULL;
  INSERT INTO route_stops(route_id,order_id,position) VALUES(p_destination,p_order,pos);
  UPDATE orders SET updated_at=clock_timestamp() WHERE id=p_order;
  UPDATE routes SET status=CASE WHEN id=original AND status='asignada' AND NOT EXISTS (
    SELECT 1 FROM route_stops WHERE route_id=original AND released_at IS NULL
  ) THEN 'cancelada' ELSE status END,updated_at=clock_timestamp() WHERE id IN (original,p_destination);
END $$;

CREATE FUNCTION reorder_route(p_route uuid,p_orders uuid[]) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE n integer; shift bigint;
BEGIN
  PERFORM id FROM routes WHERE id=p_route AND status IN ('planificada','asignada') FOR UPDATE;
  IF NOT FOUND THEN RAISE EXCEPTION 'ROUTE_NOT_REORDERABLE' USING ERRCODE='23514'; END IF;
  SELECT count(*),coalesce(max(position),0)+coalesce(cardinality(p_orders),0)+1 INTO n,shift FROM route_stops WHERE route_id=p_route AND released_at IS NULL;
  IF p_orders IS NULL OR n<>cardinality(p_orders) OR n<>(SELECT count(DISTINCT x) FROM unnest(p_orders) x) OR EXISTS (
    SELECT 1 FROM unnest(p_orders) x WHERE NOT EXISTS (SELECT 1 FROM route_stops WHERE route_id=p_route AND order_id=x AND released_at IS NULL)
  ) THEN RAISE EXCEPTION 'ORDER_LIST_MISMATCH' USING ERRCODE='23514'; END IF;
  UPDATE route_stops SET position=position+shift WHERE route_id=p_route AND released_at IS NULL;
  UPDATE route_stops s SET position=x.ordinality FROM unnest(p_orders) WITH ORDINALITY x(id,ordinality)
    WHERE s.route_id=p_route AND s.released_at IS NULL AND s.order_id=x.id;
  UPDATE routes SET updated_at=clock_timestamp() WHERE id=p_route;
END $$;

CREATE FUNCTION change_order_status(p_order uuid,p_new_status text,p_expected_version bigint,p_actor uuid) RETURNS bigint
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE r routes; o orders; actor app_users;
BEGIN
  SELECT * INTO actor FROM app_users WHERE id=p_actor AND is_active;
  IF actor.id IS NULL THEN RAISE EXCEPTION 'UNAUTHORIZED_ACTOR' USING ERRCODE='42501'; END IF;
  SELECT x.* INTO r FROM routes x JOIN route_stops s ON s.route_id=x.id WHERE s.order_id=p_order AND s.released_at IS NULL FOR UPDATE OF x;
  SELECT * INTO o FROM orders WHERE id=p_order FOR UPDATE;
  IF r.id IS NULL OR o.id IS NULL OR o.version IS DISTINCT FROM p_expected_version THEN RAISE EXCEPTION 'STALE_ORDER_VERSION_OR_ASSIGNMENT' USING ERRCODE='40001'; END IF;
  IF actor.role='repartidor' AND NOT EXISTS (SELECT 1 FROM couriers WHERE id=r.courier_id AND user_id=p_actor AND is_enabled) THEN
    RAISE EXCEPTION 'ORDER_NOT_OWNED_BY_COURIER' USING ERRCODE='42501';
  END IF;
  IF p_new_status NOT IN ('recogido','en_camino','entregado') OR p_new_status=o.status THEN RAISE EXCEPTION 'INVALID_ORDER_TRANSITION' USING ERRCODE='23514'; END IF;
  PERFORM set_config('logistica.actor_subject',actor.auth_subject,true);
  PERFORM set_config('logistica.source',CASE WHEN actor.role='repartidor' THEN 'mobile' ELSE 'web' END,true);
  IF p_new_status='en_camino' AND o.status='recogido' AND r.status='asignada' THEN
    UPDATE routes SET status='en_curso',started_at=clock_timestamp() WHERE id=r.id;
  END IF;
  UPDATE orders SET status=p_new_status WHERE id=p_order RETURNING version INTO p_expected_version;
  RETURN p_expected_version;
END $$;

CREATE FUNCTION complete_route(p_route uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
BEGIN
  PERFORM id FROM routes WHERE id=p_route AND status='en_curso' FOR UPDATE;
  IF NOT FOUND OR NOT EXISTS (SELECT 1 FROM route_stops WHERE route_id=p_route AND released_at IS NULL) OR EXISTS (
    SELECT 1 FROM route_stops s JOIN orders o ON o.id=s.order_id WHERE s.route_id=p_route AND s.released_at IS NULL AND o.status<>'entregado'
  ) THEN RAISE EXCEPTION 'ROUTE_NOT_COMPLETABLE' USING ERRCODE='23514'; END IF;
  UPDATE routes SET status='completada',completed_at=clock_timestamp() WHERE id=p_route;
  UPDATE route_stops SET released_at=clock_timestamp(),release_reason='ruta_completada' WHERE route_id=p_route AND released_at IS NULL;
END $$;

CREATE FUNCTION cancel_route(p_route uuid) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE item record;
BEGIN
  PERFORM id FROM routes WHERE id=p_route AND status IN ('planificada','asignada') FOR UPDATE;
  IF NOT FOUND OR EXISTS (SELECT 1 FROM route_stops s JOIN orders o ON o.id=s.order_id WHERE s.route_id=p_route AND s.released_at IS NULL AND o.status<>'asignado_a_ruta') THEN
    RAISE EXCEPTION 'ROUTE_NOT_CANCELLABLE_AFTER_PICKUP' USING ERRCODE='23514';
  END IF;
  FOR item IN SELECT order_id FROM route_stops WHERE route_id=p_route AND released_at IS NULL ORDER BY order_id LOOP
    PERFORM id FROM orders WHERE id=item.order_id FOR UPDATE;
    UPDATE route_stops SET released_at=clock_timestamp(),release_reason='ruta_cancelada' WHERE route_id=p_route AND order_id=item.order_id AND released_at IS NULL;
    UPDATE orders SET status='pendiente' WHERE id=item.order_id;
  END LOOP;
  UPDATE routes SET status='cancelada' WHERE id=p_route;
END $$;

CREATE FUNCTION begin_request(p_scope text,p_key uuid,p_payload jsonb) RETURNS operation_requests
LANGUAGE plpgsql AS $$
DECLARE result operation_requests; h text;
BEGIN
  IF p_key IS NULL THEN RAISE EXCEPTION 'IDEMPOTENCY_KEY_REQUIRED' USING ERRCODE='22004'; END IF;
  h=encode(sha256(convert_to(p_payload::text,'UTF8')),'hex');
  INSERT INTO operation_requests(scope,idempotency_key,request_hash,expires_at)
    VALUES(p_scope,p_key,h,clock_timestamp()+interval '7 days') ON CONFLICT(scope,idempotency_key) DO NOTHING RETURNING * INTO result;
  IF result.id IS NULL THEN
    SELECT * INTO result FROM operation_requests WHERE scope=p_scope AND idempotency_key=p_key FOR UPDATE;
    IF result.request_hash<>h THEN RAISE EXCEPTION 'IDEMPOTENCY_PAYLOAD_CONFLICT' USING ERRCODE='23514'; END IF;
    IF result.status<>'completada' THEN RAISE EXCEPTION 'OPERATION_NOT_FINISHED' USING ERRCODE='55P03'; END IF;
  END IF;
  RETURN result;
END $$;
CREATE FUNCTION finish_request(p_id uuid,p_result jsonb) RETURNS void LANGUAGE sql AS $$
  UPDATE operation_requests SET status='completada',response_code=200,response_body=p_result WHERE id=p_id;
$$;

CREATE FUNCTION generate_routes(p_date date,p_capacity integer,p_key uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE op operation_requests; z record; item record; current_route uuid; used integer; result jsonb='[]';
BEGIN
  IF p_date IS NULL OR p_capacity IS NULL OR p_capacity<1 THEN RAISE EXCEPTION 'INVALID_PLAN_PARAMETERS' USING ERRCODE='22023'; END IF;
  op=begin_request('plan:'||p_date::text,p_key,jsonb_build_object('date',p_date,'capacity',p_capacity));
  IF op.status='completada' THEN RETURN op.response_body; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('plan:'||p_date::text,0));
  FOR z IN SELECT id FROM zones WHERE is_active ORDER BY id LOOP
    current_route=NULL;used=0;
    FOR item IN SELECT id FROM orders WHERE zone_id=z.id AND delivery_date=p_date AND status='pendiente' ORDER BY delivery_time,id FOR UPDATE SKIP LOCKED LOOP
      IF current_route IS NULL OR used=p_capacity THEN
        current_route=create_route(z.id,p_date,p_capacity); used=0;
        result=result||jsonb_build_array(current_route);
      END IF;
      PERFORM add_order_to_route(current_route,item.id); used=used+1;
    END LOOP;
  END LOOP;
  result=jsonb_build_object('routeIds',result,'date',p_date);
  PERFORM finish_request(op.id,result); RETURN result;
END $$;

CREATE FUNCTION place_late_order(p_order uuid,p_capacity integer,p_key uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE op operation_requests; o orders; r_id uuid; c couriers; result jsonb;
BEGIN
  IF p_capacity IS NULL OR p_capacity<1 THEN RAISE EXCEPTION 'INVALID_CAPACITY' USING ERRCODE='22023'; END IF;
  op=begin_request('late:'||p_order::text,p_key,jsonb_build_object('orderId',p_order,'capacity',p_capacity));
  IF op.status='completada' THEN RETURN op.response_body; END IF;
  SELECT * INTO o FROM orders WHERE id=p_order;
  IF o.id IS NULL THEN RAISE EXCEPTION 'ORDER_NOT_FOUND' USING ERRCODE='P0002'; END IF;
  PERFORM pg_advisory_xact_lock(hashtextextended('plan:'||o.delivery_date::text,0));
  IF o.status<>'pendiente' THEN RAISE EXCEPTION 'ORDER_ALREADY_ASSIGNED' USING ERRCODE='23514'; END IF;
  SELECT r.id INTO r_id FROM routes r WHERE r.zone_id=o.zone_id AND r.service_date=o.delivery_date AND r.status IN ('planificada','asignada')
    AND (SELECT count(*) FROM route_stops WHERE route_id=r.id AND released_at IS NULL)<r.capacity_limit
    ORDER BY r.created_at,r.id LIMIT 1 FOR UPDATE OF r SKIP LOCKED;
  IF r_id IS NULL THEN
    SELECT * INTO c FROM couriers x WHERE x.is_enabled AND x.is_available AND NOT EXISTS (
      SELECT 1 FROM routes WHERE courier_id=x.id AND status IN ('asignada','en_curso')
    ) ORDER BY x.id LIMIT 1 FOR UPDATE OF x SKIP LOCKED;
    IF c.id IS NULL THEN
      result=jsonb_build_object('status','pendiente','reason','NO_AVAILABLE_COURIER','orderId',p_order);
      PERFORM finish_request(op.id,result); RETURN result;
    END IF;
    r_id=create_route(o.zone_id,o.delivery_date,least(p_capacity,c.max_orders_per_trip));
    PERFORM add_order_to_route(r_id,p_order); PERFORM assign_route(r_id,c.id);
  ELSE PERFORM add_order_to_route(r_id,p_order);
  END IF;
  result=jsonb_build_object('status','asignado_a_ruta','routeId',r_id,'orderId',p_order);
  PERFORM finish_request(op.id,result); RETURN result;
END $$;

CREATE FUNCTION change_status_once(p_order uuid,p_status text,p_version bigint,p_actor uuid,p_key uuid) RETURNS jsonb
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
DECLARE op operation_requests; result jsonb; v bigint;
BEGIN
  IF p_actor IS NULL OR NOT EXISTS (SELECT 1 FROM app_users WHERE id=p_actor AND is_active) THEN RAISE EXCEPTION 'UNAUTHORIZED_ACTOR' USING ERRCODE='42501'; END IF;
  op=begin_request('status:'||p_actor::text||':'||p_order::text,p_key,jsonb_build_object('orderId',p_order,'status',p_status,'version',p_version));
  IF op.status='completada' THEN RETURN op.response_body; END IF;
  v=change_order_status(p_order,p_status,p_version,p_actor);
  result=jsonb_build_object('orderId',p_order,'status',p_status,'version',v);
  PERFORM finish_request(op.id,result); RETURN result;
END $$;

CREATE FUNCTION claim_outbox(p_token uuid,p_limit integer DEFAULT 25) RETURNS SETOF outbox_events
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
BEGIN
  IF p_token IS NULL OR p_limit IS NULL OR p_limit NOT BETWEEN 1 AND 100 THEN RAISE EXCEPTION 'INVALID_CLAIM_PARAMETERS' USING ERRCODE='22023'; END IF;
  RETURN QUERY WITH picked AS (
    SELECT id FROM outbox_events WHERE published_at IS NULL AND next_attempt_at<=clock_timestamp()
      AND (locked_until IS NULL OR locked_until<clock_timestamp()) ORDER BY next_attempt_at,id LIMIT p_limit FOR UPDATE SKIP LOCKED
  ) UPDATE outbox_events e SET locked_by=p_token,locked_until=clock_timestamp()+interval '30 seconds',attempts=e.attempts+1
    FROM picked WHERE e.id=picked.id RETURNING e.*;
END $$;
CREATE FUNCTION acknowledge_outbox(p_id uuid,p_token uuid) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
BEGIN
  UPDATE outbox_events SET published_at=clock_timestamp(),locked_until=NULL,locked_by=NULL
    WHERE id=p_id AND locked_by=p_token AND published_at IS NULL;
  RETURN FOUND;
END $$;
CREATE FUNCTION retry_outbox(p_id uuid,p_token uuid) RETURNS boolean
LANGUAGE plpgsql SECURITY DEFINER SET search_path=logistica,pg_temp AS $$
BEGIN
  UPDATE outbox_events SET next_attempt_at=clock_timestamp()+make_interval(secs=>least(300,power(2,least(attempts,8)))::integer),locked_until=NULL,locked_by=NULL
    WHERE id=p_id AND locked_by=p_token AND published_at IS NULL;
  RETURN FOUND;
END $$;
```

### Archivo `database/migrations/004_permissions.sql`

```sql
REVOKE ALL ON SCHEMA logistica FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA logistica FROM PUBLIC;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA logistica FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA logistica REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
GRANT USAGE ON SCHEMA logistica TO logistica_app,logistica_worker,logistica_readonly;
GRANT SELECT ON logistica.zones,logistica.orders,logistica.couriers,logistica.routes,
  logistica.route_stops,logistica.order_events,logistica.route_events,logistica.app_users,
  logistica.current_route_stops,logistica.route_summary TO logistica_app,logistica_readonly;
GRANT EXECUTE ON FUNCTION
  logistica.create_zone(text),
  logistica.create_order(uuid,text,date,time,text,text,text),
  logistica.create_courier(text,integer,uuid),
  logistica.set_courier_availability(uuid,boolean),
  logistica.create_route(uuid,date,integer,text),
  logistica.add_order_to_route(uuid,uuid),
  logistica.assign_route(uuid,uuid),
  logistica.move_order(uuid,uuid),
  logistica.reorder_route(uuid,uuid[]),
  logistica.change_order_status(uuid,text,bigint,uuid),
  logistica.complete_route(uuid),
  logistica.cancel_route(uuid),
  logistica.generate_routes(date,integer,uuid),
  logistica.place_late_order(uuid,integer,uuid),
  logistica.change_status_once(uuid,text,bigint,uuid,uuid)
TO logistica_app;
GRANT EXECUTE ON FUNCTION logistica.claim_outbox(uuid,integer),
  logistica.acknowledge_outbox(uuid,uuid),logistica.retry_outbox(uuid,uuid)
TO logistica_worker;
ALTER ROLE logistica_app SET search_path=logistica,pg_catalog;
ALTER ROLE logistica_worker SET search_path=logistica,pg_catalog;
ALTER ROLE logistica_readonly SET search_path=logistica,pg_catalog;
ALTER ROLE logistica_app SET statement_timeout='15s';
ALTER ROLE logistica_app SET lock_timeout='5s';
ALTER ROLE logistica_app SET idle_in_transaction_session_timeout='30s';
ALTER ROLE logistica_worker SET statement_timeout='15s';
```

### Archivo `database/seeds/demo.sql`

```sql
\set ON_ERROR_STOP on
BEGIN;
SET search_path=logistica,pg_catalog;
INSERT INTO app_users(id,auth_subject,role) VALUES
 ('30000000-0000-4000-8000-000000000001','demo-personal','personal'),
 ('30000000-0000-4000-8000-000000000002','demo-repartidor-1','repartidor'),
 ('30000000-0000-4000-8000-000000000003','demo-repartidor-2','repartidor') ON CONFLICT(id) DO NOTHING;
INSERT INTO zones(id,name) VALUES
 ('10000000-0000-4000-8000-000000000001','Centro'),
 ('10000000-0000-4000-8000-000000000002','Norte'),
 ('10000000-0000-4000-8000-000000000003','Sur') ON CONFLICT(id) DO NOTHING;
INSERT INTO couriers(id,user_id,display_name,is_available,max_orders_per_trip) VALUES
 ('40000000-0000-4000-8000-000000000001','30000000-0000-4000-8000-000000000002','Repartidor Demo 1',true,4),
 ('40000000-0000-4000-8000-000000000002','30000000-0000-4000-8000-000000000003','Repartidor Demo 2',true,4)
 ON CONFLICT(id) DO NOTHING;
-- Fixture determinista de S1: dos pedidos por cada combinacion zona/fecha.
INSERT INTO orders(id,zone_id,delivery_address,delivery_date,delivery_time,created_at,updated_at)
SELECT ('20000000-0000-4000-8000-'||lpad(n::text,12,'0'))::uuid,
       ('10000000-0000-4000-8000-'||lpad((((n-1)/4)+1)::text,12,'0'))::uuid,
       'Calle Ficticia '||n,
       CASE WHEN ((n-1)%4)<2 THEN date '2026-10-20' ELSE date '2026-10-26' END,
       time '10:00'+((n-1)%2)*interval '1 hour',
       timestamptz '2026-10-19 14:00:00+00',timestamptz '2026-10-19 14:00:00+00'
FROM generate_series(1,12) n ON CONFLICT(id) DO NOTHING;
COMMIT;
SELECT 'Seed demo aplicado; no modifica filas ya existentes' AS resultado;
```

### Archivo `database/tests/integration.sql`

```sql
\set ON_ERROR_STOP on
BEGIN;
SET search_path=logistica,pg_catalog;
CREATE FUNCTION pg_temp.check_true(value boolean,message text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN IF value IS DISTINCT FROM true THEN RAISE EXCEPTION 'TEST_FAILED: %',message; END IF; END $$;
CREATE FUNCTION pg_temp.expect_error(command text,expected_state text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  BEGIN EXECUTE command;
  EXCEPTION WHEN OTHERS THEN
    IF SQLSTATE=expected_state THEN RETURN; END IF;
    RAISE EXCEPTION 'TEST_FAILED: esperado %, recibido %: %',expected_state,SQLSTATE,SQLERRM;
  END;
  RAISE EXCEPTION 'TEST_FAILED: se esperaba rechazo de %',command;
END $$;
DO $$
DECLARE z uuid; o1 uuid; o2 uuid; o3 uuid; r1 uuid; r2 uuid; c uuid; actor uuid; v bigint; result jsonb; again jsonb; key uuid;
BEGIN
  z=create_zone('Prueba');
  PERFORM pg_temp.expect_error($q$SELECT create_zone('   ')$q$,'23514');
  PERFORM pg_temp.expect_error(format('SELECT create_order(%L,%L,CURRENT_DATE+2,time %L)',gen_random_uuid(),'Dir','10:00'),'23503');
  PERFORM pg_temp.expect_error(format('SELECT create_order(%L,%L,CURRENT_DATE-2,time %L)',z,'Dir','10:00'),'22007');
  PERFORM pg_temp.expect_error(format('SELECT create_order(%L,%L,CURRENT_DATE+2,time %L)',z,'Dir','24:00'),'23514');
  PERFORM pg_temp.expect_error(format('SELECT create_order(%L,%L,CURRENT_DATE+2,time %L)',z,'Dir','10:00:01'),'22007');
  o1=create_order(z,'Dir 1',CURRENT_DATE+2,time '10:00');
  o2=create_order(z,'Dir 2',CURRENT_DATE+2,time '11:00');
  o3=create_order(z,'Dir 3',CURRENT_DATE+3,time '12:00');
  PERFORM pg_temp.check_true((SELECT status='pendiente' AND delivery_date=CURRENT_DATE+2 FROM orders WHERE id=o1),'fecha/estado inicial');
  r1=create_route(z,CURRENT_DATE+2,1); r2=create_route(z,CURRENT_DATE+2,1);
  PERFORM add_order_to_route(r1,o1);
  PERFORM pg_temp.expect_error(format('SELECT add_order_to_route(%L,%L)',r1,o2),'23514');
  PERFORM pg_temp.check_true((SELECT status='pendiente' FROM orders WHERE id=o2),'rechazo no escribe estado');
  PERFORM pg_temp.expect_error(format('SELECT add_order_to_route(%L,%L)',r2,o3),'23514');
  PERFORM add_order_to_route(r2,o2);
  PERFORM pg_temp.expect_error(format('SELECT move_order(%L,%L)',o1,r2),'23514');
  PERFORM pg_temp.check_true((SELECT route_id=r1 FROM route_stops WHERE order_id=o1 AND released_at IS NULL),'move fallido revierte origen');
  INSERT INTO app_users(auth_subject,role) VALUES('test-driver','repartidor') RETURNING id INTO actor;
  c=create_courier('Driver',1,actor); PERFORM set_courier_availability(c,true);
  PERFORM assign_route(r1,c);
  PERFORM pg_temp.expect_error(format('SELECT assign_route(%L,%L)',r2,c),'23505');
  SELECT version INTO v FROM orders WHERE id=o1;
  PERFORM pg_temp.expect_error(format('SELECT change_order_status(%L,%L,%s,%L)',o1,'entregado',v,actor),'23514');
  key=gen_random_uuid();
  result=change_status_once(o1,'recogido',v,actor,key);
  again=change_status_once(o1,'recogido',v,actor,key);
  PERFORM pg_temp.check_true(result=again,'idempotencia movil');
  PERFORM pg_temp.expect_error(format('SELECT change_status_once(%L,%L,%s,%L,%L)',o1,'en_camino',v,actor,key),'23514');
  SELECT version INTO v FROM orders WHERE id=o1;
  v=change_order_status(o1,'en_camino',v,actor);
  v=change_order_status(o1,'entregado',v,actor);
  PERFORM pg_temp.check_true((SELECT occupied_slots=1 AND remaining_slots=0 FROM route_summary WHERE id=r1),'entregado conserva cupo');
  PERFORM complete_route(r1);
  PERFORM pg_temp.check_true(NOT EXISTS(SELECT 1 FROM route_stops WHERE route_id=r1 AND released_at IS NULL),'cierre libera pertenencia');
  PERFORM assign_route(r2,c);
  PERFORM cancel_route(r2);
  PERFORM pg_temp.check_true((SELECT status='pendiente' FROM orders WHERE id=o2),'cancelar devuelve pendiente');
  key=gen_random_uuid(); result=generate_routes(CURRENT_DATE+3,2,key); again=generate_routes(CURRENT_DATE+3,2,key);
  PERFORM pg_temp.check_true(result=again AND jsonb_array_length(result->'routeIds')=1,'planificacion idempotente');
  PERFORM pg_temp.check_true((SELECT count(*)=count(DISTINCT order_id) FROM route_stops WHERE released_at IS NULL),'pedido vigente unico');
  PERFORM pg_temp.check_true(NOT EXISTS(SELECT 1 FROM orders o WHERE NOT EXISTS(SELECT 1 FROM order_events e WHERE e.order_id=o.id AND e.order_version=o.version)),'estado e historial atomicos');
END $$;
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
SET LOCAL ROLE logistica_app;
SELECT pg_temp.expect_error('INSERT INTO logistica.zones(name) VALUES (''bypass'')','42501');
SELECT pg_temp.expect_error('CREATE TABLE logistica.forbidden(id integer)','42501');
SELECT logistica.create_zone('Zona por funcion autorizada');
RESET ROLE;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
SELECT 'PASS: integridad, capacidad, fecha/zona, transiciones, historial, idempotencia, rollback y privilegios' AS resultado;
```

### Archivo `database/tests/run.sh`

```sh
#!/bin/sh
set -eu
[ "$PGDATABASE" = logistica_test ] || { echo 'Solo se permite la base efimera logistica_test'; exit 1; }
psql -X -v ON_ERROR_STOP=1 -f /workspace/database/tests/integration.sql
# Carrera real: dos conexiones al ultimo cupo; A mantiene el lock hasta confirmar.
psql -X -v ON_ERROR_STOP=1 <<'SQL'
INSERT INTO logistica.zones(id,name) VALUES ('90000000-0000-4000-8000-000000000001','Carrera');
INSERT INTO logistica.orders(id,zone_id,delivery_address,delivery_date,delivery_time) VALUES
 ('91000000-0000-4000-8000-000000000001','90000000-0000-4000-8000-000000000001','A',CURRENT_DATE+1,'10:00'),
 ('91000000-0000-4000-8000-000000000002','90000000-0000-4000-8000-000000000001','B',CURRENT_DATE+1,'10:00');
INSERT INTO logistica.routes(id,zone_id,service_date,capacity_limit,algorithm_version) VALUES
 ('92000000-0000-4000-8000-000000000001','90000000-0000-4000-8000-000000000001',CURRENT_DATE+1,1,'test');
SQL
psql -X -v ON_ERROR_STOP=1 >/tmp/race-a.log 2>&1 <<'SQL' &
BEGIN;
SELECT logistica.add_order_to_route('92000000-0000-4000-8000-000000000001','91000000-0000-4000-8000-000000000001');
\! touch /tmp/route-lock-ready
SELECT pg_sleep(2);
COMMIT;
SQL
first_pid=$!
i=0
until [ -f /tmp/route-lock-ready ]; do
  i=$((i+1)); [ "$i" -lt 100 ] || { cat /tmp/race-a.log; exit 1; }; sleep 0.1
done
if psql -X -v ON_ERROR_STOP=1 >/tmp/race-b.log 2>&1 <<'SQL'
SELECT logistica.add_order_to_route('92000000-0000-4000-8000-000000000001','91000000-0000-4000-8000-000000000002');
SQL
then echo 'FAIL: dos solicitudes consumieron el ultimo cupo'; exit 1; fi
wait "$first_pid"
grep -q ROUTE_CAPACITY_EXCEEDED /tmp/race-b.log || { cat /tmp/race-b.log; exit 1; }
psql -X -v ON_ERROR_STOP=1 <<'SQL'
DO $$ BEGIN
  IF (SELECT count(*) FROM logistica.route_stops WHERE route_id='92000000-0000-4000-8000-000000000001' AND released_at IS NULL)<>1 OR
     (SELECT status FROM logistica.orders WHERE id='91000000-0000-4000-8000-000000000002')<>'pendiente' THEN
    RAISE EXCEPTION 'FAIL: integridad tras carrera';
  END IF;
END $$;
SELECT 'PASS: concurrencia real al ultimo cupo, sin perdida ni sobrecapacidad' AS resultado;
SQL
```

### Archivo `.gitignore`

```gitignore
.env
database/backups/*
!database/backups/.gitkeep
database/test-results/*
!database/test-results/.gitkeep
tmp/
```

### Archivo `.gitattributes`

```gitattributes
*.sh text eol=lf
*.sql text eol=lf
*.yaml text eol=lf
*.ps1 text eol=crlf
```
