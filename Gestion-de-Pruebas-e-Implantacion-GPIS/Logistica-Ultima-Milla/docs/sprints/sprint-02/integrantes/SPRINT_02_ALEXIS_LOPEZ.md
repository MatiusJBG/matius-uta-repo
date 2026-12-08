# Sprint 02 · Alexis López · Consulta detallada de pedidos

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

**HU-CON-01:** como personal del negocio, quiero abrir el detalle de un pedido y volver a mi consulta sin perder filtros para revisar sus datos de entrega de forma consistente.

Listado, filtros fecha/zona y registro ya existen en S1 corregido: no rehacerlos. Extenderlos con detalle por ID y navegación recuperable. No construir UI de rutas/repartidores ni esperar endpoints nuevos de tus compañeros.

## API existente y reglas del cliente

Usar solo GET /zones, GET /orders?deliveryDate=YYYY-MM-DD&zoneId=uuid y GET /orders/{id} del backend fijado. Listados: `{items:[...]}`. Detalle: objeto pedido directo.

Pedido: id, zoneId, deliveryAddress, deliveryDate, deliveryTime, status, createdAt y updatedAt. Respetar día/hora local e instantes UTC; no cambiar estado. Resolver nombre de zona con el catálogo, sin añadirlo como columna persistida.

Añadir getById al puerto/gateway web y un caso de consulta por ID, con ausencia explícita para 404/ORDER_NOT_FOUND. No actualizar OpenAPI hacia un contrato futuro. Una respuesta ausente o fallida no conserva el detalle de otro pedido.

Guardar filtros e identidad seleccionada en la URL (deliveryDate, zoneId y orderId, por ejemplo), mediante URL/History si basta. Al recargar, restaurar pestaña, filtros y detalle; volver al listado conserva la consulta. No instalar un router nuevo ni agregar endpoints para esta historia. El filtro AND sigue ejecutándose en backend, no duplicado en UI.

Bootstrap construye casos/gateways y los inyecta; presentación no conoce HTTP concreto. Reutilizar shared/ui, etiquetas, teclado, foco y estados de carga/vacío/error. La consulta no promete seguimiento en tiempo real.

## Archivos exclusivos

- frontend/src/features/orders/** y sus estilos.
- frontend/src/bootstrap/compose-use-cases.ts y app.tsx para inyectar y montar tus casos/vistas. En S2 eres el único propietario del código frontend; no repites el scaffold de Matías.
- frontend/cypress/e2e/sprint02-order-detail.cy.js y frontend/docs/sprint-02/alexis.md.

No modificar backend, Zones, cliente HTTP común, runners/configuración Cypress, package.json, lockfile, contrato ni workflows. Reutilizar las capacidades existentes. Si aparece un defecto previo, registrarlo; no convertir otro cambio futuro del equipo en dependencia.

## Subtareas y secuencia propia

- [ ] **S2-A01 · Precisar detalle/navegación con GET /orders/{id} y filtros ya disponibles** (1 h; D1).
- [ ] **S2-A02 · Añadir getById y caso de consulta al cliente y componerlos sin cambiar backend** (3 h; D1–D2).
- [ ] **S2-A03 · Implementar detalle accesible con carga/ausencia/error y vuelta al listado** (4 h; D2–D3).
- [ ] **S2-A04 · Conservar filtros/pedido seleccionado en URL y restaurar tras recarga o navegación** (2 h; D3).
- [ ] **S2-A05 · Ejecutar S2-CP-004 con Cypress/API/PostgreSQL reales sobre backend S1 fijado** (4 h; D4).
- [ ] **S2-A06 · Corregir regresiones y entregar guía y análisis S2-CP-008 de tus cambios** (1 h; D5).

**Total: 15 h.** Pruebas y correcciones incluidas; las dependencias son solo de tus pasos anteriores y de la base recibida.

## Pruebas de tu entrega

### S2-CP-004 · Sistema

**Requisito del enunciado:** Consulta web de pedidos y separación de registro/entrega.

**Datos:** Pedido creado por la API S1, filtros existentes y UUID válido inexistente.

**Procedimiento:** Abrir detalle desde listado; recargar/enlazar directamente; volver; comprobar ausencia y conservación de filtros.

**Esperado:** Detalle del ID correcto, fechas/estado conservados, filtros restaurados; ausencia explícita sin datos de otro pedido.

**Herramienta:** Cypress con API S1 y PostgreSQL reales.

Producir también tu evidencia propia **S2-CP-008** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, entorno, commit, datos, esperado/obtenido, reporte y defecto. Las variantes no son nuevos casos. No esperar un reporte nuevo de otro compañero.

## Reproducción

Usar un clon backend exactamente en el SHA recibido, sin commits S2 de Routes/Couriers. Configurar localmente BACKEND_DIR, BACKEND_COMMIT con ese SHA, DATABASE_PACKAGE_DIR y E2E_REPORT_DIR=reports/sprint02/alexis. No versionar rutas personales/secretos. Puedes instalar/compilar por tu cuenta esa revisión recibida sin esperar a otros integrantes.

Desde frontend:

```powershell
npm ci
npm run typecheck
npm run lint
npm run build
npm run test:e2e:system
```

El runner existente valida el contrato, obtiene el ambiente PostgreSQL aislado del harness y descubre cypress/e2e/**/*.cy.js. Incluirá tu spec y regresiones previas; identificar separadamente S2-CP-004 por título/spec, sin contar regresiones como casos nuevos. No interceptar respuestas ni usar backend en memoria para acreditar sistema real.

## Cierre de tu entrega

- Entregar rama/PR con cambios propios, ejecución reproducible y reporte de resultados y hallazgos. Este plan no acredita código implementado ni pruebas aprobadas.
- No editar los archivos comunes excluidos de tu alcance ni quitar reglas, errores o umbrales para aparentar cumplimiento. Si hay un defecto previo, registrar evidencia y alcance; no convertir un nuevo cambio de otro integrante en dependencia de tu historia.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para imprevistos; no agregar funciones para consumirla.
- La entrega individual debe poder demostrarse sin el código nuevo de otro integrante. La revisión humana y promoción conjunta siguen pendientes hasta realizarlas; no se aprueban automáticamente por terminar esta guía.
