# Sprint 03 · Jhon Jumbo · Estados de entrega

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

S2-J02/J03/J04/J05: Couriers, asignación atómica, consulta de ruta por repartidor, composición y pruebas reales. Registrar el SHA de ese backend y usarlo como base. Tus casos necesitan rutas/repartidores/pedidos asignados, preparados con esa funcionalidad S2 y el SQL existente.

No necesitas ajustes o incorporación tardía de Cristian S3, ni móvil/web nuevos. Prepara tu fixture con las funciones originales y el módulo Couriers S2 recibido.

## Historia y resultado

**HU-ENT-01:** como repartidor autorizado o personal del negocio, quiero registrar recogida, tránsito y entrega y completar una ruta solo cuando corresponda para conservar el seguimiento central correcto.

Esta entrega es API y persistencia; no implementa una app móvil ni un canal de actualización inmediata de web. Los eventos/outbox quedan atómicos con el cambio, pero eso no acredita por sí solo sincronización visible en tiempo real.

## Contrato de tu módulo

| Operación | Entrada | Respuesta |
|---|---|---|
| GET /delivery-orders/{id} | UUID | 200 orderId, routeId, status, version como cadena decimal positiva, deliveredAt nullable y updatedAt; 404 si no existe |
| POST /delivery-status-changes | orderId UUID, newStatus, expectedVersion cadena decimal positiva; Idempotency-Key UUID | 200 orderId, status y version como cadena decimal |
| POST /route-completions | routeId UUID | 200 routeId y status completada si cumple condiciones |

Transiciones permitidas: asignado_a_ruta → recogido → en_camino → entregado. No admitir saltos, retrocesos o estado decidido por la UI. Usar change_status_once y complete_route existentes. Obtener una versión antigua produce conflicto; misma clave/payload repite la respuesta sin otra transición/evento; misma clave con payload distinto es conflicto. Convertir versiones bigint a cadenas desde el límite SQL sin pérdida de precisión; no exponer BigInt JSON ni redondearlo como Number.

**Actor confiable:** resolverlo mediante un puerto de contexto inyectado por Bootstrap; no aceptar actorId o rol del body como autoridad. Como S2 no garantiza autenticación de usuarios, la demo se limita a un entorno privado con actor de prueba configurado por el servidor. No inventar login/tokens para producción ni presentar ese modo como autenticación completa. En pruebas pueden existir dos apps configuradas con actores de fixture distintos.

El actor debe estar activo. Un repartidor solo modifica su pedido asignado; el personal actúa según la política del servidor. La finalización requiere actor permitido sobre esa ruta y todos los pedidos entregados; comprobar autorización dentro del límite transaccional del adaptador antes de complete_route, que no recibe actor por sí sola. No ampliar permisos ni crear endpoints de alta de usuarios. Los usuarios/couriers vinculados necesarios se preparan en la fixture de test autorizada.

Errores en el sobre anterior: 400 VALIDATION_ERROR, 403 FORBIDDEN, 404 ORDER_NOT_FOUND/ROUTE_NOT_FOUND, 409 DATA_CONFLICT y 503 PERSISTENCE_UNAVAILABLE. No mostrar SQLSTATE ni reintentar una escritura incierta con otra clave.

## Archivos exclusivos

