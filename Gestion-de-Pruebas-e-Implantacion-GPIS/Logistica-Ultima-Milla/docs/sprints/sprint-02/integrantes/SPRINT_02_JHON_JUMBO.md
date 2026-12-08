# Sprint 02 · Jhon Jumbo · Repartidores y asignación

**Planificación: 27/10/2026. Duración propuesta: una semana, D1–D5, sin fecha de inicio impuesta.** Capacidad: 15 h de tareas + 2 h de eventos + 3 h de reserva por persona, a confirmar en Planning. Las horas incluyen implementación, pruebas, revisión y documentación. Estado inicial: Por hacer / No ejecutado.

## 1. Base disponible y trabajo independiente

Backend recibido: `c8b191a1827d7ca3f38cbe324f858db8cb3d04c8`. Frontend recibido: `bd1ccfde90ac661957ab602118aa1b6c77746368`. Son las correcciones publicadas en `fix/sprint-01-review`. El 27/10/2026 main todavía contiene el inicio y develop no incorpora estas correcciones. Existe evidencia histórica local de los seis casos S1 aprobados, pero merge, CI remoto y aceptación formal siguen pendientes. No se ejecutaron de nuevo esas pruebas para elaborar este plan.

Trabaja en una rama propia desde la revisión recibida que corresponda, sin esperar a que se integre otra rama. No cambies la rama de otra persona. Si abres PR antes del merge de S1, usa como base la revisión corregida para mostrar solo tus cambios S2; la promoción final se coordina aparte.

Prerrequisitos existentes: Node 24.x desde 24.11 y menor que 25, npm 11, Docker Linux y paquete DB original por DATABASE_PACKAGE_DIR. Backend contiene `.ci/database-package.zip` y su manifiesto; SHA-256 del paquete: `334adc39ffc1c0c7771a9565d4c1b0469c9c63f184d3f2c3b88a09be34e48703`. Reutiliza extracción y harness existentes, sin otra cadena de migraciones. Cada ejecución usa su destino temporal autorizado; no tocar datos de desarrollo.

**Tus tareas solo dependen de tu propia secuencia y de esta base ya disponible.** No esperas un endpoint, contrato, fixture, PR, revisión o informe nuevo de otro compañero para producir y comprobar tu entrega. La revisión por pares y la integración final se conservan como actividades del equipo, sin convertirse en un bloqueo para empezar.

## 2. Reglas generales

- Backend Node/Express/Prisma/PostgreSQL y frontend React/Vite son repositorios separados, con configuración y lockfiles propios. Los prefijos backend/ y frontend/ identifican la raíz correspondiente; no son carpetas de un monorepo ni obligan a clonar juntos.
- Clean Architecture y SOLID: Domain tiene reglas puras; Application usa puertos mínimos; Infrastructure adapta SQL/HTTP; Presentation recibe casos de uso; Bootstrap construye dependencias. Sin ciclos ni framework/ORM/SQL/IO en el núcleo o adaptadores concretos dentro de presentación.
- TypeScript estricto, consultas parametrizadas, errores explícitos y mappers. No exponer secretos, SQLSTATE ni datos personales. Día de entrega YYYY-MM-DD y hora HH:mm en America/Guayaquil; auditoría como instantes UTC.
- Un propietario por archivo. Reutilizar clientes, contratos y fixtures existentes. No modificar el paquete SQL, permisos, manifiesto DB, lockfiles o workflows comunes para terminar una historia. Las funciones SQL existentes son defensas persistentes; las políticas también deben estar explícitas en el núcleo.
- No añadir ni exigir pruebas unitarias nuevas en S2. La aceptación se hará por integración real, sistema, estático y rendimiento según tu alcance. No retirar suites heredadas ni presentar mocks como evidencia de PostgreSQL.
- No rehacer zonas, registro o filtros ya existentes. Móvil, cambios de estado, pedidos tardíos dentro de rutas, mapas y autenticación nueva quedan fuera de esta semana. No crear UI de rutas que espere endpoints nuevos de otro compañero.
- Los problemas históricos de CI remoto/secretos se registran, sin inventar aprobación. Sus correcciones administrativas y el merge pendiente de S1 no son tareas bloqueantes de esta asignación.

## Historias y resultados

**HU-REP-01:** como personal del negocio, quiero registrar repartidores, su capacidad y disponibilidad para identificar quién puede realizar una salida.

**HU-ASG-01:** como personal del negocio, quiero asignar una ruta preparada a un repartidor elegible sin superar capacidad ni reservarlo dos veces.

Entregar alta/listado/disponibilidad, asignación y consulta de ruta asignada. Las rutas de tus pruebas se preparan con SQL existente; no necesitas la API Routes de Cristian. No implementar generación, autenticación, móvil ni edición/eliminación de repartidores.

## Contrato cerrado para tu módulo

| Operación | Entrada | Respuesta |
|---|---|---|
| POST /couriers | displayName no vacío y maxOrdersPerTrip entero positivo | 201 repartidor |
| GET /couriers | available boolean opcional; limit 1–100, defecto 25; offset >= 0 | 200 items, limit y offset; orden estable por ID |
| PATCH /couriers/{id}/availability | isAvailable boolean | 200 repartidor actualizado; 404 si no existe |
| POST /courier-assignments | routeId UUID y courierId UUID | 200 routeId, courierId y status asignada |
| GET /couriers/{id}/route | UUID | 200 item null si existe sin ruta activa; con ruta devuelve item; 404 si no existe repartidor |

Repartidor: id, displayName, maxOrdersPerTrip, isEnabled, isAvailable, createdAt y updatedAt. La ruta consultada contiene routeId, zoneId, serviceDate, status y stops con orderId, position, deliveryAddress, deliveryTime y status. Es una proyección propia, no importa DTO del módulo nuevo Routes.

