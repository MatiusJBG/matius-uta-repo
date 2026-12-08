# Diagnóstico Docker y ramas · 20/10/2026

## Ramas

Ambos clones tienen develop como rama predeterminada (origin/HEAD), una rama local master con el commit inicial y la rama fix/sprint-01-review con las correcciones. No se creó ni eliminó main en esta revisión. master es ancestro de develop: 13 commits de diferencia en backend y 6 en frontend. El fetch configurado incluye todas las ramas del remoto, sin filtrar main.

Consulta directa del remoto frontend: HEAD apunta a refs/heads/develop; refs/heads/main y refs/heads/master no aparecen en la consulta. La consulta remota backend no completó durante el diagnóstico; allí la afirmación se limita a las referencias locales conocidas. Crear o renombrar main sería una decisión de organización del repositorio, no una reparación de los commits.

## Causa confirmada de Docker

Log de host: C:/Users/Matius/AppData/Local/Docker/log/host/com.docker.backend.exe.log.0.

El 20/10/2026 a las 18:29:28 de America/Guayaquil (23:29:28 UTC), el backend registró:

```text
backend cancelling with error: starting services: initializing Inference manager:
listening on unix://<HOME>/AppData/Local/Docker/run/dockerInference:
remove .../dockerInference: The file cannot be accessed by the system.
(listener: The filename, directory name, or volume label syntax is incorrect.)
```

A las 18:30:00 registró el cierre por ese error. A las 18:30:55, un arranque posterior registró `API listen on /var/run/docker.raw.sock`. También existe el mismo fallo a las 12:17 de este día.

La causa inmediata comprobada es la imposibilidad de retirar/recrear el socket dockerInference durante el arranque de Inference manager. Esto abortó Docker Desktop antes de disponer del motor Linux y explica el error secundario de canal dockerDesktopLinuxEngine inexistente. Un socket residual o retenido por un proceso es una explicación compatible; no se identificó qué proceso retenía el archivo durante el fallo y no se declara corrupción del disco ni de WSL.

Hay un [reporte del mismo error en el repositorio de Docker](https://github.com/docker/desktop-feedback/issues/448). Ese reporte describe otras versiones: sirve como antecedente técnico, no prueba de que se haya aislado exactamente el mismo desencadenante local.

## Estado y solución efectiva actual

El motor ya inició y funciona desde el host. Versiones observadas: Docker Desktop 4.53.0, Engine 29.0.1 y Compose 2.40.3. docker-desktop aparece Running en WSL 2.

Comprobaciones realizadas:

```powershell
docker version
docker info --format '{{.ServerVersion}}'
docker compose version
docker --context desktop-linux run --rm --pull=never --network none --read-only postgres:15 postgres --version
```

El último comando devolvió PostgreSQL 15.19. Fue una comprobación efímera con una imagen ya instalada, sin red ni volúmenes; no inició una base ni ejecutó migraciones del proyecto. No implica que el proyecto haya aprobado PostgreSQL 18.6.

El canal Docker sigue devolviendo permission denied cuando el comando se ejecuta dentro del sandbox de Codex; los mismos comandos funcionan al ejecutarlos fuera de ese aislamiento. Las siguientes pruebas Docker desde esta sesión requieren ejecución autorizada en el host. Ese error de acceso del sandbox no se resuelve cambiando ACL globales, permisos del repositorio o el grupo de usuarios.

El servicio com.docker.service está detenido, pero WSLService/vmcompute y Engine funcionan. Docker documenta que [el backend WSL 2 no necesita ese servicio para las operaciones normales](https://docs.docker.com/desktop/setup/install/windows-permission-requirements/). No hay evidencia que justifique modificarlo.

## Si el fallo de Inference reaparece

1. Guardar las líneas exactas del nuevo error y comprobar que vuelva a referirse a dockerInference.
2. Cerrar Docker Desktop de forma normal antes de actuar sobre sockets; verificar que hayan terminado sus procesos. Esto debe coordinarse con quien use sus contenedores.
3. Reabrir Docker Desktop desde Windows y esperar a que docker info muestre el servidor. No lanzar múltiples instancias mientras sigue arrancando.
4. Si persiste, diagnosticar quién retiene el socket antes de reparar únicamente ese archivo de ejecución. No borrar sockets con Docker activo ni eliminar el directorio WSL, discos VHDX, volúmenes o bases de datos. No se prescribe un factory reset para este fallo localizado.
5. Revisar una actualización de Docker Desktop en una ventana de mantenimiento si se repite. No se afirma que una versión concreta lo corrija sin reproducirlo/verificarlo.

El diagnóstico actual concluye con Engine/Compose y ejecución de contenedor verificados. No se modificaron ramas, ajustes de Docker, WSL, permisos globales ni datos persistentes durante este turno. Se conserva el informe pre-merge anterior como evidencia histórica; el bloqueo de acceso al motor desde el host ya no está vigente, pero la aceptación del proyecto continúa pendiente de ejecución.