- backend/src/modules/deliveries/**: dominio, puertos, casos, adaptadores y HTTP.
- backend/src/bootstrap/sprint03/deliveries.server.ts: factory y listen separados; puerto 3013 por S3_DELIVERIES_PORT local.
- backend/test/integration/sprint03/deliveries.integration.test.ts y deliveries.fixture.ts.
- backend/docs/contracts/sprint-03/deliveries.openapi.yaml y backend/docs/sprint-03/jhon.md.

Reutilizar createApp/routers y fábrica Prisma. No editar Routes, el contrato Couriers S2 congelado, bootstrap global, scripts comunes, package.json, lockfile, SQL o workflows. El frontend y móvil S3 no consumirán todavía esta API, por lo que tu cierre no espera esas pantallas.

## Subtareas y orden propio

- [ ] **S3-J01 · Revisar Couriers S2 y definir contrato/contexto confiable de actor** (1 h; D1).
- [ ] **S3-J02 · Implementar consulta y políticas de estados/versiones/autorización** (3 h; D1–D2).
- [ ] **S3-J03 · Implementar adaptadores transaccionales de estado idempotente y cierre** (3 h; D2–D3).
- [ ] **S3-J04 · Crear HTTP y composición autónoma de Deliveries** (3 h; D3).
- [ ] **S3-J05 · Ejecutar S3-CP-003 con actores, versiones y PostgreSQL reales** (4 h; D4).
- [ ] **S3-J06 · Corregir hallazgos y entregar análisis S3-CP-006 y reproducción** (1 h; D5).

**Total: 15 h.** Tu secuencia incluye implementación, pruebas y correcciones. Ningún paso requiere un commit nuevo de otro integrante del Sprint 3.

## Pruebas y criterios de aceptación

### S3-CP-003 · Integración

**Requisito del enunciado:** Actualización de estados de entrega y persistencia central consistente.

**Datos:** Ruta asignada con pedidos, actor de prueba autorizado y versión actual; variantes de actor ajeno, salto de estado y versión antigua.

**Procedimiento:** Consultar versión; avanzar recogido/en_camino/entregado por HTTP; repetir una solicitud idempotente; competir con versión antigua y cerrar ruta solo al terminar todas las entregas.

**Esperado:** Transiciones válidas persistidas con historial/evento atómicos; rechazos controlados sin salto ni doble evento en replay; ruta solo se completa con todos entregados. No acredita actualización inmediata de clientes.

**Herramienta:** Jest + Supertest + PostgreSQL real.

Añadir tu propio resultado **S3-CP-006** de análisis estático. Registrar No ejecutado / Aprobado / Fallido / Bloqueado, revisión propia y de cada dependencia S2, entorno, datos, esperado/obtenido, evidencia y defecto. Variantes, repeticiones y regresiones previas no aumentan el número de casos S3.

## Reproducción

Con la entrega Couriers S2 y el paquete DB recibido, desde backend; el archivo sprint03 se crea en tu historia:

```powershell
npm ci
npm run typecheck
npm run typecheck:test
npm run lint
npm run build
node --env-file-if-exists=.env scripts/run-postgres-integration.mjs -- node --experimental-vm-modules node_modules/jest/bin/jest.js --config jest.integration.config.js --runInBand --runTestsByPath test/integration/sprint03/deliveries.integration.test.ts
```

La prueba usa SQL/HTTP real y actores de fixture; no espera que Matías construya una app ni que Cristian publique operaciones nuevas. Una consulta de persistencia y eventos acredita consistencia central; no registrarla como prueba de sincronización inmediata de clientes.

## Entrega y cierre

- Entregar rama/PR de tu alcance, contratos/reproducción y evidencia propia. Conservar los contratos y regresiones S2 recibidos; no calificarlos como trabajo nuevo.
- Defecto de la base S2: registrar y decidir alcance antes de comprometer trabajo dependiente. Defecto de tu módulo: corregirlo en tus archivos. No encargar a un compañero un requisito S3 nuevo para poder terminar tú.
- Revisión de arquitectura/SOLID y análisis se integra en tu entrega; no es un test adicional. No aprobar lo que no se ejecutó ni presentar evidencias de otro SHA como propias.
- Planning 30 min, Daily 10 min/día, Review 25 min y Retrospective 15 min: 2 h. Reserva 3 h para defectos/imprevistos; no añade funcionalidades.
- Done individual requiere ejecución reproducible con S2 congelado y sin código S3 ajeno, resultados propios y defectos relevantes resueltos. La promoción conjunta y la aceptación de negocio se revisan después; no se aprueban por crear estos MD.