Reutilizar create_courier(name,capacity,NULL), set_courier_availability(id,bool) y assign_route(routeId,courierId) existentes. El alta inicia no disponible conforme al esquema. available=true significa elegible: habilitado, disponible y sin ruta asignada/en curso. isAvailable por sí solo no elimina la reserva activa. No agregar unicidad de nombre que el SQL no exige ni crear una tabla de asignaciones: la relación existe en routes.courier_id.

Sobre de errores previo: 400 VALIDATION_ERROR, 404 COURIER_NOT_FOUND/ROUTE_NOT_FOUND, 409 DATA_CONFLICT para no elegible/capacidad/reserva y 503 PERSISTENCE_UNAVAILABLE. No reintentar ciegamente una asignación incierta: consultar el estado antes de repetir, pues la función no promete idempotencia de una nueva solicitud.

## Archivos exclusivos y composición

- backend/src/modules/couriers/**: capas del módulo y factory pública.
- backend/src/bootstrap/sprint02/couriers.server.ts: entrada propia/factory; puerto 3012 por S2_COURIERS_PORT; listen separado.
- backend/test/integration/sprint02/couriers.integration.test.ts y couriers.fixture.ts.
- backend/docs/contracts/sprint-02/couriers.openapi.yaml y backend/docs/sprint-02/jhon.md.

Usar createApp/routers y fábrica Prisma recibidos. Tus fixtures crean rutas/paradas con create_route/add_order_to_route o generate_routes existentes; no llaman POST /route-plans ni importan archivos de Cristian. La carrera usa peticiones HTTP concurrentes y conexiones PostgreSQL reales.

No modificar Routes, bootstrap común, OpenAPI raíz, scripts de DB, package.json, lockfile ni workflows. El fragmento contiene solo tus paths. La futura unión de factories/fragmentos es integración posterior, no una dependencia de desarrollo o aceptación individual.

## Subtareas y secuencia propia

- [ ] **S2-J01 · Definir fragmento OpenAPI de repartidores/asignación conforme a esta guía** (1 h; D1).
- [ ] **S2-J02 · Implementar dominio/casos/puertos y adaptador de alta/listado/disponibilidad** (3 h; D1–D2).
- [ ] **S2-J03 · Implementar asignación atómica y consulta de ruta sin importar Routes** (3 h; D2–D3).
- [ ] **S2-J04 · Crear HTTP y composición autónoma de Couriers en los archivos exclusivos** (3 h; D3).
- [ ] **S2-J05 · Ejecutar S2-CP-002/003 con fixtures SQL propias y carrera real de asignación** (4 h; D3–D4).
- [ ] **S2-J06 · Corregir hallazgos y entregar guía y evidencia estática S2-CP-008 de Couriers** (1 h; D5).

**Total: 15 h.** Pruebas y correcciones incluidas; las dependencias son solo de tus pasos anteriores y de la base recibida.

## Pruebas de tu entrega

### S2-CP-002 · Integración

**Requisito del enunciado:** Alta y disponibilidad de repartidores.

**Datos:** Alta válida e inválida; repartidor disponible y variante con ruta activa preparada por SQL existente.

**Procedimiento:** Registrar/listar por HTTP, cambiar disponibilidad y consultar elegibilidad.

**Esperado:** Datos válidos persistidos, inválidos rechazados; solo es elegible quien esté habilitado, disponible y sin ruta activa.

**Herramienta:** Jest + Supertest + PostgreSQL real.

### S2-CP-003 · Integración

**Requisito del enunciado:** Asignación con capacidad y prevención de reserva simultánea.

**Datos:** Dos rutas preparadas con funciones SQL existentes; un repartidor elegible y variante de cupo insuficiente.

**Procedimiento:** Asignar y consultar por HTTP; ejecutar dos asignaciones concurrentes reales para el mismo repartidor; revisar DB.

**Esperado:** Asignación válida; rechazos de no disponible/cupo; en la carrera solo una ruta queda activa, sin cambios parciales en la rechazada.

**Herramienta:** Jest + Supertest + PostgreSQL real.

Producir también tu evidencia propia **S2-CP-008** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, entorno, commit, datos, esperado/obtenido, reporte y defecto. Las variantes no son nuevos casos. No esperar un reporte nuevo de otro compañero.

## Reproducción

Desde backend con el paquete y destino de pruebas autorizados ya disponibles:

```powershell
npm ci
npm run typecheck
npm run typecheck:test
npm run lint
npm run build
node --env-file-if-exists=.env scripts/run-postgres-integration.mjs -- node --experimental-vm-modules node_modules/jest/bin/jest.js --config jest.integration.config.js --runInBand --runTestsByPath test/integration/sprint02/couriers.integration.test.ts
```

El test y la entry sprint02 se crean en tus subtareas. El harness trae el SQL completo y no requiere código S2 ajeno. Para demo con destino aprobado: `node --env-file-if-exists=.env --import=tsx src/bootstrap/sprint02/couriers.server.ts`.

## Cierre de tu entrega

- Entregar rama/PR con cambios propios, ejecución reproducible y reporte de resultados y hallazgos. Este plan no acredita código implementado ni pruebas aprobadas.
- No editar los archivos comunes excluidos de tu alcance ni quitar reglas, errores o umbrales para aparentar cumplimiento. Si hay un defecto previo, registrar evidencia y alcance; no convertir un nuevo cambio de otro integrante en dependencia de tu historia.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para imprevistos; no agregar funciones para consumirla.
- La entrega individual debe poder demostrarse sin el código nuevo de otro integrante. La revisión humana y promoción conjunta siguen pendientes hasta realizarlas; no se aprueban automáticamente por terminar esta guía.
