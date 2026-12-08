# Sprint 03 · Alexis López · Despacho desde la web

**Planificación: 29/10/2026. Propuesta: una semana, D1–D5, sin fecha de inicio impuesta.** Capacidad: 15 h de tareas + 2 h Scrum + 3 h reserva por persona. Confirmar disponibilidad en Planning. Estado inicial: Por hacer / No ejecutado.

## 1. Dependencia permitida: entregas terminadas del Sprint 2

Este Sprint continúa el trabajo de S2: no se empieza desde main ni desde la base antigua de S1. Recibir los artefactos S2 indicados en tu sección siguiente, con commit completo, contrato, datos y evidencia. Guardar esas revisiones en tu registro de entrega y trabajar sobre una rama propia.

**La dependencia de S2 es obligatoria y previa al Sprint 3; no hay dependencias de trabajo nuevo de otro integrante durante S3.** Si un artefacto S2 necesario no está disponible o no supera su aceptación, registrarlo como prerrequisito pendiente y corregir/replanificar antes de comprometer esta historia. No sustituirlo por un mock, inventar un SHA ni convertir su terminación en una tarea S3 de un compañero.

En la inspección local del 29/10 solo se encontraron los módulos Zones/Orders y las revisiones corregidas de S1; no se acreditó implementación o cierre de S2. Esta es una planificación condicionada a su entrega, no un reporte de que S2 o S3 ya estén aprobados. Cada integrante verifica su base recibida; no se asigna a Matías un paquete nuevo del que deban esperar todos.

## 2. Reglas comunes de desarrollo y pruebas

- Dos repositorios Git: backend y frontend. Los prefijos backend/ y frontend/ identifican la raíz de cada uno, no un monorepo ni carpetas hermanas obligatorias. Cada aplicación conserva su configuración y lockfile.
- Clean Architecture y SOLID: núcleo puro en Domain/Application, puertos mínimos, adaptadores SQL/HTTP en Infrastructure, interfaz en Presentation y composición en Bootstrap. No admitir ciclos, secretos/ORM/IO en el núcleo o infraestructura concreta creada dentro de la UI.
- TypeScript estricto; validar entradas, parametrizar SQL y mapear errores. Reutilizar clientes, contratos, componentes y funciones existentes; no crear esquemas, migraciones, conexiones o algoritmos duplicados.
- PostgreSQL conserva el paquete canónico S2, sus funciones y permisos. API usa rol logistica_app; administración solo para fixtures autorizadas en un entorno aislado. No modificar datos de desarrollo, migraciones aplicadas ni permisos para acomodar un adapter.
- Conservar día de negocio America/Guayaquil, entrega YYYY-MM-DD/HH:mm e instantes de auditoría UTC. No cambiar contratos S2 que otro integrante consumirá congelados.
- S3 no añade ni exige unitarias. Los casos nuevos son integración, sistema web/móvil y análisis estático; no presentar mocks como API/DB real. Las campañas S2 de rendimiento se conservan como línea base, sin repetirlas como trabajo nuevo ni extender su aprobación a código S3 no medido.
- Código/archivo con un solo propietario durante S3. La revisión por pares y el merge final son actividades de aceptación; no condicionan desarrollar y demostrar una entrega individual sin código nuevo ajeno.
- No realizar el despliegue de DB por leer este MD; usar el procedimiento independiente ya recibido y la autorización aplicable al entorno. No incluir comandos de construcción PostgreSQL en estas guías.

## Entregas S2 que debes recibir

- S2-A02/A03/A04/A05: detalle web de pedidos, navegación/filtros y prueba de sistema.
- S2-C03/C04/C05: API Routes de planificación, listado y detalle con su factory/entrada y contrato.
- S2-J02/J03/J04/J05: API Couriers de disponibilidad/asignación y consulta con su factory/entrada y contrato.

Fijar SHA frontend y las revisiones backend S2 que contienen cada API. Si Routes y Couriers aún están en commits diferentes, recibir ambos checkouts inmutables del mismo repositorio backend, sin exigir un merge nuevo. No son un tercer repositorio de producto. Tus endpoints deben existir antes de empezar S3.

## Historias y resultado

**HU-DES-01:** como personal del negocio, quiero generar un plan y revisar sus rutas/paradas desde la web para organizar el despacho.

**HU-DES-02:** como personal del negocio, quiero asignar una ruta a un repartidor elegible y ver el resultado persistido.

No consumir route-moves, late-order-placements, delivery-status-changes ni route-completions del S3 ajeno. No mostrar controles de entrega, reordenación o pedidos tardíos que dependan de esas APIs nuevas.

## Contrato recibido que debes usar

Routes S2: POST /route-plans con serviceDate/capacityLimit e Idempotency-Key UUID devuelve serviceDate/routeIds; GET /routes admite serviceDate/zoneId/limit/offset y devuelve items/limit/offset; GET /routes/{id} devuelve id, zoneId, serviceDate, capacityLimit, status, courierId, occupiedSlots y stops.

Couriers S2: GET /couriers?available=true&limit=25&offset=0 devuelve items/limit/offset; POST /courier-assignments con routeId/courierId devuelve routeId/courierId/status asignada. La API previa conserva GET /zones y registro/consulta de pedidos. Consumir los contratos entregados, no diseñar otra forma JSON en UI.

Componer instancias del cliente HTTP ya existente para las URL públicas VITE_ROUTES_API_BASE_URL y VITE_COURIERS_API_BASE_URL; conservar VITE_API_BASE_URL para el API previo. Por defecto de las demos S2, puertos 3011/3012 y 3000 respectivamente; el entorno de pruebas usa puertos disponibles y CORS configurado a la web real. No hardcodear direcciones de otra máquina ni secretos.

