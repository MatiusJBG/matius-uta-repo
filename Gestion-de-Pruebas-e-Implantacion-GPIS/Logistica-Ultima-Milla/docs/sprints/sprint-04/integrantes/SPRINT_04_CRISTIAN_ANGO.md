# Sprint 04 · Cristian Ango · Consulta operativa de rutas

**Capacidad:** 15 h de tareas, 2 h Scrum y 3 h de reserva, D1–D5. Estado inicial: Por hacer / No ejecutado.

## Base y reglas obligatorias

Recibe Routes y Deliveries S3 cerrados, con SHA, contrato, datos y evidencia registrados. Esta es la única dependencia: **no puedes pedir una entrega nueva S4 a Jhon, Alexis o Matías**. Si la base S3 no está aprobada, registra el bloqueo y replanifica; no uses mocks como sustituto ni inventes un SHA.

Trabaja en el repositorio backend. Respeta Clean Architecture y SOLID: dominio y aplicación puros; puerto de lectura mínimo; adapter Prisma/SQL e HTTP fuera del núcleo; composición en tu bootstrap. TypeScript estricto, entrada validada, SQL parametrizado, errores mapeados y sin secretos. No modifiques migraciones, paquete PostgreSQL, permisos, lockfile, workflows, bootstrap global ni módulos ajenos. PostgreSQL se prepara únicamente con el procedimiento independiente ya recibido.

S4 no añade unitarias. Tu prueba es integración con HTTP y PostgreSQL reales. Mantén fecha de negocio America/Guayaquil y auditoría UTC; no alteres contratos S3.

## Historia y contrato

**HU-OPS-01:** como personal del negocio, quiero consultar el estado operativo consolidado de una ruta para revisar sus paradas y progreso sin modificar su planificación.

Añade solamente `GET /routes/{id}/operational-view`. Respuesta 200: `routeId`, `status`, `serviceDate`, `courierId` nullable, `stops` ordenadas por posición (`orderId`, `position`, `deliveryAddress`, `deliveryTime`, `status`) y `summary` con contadores de estados existentes. No calcules ni persistas un nuevo estado; el resumen se deriva de datos persistidos. Ruta inexistente: 404. Filtros/campos de otras rutas nunca aparecen. Es una lectura: no escribe ni cambia la versión de pedidos.

Usa los contratos Routes/Deliveries S3 recibidos y sus modelos/casos de uso mediante puertos públicos ya establecidos; no copies reglas de transición o asignación. Si ese límite no se puede respetar sin acoplar módulos, expón un puerto de consulta en tu módulo Routes, documenta la decisión y conserva las capas.

## Archivos propios

- `backend/src/modules/routes/**` dentro de tus capas S4.
- `backend/src/bootstrap/sprint04/routes-operational.server.ts`.
- `backend/test/integration/sprint04/route-operational.integration.test.ts` y fixture propia.
- `backend/docs/contracts/sprint-04/route-operational.openapi.yaml` y `backend/docs/sprint-04/cristian.md`.

No edites Deliveries, frontend, base de datos ni la composición compartida. Tu fragmento OpenAPI es aditivo.

## Subtareas

- [ ] **S4-C01** Verificar contratos y revisiones S3 de Routes y Deliveries (1 h, D1).
- [ ] **S4-C02** Implementar caso de uso y puerto de consulta operativa (3 h, D1–D2).
- [ ] **S4-C03** Implementar adaptador de lectura y reglas de resumen (3 h, D2–D3).
- [ ] **S4-C04** Exponer endpoint aditivo y composición propia (3 h, D3).
- [ ] **S4-C05** Ejecutar S4-CP-001 con HTTP y PostgreSQL reales (4 h, D4).
- [ ] **S4-C06** Corregir hallazgos y entregar análisis estático/reproducción (1 h, D5).

## Prueba y entrega

**S4-CP-001 (integración):** con una ruta asignada cuyas paradas tienen distintos estados, solicitar el resumen por HTTP; comprobar persistencia, otra ruta y ruta inexistente. Debe devolver datos y contadores consistentes, sin escribir ni mezclar rutas; 404 debe ser controlado.

Entrega rama/PR, SHA de S3 recibido, contrato, comando de reproducción, resultados reales y reporte de lint/tipos/SOLID. No marques aprobado un caso no ejecutado.
