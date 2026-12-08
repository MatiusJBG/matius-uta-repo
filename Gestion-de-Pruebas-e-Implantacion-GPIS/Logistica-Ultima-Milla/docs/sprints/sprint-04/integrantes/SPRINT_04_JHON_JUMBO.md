# Sprint 04 · Jhon Jumbo · Excepciones de entrega

**Capacidad:** 15 h de tareas, 2 h Scrum y 3 h de reserva, D1–D5. Estado inicial: Por hacer / No ejecutado.

## Base y reglas obligatorias

Recibe Deliveries S3 cerrado con SHA, contrato, fixtures y evidencia. No dependes de código nuevo de Cristian, Alexis o Matías durante S4. Si esta base no está lista, registra el bloqueo y no sustituyas la API/DB real por mocks.

Trabaja solo en backend. Aplica Clean Architecture/SOLID: caso de uso y políticas en Application/Domain; puerto pequeño; HTTP y persistencia en Infrastructure; composición propia. TypeScript estricto, validación, transacción, SQL parametrizado y errores explícitos. No modifiques migraciones, SQL canónico, permisos, lockfile, workflows, bootstrap común ni archivos de Routes/frontend. No inicies ni alteres PostgreSQL por este MD; usa el procedimiento independiente autorizado.

No se crean ni exigen unitarias. La aceptación es integración real, más análisis estático. Conserva las transiciones/versiones/idempotencia de S3: no cambies las reglas ya consumidas por clientes S3.

## Historia y contrato

**HU-EXC-01:** como repartidor autorizado, quiero registrar una excepción de entrega y dejar el pedido pendiente para que el negocio conozca el incidente sin duplicarlo.

Añade `POST /delivery-exceptions` con `orderId` UUID, `reason` de catálogo (`RECIPIENT_ABSENT`, `ADDRESS_UNREACHABLE`, `OTHER`) y `expectedVersion` decimal positivo; cabecera `Idempotency-Key` UUID. El actor proviene del contexto confiable de S3, nunca del cuerpo. Solo admite pedidos en estado operativo permitido por S3; persiste el evento/historial en la misma transacción y devuelve `orderId`, `status`, `version` y `reason`. La misma clave y el mismo payload devuelven el resultado original; misma clave con payload distinto es 409. Actor no autorizado, versión antigua, salto inválido y pedido finalizado se rechazan sin efectos parciales.

No prometas que web o móvil S4 consuman este endpoint: su cliente puede incorporarse después. La entrega es autónoma y no autoriza copiar la lógica de estados en otra capa.

## Archivos propios

- `backend/src/modules/deliveries/**` dentro de tu alcance S4.
- `backend/src/bootstrap/sprint04/delivery-exceptions.server.ts`.
- `backend/test/integration/sprint04/delivery-exceptions.integration.test.ts` y fixture propia.
- `backend/docs/contracts/sprint-04/delivery-exceptions.openapi.yaml` y `backend/docs/sprint-04/jhon.md`.

No edites Routes, frontend, paquete DB ni composición global.

## Subtareas

- [ ] **S4-J01** Verificar contrato S3 de Deliveries y definir excepción aditiva (1 h, D1).
- [ ] **S4-J02** Implementar caso de uso y políticas de excepción/reintento (3 h, D1–D2).
- [ ] **S4-J03** Implementar adaptador persistente e idempotencia (3 h, D2–D3).
- [ ] **S4-J04** Exponer HTTP y composición autónoma (3 h, D3).
- [ ] **S4-J05** Ejecutar S4-CP-002 con HTTP y PostgreSQL reales (4 h, D4).
- [ ] **S4-J06** Corregir hallazgos y entregar análisis estático/reproducción (1 h, D5).

## Prueba y entrega

**S4-CP-002 (integración):** con pedido S3 en tránsito, actor permitido y versión vigente, registrar una excepción, repetir la misma clave y probar actor ajeno, versión antigua y estado final. Debe persistir una única transición/evento válido y rechazar lo inválido sin cambios parciales.

Entrega rama/PR, SHA S3, contrato, datos/resultado reproducibles y reporte de tipos/lint/SOLID. No declares una prueba aprobada sin evidencia real.