La pantalla usa casos/puertos/gateways propios de Dispatch inyectados desde Bootstrap. Mantener la consulta detallada y URL de pedidos S2 al añadir la navegación nueva. Incluir selección de día/capacidad, listado/detalle de rutas y selector de repartidor elegible; reflejar carga, vacío, conflicto y error sin ocultarlos.

Para generar un plan, conservar la misma clave solo al repetir exactamente una operación incierta; no generar otra clave por un reintento automático. Una operación intencional distinta usa otra clave. Tras asignación incierta, reconsultar antes de repetir; refrescar ruta/elegibles después de éxito. Mostrar campos recibidos, no recalcular capacidad o elegibilidad con una política exclusiva de UI.

## Archivos exclusivos

- frontend/src/features/dispatch/** y estilos propios; no modificar shared/ui ni cliente HTTP común.
- frontend/src/bootstrap/app.tsx y compose-use-cases.ts: tu composición/navegación web.
- frontend/cypress/e2e/sprint03-dispatch.cy.js.
- frontend/scripts/sprint03/dispatch-system.mjs: orquestador propio de sistema sobre el harness recibido.
- frontend/docs/contracts/sprint-03/dispatch-consumption.md y frontend/docs/sprint-03/alexis.md.

No editar backend, aplicación mobile, root ESLint, package.json, lockfile, workflows o runners comunes. Matías tiene propiedad de mobile y del ajuste de alcance ESLint raíz; no necesitas ese cambio para desarrollar tu web. Preservar el contrato S2 como copia de consumo, sin escribir su fuente canónica.

## Subtareas y orden propio

- [ ] **S3-A01 · Recibir y fijar contratos/revisiones S2 de web, Routes y Couriers** (1 h; D1).
- [ ] **S3-A02 · Crear puertos/casos/gateways Dispatch consumiendo solo APIs S2** (3 h; D1–D2).
- [ ] **S3-A03 · Implementar planificación/listado/detalle web de rutas sin romper pedidos** (4 h; D2–D3).
- [ ] **S3-A04 · Implementar asignación y refresco de elegibilidad con API recibida** (2 h; D3).
- [ ] **S3-A05 · Ejecutar S3-CP-004 con Cypress y APIs/DB S2 reales** (4 h; D4).
- [ ] **S3-A06 · Corregir regresiones y entregar análisis S3-CP-006 y reproducción** (1 h; D5).

**Total: 15 h.** Tu secuencia incluye implementación, pruebas y correcciones. Ningún paso requiere un commit nuevo de otro integrante del Sprint 3.

## Pruebas y criterios de aceptación

### S3-CP-004 · Sistema web

**Requisito del enunciado:** Web del negocio: generar, consultar y asignar rutas.

**Datos:** Pedidos, zonas y repartidor elegible; APIs Routes/Couriers terminadas de S2, congeladas.

**Procedimiento:** Desde web generar plan, abrir rutas y paradas, asignar repartidor y recargar; comprobar error de no elegible.

**Esperado:** Web refleja persistencia real de planificación/asignación S2 y errores controlados; sin llamar a endpoints S3 de otros integrantes ni prometer seguimiento en tiempo real.

**Herramienta:** Cypress contra APIs S2 y PostgreSQL reales.

Añadir tu propio resultado **S3-CP-006** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, revisión propia y de cada dependencia S2, entorno, datos, esperado/obtenido, evidencia y defecto. Variantes, repeticiones y regresiones previas no aumentan el número de casos S3.

## Reproducción que debes entregar

El orquestador propio recibe BACKEND_ROUTES_DIR, BACKEND_ROUTES_COMMIT, BACKEND_COURIERS_DIR, BACKEND_COURIERS_COMMIT y DATABASE_PACKAGE_DIR. Validar los SHA antes de arrancar. Si ambos módulos están en la misma revisión, los dos directorios pueden coincidir. No asumir folders hermanos ni depender de la rama más reciente.

Reutilizar el harness canónico y levantar las APIs S2 en procesos con puertos disponibles y una base temporal común de esa ejecución. Cada proceso usa una fábrica Prisma y su cierre. La web solo habla HTTP; un orquestador de pruebas puede arrancar factories/entries recibidas, pero no trasladar imports backend al código React. No parchear las APIs para pasar la prueba.

Desde la raíz frontend:

```powershell
npm ci
npm run typecheck
npm run lint
npm run build
node scripts/sprint03/dispatch-system.mjs
```

El último script es un entregable por crear. Debe ejecutar el spec S3 con Cypress, devolver fallo si falta el reporte o hay errores y conservar resultados por revisiones S2 y commit frontend propio. Su aprobación no cubre endpoints de operación/estados del Sprint 3.

## Entrega y cierre

- Entregar rama/PR de tu alcance, contratos/reproducción y evidencia propia. Conservar los contratos y regresiones S2 recibidos; no calificarlos como trabajo nuevo.
- Defecto de la base S2: registrar y decidir alcance antes de comprometer trabajo dependiente. Defecto de tu módulo: corregirlo en tus archivos. No encargar a un compañero un requisito S3 nuevo para poder terminar tú.
- Revisión de arquitectura/SOLID y análisis se integra en tu entrega; no es un test adicional. No aprobar lo que no se ejecutó ni presentar evidencias de otro SHA como propias.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para defectos/imprevistos; no añade funcionalidades.
- Done individual requiere ejecución reproducible con S2 congelado y sin código S3 ajeno, resultados propios y defectos relevantes resueltos. La promoción conjunta y la aceptación de negocio se revisan después; no se aprueban por crear estos MD.
