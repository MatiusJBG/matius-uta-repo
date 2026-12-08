# Sprint 03 · Cristian Ango · Operación y ajustes de rutas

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

S2-C02/C03/C04/C05: módulo Routes con planificación/listado/detalle, factory y entrada propia, fragmento OpenAPI y aceptación PostgreSQL real. Registrar el SHA de esa entrega y usarla como base. Las funciones SQL move_order, reorder_route y place_late_order ya están en el paquete previo, pero esta historia amplía el módulo HTTP creado en S2: no es un trabajo aislado sobre S1.

No necesitas un cambio de Couriers/Deliveries del Sprint 3. Las fixtures usan comandos SQL existentes para preparar repartidores y estados, sin llamar endpoints S3 de Jhon.

## Historias y resultado

**HU-RUT-02:** como personal del negocio, quiero mover pedidos y reordenar paradas antes de la salida para corregir el reparto manualmente.

**HU-TAR-01:** como personal del negocio, quiero incorporar un pedido de último momento a una ruta con cupo, a una nueva si procede o dejarlo en espera explícita.

## Contrato de la ampliación

| Operación | Entrada | Respuesta |
|---|---|---|
| POST /route-moves | orderId y destinationRouteId UUID | 200 orderId y routeId destino; consultar detalle S2 para orden final |
| PUT /routes/{id}/stop-order | orderIds: UUID[] en el orden completo deseado | 200 routeId y orderIds confirmados |
| POST /late-order-placements | orderId UUID, capacityLimit entero positivo; Idempotency-Key UUID | 200 orderId, status, routeId cuando se asigna, o reason cuando queda pendiente |

Reutilizar funciones parametrizadas move_order, reorder_route y place_late_order. No escribir directamente routes/route_stops/orders ni cambiar funciones/permisos. La asignación tardía puede devolver status pendiente y reason NO_AVAILABLE_COURIER; no es un error técnico ni un pedido entregado. Con la misma clave/payload se devuelve la respuesta guardada, incluso si luego hay nuevos recursos: un intento nuevo requiere nueva clave, nunca registrar otro pedido.

No mezclar zona/fecha, superar capacidad, duplicar un pedido entre rutas activas ni alterar una ruta iniciada. Para reorder enviar exactamente los pedidos activos una vez cada uno; no usar índices de tabla de UI como identidad. Misma lista produce el mismo orden observable; no prometer que auditoría/timestamps no cambian.

Conservar sobre S2 de errores: 400 VALIDATION_ERROR, 404 ORDER_NOT_FOUND/ROUTE_NOT_FOUND, 409 DATA_CONFLICT y 503 PERSISTENCE_UNAVAILABLE. Un fallo incierto en movimiento no autoriza reintento ciego: consultar primero. La escritura y su respuesta deben basarse en la transacción persistida.

## Archivos exclusivos

- backend/src/modules/routes/**: ampliar tus capas S2 sin romper los endpoints previos.
- backend/src/bootstrap/sprint02/routes.server.ts: conectar tu ampliación en la entrada recibida; mismo puerto/configuración S2.
- backend/test/integration/sprint03/route-operations.integration.test.ts y route-operations.fixture.ts.
- backend/docs/contracts/sprint-03/route-operations.openapi.yaml y backend/docs/sprint-03/cristian.md.

No editar Couriers/Deliveries, composición global, paquete SQL, lockfile o workflows. El fragmento solo añade tus paths; no modifica el contrato S2 que Alexis/Matías consumirán congelado.

## Subtareas y orden propio

- [ ] **S3-C01 · Revisar la entrega Routes S2 y definir contrato aditivo de operación** (1 h; D1).
- [ ] **S3-C02 · Implementar casos/adaptadores de movimiento y reordenación** (3 h; D1–D2).
- [ ] **S3-C03 · Implementar incorporación tardía con respuesta de espera e idempotencia** (3 h; D2–D3).
- [ ] **S3-C04 · Conectar HTTP y composición propia sin cambiar endpoints S2** (3 h; D3).
- [ ] **S3-C05 · Ejecutar S3-CP-001/002 contra HTTP y PostgreSQL reales** (4 h; D4).
- [ ] **S3-C06 · Corregir hallazgos y entregar análisis S3-CP-006 y reproducción** (1 h; D5).

**Total: 15 h.** Tu secuencia incluye implementación, pruebas y correcciones. Ningún paso requiere un commit nuevo de otro integrante del Sprint 3.

## Pruebas y criterios de aceptación

### S3-CP-001 · Integración

**Requisito del enunciado:** Ajustes manuales de rutas.

**Datos:** Dos rutas compatibles antes de salida, pedidos y una ruta iniciada preparados con funciones originales.

**Procedimiento:** Mover un pedido y reordenar paradas por HTTP; intentar zona/fecha/cupo incompatible o cambio tras salida; consultar persistencia.

**Esperado:** Movimiento/reordenación válidos conservados; sin pedido duplicado; rechazos no dejan cambios parciales ni permiten modificar la ruta iniciada.

**Herramienta:** Jest + Supertest + PostgreSQL real.

### S3-CP-002 · Integración

**Requisito del enunciado:** Pedidos de último momento: insertar, crear ruta o esperar.

**Datos:** Pedido pendiente para hoy; variantes con ruta compatible con cupo, sin cupo con repartidor disponible y sin alternativa.

**Procedimiento:** Solicitar incorporación tardía por HTTP; repetir misma clave/payload y probar nueva solicitud según la situación.

**Esperado:** Insertar en ruta compatible o crear/asignar nueva si procede; si no hay repartidor queda pendiente con motivo; sin superar cupos ni duplicar pedido; replay estable.

**Herramienta:** Jest + Supertest + PostgreSQL real.

Añadir tu propio resultado **S3-CP-006** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, revisión propia y de cada dependencia S2, entorno, datos, esperado/obtenido, evidencia y defecto. Variantes, repeticiones y regresiones previas no aumentan el número de casos S3.

## Reproducción que debes conservar

Con Node/npm y paquete DB recibidos, desde backend. Los archivos sprint03 son entregables por crear:

```powershell
npm ci
npm run typecheck
npm run typecheck:test
npm run lint
npm run build
node --env-file-if-exists=.env scripts/run-postgres-integration.mjs -- node --experimental-vm-modules node_modules/jest/bin/jest.js --config jest.integration.config.js --runInBand --runTestsByPath test/integration/sprint03/route-operations.integration.test.ts
```

Usar el harness S2, datos propios y destino aislado autorizado. Preparar ruta iniciada mediante funciones originales en fixtures: no esperar a la API Deliveries S3 para comprobar el rechazo. La demo propia conserva la entrada de Routes S2, sin registrar tu router en un servidor de otro integrante.

## Entrega y cierre

- Entregar rama/PR de tu alcance, contratos/reproducción y evidencia propia. Conservar los contratos y regresiones S2 recibidos; no calificarlos como trabajo nuevo.
- Defecto de la base S2: registrar y decidir alcance antes de comprometer trabajo dependiente. Defecto de tu módulo: corregirlo en tus archivos. No encargar a un compañero un requisito S3 nuevo para poder terminar tú.
- Revisión de arquitectura/SOLID y análisis se integra en tu entrega; no es un test adicional. No aprobar lo que no se ejecutó ni presentar evidencias de otro SHA como propias.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para defectos/imprevistos; no añade funcionalidades.
- Done individual requiere ejecución reproducible con S2 congelado y sin código S3 ajeno, resultados propios y defectos relevantes resueltos. La promoción conjunta y la aceptación de negocio se revisan después; no se aprueban por crear estos MD.
