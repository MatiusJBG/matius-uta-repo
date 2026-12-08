# Validación PostgreSQL real · Sprint 1 · 20/10/2026

**Resultado: APROBADO para los cuatro casos de integración.** Esta ejecución no cierra el Sprint completo.

Backend analizado: `e1c7624dc86d3de1bb25c529954ae28c6af50529`. Node 24.19.0/npm 11.12.1, Docker 29.0.1, PostgreSQL 18.6 Alpine. Se ejecutó `npm run test:integration:postgres` con `DATABASE_PACKAGE_DIR=../db-proyecto` y exit 0.

- Migraciones 001 a 004 aplicadas al inicializar una base nueva efímera.
- SQL: PASS de integridad, capacidad, fecha/zona, transiciones, historial, idempotencia, rollback y privilegios.
- Concurrencia SQL: PASS al último cupo, sin pérdida ni sobrecapacidad.
- Jest/Supertest/Prisma contra PostgreSQL: 3 suites, 34/34 pruebas aprobadas, 0 omitidas, 0 fallidas. Tiempo Jest: 23.247 s.
- Puerto efímero en localhost, almacenamiento tmpfs, rol API logistica_app, contenedor/red propios eliminados al terminar. El contenedor postgres_market sigue activo; no se usó para estas pruebas.

| Caso | Evidencia observada | Estado |
|---|---|---|
| CP-003 | Zona válida persistida y consultada; vacíos, duplicados y UUID inválido rechazados | Aprobado |
| CP-005 | Pedido completo persistido/recuperado; faltantes, fecha/hora inválidas y zona inexistente rechazados sin guardar | Aprobado |
| CP-009 | Registro/entrega separados; metadatos del cliente ignorados; fixture 12/6/4/2/0 y filtros inválidos | Aprobado |
| CP-010 | Alta/recuperación para hoy en America/Guayaquil; rechaza entrega pasada y zona inactiva | Aprobado |

[Manifest de evidencia y hashes](EVIDENCIA_POSTGRESQL.json). Es un resumen de la ejecución observada, no una transcripción íntegra de consola. En backend se conserva una copia en docs/evidence/2026-10-20-postgres.json. Los hashes identifican los bytes del paquete DB externo ejecutado; no se cambiaron sus migraciones.

Pendientes para cierre general: CP-015 (Cypress real) y CP-016 (análisis de ambos repositorios con evidencia Sonar). La aprobación de integración se limita al commit y paquete registrados. main queda destinada a entregas aceptadas; las correcciones deben pasar por develop antes de promoverse mediante PR a main.
