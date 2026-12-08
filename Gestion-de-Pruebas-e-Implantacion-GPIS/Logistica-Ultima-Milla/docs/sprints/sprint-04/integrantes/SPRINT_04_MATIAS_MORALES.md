# Sprint 04 · Matías Morales · Confirmación móvil de entrega

**Capacidad:** 15 h de tareas, 2 h Scrum y 3 h de reserva, D1–D5. Estado inicial: Por hacer / No ejecutado.

## Base y reglas obligatorias

Recibe `frontend/mobile` S3 y Deliveries S3 terminado con SHA, contrato, datos y evidencia. Son dependencias previas; no necesitas código nuevo S4 de Jhon, Cristian o Alexis. Si no están completos, documenta el bloqueo y replanifica; no sustituyas el backend/DB por mocks.

Trabaja solo en el repositorio frontend, bajo `mobile/`. Mantén sus dependencias y lockfile propios: no conviertas el repositorio en monorepo ni cambies React web. La arquitectura móvil conserva bootstrap, feature/domain/application/infrastructure/http/presentation; casos y modelos no importan React Native ni HTTP. No copies reglas de transición, no incluyas secretos, no modifiques backend, web, base de datos, lockfiles ajenos, workflows ni configuración compartida.

No hay unitarias S4. Ejecuta sistema móvil con Detox y API/DB S3 reales. Android usa la conectividad local documentada de S3 (emulador/ADB); no declares iOS ni permisos innecesarios.

## Historia y contrato consumido

**HU-MOV-02:** como repartidor autorizado, quiero confirmar una entrega desde mi ruta móvil y conocer un conflicto o error para no registrar resultados falsos.

Usa `GET /couriers/{id}/route` S2/S3 para cargar paradas y `GET /delivery-orders/{id}`/`POST /delivery-status-changes` S3 para consultar y avanzar exclusivamente la transición permitida hacia entregado. Envía `expectedVersion` e `Idempotency-Key`; el actor se configura mediante el contexto de demostración ya definido por S3, nunca se escribe como dato de negocio en pantalla. Después de éxito, refresca desde servidor. Un 409, 404, error de red o respuesta incierta se muestra explícitamente y no marca éxito local; la repetición del mismo intento conserva la misma clave.

No consume las excepciones S4 de Jhon ni solicita mapas, GPS, login, reasignación o planificación. Estas decisiones evitan una dependencia concurrente S4.

## Archivos propios

- `frontend/mobile/src/features/assigned-route/**` dentro de las capas existentes.
- `frontend/mobile/e2e/delivery-confirmation.e2e.js` y configuración Detox exclusiva móvil.
- `frontend/scripts/sprint04/mobile-delivery-system.mjs`.
- `frontend/docs/sprint-04/matias/**` con versiones, conexión local y evidencia.

No edites `src/` web, backend, `eslint.config.js` raíz, package/lockfile web ni módulos de otros autores.

## Subtareas

- [ ] **S4-M01** Fijar contrato Deliveries S3 y entorno Android recibido (1 h, D1).
- [ ] **S4-M02** Implementar puerto, caso y adaptador de consulta/confirmación (3 h, D1–D2).
- [ ] **S4-M03** Implementar flujo móvil de entrega y estados de carga/error (4 h, D2–D3).
- [ ] **S4-M04** Implementar conflicto y repetición segura (2 h, D3).
- [ ] **S4-M05** Ejecutar S4-CP-004 con Detox y API/DB S3 reales (4 h, D4).
- [ ] **S4-M06** Corregir hallazgos y entregar análisis estático/guía móvil (1 h, D5).

## Prueba y entrega

**S4-CP-004 (sistema móvil):** con pedido S3 en tránsito y actor de prueba permitido, abrir ruta, confirmar entrega, refrescar/reabrir, repetir intento y probar conflicto/red. El resultado debe venir de API/DB; un replay no duplica transición y un fallo no se presenta como éxito.

Entrega rama/PR, SHAs S3, comandos reales `npm ci`, `npm run typecheck`, `npm run lint`, `npm run build:android:test` y `npm run test:e2e`, resultado Detox y análisis SOLID. Si el entorno nativo bloquea Detox, declara Bloqueado con evidencia; una prueba manual no lo sustituye.
