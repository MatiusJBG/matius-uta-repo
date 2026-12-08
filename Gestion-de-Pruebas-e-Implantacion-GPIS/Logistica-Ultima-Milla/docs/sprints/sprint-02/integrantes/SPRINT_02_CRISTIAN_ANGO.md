# Sprint 02 · Cristian Ango · Planificación de rutas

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

## Historia y resultado

**HU-RUT-01:** como personal del negocio, quiero generar y consultar rutas por fecha y zona respetando la capacidad por salida para preparar el despacho.

Entregar planificación/listado/detalle por HTTP. No asignar repartidores ni construir una pantalla web. Usar el algoritmo existente zona_hora_v1: agrupación por zona/fecha y orden hora/ID, sin prometer optimización geográfica ni implementar otro algoritmo.

## Contrato cerrado para tu módulo

| Operación | Entrada | Respuesta |
|---|---|---|
| POST /route-plans | Body serviceDate YYYY-MM-DD y capacityLimit entero positivo; cabecera Idempotency-Key UUID | 200 con serviceDate y routeIds (UUID[]) |
| GET /routes | serviceDate/zoneId opcionales; limit 1–100, defecto 25; offset >= 0 | 200 con items, limit y offset; orden estable por ID |
| GET /routes/{id} | UUID | 200 detalle; 404 si no existe |

Ruta: id, zoneId, serviceDate, capacityLimit, status, courierId nullable y occupiedSlots. Detalle añade stops: orderId, position, deliveryAddress, deliveryDate, deliveryTime y status del pedido. La capacidad 4 es ejemplo, no constante global.

Adaptar `logistica.generate_routes(date, capacity, key)`, que ya devuelve `{date, routeIds}`, y las vistas route_summary/current_route_stops. Mapear date a serviceDate. Misma clave/payload conserva resultado; misma clave con payload distinto es 409. Sin pendientes devolver routeIds vacío, sin crear rutas vacías. No editar funciones, tablas ni permisos.

Errores con el sobre previo `{code,message,error:{code,message}}`: 400 VALIDATION_ERROR, 404 ROUTE_NOT_FOUND, 409 DATA_CONFLICT y 503 PERSISTENCE_UNAVAILABLE. Validar tipos/UUID/fecha/capacidad, mapear fallos SQL y no exponerlos. No mezclar día/zona ni asignar dos veces un pedido. Una ruta planificada sin repartidor es una salida válida: no necesitas la API de Jhon.

## Archivos exclusivos y composición

- backend/src/modules/routes/**: dominio, puertos, casos, adaptadores y HTTP.
- backend/src/bootstrap/sprint02/routes.server.ts: entrada propia, factory para Supertest y listen separado; puerto 3011 por defecto mediante S2_ROUTES_PORT local.
- backend/test/integration/sprint02/routes.integration.test.ts y routes.fixture.ts.
- backend/docs/contracts/sprint-02/routes.openapi.yaml y backend/docs/sprint-02/cristian.md.

Reutilizar createApp({webOrigin,routers}) y la fábrica Prisma existentes. La entry conecta solo tu módulo. Las fixtures preparan zonas/pedidos con funciones ya disponibles, sin endpoints S2 ajenos.

No modificar bootstrap común, create-persisted-app.ts, OpenAPI raíz, package.json, lockfile, scripts comunes ni workflows. El fragmento contiene solo tus paths, no una copia completa del contrato. La unión al servidor principal es integración posterior y no condiciona tu demostración autónoma.

## Subtareas y secuencia propia

- [ ] **S2-C01 · Definir fragmento OpenAPI de Routes y ejemplos conforme al contrato de esta guía** (1 h; D1).
- [ ] **S2-C02 · Implementar dominio, puertos y casos de planificación/listado/detalle** (2 h; D1–D2).
- [ ] **S2-C03 · Implementar adaptador Prisma sobre generate_routes y vistas existentes; errores e idempotencia** (4 h; D2–D3).
- [ ] **S2-C04 · Crear HTTP y composición autónoma de Routes en los archivos exclusivos** (3 h; D3).
- [ ] **S2-C05 · Ejecutar S2-CP-001 con HTTP/PostgreSQL reales y fixtures de planificación propias** (4 h; D3–D4).
- [ ] **S2-C06 · Corregir hallazgos y entregar guía y evidencia estática S2-CP-008 de Routes** (1 h; D5).

**Total: 15 h.** Pruebas y correcciones incluidas; las dependencias son solo de tus pasos anteriores y de la base recibida.

## Pruebas de tu entrega

### S2-CP-001 · Integración

**Requisito del enunciado:** Agrupación por zona/fecha y capacidad de rutas.

**Datos:** Dos zonas, dos fechas y cinco pedidos pendientes del mismo grupo con capacidad 4.

**Procedimiento:** Preparar con SQL existente; planificar y consultar por HTTP; repetir misma clave y después una clave nueva sin nuevos pedidos.

**Esperado:** Solo el día solicitado, zonas separadas, rutas 4+1, pedidos no duplicados; misma clave conserva resultado y nueva clave sin pendientes no duplica rutas.

**Herramienta:** Jest + Supertest + PostgreSQL real.

Producir también tu evidencia propia **S2-CP-008** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, entorno, commit, datos, esperado/obtenido, reporte y defecto. Las variantes no son nuevos casos. No esperar un reporte nuevo de otro compañero.

## Reproducción

Con el paquete y destino de pruebas autorizados ya configurados en DATABASE_PACKAGE_DIR, desde backend:

```powershell
npm ci
npm run typecheck
npm run typecheck:test
npm run lint
npm run build
node --env-file-if-exists=.env scripts/run-postgres-integration.mjs -- node --experimental-vm-modules node_modules/jest/bin/jest.js --config jest.integration.config.js --runInBand --runTestsByPath test/integration/sprint02/routes.integration.test.ts
```

El archivo de test y la entry sprint02 son entregables por crear, no archivos ya existentes. El harness recibido crea una base efímera y ejecuta el SQL original; la aceptación llama solo tu módulo. Para una demo propia con destino aprobado: `node --env-file-if-exists=.env --import=tsx src/bootstrap/sprint02/routes.server.ts`.

## Cierre de tu entrega

- Entregar rama/PR con cambios propios, ejecución reproducible y reporte de resultados y hallazgos. Este plan no acredita código implementado ni pruebas aprobadas.
- No editar los archivos comunes excluidos de tu alcance ni quitar reglas, errores o umbrales para aparentar cumplimiento. Si hay un defecto previo, registrar evidencia y alcance; no convertir un nuevo cambio de otro integrante en dependencia de tu historia.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para imprevistos; no agregar funciones para consumirla.
- La entrega individual debe poder demostrarse sin el código nuevo de otro integrante. La revisión humana y promoción conjunta siguen pendientes hasta realizarlas; no se aprueban automáticamente por terminar esta guía.
