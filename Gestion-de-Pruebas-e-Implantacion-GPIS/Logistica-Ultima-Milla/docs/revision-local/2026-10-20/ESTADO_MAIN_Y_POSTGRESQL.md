# Estado de main y PostgreSQL · 20/10/2026

## main y develop

Se renombró master a main en los dos clones, conservando los commits iniciales. main es ancestro de develop y el código de trabajo continúa en fix/sprint-01-review. No hay rama local master.

| Repositorio | main local | main remoto | Rama predeterminada remota |
|---|---|---|---|
| Backend | f97aefe19aaaf8bc9ccd5b8a5082e77be9940146 | Publicada: git push devolvió new branch y exit 0 | Cambio solicitado por API, verificación bloqueada por conexión |
| Frontend | fe4ab53d71cc798c1e2412b1ad4a48029f39f9da | Publicación no confirmada: push/API fallaron por conexión | Cambio no confirmado |

GitHub devolvió Connection reset, RemoteDisconnected, EOF TLS y timeouts. El primer acceso API autenticado confirmó permisos admin del backend y develop como predeterminada antes de los intentos de cambio. No se puede certificar el estado final remoto de las operaciones sin respuesta. La consulta del conector GitHub devolvió 404; se recurrió a Git y a la credencial existente, sin mostrarla ni guardarla.

El Git del host también presentó Unsupported SSL backend openssl (solo schannel disponible). Se probó -c http.sslBackend=schannel únicamente para la invocación, sin alterar configuración global; aun así la conexión se cortó. No se desactivó la validación TLS ni se cambiaron DNS del equipo.

## Completar cuando GitHub responda

En la raíz de cada clon, consultar primero el estado remoto:

```powershell
git -c http.sslBackend=schannel ls-remote --symref origin HEAD refs/heads/main
```

Si no existe main remoto, publicar la rama local ya preparada:

```powershell
git -c http.sslBackend=schannel push --set-upstream origin main
```

En Settings de cada repositorio, seleccionar main como default branch y verificarlo. En los clones:

```powershell
git fetch origin
git remote set-head origin -a
```

El flujo documentado es feature/fix → PR a develop → validación del Sprint → PR develop a main. La promoción del Sprint completo sigue condicionada a los dos casos pendientes; no se fusionó código sin completar esos criterios.

## PostgreSQL aprobado

Se ejecutó npm run test:integration:postgres con la imagen postgres:18.6-alpine y el paquete DB externo original, exit 0. Resultado: 34/34 pruebas reales, 0 fallidas, 0 omitidas; SQL de integridad/permisos/rollback/idempotencia y concurrencia al último cupo PASS.

[Informe de aceptación](VALIDACION_POSTGRESQL_SPRINT_01.md) y [manifest verificable](EVIDENCIA_POSTGRESQL.json).

CP-003, CP-005, CP-009 y CP-010 aprobados en la matriz. CP-015 y CP-016 pendientes. Commit de evidencia backend: 7bb7417. Política de ramas documentada en commits backend dfc1c7d y frontend 73e8e7f. Los cambios de nombres de ramas no crean commits ni reescriben el historial.

## Actualización final

Main publicada y predeterminada en ambos repositorios; PR backend #3 y frontend #2 abiertos en borrador hacia develop. Los seis casos pasan localmente. CI remoto permanece bloqueado; consultar CIERRE_TECNICO_SPRINT_01.md y ESTADO_CI_REMOTO.json. Los estados pendientes descritos arriba son históricos.
