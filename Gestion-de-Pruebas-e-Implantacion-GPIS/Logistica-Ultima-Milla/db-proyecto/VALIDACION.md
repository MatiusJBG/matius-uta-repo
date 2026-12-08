# Estado de validación — 15/10/2026

- Creado db-proyecto en la ubicación solicitada.
- Extraídos y comparados los 15 archivos del Anexo C: contenido idéntico, finales LF, UTF-8 sin BOM.
- docker compose config --quiet: código 0.
- docker compose -f compose.test.yaml config --quiet: código 0.
- Generador PowerShell: sintaxis válida; ejecutado para crear .env local con cuatro secretos independientes.
- Docker CLI 29.0.1; Compose v2.40.3-desktop.1.
- docker version/info y docker compose pull postgres: fallan por ausencia del pipe dockerDesktopLinuxEngine.
- Se intentó iniciar Docker Desktop; el motor continuó sin responder.

Pendiente con el motor Linux activo: descargar y validar postgres:18.6-alpine, crear contenedor y volumen, comprobar cuatro migraciones/once tablas/dos vistas, ejecutar suite aislada, probar semilla repetible y restaurar respaldo en una base nueva. No hay contenedores ni volúmenes creados por este trabajo y no se afirma que la suite SQL haya pasado. La etiqueta de imagen todavía no pudo validarse ni fijarse por digest.

Revisión: las funciones y permisos proceden del manual; la API debe autenticar y derivar el actor, y las operaciones compuestas requieren reintentos acotados ante deadlocks según la sección 11. El paquete no incluye API ni worker de red. El manual original se conserva sin modificaciones en MANUAL_BASE_DATOS.md.
