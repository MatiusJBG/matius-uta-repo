# Sprint 04 · Alexis López · Tablero web operativo

**Capacidad:** 15 h de tareas, 2 h Scrum y 3 h de reserva, D1–D5. Estado inicial: Por hacer / No ejecutado.

## Base y reglas obligatorias

Recibe frontend web S3 y contratos/entradas S3 de Routes y Deliveries con SHA, datos y evidencia. Todos quedan congelados al inicio: no esperas trabajo S4 de Cristian, Jhon o Matías. Si faltan, registra el prerrequisito; no construyas un endpoint nuevo ni un mock para afirmarlo integrado.

Trabaja en el repositorio frontend, aplicación web raíz. Clean Architecture y SOLID: modelo/casos/puertos sin React; gateway HTTP en infraestructura; componentes/páginas en presentación y configuración en bootstrap. Mantén TypeScript estricto, validación de datos de borde, manejo visible de carga/vacío/error, reutilización de componentes y sin secretos. No alteres `mobile/**`, backend, contratos S3, lockfile, workflow, configuración compartida ni archivos propietarios de otro alcance.

No añadas ni exijas unitarias. Ejecuta sistema web real con Cypress, APIs S3 y PostgreSQL; además de calidad estática. No copies la lógica de estados ni invoques endpoints S4 de otros integrantes.

## Historia y contrato consumido

**HU-WEB-OPS-01:** como personal del negocio, quiero abrir un tablero de una ruta y ver sus paradas, estados y progreso para supervisar la operación.

Consume exclusivamente S3 congelado: `GET /routes` para seleccionar, `GET /routes/{id}` y `GET /delivery-orders/{id}` para datos/estado de cada parada. No consumes `GET /routes/{id}/operational-view` ni `POST /delivery-exceptions` de S4. Calcula solo presentación (conteo visible de los estados recibidos), no nuevas reglas de negocio. Para cada llamada, presenta carga, vacío, error y reintento explícito. Una recarga consulta nuevamente el servidor.

## Archivos propios

- `frontend/src/features/operations/**` con domain, application, infrastructure/http y presentation.
- `frontend/src/bootstrap/operations/**` y rutas web propias.
- `frontend/cypress/e2e/sprint04/operations-dashboard.cy.ts` y fixtures propias.
- `frontend/scripts/sprint04/operations-system.mjs` y `frontend/docs/sprint-04/alexis.md`.

No editar Dispatch S3 salvo registrar una ruta de navegación aislada en el archivo que ya sea de tu propiedad acordada; si ese archivo no es exclusivo, crea la entrada de Operations sin tocarlo.

## Subtareas

- [ ] **S4-A01** Fijar contratos/revisiones S3 consumidos por el tablero (1 h, D1).
- [ ] **S4-A02** Implementar puertos, casos y gateways web de consulta operativa (3 h, D1–D2).
- [ ] **S4-A03** Implementar tablero de ruta/estados con carga, vacío y error (4 h, D2–D3).
- [ ] **S4-A04** Implementar consulta y presentación segura de detalle de entrega (2 h, D3).
- [ ] **S4-A05** Ejecutar S4-CP-003 con Cypress y APIs/DB S3 reales (4 h, D4).
- [ ] **S4-A06** Corregir regresiones y entregar análisis estático/reproducción (1 h, D5).

## Prueba y entrega

**S4-CP-003 (sistema web):** con rutas/paradas S3 de estados distintos, abrir tablero, seleccionar ruta, consultar detalle de entrega, recargar y provocar respuesta de error controlada. Debe representar datos reales, carga/vacío/error y no modificar datos ni inventar transiciones.

Entrega rama/PR, SHAs S3, configuración de reproducción, resultado Cypress y reporte de lint/tipos/SOLID. No aprobar por una captura ni por datos simulados.
